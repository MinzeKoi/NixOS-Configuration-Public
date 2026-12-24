{ nixos-hardware, ... }:
{
  imports = [
    ./hardware-configuration.nix

    # ====== 核心系统 ======
    ../../modules/core/boot.nixos.nix
    ../../modules/core/users.nixos.nix
    ../../modules/core/nix.nixos.nix
    ../../modules/core/nh.nixos.nix
    ../../modules/core/rebuild/rebuild.nixos.nix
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
    ../../modules/terminal/neovim.nixos.nix

    # ====== 应用 ======
    ../../modules/apps/arke/arke.nixos.nix
    ../../modules/apps/calendar.nixos.nix
    ../../modules/apps/wechat/wechat.nixos.nix
    ../../modules/apps/steam.nixos.nix
    ../../modules/apps/todesk.nixos.nix
    ../../modules/apps/chrome.nixos.nix
  ];

  # Noctalia 的电池小组件从 UPower 读取电量和充电状态。
  services.upower.enable = true;
  services.fwupd.enable = true;

  # 冻结的 x86 内核未导出新版 NixOS 所需的设备树和镜像属性。
  hardware.deviceTree.enable = false;
  system.boot.loader.kernelFile = "bzImage";
  system.stateVersion = "25.11";

  # ====== 电源、休眠与按需后台服务 ======
  boot.resumeDevice = "/dev/disk/by-uuid/1adaab04-33bd-4270-b281-269a5bc9f72c";
  hardware.power = {
    autoBatterySaving = true;
    blockPlatformProfile = true;
    suspendThenHibernate = {
      enable = true;
      hibernateDelay = "30min";
      hibernateMode = "shutdown";
    };
  };
  apps.todesk.autoStart = false;
  network.tailscale.autoStart = false;

  # ====== 运行时省电与低频轮询 ======
  boot.kernelParams = [
    "pcie_aspm.policy=powersave"
    "i915.enable_fbc=1"
  ];
  boot.kernel.sysctl = {
    "kernel.nmi_watchdog" = 0;
    "vm.dirty_writeback_centisecs" = 1500;
    "vm.laptop_mode" = 5;
  };
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
  networking.networkmanager.settings.connectivity.interval = 300;
  hardware.bluetooth = {
    usbWakeup = true;
    settings.General.FastConnectable = false;
  };

  # ====== 修复 Surface 物理电源/音量键（MSHW0040）与 GPIO 控制器启动竞态 ======
  boot.initrd.kernelModules = [ "pinctrl_sunrisepoint" ];
  boot.extraModprobeConfig = ''
    		softdep soc_button_array pre: pinctrl_sunrisepoint
    	'';

  # ====== 系统构建工作流（默认本机构建；按需填入远程构建节点） ======
  core.rebuild = {
    hostAttr = "surface-1";
    defaultMode = "local";
    # remoteHost = "user@100.x.y.z";
    # defaultMode = "remote";
    autoConnectTailscale = true;
  };
}
