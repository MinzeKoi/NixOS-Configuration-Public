{ ... }:
{
  # ====== 区域与硬件时钟 ======
  time = {
    timeZone = "Asia/Shanghai";
    hardwareClockInLocalTime = true;
  };

  # RTC 使用北京时间以兼容 Windows，需先加载驱动，再由第二阶段的 systemd 换算时区。
  # 否则系统可能把本地时间当成 UTC，导致开机时钟快 8 小时。
  boot.initrd.kernelModules = [ "rtc_cmos" ];
  i18n.defaultLocale = "zh_CN.UTF-8";
}
