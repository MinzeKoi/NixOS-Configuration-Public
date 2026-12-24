{ pkgs, ... }:
{
  home.packages = [ pkgs.udiskie ];
  # ====== 自动挂载与托盘，由 Home Manager 生成会话服务 ======
  services.udiskie = {
    enable = true;
    tray = "auto";
    notify = true;
    automount = true;
    settings.program_options.file_manager = "arke";
  };
  systemd.user.services.udiskie.Service = {
    Restart = "on-failure";
    RestartSec = 3;
  };
}
