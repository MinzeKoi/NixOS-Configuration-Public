"""从用户自己的互传 APK 提取电脑通道 TLS 材料。"""

import argparse
import hashlib
import hmac
import os
from pathlib import Path
import ssl
import tempfile
import zipfile

from Crypto.Cipher import DES3
from Crypto.PublicKey import RSA
from Crypto.Util.Padding import unpad


# ====== PKCS#12 SHA-1 KDF，BKS v2 的完整性校验及 sealed key 解密 ======
def derive(password, salt, iterations, purpose, length):
	if not 1 <= iterations <= 1000000:
		raise ValueError('证书容器迭代次数超出范围')
	def expand(data):
		if not data:
			return b''
		size = 64 * ((len(data) + 63) // 64)
		return (data * ((size + len(data) - 1) // len(data)))[:size]
	data = bytearray(expand(salt) + expand(password.encode('utf-16-be') + b'\0\0'))
	result = b''
	while len(result) < length:
		digest = bytes([purpose]) * 64 + data
		for _ in range(iterations):
			digest = hashlib.sha1(digest).digest()
		result += digest
		block = (digest * 4)[:64]
		increment = int.from_bytes(block, 'big') + 1
		for offset in range(0, len(data), 64):
			value = (int.from_bytes(data[offset:offset + 64], 'big') + increment) % (1 << 512)
			data[offset:offset + 64] = value.to_bytes(64, 'big')
	return result[:length]


class Reader:
	def __init__(self, data):
		self.data, self.pos = data, 0

	def read(self, length):
		if not 0 <= length <= len(self.data) - self.pos:
			raise ValueError('证书容器截断或长度无效')
		value = self.data[self.pos:self.pos + length]
		self.pos += length
		return value

	def number(self, size=4):
		return int.from_bytes(self.read(size), 'big')

	def blob(self):
		return self.read(self.number())

	def utf(self):
		return self.read(self.number(2)).decode('utf-8')

	def cert(self):
		if self.utf() != 'X.509':
			raise ValueError('不支持的证书格式')
		return self.blob()


def decode_store(data):
	# 当前手机 f2.c 明确使用该内置口令；不是用户密码或设备凭据。
	password = 'ih9gqpx'
	r = Reader(data)
	if r.number() != 2:
		raise ValueError('只支持当前互传使用的 BKS v2')
	salt, iterations = r.blob(), r.number()
	start, entries = r.pos, []
	for _ in range(64):
		kind = r.number(1)
		if not kind:
			break
		r.utf()
		r.read(8)
		count = r.number()
		if count > 16:
			raise ValueError('证书链过长')
		chain = [r.cert() for _ in range(count)]
		if kind == 1:
			r.cert()
		elif kind in (3, 4):
			blob = r.blob()
			if kind == 4:
				entries.append((blob, chain))
		else:
			raise ValueError('不支持的证书容器条目')
	else:
		raise ValueError('证书容器条目过多')
	end = r.pos
	mac = r.read(20)
	if r.pos != len(data) or not hmac.compare_digest(mac, hmac.new(derive(password, salt, iterations, 3, 20), data[start:end], hashlib.sha1).digest()):
		raise ValueError('证书容器完整性校验失败')
	if len(entries) != 1 or not entries[0][1]:
		raise ValueError('没有唯一的互传 TLS 密钥与证书链')
	sealed, chain = entries[0]
	r = Reader(sealed)
	salt, iterations = r.blob(), r.number()
	cipher = DES3.new(derive(password, salt, iterations, 1, 24), DES3.MODE_CBC,
		iv=derive(password, salt, iterations, 2, 8))
	r = Reader(unpad(cipher.decrypt(r.read(len(sealed) - r.pos)), 8))
	if r.number(1) != 0 or r.utf() != 'PKCS#8' or r.utf() != 'RSA':
		raise ValueError('不支持的互传密钥格式')
	key = RSA.import_key(r.blob()).export_key(format='PEM', pkcs=8)
	cert = ''.join(ssl.DER_cert_to_PEM_cert(item) for item in chain).encode()
	return key, cert


def default_directory():
	return Path(os.environ.get('XDG_DATA_HOME', str(Path.home() / '.local/share'))) / 'mishare-linux/tls'


def certificate_paths(directory=None):
	root = Path(directory) if directory else default_directory()
	bundle = root / 'tls.pem'
	if bundle.is_file():
		return bundle, bundle
	# 兼容此前分别保存的证书和私钥。
	key, cert = root / 'key.pem', root / 'cert.pem'
	if not key.is_file() or not cert.is_file():
		raise RuntimeError('尚未导入设备信任的互传证书；请先运行 mishare-import-certificate <互传组件 APK 路径>')
	return key, cert


def import_certificate(apk, directory=None):
	with zipfile.ZipFile(apk) as archive:
		# 发布 APK 可能混淆资源路径（本机为 res/aO.bks），按容器签名识别。
		candidates = [info for info in archive.infolist() if info.filename.startswith('res/')
			and info.filename.endswith('.bks') and info.file_size <= 65536]
		if len(candidates) > 16:
			raise ValueError('证书候选过多')
		materials = []
		for info in candidates:
			try:
				materials.append(decode_store(archive.read(info)))
			except ValueError:
				continue
		if len(materials) != 1:
			raise ValueError('未找到唯一的受支持互传证书容器')
		key, cert = materials[0]
	root = Path(directory) if directory else default_directory()
	root.mkdir(parents=True, exist_ok=True, mode=0o700)
	os.chmod(root, 0o700)
	# ====== 校验临时文件后一次发布证书和私钥 ======
	fd, temporary = tempfile.mkstemp(prefix='.mishare-tls-', dir=root)
	try:
		with os.fdopen(fd, 'wb') as stream:
			os.fchmod(stream.fileno(), 0o600)
			stream.write(cert)
			stream.write(key)
			stream.flush()
			os.fsync(stream.fileno())
		context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
		context.load_cert_chain(temporary)
		os.replace(temporary, root / 'tls.pem')
	finally:
		Path(temporary).unlink(missing_ok=True)
	return root


if __name__ == '__main__':
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument('apk')
	parser.add_argument('--output')
	args = parser.parse_args()
	try:
		root = import_certificate(args.apk, args.output)
		print(f'已导入互传证书：{root}；密钥内容不会打印。')
	except (OSError, ValueError, KeyError, zipfile.BadZipFile) as exc:
		parser.exit(1, f'导入失败：{exc}\n')
