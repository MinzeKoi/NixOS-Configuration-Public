# 锁屏、熄屏与闲置挂起

三台设备都使用 [Noctalia](noctalia.md) 锁屏，并通过系统已有的 `login` PAM 服务认证。swayidle 按闲置时间触发锁屏、熄屏和可选挂起。

## 闲置策略

通常闲置 300 秒锁屏，600 秒关闭显示器，活动恢复时重新点亮。默认锁屏命令为 `noctalia msg session lock`。设备可通过 `lockCommand`、`lockTimeout`、`screenOffTimeout` 和 `suspendCommand` 调整锁屏命令、超时与挂起命令。台式机和笔记本由设备入口设置 `suspendTimeout = 1200`；Surface 设为 180 秒锁屏、240 秒关闭显示器，并在 600 秒后执行 `systemctl suspend-then-hibernate`（先挂起 30 分钟后再转入硬盘休眠）。

笔记本将 `desktop.idle.dimTimeout` 设为 240 秒，Surface 设为 120 秒。到达暗屏预警时，swayidle 保存当前背光亮度并调暗到 15%。亮度已低于预警值时直接保持原亮度。活动恢复或 swayidle 停止时恢复暗屏前的亮度。台式机使用默认值 `null`，关闭暗屏预警。

三台设备登录图形会话时均默认关闭空闲抑制器。需要保持亮屏时，可点击状态栏眼睛按钮或按 `Mod+F2` 切换，暂停暗屏预警、自动锁屏、熄屏和自动挂起。Noctalia 的保持亮屏开关通过 Niri 的 ScreenSaver D-Bus 接口切换空闲抑制。手动锁屏快捷键是 `Super+Alt+L`。

swayidle 不使用默认的 `-w`，避免等待前台锁屏退出导致事件积压。Noctalia 还会响应 logind 的锁屏与睡眠准备事件。

## 配置位置

- [modules/desktop/idle/swayidle.home.nix](../../modules/desktop/idle/swayidle.home.nix)
- [hosts/surface-1/home.nix](../../hosts/surface-1/home.nix)
- [hosts/desktop-1/home.nix](../../hosts/desktop-1/home.nix)
- [hosts/laptop-1/home.nix](../../hosts/laptop-1/home.nix)

[返回功能目录](_MOC_.md)
