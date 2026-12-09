import argparse
import asyncio
from dataclasses import dataclass, replace
import json
from math import isfinite
import os
from pathlib import Path
import re
import time


QINGPING_UUID = "0000fdcd-0000-1000-8000-00805f9b34fb"


def decode_co2(data: bytes, address: bytes) -> int | None:
	if len(data) < 8 or data[1] != 0x5D or data[2:8] != address[::-1]:
		return None
	ppm = None
	offset = 8
	while offset + 2 <= len(data):
		field, size = data[offset:offset + 2]
		offset += 2
		if offset + size > len(data):
			return None
		if field == 0x13 and size == 2:
			ppm = int.from_bytes(data[offset:offset + size], "little")
		offset += size
	if offset == len(data) and ppm is not None and 400 <= ppm <= 9999:
		return ppm
	return None


def uptime() -> float:
	return time.clock_gettime(time.CLOCK_BOOTTIME)


@dataclass(frozen=True)
class Reading:
	ppm: int
	received: float
	high_since: float | None
	notified: bool = False


def update_reading(
	previous: Reading | None, ppm: int, now: float, threshold: int, stale: int,
) -> Reading:
	if ppm <= threshold:
		return Reading(ppm, now, None)
	if previous is None or previous.high_since is None or now - previous.received >= stale:
		return Reading(ppm, now, now)
	return replace(previous, ppm=ppm, received=now)


def is_high(reading: Reading, duration: int) -> bool:
	return reading.high_since is not None and reading.received - reading.high_since >= duration


def write_state(path: Path, value: object) -> None:
	temporary = path.with_suffix(".tmp")
	temporary.write_text(json.dumps(value), encoding="utf-8")
	temporary.replace(path)


def report(path: Path, stale: int) -> dict:
	try:
		data = json.loads(path.read_text(encoding="utf-8"))
		age = uptime() - data["received"]
		if 0 <= age < stale:
			return {
				"text": f"CO₂ {data['ppm']} ppm",
				"tooltip": f"青萍 CGP22C · {data['ppm']} ppm",
				"class": "critical" if data["high"] else "normal",
			}
		if age >= stale and isfinite(age):
			elapsed = f"{int(age)}s"
			for seconds, unit in ((86400, "d"), (3600, "h"), (60, "m")):
				if age >= seconds:
					elapsed = f"{int(age // seconds)}{unit}"
					break
			return {
				"text": f"CO₂ {data['ppm']}/{elapsed}",
				"tooltip": f"青萍 CGP22C · 上次有效读数 {data['ppm']} ppm",
				"class": "unavailable",
			}
	except (OSError, ValueError, KeyError, TypeError):
		pass
	return {"text": "CO₂ —", "tooltip": "等待青萍检测仪的有效读数", "class": "unavailable"}


async def notify(command: str, ppm: int) -> bool:
	process = await asyncio.create_subprocess_exec(
		command, "--app-name=室内空气",
		"-h", "string:x-canonical-private-synchronous:noctalia-co2",
		"CO₂ 已持续偏高", f"当前 {ppm} ppm，建议开窗通风。",
	)
	try:
		return await asyncio.wait_for(process.wait(), 5) == 0
	except TimeoutError:
		process.kill()
		await process.wait()
		return False


async def monitor(readings: asyncio.Queue, snapshot: Path, cooldown_file: Path, args) -> None:
	try:
		last_alert = float(cooldown_file.read_text(encoding="utf-8"))
	except (OSError, ValueError):
		last_alert = 0
	# 重启服务后沿用冷却，运行中的计时不受本地时间调整影响。
	remaining = min(args.cooldown, max(0, last_alert + args.cooldown - time.time()))
	next_alert = uptime() + remaining
	reading = None
	while True:
		ppm, received = await readings.get()
		reading = update_reading(reading, ppm, received, args.threshold, args.stale)
		high = is_high(reading, args.duration)
		write_state(snapshot, {"ppm": ppm, "received": received, "high": high})
		if high and not reading.notified and received >= next_alert:
			if await notify(args.notify, ppm):
				reading = replace(reading, notified=True)
				next_alert = uptime() + args.cooldown
				write_state(cooldown_file, time.time())
			else:
				next_alert = uptime() + 30


async def scan(readings: asyncio.Queue, address: bytes) -> None:
	from dbus_fast import BusType, DBusError, Message, MessageType, Variant
	from dbus_fast.aio import MessageBus

	bluez = "org.bluez"
	device = "org.bluez.Device1"
	adapter = "org.bluez.Adapter1"
	props = "org.freedesktop.DBus.Properties"
	manager = "org.freedesktop.DBus.ObjectManager"
	dbus = "org.freedesktop.DBus"
	bus = await MessageBus(bus_type=BusType.SYSTEM).connect()

	async def call(destination, path, interface, member, signature="", body=None):
		reply = await bus.call(Message(
			destination=destination, path=path, interface=interface, member=member,
			signature=signature, body=[] if body is None else body,
		))
		if reply.message_type == MessageType.ERROR:
			raise DBusError(reply.error_name, f"{member}: {reply.error_name}")
		return reply.body

	try:
		owner, = await call(dbus, "/org/freedesktop/DBus", dbus, "GetNameOwner", "s", [bluez])
		objects, = await call(owner, "/", manager, "GetManagedObjects")
		adapters = [path for path, interfaces in objects.items() if adapter in interfaces]
		if not adapters:
			raise RuntimeError("没有蓝牙适配器")
		adapter_path = next(
			(path for path in adapters if objects[path][adapter]["Powered"].value), adapters[0],
		)
		device_path = f"{adapter_path}/dev_{address.hex('_').upper()}"
		discovery_needed = asyncio.Event()

		def receive(message):
			if message.message_type != MessageType.SIGNAL:
				return
			if message.interface == dbus and message.member == "NameOwnerChanged":
				if message.body[:2] == [bluez, owner]:
					bus.disconnect()
				return
			if message.sender != owner:
				return
			if message.interface == props and message.member == "PropertiesChanged":
				interface, changed, invalidated = message.body
				if message.path == adapter_path and interface == adapter:
					if (
						"Powered" in changed or "Powered" in invalidated
						or ("Discovering" in changed and not changed["Discovering"].value)
					):
						discovery_needed.set()
					return
				if message.path != device_path or interface != device:
					return
			elif message.interface == manager and message.member == "InterfacesAdded":
				path, interfaces = message.body
				if path != device_path:
					return
				changed = interfaces.get(device, {})
			elif message.interface == manager and message.member == "InterfacesRemoved":
				if message.body[0] == adapter_path:
					bus.disconnect()
				return
			else:
				return
			# 只处理广播携带的 ServiceData，避免 RSSI 更新给缓存读数续期。
			if "ServiceData" in changed:
				payload = changed["ServiceData"].value.get(QINGPING_UUID)
				if payload is not None and (ppm := decode_co2(payload.value, address)) is not None:
					readings.put_nowait((ppm, uptime()))

		bus.add_message_handler(receive)
		for rule in (
			f"sender='{owner}',interface='{props}',member='PropertiesChanged',path='{device_path}',arg0='{device}'",
			f"sender='{owner}',interface='{props}',member='PropertiesChanged',path='{adapter_path}',arg0='{adapter}'",
			f"sender='{owner}',interface='{manager}'",
			f"sender='{dbus}',interface='{dbus}',member='NameOwnerChanged',arg0='{bluez}'",
		):
			await call(dbus, "/org/freedesktop/DBus", dbus, "AddMatch", "s", [f"type='signal',{rule}"])

		async def maintain_discovery():
			while True:
				discovery_needed.clear()
				powered, = await call(owner, adapter_path, props, "Get", "ss", [adapter, "Powered"])
				if powered.value:
					try:
						# BlueZ 合并发现过滤时，Pattern 会屏蔽未显式指定 Pattern 的其他扫描会话；
						# 改按青萍广播 ServiceData UUID 过滤，再由 receive 按目标地址精确匹配。
						await call(owner, adapter_path, adapter, "SetDiscoveryFilter", "a{sv}", [{
							"Transport": Variant("s", "le"),
							"UUIDs": Variant("as", [QINGPING_UUID]),
							"DuplicateData": Variant("b", True),
						}])
						await call(owner, adapter_path, adapter, "StartDiscovery")
					except DBusError as error:
						# BlueZ 仍持有此连接的扫描会话时，由 BlueZ 维护该会话。
						if error.type in ("org.bluez.Error.NotReady", "org.bluez.Error.Failed"):
							discovery_needed.set()
						elif error.type != "org.bluez.Error.InProgress":
							raise
					else:
						print("正在监听青萍 CO₂ 蓝牙广播", flush=True)
				# 合并连续的扫描或电源变化，给蓝牙面板和适配器留出切换时间。
				await discovery_needed.wait()
				await asyncio.sleep(3)

		async with asyncio.TaskGroup() as tasks:
			tasks.create_task(maintain_discovery())
			await bus.wait_for_disconnect()
			raise RuntimeError("蓝牙连接已断开")
	finally:
		if bus.connected:
			bus.disconnect()


async def run(snapshot: Path, args) -> None:
	address = os.environ.get("CO2_SENSOR_ADDRESS", "")
	if re.fullmatch(r"(?:[0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}", address) is None:
		raise SystemExit("请在 noctalia/co2.env 中配置 CO2_SENSOR_ADDRESS")
	cooldown_file = Path(os.environ["STATE_DIRECTORY"]) / "last-alert"
	readings = asyncio.Queue()
	await asyncio.gather(
		scan(readings, bytes.fromhex(address.replace(":", ""))),
		monitor(readings, snapshot, cooldown_file, args),
	)


def main() -> None:
	parser = argparse.ArgumentParser()
	parser.add_argument("--stale", type=int, required=True)
	commands = parser.add_subparsers(dest="command", required=True)
	commands.add_parser("status")
	collect = commands.add_parser("collect")
	collect.add_argument("--threshold", type=int, required=True)
	collect.add_argument("--duration", type=int, required=True)
	collect.add_argument("--cooldown", type=int, required=True)
	collect.add_argument("--notify", required=True)
	args = parser.parse_args()
	snapshot = Path(os.environ["XDG_RUNTIME_DIR"]) / "noctalia-co2" / "reading.json"
	if args.command == "status":
		print(json.dumps(report(snapshot, args.stale), ensure_ascii=False))
	else:
		asyncio.run(run(snapshot, args))


if __name__ == "__main__":
	main()
