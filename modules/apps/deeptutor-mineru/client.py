#!/usr/local/bin/python3
"""DeepTutor 1.7.4 legacy CLI for the host's MinerU 4.1.5."""

import argparse
import http.client
import json
import os
from pathlib import Path, PurePosixPath
import socket
import stat
import sys
import tempfile
import zipfile


SOCKET_PATH = "/run/deeptutor-mineru/parse.sock"
INPUT_LIMIT = 200 * 1024**2
RESULT_LIMIT = 512 * 1024**2
CHUNK_SIZE = 128 * 1024
DOCUMENT_FORMATS = frozenset({
	"pdf", "docx", "pptx", "xlsx", "bmp", "gif", "jp2", "jpeg",
	"jpg", "png", "tiff", "webp",
})


class UnixConnection(http.client.HTTPConnection):
	def connect(self):
		self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
		self.sock.settimeout(self.timeout)
		self.sock.connect(os.environ.get("DEEPTUTOR_MINERU_SOCKET", SOCKET_PATH))


def fetch_result(source: Path, archive: Path) -> None:
	suffix = source.suffix.lower().removeprefix(".")
	if suffix not in DOCUMENT_FORMATS:
		raise ValueError(f"Unsupported document format: {source.suffix or '(none)'}")

	connection = UnixConnection("localhost", timeout=1800)
	try:
		with source.open("rb") as file:
			metadata = os.fstat(file.fileno())
			if not stat.S_ISREG(metadata.st_mode) or not 0 < metadata.st_size <= INPUT_LIMIT:
				raise ValueError("Input must be a nonempty regular file of at most 200 MiB")
			connection.putrequest("POST", f"/parse/{suffix}")
			connection.putheader("Content-Type", "application/octet-stream")
			connection.putheader("Content-Length", str(metadata.st_size))
			connection.endheaders()
			remaining = metadata.st_size
			while remaining:
				chunk = file.read(min(remaining, CHUNK_SIZE))
				if not chunk:
					raise ValueError("Input ended before its declared size")
				connection.send(chunk)
				remaining -= len(chunk)

		with connection.getresponse() as response:
			if response.status != 200:
				detail = response.read(4096).decode("utf-8", errors="replace").strip()
				raise ValueError(f"MinerU host returned HTTP {response.status}: {detail or response.reason}")
			length = response.length
			if length is None or not 0 < length <= RESULT_LIMIT:
				raise ValueError("MinerU host returned an invalid result size")
			with archive.open("xb") as file:
				remaining = length
				while remaining:
					chunk = response.read(min(remaining, CHUNK_SIZE))
					if not chunk:
						raise ValueError("MinerU result ended before its declared size")
					file.write(chunk)
					remaining -= len(chunk)
	finally:
		connection.close()


# ====== 校验并保存解析结果 ======
def extract_result(archive: Path, stage: Path, stem: str) -> None:
	known_files = {"markdown.md": f"{stem}.md", "content_list.json": f"{stem}_content_list.json"}
	members = set()
	images = set()
	extracted = 0
	with zipfile.ZipFile(archive) as result:
		for member in result.infolist():
			name = member.filename
			if name in known_files:
				destination = stage / known_files[name]
			else:
				path = PurePosixPath(name)
				if (
					len(path.parts) != 2
					or path.parts[0] != "images"
					or path.name in {"", ".", ".."}
					or name != f"images/{path.name}"
					or "\\" in name
					or any(ord(char) < 32 for char in name)
				):
					continue
				destination = stage / name
				images.add(name)

			if name in members:
				raise ValueError("MinerU result contains a duplicate member")
			members.add(name)
			destination.parent.mkdir(parents=True, exist_ok=True)
			with result.open(member) as source, destination.open("xb") as output:
				while chunk := source.read(min(CHUNK_SIZE, RESULT_LIMIT - extracted + 1)):
					extracted += len(chunk)
					if extracted > RESULT_LIMIT:
						raise ValueError("Expanded MinerU result exceeds 512 MiB")
					output.write(chunk)

	if not known_files.keys() <= members:
		raise ValueError("MinerU result is missing Markdown or content blocks")
	markdown = (stage / known_files["markdown.md"]).read_text(encoding="utf-8")
	blocks = json.loads((stage / known_files["content_list.json"]).read_text(encoding="utf-8"))
	if not isinstance(blocks, list) or any(not isinstance(block, dict) for block in blocks):
		raise ValueError("MinerU returned invalid content blocks")
	if not markdown.strip() and not blocks:
		raise ValueError("MinerU returned an empty document")
	for block in blocks:
		image = block.get("img_path")
		if image and (not isinstance(image, str) or image not in images):
			raise ValueError("MinerU returned a content block with a missing or invalid image")


def parse(source: Path, output: Path) -> None:
	output.mkdir(parents=True, exist_ok=True)
	destination = output / source.stem
	if os.path.lexists(destination):
		raise FileExistsError(f"MinerU output already exists: {destination}")
	with tempfile.TemporaryDirectory(prefix=".mineru-bridge-", dir=output) as temporary:
		scratch = Path(temporary)
		archive = scratch / "result.zip"
		stage = scratch / "document"
		stage.mkdir()
		fetch_result(source, archive)
		extract_result(archive, stage, source.stem)
		# 提前检查后仍需独占目标路径，避免覆盖并发任务的输出。
		destination.mkdir()
		try:
			stage.rename(destination)
		except OSError:
			destination.rmdir()
			raise


def main() -> int:
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--version", action="version", version="MinerU 4.1.5 (DeepTutor adapter)")
	parser.add_argument("-p", required=True, type=Path, metavar="INPUT")
	parser.add_argument("-o", required=True, type=Path, metavar="OUTPUT")
	args = parser.parse_args()
	try:
		parse(args.p, args.o)
	except (OSError, ValueError, http.client.HTTPException, zipfile.BadZipFile) as error:
		print(f"MinerU adapter: {error}", file=sys.stderr)
		return 1
	return 0


if __name__ == "__main__":
	sys.exit(main())
