# 引导、挂载与 Windows 重启

systemd-boot 提供 UEFI 系统引导；设备入口声明磁盘挂载与专用启动参数。

适用设备：三台设备。

引导菜单等待 2 秒，最多保留 10 个 NixOS 代际，使用固件支持的最高控制台模式，并关闭启动参数编辑器。系统在开机时清理 `/tmp`。

系统支持 NTFS。台式机的 Windows 10 引导句柄、Windows 分区挂载，以及笔记本的休眠恢复分区与 D 盘挂载都保存在各自设备入口。笔记本挂载 D 盘时最多等待磁盘设备出现 10 秒。

台式机 `Mod+F12` 打开“重启到 Windows”确认框，默认选中确认。确认后将 windows_10.conf 设为一次性启动项。其他设备不安装该功能。

台式机磁盘挂载目前包含 /dev/nvme0n1p3、/dev/nvme0n1p5，不能直接复制到其他机器。BIOS 更新或清 CMOS 后 Windows EFI 句柄可能需要重新探测。自动生成的 hardware-configuration.nix 不手动修改。

RTC 使用本地时间。三台设备通过共用的区域模块在 initrd 中加载 `rtc_cmos`，以便 systemd 按本地时间解释硬件时钟。

## 配置位置

- [modules/core/boot.nixos.nix](../../modules/core/boot.nixos.nix)
- [modules/core/windows-reboot.home.nix](../../modules/core/windows-reboot.home.nix)
- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)
- [hosts/laptop-1/configuration.nix](../../hosts/laptop-1/configuration.nix)

[返回功能目录](_MOC_.md)
