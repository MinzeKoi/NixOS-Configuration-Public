import concurrent.futures
import fcntl
import json
import os
import subprocess
import sys
import time
from pathlib import Path

DEEPTUTOR = "http://127.0.0.1:3782/"
WEIXIN = "http://127.0.0.1:8787/"
UNAVAILABLE = {"state": "unknown", "label": "状态不可读"}


def run(*args):
    return subprocess.run(args, capture_output=True, text=True, timeout=3, check=True).stdout


def http_ready(url):
    try:
        code = run("curl", "-q", "--noproxy", "*", "--max-time", "2",
                   "--silent", "--output", "/dev/null", "--write-out", "%{http_code}", url)
        return 200 <= int(code) < 300
    except (subprocess.SubprocessError, ValueError):
        return False


def unit_status(scope, unit, url, grace):
    output = run("systemctl", scope, "show", unit,
                 "--property=LoadState,ActiveState,StateChangeTimestampMonotonic")
    fields = dict(line.split("=", 1) for line in output.splitlines())
    if fields.get("LoadState") != "loaded":
        return UNAVAILABLE
    state = fields.get("ActiveState")
    if state == "inactive":
        return {"state": "stopped", "label": "已停止"}
    if state == "failed":
        return {"state": "failed", "label": "服务失败", "action": "start"}
    if state == "deactivating":
        return {"state": "pending", "label": "正在停止"}
    if state in ("activating", "reloading", "refreshing"):
        return {"state": "pending", "label": "正在启动"}
    if state != "active":
        return UNAVAILABLE
    if http_ready(url):
        return {"state": "ready", "label": "可用", "action": "stop"}
    entered = int(fields.get("StateChangeTimestampMonotonic", "0"))
    if entered and (time.monotonic_ns() // 1000 - entered) < grace * 1_000_000:
        return {"state": "pending", "label": "正在启动"}
    return {"state": "failed", "label": "网页未就绪", "action": "stop"}


def simple_unit_status(scope, unit):
    output = run("systemctl", scope, "show", unit, "--property=LoadState,ActiveState")
    fields = dict(line.split("=", 1) for line in output.splitlines() if "=" in line)
    if fields.get("LoadState") != "loaded":
        return UNAVAILABLE
    state = fields.get("ActiveState")
    if state == "active":
        return {"state": "ready", "label": "运行中", "action": "stop"}
    if state == "inactive":
        return {"state": "stopped", "label": "已停止", "action": "start"}
    if state == "failed":
        return {"state": "failed", "label": "服务失败", "action": "start"}
    if state == "deactivating":
        return {"state": "pending", "label": "正在停止"}
    if state in ("activating", "reloading", "refreshing"):
        return {"state": "pending", "label": "正在启动"}
    return UNAVAILABLE


def tailscale_status(toggleable=False):
    if toggleable:
        unit = simple_unit_status("--system", "tailscaled.service")
        if unit["state"] != "ready":
            if unit["state"] == "stopped":
                unit["label"] = "服务已停止"
            return unit
    data = json.loads(run("tailscale", "status", "--json", "--peers=false"))
    own = data.get("Self") or {}
    state, label = {
        "Running": ("ready", "已连接") if own.get("Online") else ("pending", "本机离线"),
        "Stopped": ("stopped", "已断开"),
        "Starting": ("pending", "正在连接"),
        "NoState": ("stopped", "尚未连接"),
        "NeedsLogin": ("stopped", "需要登录"),
        "NeedsMachineAuth": ("pending", "等待设备审批"),
    }.get(data.get("BackendState"), ("unknown", "状态不可读"))
    result = {"state": state, "label": label, "details": [
        value for value in [own.get("DNSName", "").rstrip("."), *(data.get("TailscaleIPs") or [])] if value
    ]}
    if toggleable:
        result["action"] = "stop"
    return result


def command(argv):
    return [os.path.expanduser(argv[0]), *argv[1:]]


def active_state(scope, unit):
    return run("systemctl", scope, "show", unit, "--property=ActiveState", "--value").strip()


def legacy_status(entry):
    state = active_state(*entry["unit"])
    if state in ("activating", "deactivating"):
        return {"state": "pending", "label": "正在启动" if state == "activating" else "正在停止"}
    data = json.loads(run(*command(entry["statusCommand"])))
    first_line = data["tooltip"].partition("\n")[0]
    label = first_line.partition("：")[2] or first_line or UNAVAILABLE["label"]
    status = data["class"]
    result = {
        "state": {
            "active": "ready", "inactive": "stopped", "failed": "failed",
            "error": "failed", "unavailable": "unknown",
        }.get(status, "unknown"),
        "label": label,
    }
    if status in ("active", "inactive", "failed"):
        result["action"] = "stop" if status == "active" else "start"
    return result


def read_status(entries):
    if not entries:
        return {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(entries)) as executor:
        probes = {}
        for name, entry in entries.items():
            if name == "deeptutor":
                probes[name] = executor.submit(unit_status, "--system", "docker-deeptutor.service", DEEPTUTOR + "chat", 75)
            elif name == "weixin":
                probes[name] = executor.submit(unit_status, "--user", "codex-weixin.service", WEIXIN, 35)
            elif name == "tailscale":
                probes[name] = executor.submit(tailscale_status, bool(entry.get("toggle")))
            elif "statusCommand" in entry:
                probes[name] = executor.submit(legacy_status, entry)
            else:
                probes[name] = executor.submit(simple_unit_status, *entry["unit"])
        status = {}
        for name, probe in probes.items():
            try:
                status[name] = probe.result()
            except (OSError, subprocess.SubprocessError, ValueError, KeyError):
                status[name] = UNAVAILABLE
        return status


def bar_status(entries):
    # Tailscale 计入守护进程状态，连接情况和网页健康检查留给面板。
    units = {
        "deeptutor": ("--system", "docker-deeptutor.service"),
        "tailscale": ("--system", "tailscaled.service"),
        "weixin": ("--user", "codex-weixin.service"),
    }
    by_scope = {}
    for name, entry in entries.items():
        scope, unit = entry["unit"] if "unit" in entry else units[name]
        by_scope.setdefault(scope, {})[name] = unit
    states = {}
    for scope, services in by_scope.items():
        try:
            result = subprocess.run(
                ["systemctl", scope, "is-active", *services.values()],
                capture_output=True, text=True, timeout=3,
            )
            lines = result.stdout.splitlines()
            if len(lines) == len(services):
                states.update(zip(services, lines, strict=True))
        except (OSError, subprocess.SubprocessError):
            pass
    states = list(states.values())
    running = states.count("active") + states.count("reloading")
    tooltip = f"后台服务 · {running}/{len(entries)} 项运行"
    if "failed" in states:
        css = "failed"
        tooltip += " · 有服务异常"
    elif any(state in ("activating", "deactivating", "reloading", "refreshing") for state in states):
        css = "warning"
        tooltip += " · 有服务正在切换"
    else:
        css = "inactive"
    return {"text": "󰒋", "class": css, "tooltip": tooltip}


def set_unit(entry, scope, unit, action, prefix):
    notify = action == "toggle"
    if action == "toggle":
        state = active_state(scope, unit)
        action = {"active": "stop", "failed": "start", "inactive": "start"}.get(state)
    if action:
        try:
            run(*prefix, "--no-block", action, unit)
        except (OSError, subprocess.SubprocessError):
            if notify:
                send_notification(entry, "切换失败")
            raise
    if notify:
        send_notification(entry, {"start": "正在启动", "stop": "正在停止"}.get(action, "服务状态正在变化，请稍后重试"))


def send_notification(entry, message):
    subprocess.run(["notify-send", entry["title"], message], check=False)


def control(entry, action):
    if "toggleCommand" in entry:
        state = active_state(*entry["unit"])
        expected = {"active": "stop", "inactive": "start", "failed": "start"}.get(state)
        if expected and action in ("toggle", expected):
            subprocess.run(command(entry["toggleCommand"]), check=True)
        elif action == "toggle":
            send_notification(entry, "服务状态正在变化，请稍后重试")
    elif entry["id"] == "deeptutor":
        set_unit(entry, "--system", "docker-deeptutor.service", action,
                 ["/run/wrappers/bin/sudo", "-n", "--", "/run/current-system/sw/bin/systemctl"])
    elif entry["id"] == "weixin":
        lock_path = Path(os.environ["XDG_RUNTIME_DIR"]) / "codex-weixin-control.lock"
        with lock_path.open("a") as lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                send_notification(entry, "操作进行中，请稍后重试")
                return
            set_unit(entry, "--user", "codex-weixin.service", action, ["systemctl", "--user"])
    elif "unit" in entry:
        scope, unit = entry["unit"]
        prefix = (["/run/wrappers/bin/sudo", "-n", "--", "/run/current-system/sw/bin/systemctl"]
                  if scope == "--system" else ["systemctl", scope])
        set_unit(entry, scope, unit, action, prefix)


def main(entries, args):
    match args:
        case ["status"]:
            print(json.dumps(read_status(entries), ensure_ascii=False))
        case ["bar"]:
            print(json.dumps(bar_status(entries), ensure_ascii=False))
        case ["open"]:
            subprocess.Popen(["xdg-open", DEEPTUTOR], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        case ["open-mihomo"] if "mihomo" in entries:
            subprocess.Popen(["xdg-open", entries["mihomo"]["url"]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        case ["logs"]:
            subprocess.Popen(["ghostty", "--title=微信 Codex 日志", "-e",
                              "journalctl", "--user", "-u", "codex-weixin.service", "-n", "100", "-f"],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        case ["send"]:
            subprocess.Popen(["mishare-send"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        case ["toggle", service] if service in entries and entries[service]["toggle"]:
            control(entries[service], "toggle")
        case [service, ("start" | "stop") as action] if service in entries and entries[service]["toggle"]:
            control(entries[service], action)
        case _:
            return 2
    return 0


if __name__ == "__main__":
    try:
        entries = json.loads(Path(sys.argv[1]).read_text())
        sys.exit(main({entry["id"]: entry for entry in entries}, sys.argv[2:]))
    except (OSError, subprocess.SubprocessError):
        sys.exit(1)
