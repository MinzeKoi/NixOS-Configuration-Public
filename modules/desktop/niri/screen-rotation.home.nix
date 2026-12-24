{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../bar-tools.nix { inherit pkgs lib; }) notifyReplace;
in
{
  options.desktop.screenRotation.output = lib.mkOption {
    type = lib.types.str;
    description = "由加速度计控制旋转的 Niri 显示输出。";
  };

  config = {
    # ====== 自动旋转与方向锁定 ======
    home.packages = [
      pkgs.iio-niri
      (pkgs.writeShellApplication {
        name = "screen-rotation";
        runtimeInputs = with pkgs; [
          iio-niri
          jq
          notifyReplace
          util-linux
        ];
        text = ''
          					read_lock() {
          						iio-niri msg print-state 2>/dev/null | jq -r '
          							select(.status == "ok") | .response.lock_rotation | booleans
          						'
          					}
          					case "''${1:-}" in
          						status)
          							locked=$(read_lock) || locked=
          							case "$locked" in
          								false) printf '%s\n' '{"text":"󰑵","class":"inactive","tooltip":"屏幕方向锁已关闭\n左键 / Mod+F4：锁定当前方向"}' ;;
          								true) printf '%s\n' '{"text":"󰑸","class":"active","tooltip":"屏幕方向锁已开启\n左键 / Mod+F4：解锁并恢复自动旋转"}' ;;
          								*) printf '%s\n' '{"text":"󰑵","class":"unavailable","tooltip":"屏幕自动旋转服务不可用"}' ;;
          							esac
          							;;
          						toggle)
          							exec 9>"''${XDG_RUNTIME_DIR:?}/screen-rotation.lock"
          							flock -n 9 || exit 0
          							trap 'desktop-notify-replace screen-rotation "屏幕方向锁" "切换失败" || true' ERR
          							iio-niri msg toggle-lock-rotation | jq -e '.status == "ok"' >/dev/null
          							case "$(read_lock)" in
          								true) message="已锁定当前方向" ;;
          								false) message="已恢复自动旋转" ;;
          								*) message="已切换，当前状态无法读取" ;;
          							esac
          							desktop-notify-replace screen-rotation "屏幕方向锁" "$message" || true
          							;;
          						*) exit 2 ;;
          					esac
          				'';
      })
    ];

    systemd.user.services.iio-niri = {
      Unit = {
        Description = "Niri 屏幕自动旋转";
        After = [ "niri.service" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "${lib.getExe pkgs.iio-niri} listen --monitor ${config.desktop.screenRotation.output}";
        Restart = "on-failure";
        RestartSec = "2s";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
