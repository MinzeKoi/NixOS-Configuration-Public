"""Nautilus 4 文件右键菜单；发送程序路径由 Home Manager 注入。"""

import logging
import os

import gi

gi.require_version('Nautilus', '4.1')
from gi.repository import Gio, GLib, GObject, Nautilus


# ====== 只接受本地普通文件；沿用现有发送端的设备选择与确认流程 ======
class MiShareMenuProvider(GObject.GObject, Nautilus.MenuProvider):
	def get_file_items(self, files):
		if not files or len(files) > 255:
			return []
		paths = []
		for item in files:
			if item.get_uri_scheme() != 'file' or item.get_file_type() != Gio.FileType.REGULAR:
				return []
			path = item.get_location().get_path()
			if path is None or os.path.islink(path):
				return []
			paths.append(path)
		menu = Nautilus.MenuItem(
			name='MiShareMenuProvider::send',
			label='小米互传到其他设备…',
			tip='选择接收设备，发送所选文件',
			icon='folder-upload',
		)
		menu.connect('activate', self.send_files, paths)
		return [menu]

	def send_files(self, menu, paths):
		try:
			# 参数逐项传递，保留空格、中文和换行；不经 shell 解释文件名。
			Gio.Subprocess.new(['@mishareSender@', '--', *paths], Gio.SubprocessFlags.NONE)
		except GLib.Error:
			logging.exception('无法启动小米互传发送')
