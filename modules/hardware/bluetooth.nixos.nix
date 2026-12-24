{ config, lib, ... }:
{
  # ====== 蓝牙管理选项 ======
  options.hardware.bluetooth.usbWakeup = lib.mkEnableOption "允许 USB 蓝牙适配器从系统挂起中唤醒";

  config = {
    # ====== 蓝牙硬件与托盘支持 ======
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General = {
        Experimental = true;
        FastConnectable = lib.mkDefault true;
      };
    };
    services.blueman.enable = true;

    # ====== 允许 USB 蓝牙控制器在挂起时触发远程唤醒 ======
    services.udev.extraRules = lib.mkIf config.hardware.bluetooth.usbWakeup ''
      			ACTION=="add|bind|change", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{bDeviceClass}=="e0", ATTR{bDeviceSubClass}=="01", ATTR{bDeviceProtocol}=="01", TEST=="power/wakeup", ATTR{power/wakeup}="enabled"
      		'';
  };
}
