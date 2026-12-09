# 蓝牙与电源模式

蓝牙连接外设，power-profiles-daemon 提供系统电源模式。

适用设备：三台设备。

蓝牙开启并设置开机上电，Blueman 提供托盘和管理界面。Waybar 使用托盘承载蓝牙入口，不另设重复的蓝牙管理模块。

BlueZ 启用 `Experimental` 和 `FastConnectable`，以开放实验性接口并加快支持该功能的蓝牙适配器接收连接。

## Xbox Series 蓝牙手柄

三台设备均选择 `xbox-bluetooth.nixos.nix`。模块保留 `Privacy = device`、重新配对确认和 LE 连接监督超时，以兼容部分已连接却仍快闪且无按键输入的 Xbox Series X|S 手柄固件。设置参考 [xpadneo 上游排障说明](https://github.com/atar-axis/xpadneo/blob/master/docs/TROUBLESHOOTING.md#controller-keeps-blinking-after-pairing)，尚待实机确认。

全局 LE 连接间隔和延迟恢复由 BlueZ 决定，以减少其他低功耗蓝牙外设的耗电。如果特定旧固件确实需要原来的低延迟配置，可回退 `MinConnectionInterval = 7`、`MaxConnectionInterval = 9`、`ConnectionLatency = 0`。这些参数会影响主机上的所有 LE 外设。

`Privacy = device` 可能影响其他外设的首次配对。遇到该情况时可临时移除此设置、重新部署后配对，再恢复设置。

部署与重新配对：

1. 执行 `nh os switch ~/Projects/NixOS-Configuration -H surface-1`，其他设备将 `surface-1` 替换为 `laptop-1` 或 `desktop-1`。
2. 执行 `sudo systemctl restart bluetooth`，使新的蓝牙参数生效（会断开当前蓝牙外设）。
3. 在 Blueman 中删除旧 Xbox 手柄记录；长按手柄配对键至快闪，重新配对并设为信任。
4. 确认手柄指示灯常亮，再在 Steam 中检查按键与摇杆输入。

若仍快闪，优先通过 Windows 的 Xbox Accessories 或 Xbox 主机更新手柄固件，之后删除旧配对并重新配对；继续失败时收集蓝牙服务与内核日志，区分配对失败和输入驱动问题。现代内核不采用旧教程中的 `disable_ertm=1`，参见[上游维护者说明](https://github.com/atar-axis/xpadneo/issues/449)。

## 电源模式

laptop-1 运行 thermald 管理 Intel 平台散热。laptop-1 和 surface-1 启用 fwupd，可查询和安装厂商提供的固件更新，实际支持范围由设备和厂商决定。

电源模式由 power-profiles-daemon 提供，状态栏按钮和 `Mod+F5` 均可切换。快捷键和按钮共用 power-profile-cycle，按服务返回的顺序循环可用计划。Surface 的设备配置排除节能模式，即使服务列出该计划也会跳过。只有当前计划可用时保持原状，状态栏显示服务报告的当前计划。它与空闲后的锁屏、熄屏、挂起是不同功能；后者见[闲置管理](idle.md)。brightnessctl 负责背光调节，与电源模式服务配合但职责独立。

## 配置位置

- [modules/hardware/bluetooth.nixos.nix](../../modules/hardware/bluetooth.nixos.nix)
- [modules/hardware/xbox-bluetooth.nixos.nix](../../modules/hardware/xbox-bluetooth.nixos.nix)
- [modules/hardware/power.nixos.nix](../../modules/hardware/power.nixos.nix)
- [modules/desktop/backlight.home.nix](../../modules/desktop/backlight.home.nix)

[返回功能目录](_MOC_.md)
