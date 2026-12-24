{ lib, pkgs, ... }:
let
  # 为遵循 freedesktop xdg-terminal-exec 规范的程序（含 Arke 的“在此处打开终端”）
  # 转发 --dir=<路径> 等参数到 Ghostty。
  xdgTerminalExec = pkgs.writeShellApplication {
    name = "xdg-terminal-exec";
    runtimeInputs = [ pkgs.ghostty ];
    text = ''
      args=()
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --dir=*)
            args+=("--working-directory=''${1#--dir=}")
            shift
            ;;
          --dir)
            if [ "$#" -ge 2 ]; then
              args+=("--working-directory=$2")
              shift 2
            else
              shift
            fi
            ;;
          --title=*)
            args+=("--title=''${1#--title=}")
            shift
            ;;
          --title)
            if [ "$#" -ge 2 ]; then
              args+=("--title=$2")
              shift 2
            else
              shift
            fi
            ;;
          --app-id=*)
            args+=("--class=''${1#--app-id=}")
            shift
            ;;
          --app-id)
            if [ "$#" -ge 2 ]; then
              args+=("--class=$2")
              shift 2
            else
              shift
            fi
            ;;
          --)
            shift
            if [ "$#" -gt 0 ]; then
              args+=("-e" "$@")
            fi
            break
            ;;
          *)
            args+=("-e" "$@")
            break
            ;;
        esac
      done
      exec ghostty "''${args[@]}"
    '';
  };
in
{
  home.packages = [ xdgTerminalExec ];

  # ====== Fish 与独立终端窗口 ======
  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
    # 独立进程保留文件管理器传入的目录，以及启动命令指定的类名和标题。
    systemd.enable = false;
    settings = {
      command = lib.getExe pkgs.fish;
      font-family = "JetBrainsMono Nerd Font";
      font-size = 12;
      background-opacity = 0.4;
      window-padding-x = 12;
      window-padding-y = 10;
      window-decoration = "auto";
      gtk-titlebar = false;
      gtk-single-instance = false;
      mouse-hide-while-typing = true;
      copy-on-select = "clipboard";
      confirm-close-surface = false;

      # ====== 光标样式与拖尾着色器 ======
      cursor-style = "bar";
      custom-shader = "${./cursor_warp.glsl}";
      custom-shader-animation = true;

      # ====== Catppuccin Mocha 配色 ======
      background = "#1e1e2e";
      foreground = "#cdd6f4";
      palette = [
        "0=#45475a"
        "1=#f38ba8"
        "2=#a6e3a1"
        "3=#f9e2af"
        "4=#89b4fa"
        "5=#f5c2e7"
        "6=#94e2d5"
        "7=#bac2de"
        "8=#585b70"
        "9=#f38ba8"
        "10=#a6e3a1"
        "11=#f9e2af"
        "12=#89b4fa"
        "13=#f5c2e7"
        "14=#94e2d5"
        "15=#a6adc8"
      ];
    };
  };
}
