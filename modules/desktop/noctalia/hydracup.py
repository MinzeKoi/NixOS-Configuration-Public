import argparse
import asyncio
import json
import os
import time
import urllib.error
import urllib.request
from math import isfinite
from pathlib import Path

WATER_ICON = "\U000F058C"
NOTIF_DEST = "org.freedesktop.Notifications"
NOTIF_PATH = "/org/freedesktop/Notifications"
NOTIF_IFACE = "org.freedesktop.Notifications"

REMINDER_LABELS = {
	"waiting_for_cup": "等待放杯",
	"counting": "倒计时中",
	"paused_cup_away": "拿杯暂停",
	"alerted": "请及时喝水",
	"snoozed": "稍后提醒",
	"paused_today": "今日已暂停",
	"disabled": "提醒已关闭",
}


def uptime() -> float:
	return time.clock_gettime(time.CLOCK_BOOTTIME)


def format_duration(seconds: float) -> str:
	sec = max(0, int(seconds))
	for unit_sec, unit in ((86400, "d"), (3600, "h"), (60, "m")):
		if sec >= unit_sec:
			return f"{sec // unit_sec}{unit}"
	return f"{sec}s"


def write_state(path: Path, value: object) -> None:
	path.parent.mkdir(parents=True, exist_ok=True)
	temporary = path.with_suffix(".tmp")
	temporary.write_text(json.dumps(value, ensure_ascii=False), encoding="utf-8")
	temporary.replace(path)


def round_ml(value: object) -> int:
	return round(float(value or 0))


def format_tooltip(data: dict, prefix: str | None = None) -> str:
	total = round_ml(data.get("today_total_ml"))
	goal = round_ml(data.get("daily_goal_ml"))
	count = int(data.get("drink_count_today", 0) or 0)
	last_ml = round_ml(data.get("last_drink_ml"))
	last_at = str(data.get("last_drink_at") or "").strip()
	reminder_state = str(data.get("reminder_state") or "")
	next_sec = int(data.get("next_reminder_sec", 0) or 0)

	lines = []
	if prefix:
		lines.append(prefix)
	lines.append(f"HydraCup · 今日 {total} / {goal} mL（{count} 次）")
	if last_ml > 0:
		last_info = f"上次饮水：{last_ml} mL"
		if last_at:
			last_info += f"（{last_at}）"
		lines.append(last_info)
	state_text = REMINDER_LABELS.get(reminder_state, reminder_state or "未知")
	if reminder_state in ("counting", "snoozed", "paused_cup_away") and next_sec > 0:
		state_text += f" · 距下次提醒 {format_duration(next_sec)}"
	lines.append(f"提醒状态：{state_text}")
	lines.append("左键：打开控制台")
	return "\n".join(lines)


def report(path: Path, stale: int) -> dict:
	try:
		data = json.loads(path.read_text(encoding="utf-8"))
		age = uptime() - float(data["received"])
		total = round_ml(data.get("today_total_ml"))
		goal = round_ml(data.get("daily_goal_ml"))
		if 0 <= age < stale:
			reminder_state = data.get("reminder_state")
			return {
				"text": f"{WATER_ICON} {total}mL/{goal}mL",
				"tooltip": format_tooltip(data),
				"class": "critical" if reminder_state == "alerted" else "normal",
			}
		if age >= stale and isfinite(age):
			elapsed = format_duration(age)
			return {
				"text": f"{WATER_ICON} {total}/{elapsed}",
				"tooltip": format_tooltip(data, f"连接中断（{elapsed} 前更新）"),
				"class": "unavailable",
			}
	except (OSError, ValueError, KeyError, TypeError):
		pass
	return {
		"text": f"{WATER_ICON} —",
		"tooltip": "等待水杯连接\n左键：打开控制台",
		"class": "unavailable",
	}


def fetch_widget(url: str) -> dict | None:
	endpoint = f"{url.rstrip('/')}/api/widget"
	# 显式绕过环境变量里的代理设置，直连局域网设备。
	opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
	req = urllib.request.Request(endpoint, headers={"Accept": "application/json"})
	try:
		with opener.open(req, timeout=3) as resp:
			if resp.status != 200:
				return None
			payload = json.loads(resp.read().decode("utf-8"))
	except (OSError, urllib.error.URLError, ValueError, TimeoutError):
		return None
	if not isinstance(payload, dict) or not payload.get("ok"):
		return None
	return payload


class ReminderNotifier:
	def __init__(self) -> None:
		self.bus = None
		self.active_notif_id: int | None = None
		self.in_alert_episode = False

	async def _ensure_bus(self):
		from dbus_fast import BusType, Message, MessageType
		from dbus_fast.aio import MessageBus

		if self.bus is not None and self.bus.connected:
			return self.bus

		bus = await MessageBus(bus_type=BusType.SESSION).connect()

		def on_message(msg):
			if (
				msg.message_type == MessageType.SIGNAL
				and msg.interface == NOTIF_IFACE
				and msg.member == "NotificationClosed"
				and msg.body
				and msg.body[0] == self.active_notif_id
			):
				# 用户手动关闭通知后，同一轮 alerted 不再重复弹出。
				self.active_notif_id = None

		bus.add_message_handler(on_message)
		await bus.call(Message(
			destination="org.freedesktop.DBus",
			path="/org/freedesktop/DBus",
			interface="org.freedesktop.DBus",
			member="AddMatch",
			signature="s",
			body=[f"type='signal',interface='{NOTIF_IFACE}',member='NotificationClosed'"],
		))
		self.bus = bus
		return bus

	async def _send_alert(self, total: int, goal: int) -> None:
		from dbus_fast import Message, MessageType, Variant

		bus = await self._ensure_bus()
		hints = {
			"urgency": Variant("y", 2),
			"resident": Variant("b", True),
			"x-canonical-private-synchronous": Variant("s", "noctalia-hydracup"),
		}
		reply = await bus.call(Message(
			destination=NOTIF_DEST,
			path=NOTIF_PATH,
			interface=NOTIF_IFACE,
			member="Notify",
			signature="susssasa{sv}i",
			body=[
				"喝水提醒",
				0,
				"",
				"该喝水了",
				f"今日已饮 {total} mL / {goal} mL，记得补水。",
				[],
				hints,
				0,
			],
		))
		if reply.message_type == MessageType.METHOD_RETURN and reply.body:
			self.active_notif_id = int(reply.body[0])
			self.in_alert_episode = True

	async def _close_alert(self) -> None:
		from dbus_fast import Message

		notif_id = self.active_notif_id
		self.active_notif_id = None
		self.in_alert_episode = False
		if notif_id is None:
			return
		bus = await self._ensure_bus()
		await bus.call(Message(
			destination=NOTIF_DEST,
			path=NOTIF_PATH,
			interface=NOTIF_IFACE,
			member="CloseNotification",
			signature="u",
			body=[notif_id],
		))

	async def sync(self, data: dict) -> None:
		from dbus_fast import DBusError

		reminder_state = data.get("reminder_state")
		total = round_ml(data.get("today_total_ml"))
		goal = round_ml(data.get("daily_goal_ml"))
		try:
			if reminder_state == "alerted" and not self.in_alert_episode:
				await self._send_alert(total, goal)
			elif reminder_state != "alerted" and self.in_alert_episode:
				await self._close_alert()
		except (OSError, DBusError, EOFError, RuntimeError):
			# D-Bus 短暂不可用时重置连接，下轮轮询自动恢复。
			if self.bus is not None and self.bus.connected:
				self.bus.disconnect()
			self.bus = None


async def collect(snapshot: Path, url: str, interval: int) -> None:
	notifier = ReminderNotifier()
	while True:
		started = uptime()
		data = await asyncio.to_thread(fetch_widget, url)
		if data is not None:
			data["received"] = uptime()
			write_state(snapshot, data)
			await notifier.sync(data)
		elapsed = uptime() - started
		await asyncio.sleep(max(0.5, interval - elapsed))


def main() -> None:
	parser = argparse.ArgumentParser()
	parser.add_argument("--stale", type=int, required=True)
	commands = parser.add_subparsers(dest="command", required=True)
	commands.add_parser("status")
	collect_cmd = commands.add_parser("collect")
	collect_cmd.add_argument("--url", required=True)
	collect_cmd.add_argument("--interval", type=int, required=True)
	args = parser.parse_args()
	snapshot = Path(os.environ["XDG_RUNTIME_DIR"]) / "noctalia-hydracup" / "state.json"
	if args.command == "status":
		print(json.dumps(report(snapshot, args.stale), ensure_ascii=False))
	else:
		asyncio.run(collect(snapshot, args.url, args.interval))


if __name__ == "__main__":
	main()
