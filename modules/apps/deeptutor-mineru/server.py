"""Serve one local MinerU parse at a time over a systemd-provided Unix socket."""

import json
import os
import select
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
import traceback
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from zipfile import ZipFile

from mineru.parser.base import ParseResult
from mineru.render import render_content_list


MAX_INPUT = 200 * 1024 * 1024
MAX_OUTPUT = 512 * 1024 * 1024
PARSE_TIMEOUT = 900
IDLE_TIMEOUT = 300
TIERS = {
	"pdf": "basic",
	**dict.fromkeys(("bmp", "gif", "jp2", "jpeg", "jpg", "png", "tiff", "webp"), "basic"),
	**dict.fromkeys(("docx", "pptx", "xlsx"), "flash"),
}


class ParseHandler(BaseHTTPRequestHandler):
	def address_string(self):
		return "local"

	def do_POST(self):
		suffix = self.path.removeprefix("/parse/")
		if self.path == suffix or suffix not in TIERS:
			self.send_error(415, "Unsupported MinerU input type")
			return

		try:
			(length,) = self.headers.get_all("Content-Length", [])
			size = int(length)
		except ValueError:
			self.send_error(411, "A single Content-Length is required")
			return
		if not 0 < size <= MAX_INPUT:
			self.send_error(413, "Input must be between 1 byte and 200 MiB")
			return

		try:
			with tempfile.TemporaryDirectory(prefix="parse-") as folder:
				source = Path(folder, f"source.{suffix}")
				result = Path(folder, "result.zip")
				with source.open("wb") as output:
					while size:
						chunk = self.rfile.read(min(size, 1024 * 1024))
						if not chunk:
							return
						output.write(chunk)
						size -= len(chunk)

				try:
					parse(self.connection, source, result, TIERS[suffix])
					if result.stat().st_size <= MAX_OUTPUT:
						add_legacy_content_list(result)
				except subprocess.TimeoutExpired:
					traceback.print_exc()
					self.send_error(504, "MinerU parse timed out")
					return
				except ConnectionAbortedError:
					return
				except Exception:
					traceback.print_exc()
					self.send_error(502, "MinerU parse failed. Check the host MinerU service log.")
					return

				length = result.stat().st_size
				if not 0 < length <= MAX_OUTPUT:
					self.send_error(502, "MinerU result is empty or exceeds 512 MiB")
					return
				with result.open("rb") as archive:
					self.send_response(200)
					self.send_header("Content-Type", "application/zip")
					self.send_header("Content-Length", str(length))
					self.end_headers()
					shutil.copyfileobj(archive, self.wfile, length=1024 * 1024)
		except ConnectionError:
			# DeepTutor 取消任务时，连接可能在收发过程中断开。
			return
		except TimeoutError:
			traceback.print_exc()


# ====== MinerU 子进程与结果转换 ======
def add_legacy_content_list(result):
	# 使用 MinerU 自带的旧格式导出器，保留 DeepTutor 需要的页码和图片定位。
	with ZipFile(result, "a") as archive:
		parsed = ParseResult.from_json(archive.read("middle_json.json").decode("utf-8"))
		blocks = render_content_list(parsed.middle_json)
		archive.writestr("content_list.json", json.dumps(blocks, ensure_ascii=False))


def parse(connection, source, result, tier):
	command = [
		os.environ["DEEPTUTOR_MINERU_KIT"], "parse", str(source),
		"-o", str(result), "--format", "zip", "--tier", tier,
	]
	poller = select.poll()
	poller.register(connection, select.POLLRDHUP | select.POLLHUP | select.POLLERR)
	with subprocess.Popen(command, stdin=subprocess.DEVNULL, start_new_session=True) as worker:
		try:
			deadline = time.monotonic() + PARSE_TIMEOUT
			while (remaining := deadline - time.monotonic()) > 0:
				if poller.poll(min(1000, max(1, int(remaining * 1000)))):
					raise ConnectionAbortedError()
				code = worker.poll()
				if code is not None:
					if code:
						raise subprocess.CalledProcessError(code, command)
					return
			raise subprocess.TimeoutExpired(command, PARSE_TIMEOUT)
		finally:
			if worker.poll() is None:
				try:
					os.killpg(worker.pid, signal.SIGKILL)
				except ProcessLookupError:
					pass


# ====== 按需启动与空闲退出 ======
class UnixHTTPServer(HTTPServer):
	address_family = socket.AF_UNIX
	active_requests = 0

	def get_request(self):
		connection, address = super().get_request()
		connection.settimeout(60)
		return connection, address

	def process_request(self, request, client_address):
		self.active_requests += 1
		try:
			super().process_request(request, client_address)
		finally:
			self.last_activity = time.monotonic()
			self.active_requests -= 1

	def serve_until_idle(self):
		self.last_activity = time.monotonic()
		while True:
			remaining = self.last_activity + IDLE_TIMEOUT - time.monotonic()
			if self.active_requests == 0 and remaining <= 0:
				return
			# HTTPServer 同步处理请求，返回后才重新计算空闲时间。
			self.timeout = max(0, remaining)
			self.handle_request()


def main():
	if len(sys.argv) == 2:
		# 测试使用独立 socket，系统服务使用 systemd 预先打开的 socket。
		server = UnixHTTPServer(sys.argv[1], ParseHandler)
		os.chmod(sys.argv[1], 0o600)
	else:
		if os.environ.get("LISTEN_PID") != str(os.getpid()) or os.environ.get("LISTEN_FDS") != "1":
			raise RuntimeError("Expected one systemd socket")
		server = UnixHTTPServer("", ParseHandler, bind_and_activate=False)
		server.socket.close()
		server.socket = socket.socket(fileno=3)
		os.set_inheritable(3, False)
	with server:
		server.serve_until_idle()


if __name__ == "__main__":
	main()
