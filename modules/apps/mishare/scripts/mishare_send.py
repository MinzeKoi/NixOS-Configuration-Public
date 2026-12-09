#!/usr/bin/env python3
"""小米互传电脑通道发送端；Redmi Note 14 Pro+ 单文件已真机验证。"""

import argparse
import asyncio
import fcntl
import os
from pathlib import Path
import secrets
import signal
import sys
import threading
from time import monotonic
import zlib

from dbus_next import BusType, Message, MessageType, Variant
from dbus_next.aio import MessageBus

from mishare_bluetooth import ADV_PATH, MFR_ID, Advertisement
from mishare_notifications import Notifications
from mishare_transfer import NM, PhoneNetwork, credentials, interface, parse_fields, select_wifi
from mishare_send_server import FileServer, SelectedFiles
from mishare_certificate import certificate_paths


# ====== 接受后等待首次连接，连接后按最近活动计算空闲时间 ======
FIRST_CONNECTION_SECONDS = 60
TRANSFER_IDLE_SECONDS = 60


# ====== 电脑通道；应答与固定地址已对照手机互传 4.13.11 验证 ======
def build_offer(offer):
	name = offer['name'][:6]
	app = bytes([1, offer['count'], offer['channel']]) + offer['target'].to_bytes(2, 'little')
	app += offer['task'].to_bytes(2, 'little') + offer['nonce'].to_bytes(2, 'little') + name
	body = b'\x11\x00\x11\x12\x24' + offer['sender'].to_bytes(2, 'little')
	body += bytes([(len(app) << 4) | 8]) + app + b'\x2f\x89\x01'
	return bytes([len(body)]) + body


def parse_device(payload):
	fields = parse_fields(payload)
	if not fields or len(fields.get(4, b'')) != 2:
		return None
	app = fields.get(8, b'')
	if len(app) < 3 or app[0] & 7 != 0 or not fields.get(3):
		return None
	return dict(id=int.from_bytes(fields[4], 'little'),
		name=fields[3].decode('utf-8', 'replace'), caps=app.hex())


def parse_reply(payload, offer):
	fields = parse_fields(payload)
	if not fields or fields.get(4) != offer['target'].to_bytes(2, 'little'):
		return None
	app = fields.get(8, b'')
	if len(app) < 5 or app[0] & 7 != 3:
		return None
	if app[1:3] != offer['sender'].to_bytes(2, 'little') or app[3:5] != offer['task'].to_bytes(2, 'little'):
		return None
	# 手机 4.13.11 的 PCBlePacketHelper / PCReceiverResponseData：
	# 0x23 为 isAgree，0x13 为 isRefuse；上游接收原型的推测相反。
	return {0x20: True, 0x10: False}.get(app[0] & 0xf8)


class Bluetooth:
	def __init__(self, bus, adapter):
		self.bus, self.path = bus, adapter
		self.devices = {}
		self.offer = None
		self.reply = None
		self.registered = self.scanning = False
		self.stopped = asyncio.Event()
		self.advertisement = None
		self.seen_replies = set()

	async def start(self):
		proxy = self.bus.get_proxy_object('org.bluez', self.path, await self.bus.introspect('org.bluez', self.path))
		self.manager = proxy.get_interface('org.bluez.LEAdvertisingManager1')
		self.adapter = proxy.get_interface('org.bluez.Adapter1')
		self.bus.add_message_handler(self.message)
		for name in ('org.freedesktop.DBus.ObjectManager', 'org.freedesktop.DBus.Properties'):
			reply = await self.bus.call(Message(destination='org.freedesktop.DBus', path='/org/freedesktop/DBus',
				interface='org.freedesktop.DBus', member='AddMatch', signature='s',
				body=[f"type='signal',sender='org.bluez',interface='{name}'"]))
			if reply.message_type == MessageType.ERROR:
				raise RuntimeError('无法订阅蓝牙发现信号')
		# 显式传入空 Pattern，避免被其他后台客户端的 BlueZ Pattern 过滤器屏蔽。
		await self.adapter.call_set_discovery_filter({
			'Transport': Variant('s', 'le'),
			'Pattern': Variant('s', ''),
			'DuplicateData': Variant('b', True),
		})
		await self.adapter.call_start_discovery()
		self.scanning = True
		print('正在扫描设备，请在接收设备上开启小米互传接收功能…', flush=True)

	def inspect(self, props):
		data = props.get('ManufacturerData')
		if data is None or MFR_ID not in data.value:
			return
		payload = bytes(data.value[MFR_ID].value)
		device = parse_device(payload)
		if device:
			# 不依赖系统缓存设备，只有本次扫描收到的广播可进入列表。
			if device['id'] not in self.devices:
				print(f"发现设备：{device['name']}（{device['id']:04x}）", flush=True)
			self.devices[device['id']] = device
		if self.offer and self.reply and not self.reply.done():
			fields = parse_fields(payload)
			if fields and fields.get(4) == self.offer['target'].to_bytes(2, 'little'):
				app = fields.get(8, b'')
				if app and app[0] & 7 == 3 and app not in self.seen_replies:
					self.seen_replies.add(app)
					print(f'设备应答：动作 0x{app[0]:02x}，长度 {len(app)}。', flush=True)
			accepted = parse_reply(payload, self.offer)
			if accepted is not None:
				self.reply.set_result(accepted)

	def message(self, message):
		if message.message_type != MessageType.SIGNAL:
			return
		if message.interface == 'org.freedesktop.DBus.ObjectManager' and message.member == 'InterfacesAdded':
			path, objects = message.body
			if path.startswith(self.path + '/'):
				self.inspect(objects.get('org.bluez.Device1', {}))
		elif message.interface == 'org.freedesktop.DBus.Properties' and message.member == 'PropertiesChanged':
			name, props, _ = message.body
			if name == 'org.bluez.Device1' and (message.path or '').startswith(self.path + '/'):
				self.inspect(props)

	async def advertise(self, offer):
		self.offer = offer
		self.reply = asyncio.get_running_loop().create_future()
		self.advertisement = Advertisement(build_offer(offer), self.stopped)
		self.bus.export(ADV_PATH, self.advertisement)
		await self.manager.call_register_advertisement(ADV_PATH, {})
		self.registered = True
		print('已广播发送请求，等待设备接受或拒绝（30 秒）…', flush=True)
		return await asyncio.wait_for(asyncio.shield(self.reply), 30)

	async def close(self):
		try:
			if self.registered:
				await self.manager.call_unregister_advertisement(ADV_PATH)
		finally:
			if self.scanning:
				await self.adapter.call_stop_discovery()


# ====== 临时 WPA2 热点；由 D-Bus 生命周期绑定，退出时恢复原连接 ======
class SendNetwork(PhoneNetwork):
	async def start(self, offer):
		self.manager = await interface(self.bus, '/org/freedesktop/NetworkManager', NM)
		self.device = await self.manager.call_get_device_by_ip_iface(self.wifi)
		self.props = await interface(self.bus, self.device, 'org.freedesktop.DBus.Properties')
		wireless = await interface(self.bus, self.device, NM + '.Device.Wireless')
		caps = await wireless.get_wireless_capabilities()
		if not caps & 0x40:
			raise RuntimeError('所选网卡不支持创建热点，无法发送文件')
		old = (await self.props.call_get(NM + '.Device', 'ActiveConnection')).value
		if old != '/':
			props = await interface(self.bus, old, 'org.freedesktop.DBus.Properties')
			self.previous = (await props.call_get(NM + '.Connection.Active', 'Connection')).value
		ssid, password = credentials(offer)
		settings = {
			'connection': {'id': Variant('s', 'mishare-send-' + secrets.token_hex(4)),
				'type': Variant('s', '802-11-wireless'), 'interface-name': Variant('s', self.wifi),
				'autoconnect': Variant('b', False)},
			'802-11-wireless': {'ssid': Variant('ay', ssid.encode()), 'mode': Variant('s', 'ap'),
				'band': Variant('s', 'bg'), 'channel': Variant('u', offer['channel'])},
			'802-11-wireless-security': {'key-mgmt': Variant('s', 'wpa-psk'),
				'proto': Variant('as', ['rsn']), 'psk': Variant('s', password)},
			'ipv4': {'method': Variant('s', 'shared'), 'never-default': Variant('b', True),
				'address-data': Variant('aa{sv}', [{'address': Variant('s', '192.168.137.1'), 'prefix': Variant('u', 24)}])},
			'ipv6': {'method': Variant('s', 'disabled')},
		}
		_, self.active, _ = await self.manager.call_add_and_activate_connection2(settings, self.device, '/', {
			'persist': Variant('s', 'volatile'), 'bind-activation': Variant('s', 'dbus-client')})
		props = await interface(self.bus, self.active, 'org.freedesktop.DBus.Properties')
		for _ in range(45):
			state = (await props.call_get(NM + '.Connection.Active', 'State')).value
			if state == 2:
				print('电脑临时热点已就绪。', flush=True)
				return '192.168.137.1'
			if state in (3, 4):
				reason = (await self.props.call_get(NM + '.Device', 'StateReason')).value
				raise RuntimeError(f'创建热点失败（原因码 {reason[1]}）')
			await asyncio.sleep(1)
		raise TimeoutError('创建电脑临时热点超时')


# ====== 可取消的原生文件选择与设备选择 ======
async def dialog(*args):
	process = await asyncio.create_subprocess_exec('zenity', *args, stdout=asyncio.subprocess.PIPE)
	try:
		stdout, _ = await process.communicate()
		return stdout.decode().rstrip('\n') if process.returncode == 0 else None
	finally:
		if process.returncode is None:
			process.terminate()
			await process.wait()


async def run(args):
	cancelled = threading.Event()
	bus = notifier = bluetooth = network = files = server = None
	try:
		if args.desktop:
			notifier = await Notifications().connect()
		paths = args.files
		if not paths and args.desktop and not args.probe:
			picked = await dialog('--file-selection', '--multiple', '--separator=\x1f', '--title=小米互传发送：选择文件')
			if picked is None:
				return
			paths = picked.split('\x1f')
		if not paths and not args.probe:
			raise ValueError('请选择要发送的文件')
		if paths:
			files = SelectedFiles(paths, args.max_bytes)
		bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
		wifi = await select_wifi(bus, args.wifi)
		bluetooth = Bluetooth(bus, args.adapter)
		await bluetooth.start()
		if notifier:
			await notifier.inform('正在查找设备', '请在接收设备上开启小米互传接收功能，扫描约 10 秒。')
		await asyncio.sleep(args.scan_seconds)
		devices = bluetooth.devices
		if args.target is not None:
			if args.target not in devices:
				raise RuntimeError('本次扫描未发现指定设备，请在接收设备上开启接收功能后重试')
			device = devices[args.target]
		elif not devices:
			raise RuntimeError('未发现可接收的设备，请重新开启接收设备的互传接收功能后重试')
		elif args.desktop:
			rows = []
			for item in devices.values():
				rows.extend([f"{item['id']:04x}", item['name']])
			picked = await dialog('--list', '--title=小米互传发送：选择设备', '--column=设备编号',
				'--column=设备名称', '--print-column=1', '--hide-column=1', '--height=320', '--width=420', *rows)
			if picked is None:
				return
			device = devices[int(picked, 16)]
		elif len(devices) == 1:
			device = next(iter(devices.values()))
		else:
			raise RuntimeError('发现多个设备，请用 --target <十六进制编号> 指定')
		offer = dict(sender=0x4000 | (zlib.crc32(args.name.encode()) & 0x3fff),
			target=device['id'], task=secrets.randbelow(65535) + 1, nonce=secrets.randbelow(65536),
			name=args.name.encode()[:6], count=len(paths) or 1, channel=6, modern=False)
		if not args.probe and args.desktop:
			confirmed = await dialog('--question', '--title=小米互传发送', '--no-markup', '--no-wrap',
				'--default-cancel', '--ok-label=开始发送', '--cancel-label=取消',
				f"--text=向 {device['name']} 发送 {len(paths)} 个文件。\n电脑 Wi-Fi 将临时切换为传输热点，期间可能断网。\n结束后会尝试恢复原网络；请临时关闭接收设备上的 VPN。")
			if confirmed is None:
				return
		elif not args.probe and not args.allow_hotspot:
			raise ValueError('发送将临时占用 Wi-Fi；确认后添加 --allow-hotspot')
		if not args.probe:
			# 证书缺失时在切换 Wi-Fi 前退出。
			certificate_paths(args.tls_dir)
			print('正在校验文件…', flush=True)
			if notifier:
				await notifier.inform('正在校验文件…', '正在计算所选文件的 MD5。')
			worker = asyncio.create_task(asyncio.to_thread(files.calculate_md5, cancelled))
			try:
				await asyncio.shield(worker)
			except asyncio.CancelledError:
				cancelled.set()
				# 等工作线程停止读文件后，才能关闭文件描述符。
				await asyncio.gather(worker, return_exceptions=True)
				raise
			network = SendNetwork(bus, wifi)
			address = await network.start(offer)
			server = FileServer(address, wifi, offer, files, cancelled, args.tls_dir)
		if notifier:
			await notifier.inform('等待设备确认', '请在接收设备上点击接收。若没有弹窗，本次将在 30 秒后退出。')
		try:
			accepted = await bluetooth.advertise(offer)
		except asyncio.TimeoutError:
			raise RuntimeError('设备未在 30 秒内回应发送请求') from None
		if not accepted:
			raise RuntimeError('设备返回拒绝应答（0x13）')
		print('设备已接受发送请求。', flush=True)
		if args.probe:
			if notifier:
				await notifier.inform('请求验证通过', '设备已接受请求；本次只验证握手，没有发送文件。')
			return
		started = monotonic()
		server.accepted.set()
		if notifier:
			await notifier.inform('正在发送文件', '等待设备连接电脑热点、下载并确认文件校验。')
		while True:
			if server.fatal_error is not None:
				raise server.fatal_error
			if server.server.tls_failed.is_set():
				raise RuntimeError('设备未信任传输证书，请重新导入互传组件 APK 的证书')
			if server.done.is_set():
				print(f'发送完成：设备已确认 {len(paths)} 个文件的 MD5 和任务完成。', flush=True)
				if notifier:
					await notifier.inform('小米互传发送完成', f'设备已校验并确认接收 {len(paths)} 个文件。')
				return
			last_activity = server.last_activity
			now = monotonic()
			if now - started >= args.transfer_seconds:
				raise RuntimeError(f'传输达到 {args.transfer_seconds} 秒总时长上限，尚未收到完整校验与任务确认')
			if last_activity is None:
				if now - started >= FIRST_CONNECTION_SECONDS:
					raise RuntimeError(f'等待设备连接超时（{FIRST_CONNECTION_SECONDS} 秒）')
			elif now - last_activity >= TRANSFER_IDLE_SECONDS:
				raise RuntimeError(f'传输连续 {TRANSFER_IDLE_SECONDS} 秒无进展，已停止发送')
			await asyncio.sleep(1)
	except asyncio.CancelledError:
		cancelled.set()
		raise
	except Exception as exc:
		print(f'发送失败：{exc}', file=sys.stderr, flush=True)
		if notifier:
			await notifier.inform('小米互传发送失败', str(exc))
		return 1
	finally:
		cancelled.set()
		if server:
			server.close()
		if bluetooth:
			try:
				await bluetooth.close()
			except Exception as exc:
				print(f'蓝牙清理失败：{exc}', file=sys.stderr)
		if network:
			try:
				await network.close()
			except Exception as exc:
				print(f'原网络恢复失败：{exc}；请从网络菜单重新连接。', file=sys.stderr)
		if bus:
			bus.disconnect()
		if files:
			files.close()
		if notifier:
			notifier.disconnect()


async def main(args):
	task = asyncio.create_task(run(args))
	loop = asyncio.get_running_loop()

	def cancel():
		if not task.cancelling():
			task.cancel()

	for sig in (signal.SIGINT, signal.SIGTERM):
		loop.add_signal_handler(sig, cancel)
	try:
		return await task
	except asyncio.CancelledError:
		print('发送已取消，临时连接已清理。', flush=True)
		return 130


if __name__ == '__main__':
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument('files', nargs='*')
	parser.add_argument('--desktop', action='store_true')
	parser.add_argument('--probe', action='store_true', help='仅验证设备接受／拒绝请求，不切换网络或发送文件')
	parser.add_argument('--target', type=lambda value: int(value, 16), help='目标设备十六进制编号，仍需本次发现')
	parser.add_argument('--name', default='NixOS-PC')
	parser.add_argument('--adapter', default='/org/bluez/hci0')
	parser.add_argument('--wifi')
	parser.add_argument('--tls-dir', help='设备互传证书目录（默认用户数据目录下 mishare-linux/tls）')
	parser.add_argument('--scan-seconds', type=int, default=10)
	parser.add_argument('--transfer-seconds', type=int, default=1800, help='接受请求后的传输总时长上限，默认 1800 秒')
	parser.add_argument('--max-bytes', type=int, default=2 * 1024**3)
	parser.add_argument('--allow-hotspot', action='store_true')
	args = parser.parse_args()
	if not 1 <= len(args.name.encode()) <= 12 or not 1 <= args.scan_seconds <= 60 or not 1 <= args.transfer_seconds <= 3600 or args.max_bytes <= 0:
		parser.error('设备名需占 1–12 字节，扫描时间 1–60 秒，传输时间 1–3600 秒，大小上限须为正数')
	try:
		runtime = Path(os.environ.get('XDG_RUNTIME_DIR', f'/run/user/{os.getuid()}'))
		with (runtime / 'mishare-linux.lock').open('a') as lock:
			try:
				fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
			except BlockingIOError:
				raise RuntimeError('小米互传接收端或其他发送任务正在运行，请通过 mishare-send 入口启动以自动协调') from None
			sys.exit(asyncio.run(main(args)) or 0)
	except Exception as exc:
		print(f'无法启动发送：{exc}', file=sys.stderr)
		sys.exit(1)
