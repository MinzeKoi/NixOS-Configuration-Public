# ====== 跟随 ScreenSaver 的 D-Bus 所有者维护空闲抑制 ======
import os
import signal
import socket

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib, GLibUnix


SERVICE = "org.freedesktop.ScreenSaver"
PATH = "/org/freedesktop/ScreenSaver"


def main():
	DBusGMainLoop(set_as_default=True)
	bus = dbus.SessionBus()
	loop = GLib.MainLoop()
	owner = None
	cookie = None
	failed = False

	def release():
		nonlocal cookie
		if cookie is not None:
			try:
				bus.call_blocking(owner, PATH, SERVICE, "UnInhibit", "u", (cookie,), timeout=3)
			except dbus.DBusException:
				# 服务已离线时，旧连接的抑制随之消失。
				pass
			cookie = None

	def update_owner(current):
		nonlocal owner, cookie, failed
		if current == owner:
			return
		release()
		owner = current
		if not owner:
			return
		try:
			cookie = bus.call_blocking(
				owner, PATH, SERVICE, "Inhibit", "ss", ("Noctalia", "保持亮屏"), timeout=3
			)
		except dbus.DBusException as error:
			print(f"无法申请空闲抑制：{error}", flush=True)
			failed = True
			loop.quit()
			return
		address = os.environ.get("NOTIFY_SOCKET")
		if address:
			with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as notify:
				notify.sendto(b"READY=1", "\0" + address[1:] if address.startswith("@") else address)

	def disconnected(_):
		nonlocal failed
		failed = True
		loop.quit()

	def stop():
		loop.quit()
		return GLib.SOURCE_REMOVE

	# 同时获取当前所有者，并订阅后续 NameOwnerChanged。
	watch = bus.watch_name_owner(SERVICE, update_owner)
	bus.call_on_disconnection(disconnected)
	for signum in (signal.SIGTERM, signal.SIGINT):
		GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signum, stop)
	try:
		loop.run()
	finally:
		watch.cancel()
		release()
	return int(failed)


if __name__ == "__main__":
	raise SystemExit(main())
