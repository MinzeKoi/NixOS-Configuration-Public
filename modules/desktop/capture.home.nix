{ lib, pkgs, ... }:
let
  wayclip = pkgs.callPackage ./wayclip/package.nix { };
  inherit (import ./bar-tools.nix { inherit pkgs lib; }) notifyReplace;
  # ====== 取色成功后复制 HEX 值并合并重复通知 ======
  colorPicker = pkgs.writeShellApplication {
    name = "color-picker";
    runtimeInputs = with pkgs; [
      hyprpicker
      wl-clipboard
      notifyReplace
    ];
    text = ''
      			color=$(hyprpicker --format=hex --no-fancy) || exit 0
      			[[ "$color" =~ ^#[[:xdigit:]]{6}$ ]] || exit 0
      			printf '%s' "$color" | wl-copy
      			desktop-notify-replace color-picker "已复制颜色" "$color" || true
      		'';
  };
  # ====== 管道末尾同时回显终端并去 ANSI 码复制到剪贴板 ======
  yc = pkgs.writeShellApplication {
    name = "yc";
    runtimeInputs = with pkgs; [
      coreutils
      gnused
      wl-clipboard
    ];
    text = ''
      tee /dev/tty | sed -E 's/\x1B\[[0-9;]*[a-zA-Z]//g' | wl-copy "$@"
    '';
  };
in
{
  home.packages = with pkgs; [
    hyprpicker
    wl-clipboard
    satty
    wayclip
    libnotify
    colorPicker
    yc
  ];

  # ====== Satty 截图标注 ======
  xdg.configFile."satty/config.toml".text = ''
    		[general]
    		early-exit = true
    		copy-command = "wl-copy"
    		actions-on-enter = ["save-to-clipboard", "exit"]

    		[font]
    		family = "MiSans"
    	'';

  # ====== Niri 剪贴板历史 ======
  systemd.user.services.wayclip = {
    Unit = {
      Description = "Wayclip clipboard history";
      PartOf = [ "graphical-session.target" ];
      Requisite = [ "niri.service" ];
      After = [ "niri.service" ];
    };
    Service = {
      ExecStart = lib.getExe' wayclip "wayclip-daemon";
      Restart = "on-failure";
      UMask = "0077";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
