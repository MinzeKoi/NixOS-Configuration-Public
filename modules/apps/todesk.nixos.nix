{ config, lib, ... }:
{
  # ====== ToDesk 服务与按需启停 ======
  options.apps.todesk.autoStart = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "是否开机自启 ToDesk 后台守护进程。";
  };

  config = {
    services.todesk.enable = true;

    systemd.services.todeskd.wantedBy = lib.mkIf (!config.apps.todesk.autoStart) (lib.mkForce [ ]);

    # 仅授权图形会话中控制面板启停 todeskd.service，禁止任意 systemctl 提权。
    security.sudo.extraRules = [
      {
        users = [ "user" ];
        runAs = "root";
        commands =
          lib.concatMap
            (action: [
              {
                command = "/run/current-system/sw/bin/systemctl ${action} todeskd.service";
                options = [ "NOPASSWD" ];
              }
              {
                command = "/run/current-system/sw/bin/systemctl --no-block ${action} todeskd.service";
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
