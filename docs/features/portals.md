# 桌面 Portal 与图形授权

桌面 Portal 向应用提供录屏、文件选择和系统外观等桌面接口；Polkit 处理受控的图形授权。

适用设备：三台设备。

niri 使用 GNOME 与 GTK Portal 后端。GNOME 后端桥接 niri 的 ScreenCast 以支持录屏，并通过 Settings 发布深浅色偏好。

文件选择使用 GTK 后端。niri 26.04 拒绝 Nautilus 文件选择器请求的服务通道，导致 QQ 等 XWayland 应用弹出文件选择器时，Nautilus 在关联父窗口的过程中崩溃。[niri #4691](https://github.com/niri-wm/niri/issues/4691)

TTY 启动 niri-session 时，GNOME Portal 所需 graphical-session.target 可能未激活，因此 niri 用户单元通过 Wants 拉起该 target。

Polkit 系统支持与 polkit-gnome 用户代理分别在系统/用户 Niri 模块中配置，并显式开启 `security.polkit.enablePkexecWrapper` 以生成 `/run/wrappers/bin/pkexec`（polkit 128 起默认关闭，缺此包装器会导致 Arke 等图形应用提权失败）。Mihomo 开关的 sudo 授权另由代理模块维护，只授权必要操作。

## 配置位置

- [modules/desktop/niri/niri.nixos.nix](../../modules/desktop/niri/niri.nixos.nix)
- [modules/desktop/niri/niri.home.nix](../../modules/desktop/niri/niri.home.nix)

[返回功能目录](_MOC_.md)
