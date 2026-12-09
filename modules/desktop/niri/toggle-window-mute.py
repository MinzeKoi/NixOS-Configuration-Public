import fcntl
import json
import os
from pathlib import Path
import re
import subprocess


def focused_app_pid(window):
	pid = window.get("pid")
	if not pid:
		return None
	try:
		executable = Path(os.readlink(f"/proc/{pid}/exe")).name
	except OSError:
		return None
	if executable not in {"xwayland-satellite", ".xwayland-satellite-wrapped"}:
		return pid

	# XWayland 窗口在 Niri 里共用代理进程，从 X11 窗口属性取应用 PID。
	try:
		active = subprocess.check_output(
			["xprop", "-root", "_NET_ACTIVE_WINDOW"], text=True
		)
		window_id = re.search(r"# (0x[0-9a-f]+)$", active.strip())
		if not window_id or window_id[1] == "0x0":
			return None
		properties = subprocess.check_output(
			["xprop", "-id", window_id[1], "WM_CLASS", "_NET_WM_PID"], text=True
		)
	except subprocess.CalledProcessError:
		return None
	window_class = re.search(r"^WM_CLASS\(STRING\) = (.*)$", properties, re.M)
	if not window_class or window.get("app_id") not in re.findall(r'"([^"]*)"', window_class[1]):
		return None
	x11_pid = re.search(r"^_NET_WM_PID\(CARDINAL\) = ([1-9][0-9]*)$", properties, re.M)
	return int(x11_pid[1]) if x11_pid else None


def belongs_to_app(pid, app_pid):
	# 浏览器等应用有时通过子进程播放声音。
	while pid > 1:
		if pid == app_pid:
			return True
		try:
			stat = Path(f"/proc/{pid}/stat").read_bytes()
		except OSError:
			break
		# 进程名可以包含空格和括号，PPID 在最后一个右括号之后。
		pid = int(stat.rsplit(b")", 1)[1].split()[1])
	return False


# ====== 音频流匹配与通知 ======
def audio_app_name(name):
	# 兼容 Wine 路径、桌面文件名和 Nix 包装程序。
	name = name.replace("\\", "/").rsplit("/", 1)[-1].casefold()
	if name.startswith(".") and name.endswith("-wrapped"):
		name = name[1:].removesuffix("-wrapped")
	return name.removesuffix(".desktop").removesuffix(".exe")


def notify_mute(message, window):
	subprocess.run(
		[
			"desktop-notify-replace", "window-mute",
			"--", message, window.get("title") or window.get("app_id") or "",
		],
		check=False,
	)


def toggle_mute():
	window = json.loads(subprocess.check_output(["niri", "msg", "--json", "focused-window"])) or {}
	if not window:
		notify_mute("当前窗口无活动音频流", window)
		return
	app_pid = focused_app_pid(window)
	streams = json.loads(subprocess.check_output(["pactl", "-f", "json", "list", "sink-inputs"]))
	matching = []
	if app_pid is not None:
		for stream in streams:
			pid = stream["properties"].get("application.process.id", "")
			if pid.isdecimal() and belongs_to_app(int(pid), app_pid):
				matching.append(stream)

	app_name = audio_app_name(window.get("app_id") or "")
	if not matching and app_name:
		# 独立音频进程可能脱离窗口的进程树。反向域名型 app_id 也可匹配末段程序名。
		names = {app_name, app_name.rsplit(".", 1)[-1]}
		matching = [
			stream for stream in streams
			if audio_app_name(stream["properties"].get("application.process.binary", "")) in names
		]
	if not matching:
		notify_mute("当前窗口无活动音频流", window)
		return

	# 有任何一路未静音时全部静音，再按一次全部恢复播放。
	mute = "0" if all(stream["mute"] for stream in matching) else "1"
	successes = 0
	for stream in matching:
		# 音频流可能在切换时关闭，继续处理仍在的流。
		result = subprocess.run(
			["pactl", "set-sink-input-mute", str(stream["index"]), mute], check=False
		)
		successes += result.returncode == 0

	if successes == len(matching):
		message = "已静音" if mute == "1" else "已取消静音"
	elif successes:
		message = "部分音频流已静音" if mute == "1" else "部分音频流已取消静音"
	else:
		message = "无法切换当前窗口静音"
	notify_mute(message, window)


if __name__ == "__main__":
	with open(Path(os.environ["XDG_RUNTIME_DIR"]) / "niri-toggle-window-mute.lock", "a") as lock:
		fcntl.flock(lock, fcntl.LOCK_EX)
		toggle_mute()
