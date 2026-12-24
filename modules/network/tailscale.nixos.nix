{
  config,
  lib,
  pkgs,
  ...
}:
let
  tailscale = lib.getExe' config.services.tailscale.package "tailscale";
  timeout = lib.getExe' pkgs.coreutils "timeout";
  autoStart = config.network.tailscale.autoStart;
in
{
  # ====== Tailscale 连接与桌面授权 ======
  options.network.tailscale.autoStart = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "是否开机自启 Tailscale 后台守护进程。";
  };

  config = {
    services.tailscale.enable = true;

    # 守护进程按状态文件恢复连接；就绪后只更新本地操作员权限。
    systemd.services.tailscaled = {
      # 保留现有服务依赖，让它们直接等待守护进程就绪。
      aliases = [ "tailscale-reconnect.service" ];
      wantedBy = lib.mkIf (!autoStart) (lib.mkForce [ ]);
      serviceConfig.ExecStartPost = "-${timeout} 5s ${tailscale} set --operator=user";
    };

    # 按需模式仅授权免密启停 tailscaled.service，禁止任意 systemctl 提权。
    security.sudo.extraRules = lib.mkIf (!autoStart) [
      {
        users = [ "user" ];
        runAs = "root";
        commands =
          lib.concatMap
            (action: [
              {
                command = "/run/current-system/sw/bin/systemctl ${action} tailscaled.service";
                options = [ "NOPASSWD" ];
              }
              {
                command = "/run/current-system/sw/bin/systemctl --no-block ${action} tailscaled.service";
                options = [ "NOPASSWD" ];
              }
            ])
            [
              "start"
              "stop"
            ];
      }
    ];
  };
}
