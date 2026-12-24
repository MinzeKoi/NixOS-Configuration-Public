{
  ...
}:
{

  # ====== 系统引导 ======
  boot = {
    loader = {
      timeout = 2;
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
        consoleMode = "max";
        editor = false;
      };
      efi.canTouchEfiVariables = true;
    };
    tmp.cleanOnBoot = true;
    supportedFilesystems = [ "ntfs" ]; # 支持 Windows 的 NTFS 文件系统
  };

  # ====== 内存与交换 ======
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  systemd.oomd.enableUserSlices = true;

  # ====== 系统日志 ======
  services.journald.settings.Journal.SystemMaxUse = "500M";

}
