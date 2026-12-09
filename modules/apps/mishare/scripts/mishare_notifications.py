"""桌面通知与接收确认。"""

import asyncio
import html
import unicodedata

from dbus_next import Variant
from dbus_next.aio import MessageBus


# ====== 清洗广播设备名，只用于显示 ======
def display_device_name(raw_name):
	name = raw_name.decode('utf-8', 'replace')
	name = ''.join(' ' if char.isspace() or unicodedata.category(char) in ('Cc', 'Cf') else char for char in name)
	name = ' '.join(name.split())
	return (name[:39] + '…' if len(name) > 40 else name) or '未知设备'


class Notifications:
	async def connect(self):
		self.bus = await MessageBus().connect()
		try:
			intro = await self.bus.introspect('org.freedesktop.Notifications', '/org/freedesktop/Notifications')
			proxy = self.bus.get_proxy_object('org.freedesktop.Notifications', '/org/freedesktop/Notifications', intro)
			self.api = proxy.get_interface('org.freedesktop.Notifications')
		except BaseException:
			self.bus.disconnect()
			raise
		return self

	async def show(self, title, body, actions=None, timeout=10000):
		return await asyncio.wait_for(self.api.call_notify('小米互传', 0, 'folder-download', title,
			html.escape(body), actions or [], {'urgency': Variant('y', 1)}, timeout), 3)

	async def inform(self, title, body):
		try:
			await self.show(title, body)
		except Exception as exc:
			print(f'通知发送失败：{exc}', flush=True)

	async def confirm(self, offer):
		# 与 Mod+F12 的 Windows 重启确认一致，直接显示 Zenity 窗口。
		name = display_device_name(offer['name'])
		dialog = await asyncio.create_subprocess_exec('zenity', '--question',
			'--title=小米互传',
			f"--text=发送方：{name}（ID {offer['sender']:04X}）\n"
			f"请求发送 {offer['count']} 个文件。\n接收后将临时连接设备热点。\n请在 20 秒内选择。",
			'--ok-label=接收', '--cancel-label=拒绝', '--default-cancel',
			'--no-wrap', '--no-markup', '--timeout=20')
		try:
			return await asyncio.wait_for(dialog.wait(), 22) == 0
		except asyncio.TimeoutError:
			return False
		finally:
			if dialog.returncode is None:
				dialog.terminate()
				await dialog.wait()

	def disconnect(self):
		self.bus.disconnect()
