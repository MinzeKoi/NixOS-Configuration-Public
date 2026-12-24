{ ... }:
{
  # ====== 图形会话中的代理开关授权 ======
  # 仅授权代理开关需要的两个操作，禁止通过任意 systemctl 命令获得 root 权限。
  security.sudo.extraRules = [
    {
      users = [ "user" ];
      runAs = "root";
      commands =
        map
          (action: {
            command = "/run/current-system/sw/bin/systemctl ${action} mihomo.service";
            options = [ "NOPASSWD" ];
          })
          [
            "start"
            "stop"
          ];
    }
  ];

}
