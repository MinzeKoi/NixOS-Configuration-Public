{
  config,
  lib,
  pkgs,
  ...
}:
let
  controllerPort = 9090;
  tailscale = lib.getExe config.services.tailscale.package;
  timeout = lib.getExe' pkgs.coreutils "timeout";
  sleep = lib.getExe' pkgs.coreutils "sleep";
  jq = lib.getExe pkgs.jq;
in
{
  # ====== 仅通过 Tailscale 私网转发 MetaCube 管理界面 ======
  systemd.services.mihomo-serve = {
    description = "Serve Mihomo MetaCube on the tailnet";
    wantedBy = [ "mihomo.service" ];
    after = [
      "mihomo.service"
      "tailscaled.service"
    ];
    wants = [ "tailscaled.service" ];
    bindsTo = [ "mihomo.service" ];
    partOf = [ "mihomo.service" ];
    serviceConfig = {
      # 等待 tailscaled 退出初始状态，并略作错峰避免与其他 Serve 发生 etag 冲突。
      ExecStartPre = toString (
        pkgs.writeShellScript "mihomo-serve-wait" ''
          				for ((attempt = 0; attempt < 30; attempt++)); do
          					if ${timeout} 2s ${tailscale} status --json --peers=false 2>/dev/null | ${jq} -e '.BackendState == "Running"' >/dev/null 2>&1; then
          						${sleep} 1
          						exit 0
          					fi
          					${sleep} 0.5
          				done
          				echo "等待 Tailscale 进入 Running 状态超时" >&2
          				exit 1
          			''
      );
      # 前台会话结束时只撤回本服务的 9090 映射，不影响其他端口。
      ExecStart = "${tailscale} serve --yes --http=${toString controllerPort} --set-path=/ http://127.0.0.1:${toString controllerPort}";
      KillSignal = "SIGINT";
      Restart = "always";
      RestartSec = "10s";
    };
  };
}
