"""小米互传接收逻辑；协议参考 Tandem（MIT），许可见 docs/mishare-linux.md。"""

import asyncio
import base64
import hashlib
import ipaddress
import json
import os
from pathlib import Path
import re
import ssl
import sys
import tempfile
import threading
import time
import urllib.parse
import urllib.request
import uuid

from Crypto.Cipher import AES
from dbus_next import Variant


# ====== BLE 协议与临时热点密码 ======
def parse_fields(payload):
	"""解析电脑通道 TLV；同时供发现设备和发送应答使用。"""
	if len(payload) < 6 or payload[0] != len(payload) - 1 or payload[1:4] != b"\x11\x00\x11" or payload[4] not in (2, 0x12):
		return None
	fields, i = {}, 5
	while i < len(payload):
		tag = payload[i]
		kind, size = tag & 15, tag >> 4
		if kind in (0, 1, 2):
			i += 1
			continue
		if kind == 4:
			size = 2
		elif kind not in (3, 8, 15):
			return None
		# 上游电脑通道短应答仍使用 0x78 标签，实际只有 5 字节。
		if kind == 8 and size == 7 and len(payload) - i - 1 == 5 and payload[i + 1] & 7 == 3:
			size = 5
		if i + 1 + size > len(payload):
			return None
		fields[kind] = payload[i + 1:i + 1 + size]
		i += 1 + size
	return fields


def parse_offer(payload):
	if len(payload) < 6 or payload[1:4] != b"\x11\x00\x11" or payload[4] not in (2, 0x12):
		return None
	fields = {}
	i = 5
	while i < len(payload):
		tag = payload[i]
		kind, size = tag & 15, tag >> 4
		if kind in (0, 1, 2):
			i += 1
			continue
		if kind == 4:
			size = 2
		elif kind not in (3, 8, 15):
			return None
		if i + 1 + size > len(payload):
			return None
		fields[kind] = payload[i + 1:i + 1 + size]
		i += 1 + size
	app = fields.get(8, b"")
	if len(app) < 9 or app[0] & 7 != 1 or len(fields.get(4, b"")) != 2:
		return None
	tail = fields.get(15, b"")
	return dict(sender=int.from_bytes(fields[4], 'little'), target=int.from_bytes(app[3:5], 'little'),
		task=int.from_bytes(app[5:7], 'little'), nonce=int.from_bytes(app[7:9], 'little'),
		name=app[9:], modern=bool(app[0] & 16), count=app[1],
		ip=f"192.168.{tail[0]}.{tail[1]}" if len(tail) == 2 else None)


def response(device_id, offer, accept=True):
	# 手机 4.13.11 源码与真机日志确认：0x23 同意，0x13 拒绝。
	return (bytes([13, 0x11, 0, 0x11, 0x12, 0x24]) + device_id.to_bytes(2, 'little')
		+ bytes([0x78, 0x23 if accept else 0x13]) + offer['sender'].to_bytes(2, 'little')
		+ offer['task'].to_bytes(2, 'little'))


def credentials(offer):
	name = b'' if offer['modern'] else offer['name']
	block = offer['sender'].to_bytes(2, 'little') + offer['nonce'].to_bytes(2, 'little') + name[:4].ljust(4, b'\0') + b'\x08' * 8
	cipher = AES.new(bytes.fromhex('15c8761d9e36456b9af35e1d084665a5'), AES.MODE_CBC,
		bytes.fromhex('02050b11171f292f3b43495361676d7f'))
	ssid = ('DIRECT-%04x' if offer['modern'] else 'ap_mishare_%04x') % offer['sender']
	return ssid, base64.b64encode(cipher.encrypt(block)).decode()[:8]


# ====== NetworkManager 内存连接；不写磁盘、不修改默认路由或 DNS ======
NM = 'org.freedesktop.NetworkManager'


async def interface(bus, path, name):
	intro = await bus.introspect(NM, path)
	return bus.get_proxy_object(NM, path, intro).get_interface(name)


async def select_wifi(bus, requested=None):
	# 网卡名称随设备变化；只从 NetworkManager 管理的 Wi-Fi 中选择。
	manager = await interface(bus, '/org/freedesktop/NetworkManager', NM)
	wifi = []
	for path in await manager.call_get_devices():
		props = await interface(bus, path, 'org.freedesktop.DBus.Properties')
		device = await props.call_get_all(NM + '.Device')
		if device['DeviceType'].value == 2:
			wifi.append((device['Interface'].value, device['Managed'].value))
	available = [name for name, managed in wifi if managed]
	if requested:
		if requested not in available:
			raise RuntimeError(f'Wi-Fi 接口 {requested} 不存在或未由 NetworkManager 管理；'
				f'可用接口：{", ".join(available) or "无"}')
		return requested
	if not available:
		raise RuntimeError('未找到由 NetworkManager 管理的 Wi-Fi 网卡，请检查无线网卡及网络管理设置')
	if len(available) > 1:
		raise RuntimeError(f'发现多个 Wi-Fi 接口：{", ".join(available)}；请用 --wifi <接口名> 指定')
	return available[0]


def select_phone_ip(advertised, gateway, routers, addresses):
	networks = [ipaddress.ip_network(f"{a['address'].value}/{a['prefix'].value}", strict=False) for a in addresses]
	local = {ipaddress.ip_address(a['address'].value) for a in addresses}
	for candidate in [advertised, *routers, gateway, '192.168.43.1']:
		if not candidate:
			continue
		try:
			address = ipaddress.ip_address(candidate)
		except ValueError:
			continue
		if address not in local and any(address in n and address not in (n.network_address, n.broadcast_address) for n in networks):
			return str(address)
	# 仅输出地址诊断；不包含广播原文、热点密码或 DHCP 全量选项。
	raise RuntimeError(f'没有可用的设备直连地址：广播={advertised or "无"}，网关={gateway or "无"}，'
		f'DHCP 路由器={routers}，Wi-Fi 网段={[str(n) for n in networks]}')


class PhoneNetwork:
	def __init__(self, bus, wifi):
		self.bus, self.wifi = bus, wifi
		self.active = self.previous = None

	async def connect(self, offer):
		self.manager = await interface(self.bus, '/org/freedesktop/NetworkManager', NM)
		self.device = await self.manager.call_get_device_by_ip_iface(self.wifi)
		self.props = await interface(self.bus, self.device, 'org.freedesktop.DBus.Properties')
		if (await self.props.call_get(NM + '.Device', 'DeviceType')).value != 2:
			raise RuntimeError('所选接口不是 Wi-Fi')
		old = (await self.props.call_get(NM + '.Device', 'ActiveConnection')).value
		if old != '/':
			old_props = await interface(self.bus, old, 'org.freedesktop.DBus.Properties')
			self.previous = (await old_props.call_get(NM + '.Connection.Active', 'Connection')).value
		ssid, password = credentials(offer)
		settings = {
			'connection': {'id': Variant('s', 'mishare-' + uuid.uuid4().hex[:8]),
				'uuid': Variant('s', str(uuid.uuid4())), 'type': Variant('s', '802-11-wireless'),
				'interface-name': Variant('s', self.wifi), 'autoconnect': Variant('b', False)},
			'802-11-wireless': {'ssid': Variant('ay', ssid.encode()), 'mode': Variant('s', 'infrastructure'),
				'hidden': Variant('b', True)},
			'802-11-wireless-security': {'key-mgmt': Variant('s', 'wpa-psk'), 'psk': Variant('s', password)},
			'ipv4': {'method': Variant('s', 'auto'), 'never-default': Variant('b', True),
				'ignore-auto-dns': Variant('b', True), 'route-metric': Variant('x', 900)},
			'ipv6': {'method': Variant('s', 'disabled')},
		}
		print('正在连接设备临时热点（保留现有默认路由和 DNS）…', flush=True)
		_, self.active, _ = await self.manager.call_add_and_activate_connection2(settings, self.device, '/', {
			'persist': Variant('s', 'volatile'), 'bind-activation': Variant('s', 'dbus-client')})
		active_props = await interface(self.bus, self.active, 'org.freedesktop.DBus.Properties')
		last_status = None
		for _ in range(60):
			# 激活请求异步执行；此时设备可能仍是 DISCONNECTED（30），
			# 或仍关联旧连接。以本次 ActiveConnection 生命周期判断成败。
			active_state = (await active_props.call_get(NM + '.Connection.Active', 'State')).value
			state = (await self.props.call_get(NM + '.Device', 'State')).value
			current = (await self.props.call_get(NM + '.Device', 'ActiveConnection')).value
			status = (active_state, state)
			if status != last_status:
				print(f'热点连接状态：激活 {active_state}，设备 {state}', flush=True)
				last_status = status
			if active_state in (3, 4):
				reason = (await self.props.call_get(NM + '.Device', 'StateReason')).value
				raise RuntimeError(f'设备热点连接终止：激活状态 {active_state}，设备状态 {state}，设备原因码 {reason[1]}')
			if active_state == 2 and state == 100 and current == self.active:
				ip_path = (await self.props.call_get(NM + '.Device', 'Ip4Config')).value
				ip_props = await interface(self.bus, ip_path, 'org.freedesktop.DBus.Properties')
				addresses = (await ip_props.call_get(NM + '.IP4Config', 'AddressData')).value
				gateway = (await ip_props.call_get(NM + '.IP4Config', 'Gateway')).value
				routers = []
				# never-default 下 Gateway 可能为空，仍可从 DHCP 原始选项读取路由器。
				dhcp_path = (await self.props.call_get(NM + '.Device', 'Dhcp4Config')).value
				if dhcp_path != '/':
					dhcp_props = await interface(self.bus, dhcp_path, 'org.freedesktop.DBus.Properties')
					options = (await dhcp_props.call_get(NM + '.DHCP4Config', 'Options')).value
					if 'routers' in options:
						routers = str(options['routers'].value).split()
				ip = select_phone_ip(offer['ip'], gateway, routers, addresses)
				print(f'设备热点已连接，服务器地址：{ip}（广播地址：{offer["ip"] or "无"}）。', flush=True)
				return ip
			await asyncio.sleep(1)
		raise TimeoutError(f'连接设备热点超时（60 秒），最后状态：激活 {last_status[0]}，设备 {last_status[1]}')

	async def close(self):
		if not self.active:
			return
		current = (await self.props.call_get(NM + '.Device', 'ActiveConnection')).value
		# 仍在排队的激活请求也必须取消，不能只检查设备是否已关联它。
		active_connections = await interface(self.bus, '/org/freedesktop/NetworkManager', 'org.freedesktop.DBus.Properties')
		paths = (await active_connections.call_get(NM, 'ActiveConnections')).value
		if self.active in paths:
			await self.manager.call_deactivate_connection(self.active)
		if current not in ('/', self.active):
			# 用户已切换到别的网络，不能覆盖其选择。
			return
		if self.previous:
			await self.manager.call_activate_connection(self.previous, self.device, '/')
		print('临时热点已清理。', flush=True)


# ====== HTTPS 拉取；忽略代理、限制大小、校验后原子发布文件 ======
class NoRedirect(urllib.request.HTTPRedirectHandler):
	def redirect_request(self, req, fp, code, msg, headers, newurl):
		raise RuntimeError('设备返回了重定向，已停止下载')


def safe_filename(value):
	name = re.sub(r'[<>:"/\\|?*\x00-\x1f\x7f]', '_', str(value or 'file')).strip(' .') or 'file'
	if len(name.encode()) <= 180:
		return name
	stem, extension = os.path.splitext(name)
	if extension.lower() in ('.gz', '.bz2', '.xz', '.zst', '.lz', '.lzma', '.z'):
		base, tar = os.path.splitext(stem)
		if tar.lower() == '.tar':
			stem, extension = base, tar + extension
	budget = max(0, 180 - len(extension.encode()))
	prefix = stem.encode()[:budget].decode('utf-8', 'ignore')
	if prefix:
		return prefix + extension
	# 扩展名长到放不下一个完整的主文件名字符时，按整名截断。
	return name.encode()[:180].decode('utf-8', 'ignore')


def pull_files(ip, offer, output, limit, cancelled):
	# 手机使用自签名证书。仅在临时热点直连地址使用此上下文。
	context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
	context.check_hostname = False
	context.verify_mode = ssl.CERT_NONE
	opener = urllib.request.build_opener(urllib.request.ProxyHandler({}), NoRedirect(), urllib.request.HTTPSHandler(context=context))
	base = f'https://{ip}:9999/api/1.0/'
	output = Path(output).expanduser()
	output.mkdir(parents=True, exist_ok=True)
	used = 0

	def request(path, task, extra=None, body=None):
		if cancelled.is_set():
			raise RuntimeError('接收已取消')
		query = urllib.parse.urlencode({'user': offer['target'], 'task': task, **(extra or {})})
		return opener.open(urllib.request.Request(base + path + '?' + query,
			data=json.dumps(body).encode() if body is not None else None,
			headers={'Content-Type': 'application/json'}), timeout=15)

	def json_request(path, task, body=None):
		with request(path, task, body=body) as reply:
			data = reply.read(2 * 1024 * 1024 + 1)
		if len(data) > 2 * 1024 * 1024:
			raise RuntimeError('设备元数据过大')
		return json.loads(data)

	def report(task, data):
		try:
			with request('report', task, body={'status': 0, 'data': data}):
				pass
		except Exception:
			pass

	task = str(offer['task'])
	visited = set()
	saved = []
	while task:
		if task in visited or len(visited) >= 100:
			raise RuntimeError('设备任务队列重复或过长')
		visited.add(task)
		info = json_request('fileinfo', task)
		files = info.get('data')
		if not isinstance(files, list) or not files:
			raise RuntimeError('设备未提供有效文件列表')
		for entry in files:
			name = safe_filename(entry.get('name'))
			size = int(entry.get('size', 0))
			if size < 0 or size > limit - used:
				raise RuntimeError('文件超过本次接收大小上限')
			fid = str(entry.get('id', ''))
			report(task, {'code': 3, 'id': fid, 'dstname': name, 'dstpath': str(output)})
			digest = hashlib.md5()
			got, last = 0, time.monotonic()
			fd, temporary = tempfile.mkstemp(prefix='.mishare-', suffix='.part', dir=output)
			try:
				with os.fdopen(fd, 'wb') as stream, request('file', task, {'id': fid}) as reply:
					while chunk := reply.read(65536):
						if cancelled.is_set():
							raise RuntimeError('接收已取消')
						got += len(chunk)
						used += len(chunk)
						if used > limit or got > size:
							raise RuntimeError('实际下载大小超过声明值或接收上限')
						stream.write(chunk)
						digest.update(chunk)
						if time.monotonic() - last >= 2:
							print(f'下载进度：{got}/{size} 字节', flush=True)
							report(task, {'code': 4, 'id': fid, 'cur': got, 'total': size, 'dstname': name})
							last = time.monotonic()
					stream.flush()
					os.fsync(stream.fileno())
				if got != size:
					raise RuntimeError('文件不完整，已丢弃临时文件')
				want = entry.get('md5')
				if want and str(want).lower() != digest.hexdigest():
					raise RuntimeError('MD5 校验失败，已丢弃临时文件')
				# 硬链接原子发布，不覆盖已有文件或跟随同名符号链接。
				for index in range(10000):
					final = output / (name if index == 0 else f'{index}_{name}')
					try:
						os.link(temporary, final)
						break
					except FileExistsError:
						continue
				else:
					raise RuntimeError('同名文件过多')
			finally:
				os.unlink(temporary)
			saved.append(final)
			print(f'已保存：{final}（{got} 字节；' + ('MD5 通过）' if want else '设备未提供 MD5，长度通过）'), flush=True)
			json_request('fileverify', task, {'status': 0, 'data': {'code': 5, 'id': fid,
				'md5': digest.hexdigest(), 'dstname': final.name, 'dstpath': str(final)}})
		result = json_request('taskcomplete', task, {'status': 0, 'data': {}})
		task = str((result.get('data') or {}).get('nexttaskid') or '')
	return saved


async def confirm(offer):
	if not os.isatty(0):
		print('接收需要交互终端，已忽略请求。', flush=True)
		return False
	loop = asyncio.get_running_loop()
	answer = loop.create_future()
	def read():
		if not answer.done():
			answer.set_result(sys.stdin.readline().strip().lower() == 'y')
	print(f"收到传输请求（广播声明 {offer['count']} 个文件）。接收并连接设备热点？输入 y 后回车（20 秒内）：", flush=True)
	loop.add_reader(0, read)
	try:
		return await asyncio.wait_for(answer, 20)
	except asyncio.TimeoutError:
		print('确认超时，请在设备重新发送。', flush=True)
		return False
	finally:
		loop.remove_reader(0)


async def receive(bus, args, offer, advertise, idle_payload, device_id):
	network = PhoneNetwork(bus, args.wifi)
	cancelled = threading.Event()
	worker = None
	try:
		accepted = await args.notifier.confirm(offer) if args.notifier else await confirm(offer)
		if not accepted:
			await advertise(response(device_id, offer, False))
			await asyncio.sleep(2)
			return
		await advertise(response(device_id, offer))
		if args.notifier:
			await args.notifier.inform('正在接收文件', '正在连接设备临时热点，完成后会通知你。')
		ip = await network.connect(offer)
		# 当前系统有 Mihomo TUN，确认到手机的实际路由仍走 Wi-Fi。
		process = await asyncio.create_subprocess_exec('ip', '-j', 'route', 'get', ip,
			stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE)
		routes, _ = await process.communicate()
		if process.returncode or not any(r.get('dev') == args.wifi for r in json.loads(routes)):
			raise RuntimeError('到设备的路由没有走 Wi-Fi，可能被 TUN 接管；已停止下载')
		worker = asyncio.create_task(asyncio.to_thread(pull_files, ip, offer, args.output, args.max_bytes, cancelled))
		files = await asyncio.shield(worker)
		print(f'接收完成，共 {len(files)} 个文件。', flush=True)
		if args.notifier:
			await args.notifier.inform('小米互传接收完成', f'已接收 {len(files)} 个文件，保存在 {Path(args.output).expanduser()}')
	except asyncio.CancelledError:
		raise
	except Exception as exc:
		print(f'接收失败：{exc}', flush=True)
		if args.notifier:
			await args.notifier.inform('小米互传接收失败', str(exc))
	finally:
		cancelled.set()
		if worker and not worker.done():
			try:
				await worker
			except Exception:
				pass
		try:
			await network.close()
		except Exception as exc:
			print(f'网络清理失败：{exc}', flush=True)
		await advertise(idle_payload)
