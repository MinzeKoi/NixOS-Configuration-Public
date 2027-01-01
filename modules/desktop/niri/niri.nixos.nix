{ pkgs, ... }:
{

  services.xserver.enable = false;
  environment.systemPackages = [ pkgs.mesa ];

  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  security.polkit = {
    enable = true; # 开启提权工具
    # NixOS unstable（polkit 128）默认关闭 setuid pkexec 包装器，需显式开启以生成 /run/wrappers/bin/pkexec，
    # 否则 Arke 等图形应用请求管理员权限时会因找不到有效 pkexec 失败。
    enablePkexecWrapper = true;
  };
  # xdg图形设置
  # 注意：niri 的录屏（ScreenCast）必须走 gnome 后端（xdg-desktop-portal-gnome
  # 桥接 niri 的 org.gnome.Mutter.ScreenCast），default 里必须有 "gnome"，
  # 否则 OBS 等应用的 PipeWire 屏幕捕获不可用（gtk 后端不实现 ScreenCast）。
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome # 录屏必需
    ];
    config = {
      common.default = [ "gtk" ];
      niri.default = [
        "gnome"
        "gtk"
      ];
      # niri 26.04 拒绝文件选择器的服务通道，Nautilus 在关联 XWayland 父窗口时会崩溃（niri #4691）。
      niri."org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      # 明确由 GNOME 后端发布 GSettings 的深浅色偏好及实时变化。
      niri."org.freedesktop.impl.portal.Settings" = [ "gnome" ];
    };
  };

  # 手动 tty 启动 niri-session（无显示管理器）时 graphical-session.target 不会被激活，
  # 而 xdg-desktop-portal-gnome 单元带 Requisite=graphical-session.target → 永远启动失败 → 录屏不可用。
  # 通过 niri.service 的 drop-in 加 Wants= 在 niri 启动时拉起该 target（依赖启动不受 RefuseManualStart 限制）。
  systemd.user.services.niri = {
    unitConfig.Wants = [ "graphical-session.target" ];
  };

}
