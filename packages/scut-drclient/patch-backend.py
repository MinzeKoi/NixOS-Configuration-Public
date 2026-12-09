"""适配学校固定版本的 i386 后端，修复网卡枚举及保活计时。"""
import hashlib
import struct
import sys
from pathlib import Path

path = Path(sys.argv[1])
binary = bytearray(path.read_bytes())
expected = "3dc2ca238c0acd1a562c767f2c8db38457b1ec4f2d0fb95832091c2c55b720ea"
if hashlib.sha256(binary).hexdigest() != expected:
	raise SystemExit("学校后端版本已变化，必须重新审查兼容补丁。")

# ====== linux_get_device_network_info：pcap_addr 的 addr/netmask 允许为空 ======
# 原程序在 0x080662dc 无条件读取 addr->sa_family；崩溃栈已确认此处 SIGSEGV。
# 跳过缺少地址或掩码的条目，保留原 IPv4 处理和下一条地址遍历。
base = 0x08048000
start, end, next_address = 0x080662d6, 0x0806630c, 0x08066412
code = bytearray()

def emit(hex_bytes):
	code.extend(bytes.fromhex(hex_bytes))

def jump(opcode):
	emit(opcode)
	code.extend(struct.pack("<i", next_address - (start + len(code) + 4)))

emit("8b45e8 8b4004 85c0")  # eax = entry->addr; test eax
jump("0f84")
emit("0fb700 6683f802")  # addr->sa_family == AF_INET
jump("0f85")
emit("8b45e8 8b5008 85d2")  # edx = entry->netmask; test edx
jump("0f84")
emit("8b4004 8945ec 8955f0")  # 保存 addr/netmask，接回原处理
if len(code) > end - start:
	raise SystemExit("补丁超出预留指令区域。")
binary[start - base:end - base] = code.ljust(end - start, b"\x90")

# ====== 不再主动启用 eth0～eth9；NetworkManager 负责连接状态 ======
offset = 0x080667ec - base
assert binary[offset:offset + 5] == bytes.fromhex("e802fdffff")
binary[offset:offset + 5] = b"\x90" * 5

# ====== 已确认的插件心跳回包也必须刷新主认证的保活计时 ======
# DrcomAuthDataPreHandle 在插件返回 SUC 时直接退出，未更新 last_recv_time。
# 实机仍持续收到 07/0b 心跳并能上网，却在主计时超出 60 秒后主动注销。
# 只计入当前认证服务器 UDP 61440 的回包，且要求插件已经接受在线确认：
# HandleClientRecvPacket 在等待响应的状态收到 code1=4 才递增在线计数。
# 不把任意 UDP、模块下载包或旧/无效响应当成保活；保留真实失联的超时。
# 复用上方已禁用且仅有一个调用点的 linux_set_all_device_up（88 字节）。
heartbeat_start, heartbeat_end = 0x080664f3, 0x0806654b
hook, resume = 0x0805778e, 0x08057793
assert binary[hook - base:resume - base] == bytes.fromhex("e821470000")
assert binary[heartbeat_start - base:heartbeat_start - base + 9] == bytes.fromhex("5589e581eca8000000")
heartbeat = bytearray()
branches = []

def hb_emit(hex_bytes):
	heartbeat.extend(bytes.fromhex(hex_bytes))

def hb_call(address):
	heartbeat.append(0xe8)
	heartbeat.extend(struct.pack("<i", address - (heartbeat_start + len(heartbeat) + 4)))

def hb_skip(opcode):
	heartbeat.append(opcode)
	branches.append(len(heartbeat))
	heartbeat.append(0)

hb_emit("a1101b1608 8945f8")  # 保存插件处理前的在线确认计数到空闲局部变量
hb_call(0x0805beb4)  # 原 OnAntiProxyAuthDataPreHandler，原参数和返回值保留
hb_emit("8945fc 8b4508")  # 保存返回值；eax = 来源 sockaddr_in
hb_emit("66817802f000")  # 来源端口必须为 htons(61440)
hb_skip(0x75)
hb_emit("8b4004 3b05f4881608")  # 来源 IP 必须等于当前认证服务器
hb_skip(0x75)
hb_emit("a1101b1608 3b45f8")  # 插件必须确实接受了新的在线确认
hb_skip(0x74)
hb_emit("f705cc83160800008000")  # 仅已登录的 802.1X 会话（0x800000）
hb_skip(0x74)
hb_call(0x0804a06c)  # 使用原 get_sysuptime，不受系统校时影响
hb_emit("a3a88a1608")  # 更新 last_recv_time；不修改超时阈值
done = len(heartbeat)
hb_emit("8b45fc")  # 恢复插件原返回值，接回原处理
heartbeat.append(0xe9)
heartbeat.extend(struct.pack("<i", resume - (heartbeat_start + len(heartbeat) + 4)))
for position in branches:
	distance = done - (position + 1)
	assert 0 <= distance < 128
	heartbeat[position] = distance
assert len(heartbeat) <= heartbeat_end - heartbeat_start
binary[heartbeat_start - base:heartbeat_end - base] = heartbeat.ljust(heartbeat_end - heartbeat_start, b"\x90")
binary[hook - base:resume - base] = b"\xe9" + struct.pack("<i", heartbeat_start - resume)
path.write_bytes(binary)
