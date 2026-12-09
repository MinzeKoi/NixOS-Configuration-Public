{ nixos-hardware, ... }:
{
	imports = [
		./hardware-configuration.nix

		# ====== 核心系统 ======
		../../modules/core/boot.nixos.nix
		../../modules/core/users.nixos.nix
		../../modules/core/nix.nixos.nix
		../../modules/core/nh.nixos.nix
		../../modules/core/locale.nixos.nix
		../../modules/core/virtualisation.nixos.nix

		# ====== 硬件 ======
		nixos-hardware.nixosModules.microsoft-surface-pro-intel
		../../modules/hardware/bluetooth.nixos.nix
		../../modules/hardware/xbox-bluetooth.nixos.nix
		../../modules/hardware/power.nixos.nix
		../../modules/hardware/surface-kernel/surface-kernel.nixos.nix

		# ====== 桌面与输入 ======
		../../modules/desktop/niri/niri.nixos.nix
		../../modules/desktop/audio.nixos.nix
		../../modules/desktop/storage.nixos.nix
		../../modules/desktop/appearance/fonts.nixos.nix
		../../modules/input/fcitx5/fcitx5.nixos.nix

		# ====== 网络 ======
		../../modules/network/networkmanager.nixos.nix
		../../modules/network/timesyncd.nixos.nix
		../../modules/network/mihomo/mihomo.nixos.nix
		../../modules/network/mihomo/mihomo-control.nixos.nix
		../../modules/network/openssh.nixos.nix
		../../modules/network/tailscale.nixos.nix

		# ====== 终端 ======
		../../modules/terminal/tools.nixos.nix
		../../modules/terminal/fish/fish.nixos.nix
		../../modules/terminal/vim.nixos.nix

		# ====== 应用 ======
		../../modules/apps/nautilus/nautilus.nixos.nix
		../../modules/apps/calendar.nixos.nix
		../../modules/apps/wechat/wechat.nixos.nix
		../../modules/apps/steam.nixos.nix
		../../modules/apps/todesk.nixos.nix
	];

	# Noctalia 的电池小组件从 UPower 读取电量和充电状态。
	services.upower.enable = true;
	services.fwupd.enable = true;

	# 冻结的 x86 内核未导出新版 NixOS 所需的设备树和镜像属性。
	hardware.deviceTree.enable = false;
	system.boot.loader.kernelFile = "bzImage";
	system.stateVersion = "25.11";
}
