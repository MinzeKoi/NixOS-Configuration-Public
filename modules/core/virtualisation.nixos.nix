{
  pkgs,
  lib,
  config,
  ...
}:
{
  # ====== 容器运行环境 ======
  # 设备入口按需启用，其他设备保持关闭。
  virtualisation.docker = {
    enable = lib.mkDefault false;
    autoPrune = lib.mkIf config.virtualisation.docker.enable {
      enable = true;
      dates = "weekly";
    };
    daemon.settings = lib.mkIf config.virtualisation.docker.enable {
      "log-driver" = "json-file";
      "log-opts" = {
        "max-size" = "10m";
        "max-file" = "3";
      };
      "live-restore" = true;
    };
  };
  environment.systemPackages = lib.optionals config.virtualisation.docker.enable [
    pkgs.docker-compose
  ];
}
