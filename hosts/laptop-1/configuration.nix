{ pkgs, ... }:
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
		../../modules/hardware/bluetooth.nixos.nix
		../../modules/hardware/xbox-bluetooth.nixos.nix
		../../modules/hardware/power.nixos.nix
		../../modules/hardware/nvidia.nixos.nix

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
		../../modules/apps/obs.nixos.nix
	];

	system.stateVersion = "25.11";
	services.upower.enable = true;

	# ====== 散热与固件更新 ======
	services.thermald.enable = true;
	services.fwupd.enable = true;

	# ====== Intel 核显硬件解码 ======
	hardware.graphics.extraPackages = with pkgs; [ intel-media-driver vpl-gpu-rt ];

	# ====== 休眠恢复分区 ======
	boot.resumeDevice = "/dev/disk/by-uuid/6e58a68e-9805-4057-874e-94055c61edbe";

	# ====== 挂载 D 盘 ======
	fileSystems."/mnt/win-d" = {
		device = "/dev/disk/by-uuid/3496DC9F96DC62C2";
		fsType = "ntfs3";
		options = [
			"rw"
			"uid=1000"
			"gid=100"
			"umask=022"
			"nofail"
			"x-systemd.device-timeout=10s"
		];
	};

}
