# 锁屏、熄屏与闲置挂起

三台设备都使用 [Noctalia](noctalia.md) 锁屏，并通过系统已有的 `login` PAM 服务认证。swayidle 按闲置时间触发锁屏、熄屏和可选挂起。

## 闲置策略

通常闲置 300 秒锁屏，600 秒关闭显示器，活动恢复时重新点亮。设备通过 `desktop.idle.lockCommand` 将锁屏交给 Noctalia。台式机和笔记本由设备入口设置 suspendTimeout = 1200；Surface 不设置自动挂起。

笔记本和 Surface 将 `desktop.idle.dimTimeout` 设为 240 秒。锁屏前 60 秒，swayidle 保存当前背光亮度并调暗到 15%。亮度已低于预警值时直接保持原亮度。活动恢复或 swayidle 停止时恢复暗屏前的亮度。台式机使用默认值 `null`，关闭暗屏预警。

Surface 登录图形会话时默认启动空闲抑制器，暂停暗屏预警、自动锁屏和熄屏。点击状态栏眼睛按钮或按 `Mod+F4` 可切换。Noctalia 的保持亮屏开关通过 Niri 的 ScreenSaver D-Bus 接口切换空闲抑制。笔记本和台式机默认关闭空闲抑制。手动锁屏快捷键是 `Super+Alt+L`。

swayidle 不使用默认的 `-w`，避免等待前台锁屏退出导致事件积压。Noctalia 还会响应 logind 的锁屏与睡眠准备事件。

## 配置位置

- [modules/desktop/idle/swayidle.home.nix](../../modules/desktop/idle/swayidle.home.nix)
- [hosts/surface-1/home.nix](../../hosts/surface-1/home.nix)
- [hosts/desktop-1/home.nix](../../hosts/desktop-1/home.nix)
- [hosts/laptop-1/home.nix](../../hosts/laptop-1/home.nix)

[返回功能目录](_MOC_.md)
