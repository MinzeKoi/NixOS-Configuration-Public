{ config, pkgs, ... }:
let
  driver = config.boot.kernelPackages.callPackage ./package.nix { };
in
{
  # ====== AIC8800D80 USB Wi-Fi / 蓝牙二合一网卡 ======
  # Wi-Fi 需要外部驱动；蓝牙仍由内核自带 btusb 处理。
  boot.extraModulePackages = [ driver ];
  boot.kernelModules = [
    "aic8800_fdrv"
    "aic_zlp_quirk"
  ];
  hardware.firmware = [ driver.firmware ];
  # 内核模块压缩后，Nix 无法识别其中的路径引用；驱动直接读取未压缩的固件。
  system.extraDependencies = [ driver.firmware ];

  # 避免 USB 网卡进入 Wi-Fi 省电模式后断流。
  networking.networkmanager.wifi.powersave = false;

  # 冷启动时可能先枚举为驱动光盘；弹出后才出现 Wi-Fi / 蓝牙接口。
  # 将弹出操作交给 systemd，避免阻塞 udev。
  services.udev.extraRules = ''
    		ACTION=="add", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", KERNEL=="sd*|sr*", ATTRS{idVendor}=="a69c", ATTRS{idProduct}=="5721", RUN+="${pkgs.systemd}/bin/systemd-run --no-block -- ${pkgs.util-linux}/bin/eject /dev/%k"
    	'';
}
