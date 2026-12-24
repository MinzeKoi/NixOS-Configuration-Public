#!/usr/bin/env python3
"""小米互传 Linux 原型；默认只发现，--receive 开启手动确认接收。"""

import argparse
import asyncio
import fcntl
import os
from pathlib import Path
import signal
import socket
import sys
import time
import zlib

from dbus_next import BusType, Message, MessageType, Variant
from dbus_next.aio import MessageBus
from mishare_transfer import parse_offer, receive, select_wifi
from mishare_notifications import Notifications


from mishare_bluetooth import MFR_ID, ADV_PATH, Advertisement, ability


# ====== 广播去重窗口 ======
SEEN_SECONDS = 25


# ====== 蓝牙广播与扫描就绪后通知 systemd ======
def notify_ready():
	address = os.environ.get("NOTIFY_SOCKET")
	if address:
		if address.startswith("@"):
			address = "\0" + address[1:]
		with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as sock:
			sock.sendto(b"READY=1", address)


async def run(args):
	device_id = 0x4000 | (zlib.crc32(args.name.encode()) & 0x3FFF)
	payload = ability(args.name, device_id)
	bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
	stopped = asyncio.Event()
	loop = asyncio.get_running_loop()
	for sig in (signal.SIGINT, signal.SIGTERM):
		loop.add_signal_handler(sig, stopped.set)
	registered = scanning = False
	manager = adapter = None
	seen = {}
	transfer = None
	advertisement = Advertisement(payload, stopped)
	# 合并同一手机的多次广播，避免先到的请求缺少 IP 尾部。
	pending = {}

	async def advertise(data):
		nonlocal registered
		if registered:
			await manager.call_unregister_advertisement(ADV_PATH)
			registered = False
		advertisement.payload = data
		await manager.call_register_advertisement(ADV_PATH, {})
		registered = True

	async def start_receive(key, offer):
		try:
			await asyncio.sleep(0.5)
			await receive(bus, args, offer, advertise, payload, device_id)
		finally:
			pending.pop(key, None)
			# 同一任务可能广播多个版本，结束后允许手机用任一版本重试。
			for packet, (_, packet_key) in list(seen.items()):
				if packet_key == key:
					del seen[packet]


	def inspect_data(props):
		nonlocal transfer
		data = props.get("ManufacturerData")
		if data is None or MFR_ID not in data.value:
			return
		p = bytes(data.value[MFR_ID].value)
		if len(p) < 6 or p[1:4] != b"\x11\x00\x11" or p[4] not in (2, 0x12):
			return
		now = time.monotonic()
		# 按插入顺序淘汰过期广播，重复广播不会延长去重窗口。
		while seen:
			oldest = next(iter(seen))
			if seen[oldest][0] > now:
				break
			del seen[oldest]
		if p in seen:
			return
		if len(seen) >= 256:
			del seen[next(iter(seen))]
		offer = parse_offer(p)
		key = None
		if offer and offer['target'] == device_id:
			key = (offer['sender'], offer['task'], offer['nonce'])
		seen[p] = (now + SEEN_SECONDS, key)
		if key is not None:
			if not args.receive:
				print("收到发给本机的传输请求；发现模式不会接受，请在发送设备上取消。", flush=True)
				return
			if key in pending:
				if offer['ip']:
					pending[key]['ip'] = offer['ip']
				return
			if transfer is None or transfer.done():
				pending[key] = offer
				transfer = asyncio.create_task(start_receive(key, offer))
			return
		if not args.receive:
			print("检测到附近的小米互传广播。", flush=True)

	def on_message(message):
		if message.message_type != MessageType.SIGNAL:
			return
		if message.interface == "org.freedesktop.DBus.ObjectManager" and message.member == "InterfacesAdded":
			path, interfaces = message.body
			if path.startswith(args.adapter + "/"):
				inspect_data(interfaces.get("org.bluez.Device1", {}))
		elif message.interface == "org.freedesktop.DBus.Properties" and message.member == "PropertiesChanged":
			interface, changed, _ = message.body
			if interface == "org.bluez.Device1" and (message.path or "").startswith(args.adapter + "/"):
				inspect_data(changed)

	try:
		if args.receive:
			args.wifi = await select_wifi(bus, args.wifi)
			print(f"接收使用 Wi-Fi 接口：{args.wifi}", flush=True)
		if args.desktop:
			args.notifier = await asyncio.wait_for(Notifications().connect(), 5)
		intro = await bus.introspect("org.bluez", args.adapter)
		proxy = bus.get_proxy_object("org.bluez", args.adapter, intro)
		manager = proxy.get_interface("org.bluez.LEAdvertisingManager1")
		adapter = proxy.get_interface("org.bluez.Adapter1")
		bus.export(ADV_PATH, advertisement)
		bus.add_message_handler(on_message)
		for interface in ("org.freedesktop.DBus.ObjectManager", "org.freedesktop.DBus.Properties"):
			reply = await bus.call(Message(destination="org.freedesktop.DBus", path="/org/freedesktop/DBus",
				interface="org.freedesktop.DBus", member="AddMatch", signature="s",
				body=[f"type='signal',sender='org.bluez',interface='{interface}'"]))
			if reply.message_type == MessageType.ERROR:
				raise RuntimeError(f"无法订阅 BlueZ 信号：{reply.error_name}")
		await advertise(payload)
		# 显式传入空 Pattern，避免被其他后台客户端的 BlueZ Pattern 过滤器屏蔽。
		await adapter.call_set_discovery_filter({
			"Transport": Variant('s', 'le'),
			"Pattern": Variant('s', ''),
			"DuplicateData": Variant('b', True),
		})
		await adapter.call_start_discovery()
		scanning = True
		if stopped.is_set():
			return
		notify_ready()
		print(f"已广播 {args.name}（设备 ID {device_id:04x}），BLE 扫描已启动。", flush=True)
		mode = "请在弹出的窗口中确认接收。" if args.desktop else ("接收模式需要终端确认。" if args.receive else "此阶段不接收文件。")
		print("请在发送设备上选择文件 → 分享 → 小米互传，查找此设备。" + mode, flush=True)
		if args.notifier:
			await args.notifier.inform('小米互传已开启', f'请在发送设备上通过小米互传发送给 {args.name}。收到请求后将弹出接收确认窗口。')
		try:
			if args.seconds:
				await asyncio.wait_for(stopped.wait(), args.seconds)
			else:
				await stopped.wait()
		except asyncio.TimeoutError:
			pass
	finally:
		if transfer:
			transfer.cancel()
			try:
				await transfer
			except asyncio.CancelledError:
				pass
			except Exception as exc:
				print(f"接收任务退出：{exc}", file=sys.stderr)
		if scanning:
			try:
				await adapter.call_stop_discovery()
			except Exception as exc:
				print(f"停止扫描：{exc}", file=sys.stderr)
		if registered:
			try:
				await manager.call_unregister_advertisement(ADV_PATH)
			except Exception as exc:
				print(f"注销广播：{exc}", file=sys.stderr)
		bus.disconnect()
		if args.notifier:
			args.notifier.disconnect()
		print("发现原型已退出，广播与本进程的扫描会话已释放。", flush=True)


if __name__ == "__main__":
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--name", default="NixOS-PC")
	parser.add_argument("--adapter", default="/org/bluez/hci0")
	parser.add_argument("--seconds", type=int, default=300, help="运行秒数，默认 300")
	parser.add_argument("--receive", action="store_true", help="启用手动确认接收")
	parser.add_argument("--desktop", action="store_true", help="启用弹窗确认和桌面通知，无需终端输入")
	parser.add_argument("--wifi", help="连接设备热点的 Wi-Fi 接口（默认自动识别；多网卡时需指定）")
	parser.add_argument("--output", default="~/Downloads/MiShare", help="接收目录")
	parser.add_argument("--max-bytes", type=int, default=2 * 1024**3, help="单次接收总大小上限，默认 2 GiB")
	args = parser.parse_args()
	args.receive = args.receive or args.desktop
	args.notifier = None
	if args.seconds < 0 or args.max_bytes <= 0:
		parser.error("--seconds 需大于等于 0（0 表示不限时），--max-bytes 必须大于 0")
	try:
		# 终端和桌面入口共用单实例锁，避免相同设备 ID 重复广播。
		runtime = Path(os.environ.get('XDG_RUNTIME_DIR', f'/run/user/{os.getuid()}'))
		lock = (runtime / 'mishare-linux.lock').open('a')
		try:
			fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
		except BlockingIOError:
			raise RuntimeError('小米互传已在运行，请先停止旧实例') from None
		asyncio.run(run(args))
	except Exception as exc:
		print(f"发现原型失败：{exc}", file=sys.stderr)
		sys.exit(1)
