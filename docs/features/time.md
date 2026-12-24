# 时区、RTC 与网络校时

systemd-timesyncd 联网校时，RTC 设置保证与 Windows 双系统的时间约定一致。

适用设备：三台设备。

时区 Asia/Shanghai，RTC 使用本地时间。台式机在 initrd 提前加载 rtc_cmos，避免 stage 2 完成时区换算后驱动再把本地 RTC 当 UTC 设置，造成开机快 8 小时。不要把它移回 stage 2。

timesyncd 优先使用 ntp.aliyun.com 和 ntp.tencent.com，重试连接 NTP 服务器的最短间隔为 10 秒。Mihomo 配套将这些域名以及 `time.google.com`、`+.pool.ntp.org` 排除 fake-ip，并优先直连目标端口 123，避免代理认证与系统时间相互依赖。没有整五分钟校时 timer。

联网后可由用户用 timedatectl、systemd-timesyncd 日志观察同步；若所在网络需要 Captive Portal 认证，请先完成认证后再观察同步状态。

## 配置位置

- [modules/core/locale.nixos.nix](../../modules/core/locale.nixos.nix)
- [modules/network/timesyncd.nixos.nix](../../modules/network/timesyncd.nixos.nix)
- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)
- [modules/network/mihomo/config.yaml](../../modules/network/mihomo/config.yaml)

[返回功能目录](_MOC_.md)
