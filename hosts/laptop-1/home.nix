{ pkgs, ... }:
{
  imports = [
    # ====== 桌面 ======
    ../../modules/desktop/niri/niri.home.nix
    ../../modules/desktop/niri/niri-mcp.home.nix
    ../../modules/desktop/noctalia/noctalia.home.nix
    ../../modules/desktop/idle/swayidle.home.nix
    ../../modules/desktop/wallpaper/wallpaper.home.nix
    ../../modules/desktop/storage/udiskie.home.nix
    ../../modules/desktop/appearance/gtk.home.nix
    ../../modules/desktop/appearance/cursor.home.nix
    ../../modules/desktop/appearance/appearance.home.nix
    ../../modules/desktop/media.home.nix
    ../../modules/desktop/capture.home.nix
    ../../modules/desktop/backlight.home.nix
    ../../modules/desktop/diagnostics.home.nix

    # ====== 输入与网络 ======
    ../../modules/input/fcitx5/fcitx5.home.nix
    ../../modules/network/networkmanager.home.nix
    ../../modules/network/tailscale.home.nix
    ../../modules/network/mihomo/mihomo.home.nix

    # ====== 终端 ======
    ../../modules/terminal/ghostty/ghostty.home.nix
    ../../modules/terminal/atuin.home.nix
    ../../modules/terminal/cava.home.nix
    ../../modules/terminal/fastfetch/fastfetch.home.nix
    ../../modules/terminal/fish/fish.home.nix
    ../../modules/terminal/neovim.home.nix
    ../../modules/terminal/yazi.home.nix

    # ====== 开发 ======
    ../../modules/development/antigravity.home.nix
    ../../modules/development/git.home.nix
    ../../modules/development/direnv.home.nix
    ../../modules/development/zed.home.nix
    ../../modules/development/qmd.home.nix
    ../../modules/development/codex.home.nix
    ../../modules/development/freehand.home.nix
    ../../modules/development/opencode/opencode.home.nix
    ../../modules/development/latex.home.nix
    ../../modules/development/lazygit.home.nix
    ../../modules/development/scanmem.home.nix

    # ====== 应用 ======
    ../../modules/apps/firefox/firefox.home.nix
    ../../modules/apps/codex-desktop.home.nix
    ../../modules/apps/gemini-desktop.home.nix
    ../../modules/apps/obsidian.home.nix
    ../../modules/apps/mishare/mishare.home.nix
    ../../modules/apps/wechat/wechat.home.nix
    ../../modules/apps/qq/qq.home.nix
    ../../modules/apps/mpv.home.nix
    ../../modules/apps/papers.home.nix
    ../../modules/apps/sioyek.home.nix
    ../../modules/apps/readest.home.nix
    ../../modules/apps/wps.home.nix
    ../../modules/apps/pandoc.home.nix
    ../../modules/apps/arke/arke.home.nix
    ../../modules/apps/file-roller.home.nix
    ../../modules/apps/calculator.home.nix
    ../../modules/apps/clocks.home.nix
    ../../modules/apps/calendar.home.nix
    ../../modules/apps/mission-center.home.nix
    ../../modules/apps/qview.home.nix
    ../../modules/apps/hmcl.home.nix
    ../../modules/apps/telegram.home.nix
    ../../modules/apps/chrome.home.nix
    ../../modules/apps/go-musicfox.home.nix
    ../../modules/apps/yesplaymusic.home.nix
  ];

  # ====== 用户基本信息 ======
  programs.home-manager.enable = true;
  apps.mishare.deviceName = "laptop-1";
  apps.mishare.toggleShortcut = "Mod+Alt+F2";
  home.packages = [
    pkgs.nixd
    pkgs.nixfmt
    pkgs.ruff
  ];
  home = {
    username = "user";
    homeDirectory = "/home/user";
    stateVersion = "25.11";
  };

  # ====== QMD 增量索引 ======
  development.qmd.autoUpdate.requireAcPower = true;

  # ====== 本机原生桌面配置与参数 ======
  desktop = {
    niri.configFile = ./niri.kdl;
    noctalia = {
      mainOutput = "eDP-1";
      wallpaperPanel = true;
      backgroundServices = true;
      notificationShortcuts = true;
      portablePower = true;
      nvidiaSmi = "/run/current-system/sw/bin/nvidia-smi";
      widgetLayout = import ./noctalia-widgets.nix;
    };
    wallpaper.spectrumFramerate = 60;
    idle.lockCommand = "${pkgs.noctalia}/bin/noctalia msg session lock";
    idle.dimTimeout = 240;
    idle.suspendTimeout = 1200;
  };
  programs.noctalia.settings.lockscreen.grace_period_seconds = 0;
  input.fcitx5.moqi.enable = true;
}
