# 蓝牙与电源模式

蓝牙连接外设，power-profiles-daemon 提供系统电源模式。

适用设备：三台设备。

蓝牙开启并设置开机上电。日常连接从 Noctalia 控制中心的蓝牙页管理。Blueman 托盘随登录的启动已关闭，需要完整管理界面时可在启动器打开 Blueman，或运行 `blueman-manager`。

BlueZ 启用 `Experimental`，`FastConnectable` 默认开启以加快支持该功能的蓝牙适配器接收连接；`surface-1` 将 `FastConnectable` 覆写为 `false` 以降低蓝牙空闲扫描耗电，并启用 `hardware.bluetooth.usbWakeup`，通过 udev 为 USB 蓝牙适配器开启 `power/wakeup` 以支持蓝牙键盘从 `s2idle` 唤醒。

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

电源模式由 power-profiles-daemon 提供，状态栏按钮和 `Mod+F3` 均可切换。快捷键和按钮共用 power-profile-cycle，按服务返回的顺序循环可用计划。只有当前计划可用时保持原状，状态栏显示服务报告的当前计划。它与空闲后的锁屏、熄屏、挂起是不同功能；后者见[闲置管理](idle.md)。brightnessctl 负责背光调节，与电源模式服务配合但职责独立。

`surface-1` 额外启用 `hardware.power.autoBatterySaving`、`hardware.power.blockPlatformProfile` 与 `hardware.power.suspendThenHibernate`：

- **插拔电源与唤醒调优（`ac-power-tune`）**：通过 udev 监听交流电源（`Mains`）插拔变化，并在开机与睡眠唤醒后同步一次状态；使用电池时自动关闭 Intel 睿频（`no_turbo = 1`）并切至 `power-saver`，插上电源时恢复睿频并切回 `balanced`。不进行定时轮询，期间仍可按 `Mod+F3` 手动切换。
- **屏蔽固件平台计划限制（`blockPlatformProfile`）**：为 `power-profiles-daemon` 附加 `--block-driver platform_profile`，规避 Surface SAM 固件将 `low-power` 静默回退为 `balanced` 的限制，使 `intel_pstate` 独立支撑节能/均衡/性能三档切换与 `ac-power-tune` 离电节能。
- **先挂起后休眠（`suspend-then-hibernate`）**：配合 16 GiB NVMe Swap 恢复分区，合盖或按电源键（外接供电合盖除外）先进入挂起，30 分钟未唤醒则自动写入磁盘并以 `HibernateMode = shutdown` 断电，避免 Surface 长期 `s2idle` 掉电与 ACPI S4 唤醒异常。同时在 `surface-1` 预加载 `pinctrl_sunrisepoint` 并为 `soc_button_array` 设置 `softdep`，防止 `MSHW0040` 物理电源/音量键因探测竞态失效导致无法挂起或唤醒。

## 配置位置

- [modules/hardware/bluetooth.nixos.nix](../../modules/hardware/bluetooth.nixos.nix)
- [modules/hardware/xbox-bluetooth.nixos.nix](../../modules/hardware/xbox-bluetooth.nixos.nix)
- [modules/hardware/power.nixos.nix](../../modules/hardware/power.nixos.nix)
- [modules/desktop/backlight.home.nix](../../modules/desktop/backlight.home.nix)
- [hosts/surface-1/configuration.nix](../../hosts/surface-1/configuration.nix)

[返回功能目录](_MOC_.md)
