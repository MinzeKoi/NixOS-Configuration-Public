"""小米互传共用 BlueZ 广播；协议来源及 MIT 许可见 docs/mishare-linux.md。"""

from dbus_next import Variant
from dbus_next.service import ServiceInterface, dbus_property, method
from dbus_next.constants import PropertyAccess


# ====== 协议布局参考 Tandem（MIT），来源见 docs/mishare-linux.md ======
MFR_ID = 0x038F
ADV_PATH = "/org/nixos/mishare/advertisement"


def ability(name, device_id):
	nb = name.encode("utf-8")
	if not 1 <= len(nb) <= 12:
		raise ValueError("设备名需占 1–12 个 UTF-8 字节（中文通常每字 3 字节）")
	return (bytes([len(nb) + 12, 0x11, 0, 0x11, 0x12, (len(nb) << 4) | 3])
		+ nb + bytes([0x24]) + device_id.to_bytes(2, "little")
		+ bytes([0x38, 0x40, 0x0C, 0x30]))


class Advertisement(ServiceInterface):
	def __init__(self, payload, stopped):
		super().__init__("org.bluez.LEAdvertisement1")
		self.payload = payload
		self.stopped = stopped
		self.tx_power = 0

	@dbus_property(access=PropertyAccess.READ)
	def Type(self) -> 's':  # noqa: F821
		return "broadcast"

	@dbus_property(access=PropertyAccess.READ)
	def ManufacturerData(self) -> 'a{qv}':  # noqa: F722
		return {MFR_ID: Variant('ay', self.payload)}

	# BlueZ 会回写实际发射功率。
	@dbus_property(access=PropertyAccess.READWRITE)
	def TxPower(self) -> 'n':  # noqa: F821
		return self.tx_power

	@TxPower.setter
	def TxPower(self, value: 'n'):  # noqa: F821
		self.tx_power = value

	@method()
	def Release(self):
		print("BlueZ 已释放广播。", flush=True)
		self.stopped.set()
