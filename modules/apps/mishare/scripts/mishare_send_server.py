"""电脑通道发送端的 HTTPS 文件服务；协议与许可见 docs/mishare-linux.md。"""

import hashlib
import ipaddress
import json
import os
from pathlib import Path
import socket
import ssl
import stat
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

from mishare_certificate import certificate_paths


# ====== 只快照用户选中的普通文件，不提供目录浏览或任意路径访问 ======
class SourceFileError(RuntimeError):
	"""源文件已无法用于当前传输。"""


class SelectedFiles:
	def __init__(self, paths, limit):
		self.items = {}
		try:
			total = 0
			if not 1 <= len(paths) <= 255:
				raise ValueError('一次请选择 1–255 个普通文件')
			for index, path in enumerate(paths):
				path = Path(path).expanduser()
				fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
				try:
					info = os.fstat(fd)
					if not stat.S_ISREG(info.st_mode):
						raise ValueError('只支持普通文件，请先将文件夹打包')
					total += info.st_size
					if total > limit:
						raise ValueError('所选文件超过发送大小上限')
					fid = str(index + 1)
					self.items[fid] = dict(fd=fd, info=info, metadata=dict(id=fid,
						name=path.name, size=info.st_size, type=0))
				except BaseException:
					os.close(fd)
					raise
		except BaseException:
			self.close()
			raise

	def check_snapshot(self, item):
		snapshot = item['info']
		try:
			current = os.fstat(item['fd'])
		except OSError as exc:
			raise SourceFileError(f'无法检查源文件（errno {exc.errno}）') from exc
		if (current.st_size, current.st_mtime_ns, current.st_ctime_ns) != (snapshot.st_size, snapshot.st_mtime_ns, snapshot.st_ctime_ns):
			raise SourceFileError('源文件发生变化，请重新选择')

	def read_chunk(self, item, offset, length):
		try:
			chunk = os.pread(item['fd'], length, offset)
		except OSError as exc:
			raise SourceFileError(f'无法读取源文件（errno {exc.errno}）') from exc
		if not chunk:
			raise SourceFileError('源文件被截断，请重新选择')
		return chunk

	def calculate_md5(self, cancelled):
		for item in self.items.values():
			self.check_snapshot(item)
			digest = hashlib.md5()
			offset, size = 0, item['info'].st_size
			while offset < size:
				if cancelled.is_set():
					return
				chunk = self.read_chunk(item, offset, min(1024 * 1024, size - offset))
				digest.update(chunk)
				offset += len(chunk)
			self.check_snapshot(item)
			item['metadata']['md5'] = digest.hexdigest()

	def close(self):
		for item in self.items.values():
			os.close(item['fd'])
		self.items.clear()


class TransferHTTPServer(ThreadingHTTPServer):
	daemon_threads = False
	block_on_close = True

	def handle_error(self, request, client_address):
		if isinstance(sys.exc_info()[1], ssl.SSLError):
			self.tls_failed.set()
			print('设备 TLS 握手失败，请检查已导入证书是否与设备互传版本匹配。', flush=True)

	def get_request(self):
		# 不在 accept 循环中 TLS 握手，避免一个挂起连接阻塞所有请求。
		sock, addr = super().get_request()
		sock.settimeout(10)
		return self.context.wrap_socket(sock, server_side=True, do_handshake_on_connect=False), addr


class FileServer:
	def __init__(self, address, wifi, offer, files, cancelled, tls_directory=None):
		self.offer, self.files, self.cancelled = offer, files, cancelled
		self.accepted = threading.Event()
		self.done = threading.Event()
		self.verified, self.served = set(), set()
		self.lock = threading.Lock()
		self.peer = None
		self.last_activity = None
		self.fatal_error = None
		self.server = self.thread = None
		try:
			key, cert = certificate_paths(tls_directory)
			self.server = TransferHTTPServer((address, 9999), self.handler())
			self.server.tls_failed = threading.Event()
			# 同一地址被错误路由时也不能从其他网卡访问文件服务。
			self.server.socket.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, wifi.encode() + b'\0')
			self.server.context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
			self.server.context.load_cert_chain(cert, key)
			self.network = ipaddress.ip_network(f'{address}/24', strict=False)
			self.address = address
			self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
			self.thread.start()
		except BaseException:
			self.close()
			raise

	def handler(self):
		owner = self

		class Handler(BaseHTTPRequestHandler):
			protocol_version = 'HTTP/1.1'

			def setup(self):
				super().setup()
				peer = self.client_address[0]
				if owner.accepted.is_set() and ipaddress.ip_address(peer) in owner.network:
					with owner.lock:
						if owner.peer in (None, peer):
							owner.last_activity = time.monotonic()

			def log_message(self, *_):
				# 不记录查询参数、路径和手机提供的任意文本。
				pass

			def reply(self, status=0, data=None, http=200):
				body = json.dumps(dict(status=status, data=data), ensure_ascii=False).encode()
				self.send_response(http)
				self.send_header('Content-Type', 'application/json; charset=utf-8')
				self.send_header('Content-Length', str(len(body)))
				self.send_header('Connection', 'close')
				self.end_headers()
				self.wfile.write(body)
				self.close_connection = True

			def dispatch(self):
				if owner.cancelled.is_set() or not owner.accepted.is_set():
					return self.reply(-1, http=403)
				peer = self.client_address[0]
				# Mihomo 的本地转发可能将手机源地址改为热点本机地址。
				# 监听仍绑定 Wi-Fi，且要求已接受、匹配任务与设备编号。
				if ipaddress.ip_address(peer) not in owner.network:
					return self.reply(-1, http=403)
				url = urlsplit(self.path)
				query = parse_qs(url.query)
				if query.get('user') != [str(owner.offer['target'])] or query.get('task') != [str(owner.offer['task'])]:
					return self.reply(-1, http=403)
				with owner.lock:
					if owner.peer and owner.peer != peer:
						return self.reply(-1, http=403)
					owner.peer = peer
					owner.last_activity = time.monotonic()
				body = {}
				if self.command == 'POST':
					length = int(self.headers.get('Content-Length', '0'))
					if self.headers.get('Transfer-Encoding') or not 0 <= length <= 65536:
						return self.reply(-1, http=400)
					body = json.loads(self.rfile.read(length)) if length else {}
					if not isinstance(body, dict):
						return self.reply(-1, http=400)
				op = url.path.removeprefix('/api/1.0/') if url.path.startswith('/api/1.0/') else ''
				print(f'设备请求：{self.command} {op if op in ("fileinfo", "file", "report", "fileverify", "taskcomplete") else "未知接口"}', flush=True)
				if op == 'fileinfo' and self.command == 'GET':
					return self.reply(data=[item['metadata'] for item in owner.files.items.values()])
				if op == 'file' and self.command == 'GET':
					fid = query.get('id', [''])[0]
					item = owner.files.items.get(fid)
					if not item:
						return self.reply(-1, http=404)
					owner.files.check_snapshot(item)
					size = item['info'].st_size
					self.send_response(200)
					self.send_header('Content-Type', 'application/octet-stream')
					self.send_header('Content-Length', str(size))
					self.send_header('Connection', 'close')
					self.end_headers()
					offset = 0
					while offset < size:
						if owner.cancelled.is_set():
							return
						chunk = owner.files.read_chunk(item, offset, min(65536, size - offset))
						self.wfile.write(chunk)
						with owner.lock:
							owner.last_activity = time.monotonic()
						offset += len(chunk)
					owner.files.check_snapshot(item)
					with owner.lock:
						owner.served.add(fid)
					self.close_connection = True
					return
				if op == 'report' and self.command == 'POST':
					return self.reply(data={})
				if op == 'fileverify' and self.command == 'POST':
					data = body.get('data')
					if not isinstance(data, dict):
						return self.reply(-1, http=400)
					fid = str(data.get('id', ''))
					item = owner.files.items.get(fid)
					with owner.lock:
						if not item or fid not in owner.served or body.get('status') != 0 or str(data.get('md5', '')).lower() != item['metadata']['md5']:
							return self.reply(-1, http=409)
						owner.verified.add(fid)
					print('设备已确认一个文件的 MD5。', flush=True)
					return self.reply(data={})
				if op == 'taskcomplete' and self.command == 'POST':
					with owner.lock:
						complete = body.get('status') == 0 and owner.verified == set(owner.files.items)
					self.reply(0 if complete else -1, {'nexttaskid': ''}, http=200 if complete else 409)
					if complete:
						owner.done.set()
					return
				return self.reply(-1, http=404)

			def handle_request(self):
				try:
					self.dispatch()
				except (OSError, ValueError, RuntimeError) as exc:
					self.close_connection = True
					# 手机断开连接或提交无效请求时，仍允许后续请求。
					if isinstance(exc, SourceFileError):
						with owner.lock:
							if owner.fatal_error is None:
								owner.fatal_error = exc
						detail = str(exc)
					else:
						detail = type(exc).__name__
					print(f'传输请求失败：{detail}', file=sys.stderr, flush=True)

			do_GET = do_POST = handle_request

		return Handler

	def close(self):
		if self.server:
			if self.thread:
				self.server.shutdown()
			self.server.server_close()
			if self.thread:
				self.thread.join(timeout=2)
