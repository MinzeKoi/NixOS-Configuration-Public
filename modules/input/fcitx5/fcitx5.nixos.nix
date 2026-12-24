{ pkgs, ... }:
let
  rimeAddon = import ./rime-addon.nix { inherit pkgs; };
in
{

  i18n = {

    # 输入法
    inputMethod = {
      enable = true;
      type = "fcitx5";
      # 注意：rime 数据包必须通过 override rimeDataPkgs 注入，
      # 只放进 addons 列表不会进入 fcitx5-rime 实际读取的数据目录
      fcitx5.addons = [ rimeAddon ];
      fcitx5.waylandFrontend = true;
    };
  };

  # ===== 输入法环境变量（系统级兜底）=====
  # 陷阱：i18n.inputMethod 在 fcitx5.waylandFrontend = true 时不会设置
  # GTK_IM_MODULE / QT_IM_MODULE（鼓励 Wayland 原生应用改走 text-input 协议）。
  # 但 WPS 这类自带 Qt 的 XWayland 应用必须靠 QT_IM_MODULE=fcitx 才会加载 fcitx
  # 输入法插件；且 WPS 由 systemd / D-Bus（qing 服务）激活启动（实测 wpscloudsvr
  # 的父进程是 systemd），不继承 niri 会话的 environment 块，因此缺失这些变量，
  # 导致 rime 等 fcitx5 输入法在 WPS 中失效。
  # 放到系统 environment.variables 会写入 /etc/set-environment 并进入 systemd user
  # 环境，覆盖所有启动路径，而不仅限于 niri 直接 spawn 的应用。
  environment.variables = {
    XMODIFIERS = "@im=fcitx";
    QT_IM_MODULE = "fcitx";
    SDL_IM_MODULE = "fcitx";
  };

}
