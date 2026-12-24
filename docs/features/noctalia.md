# Noctalia：启动器与状态栏

三台设备都运行 Noctalia 5.6.0。按 `Mod+D` 打开应用启动器，按 `Mod+Shift+F1` 显示或隐藏状态栏。

台式机主屏 DP-1 的开关组常驻通知铃铛左侧。主题、保持亮屏、电源计划和副屏从左到右依次对应 `Mod+F1` 至 `Mod+F4`。按这些快捷键时，系统会提示当前状态或操作进度。开关组右侧的「后台服务」图标和 `Mod+S` 打开同一浮动面板。`Mod+A` 打开消息中心，`Mod+Shift+A` 清除通知弹窗及历史。窗口标题只显示在主屏状态栏中央。副屏保留工作区、媒体、常用工具、系统监测、托盘、音量和通知，并显示 CO₂。两块屏幕上的频谱按钮各自控制所在屏幕的桌面频谱。

Surface 在 eDP-1 显示电池、亮度和常驻快捷开关。主题、保持亮屏、电源计划和屏幕方向锁依次对应 `Mod+F1` 至 `Mod+F4`。通知快捷键与台式机相同。状态栏的「后台服务」图标和 `Mod+S` 打开 Mihomo、Tailscale、小米互传与 ToDesk 面板，四项均支持在面板内按需启停并依次对应 `Mod+Alt+F1` 至 `Mod+Alt+F4`。性能组默认只显示 CPU，指针悬停后可查看内存、温度、磁盘和下载速度。Surface 不采样 GPU 状态，允许切换包含节能档在内的全部电源模式，并开启 `lowPowerPolling` 将性能轮询、路由探测与开关状态刷新降频，栏内频谱更新率降为 30 FPS。

笔记本在 eDP-1 显示电池、亮度、独显状态、频谱和常驻快捷开关。主题、保持亮屏和电源计划依次对应 `Mod+F1` 至 `Mod+F3`。状态栏的「后台服务」图标和 `Mod+S` 打开同一浮动面板，按顺序显示 Mihomo、Tailscale 和小米互传，`Mod+Alt+F1` 和 `Mod+Alt+F2` 分别切换 Mihomo 和小米互传。按 `Mod+A` 打开消息中心，按 `Mod+Shift+A` 清除通知弹窗及历史。首次从 Waybar 迁移后，重新登录图形会话即可退出原来的 Waybar 进程并使用 Noctalia。

三台设备的「后台服务」面板在 Mihomo 运行时均可从该行打开 MetaCube 管理页。

台式机的「后台服务」按顺序显示 Mihomo、Tailscale 和小米互传。`Mod+Alt+F1` 和 `Mod+Alt+F2` 分别切换 Mihomo 和小米互传，并发送系统通知。Tailscale 行只显示本机连接状态和设备地址。在面板里可以打开 MetaCube，也可以通过小米互传发送文件。已停止为灰色，启动和停止过程中显示过渡状态。面板入口每 10 秒读取 systemd 状态，显示运行数量、切换中或服务失败。打开面板后可查看网页健康和 Tailscale 的实际连接状态。

| 状态栏入口 | 操作 |
| --- | --- |
| 工作区 | 仅显示本屏当前工作区，编号 1–12 显示为 Ⅰ–Ⅻ。左键打开或关闭 Niri 概览，滚动切换本屏工作区。悬停可查看工作区名称、窗口数量和标题。 |
| 栏内频谱 | Noctalia 绘制 24 段音频频谱，空闲时隐藏。台式机每秒更新 200 次，其余设备默认 60 次。左键切换本屏原有的桌面 CAVA，右键在 Ghostty 打开 CAVA。 |
| 媒体 | 显示 MPRIS 播放器封面。左键播放或暂停，右键下一曲，中键上一曲。控制中心的媒体页提供完整控制。 |
| 窗口标题 | 沿用标题清理规则，悬停查看原始标题。左键搜索窗口，右键打开控制中心，中键复制原始标题并显示通知。标题为空时复制应用 ID。`desktop-window-actions menu` 可打开窗口操作菜单。 |
| 截图和取色 | 截图左键打开 Niri 区域选择，右键选择区域、全屏、窗口或交给 Satty 编辑。取色按钮左键取色并复制，右键打开壁纸面板，中键在 Ghostty 中选择窗口并查看 ID。 |
| 性能 | 显示 CPU、GPU、内存、温度、磁盘和下载速度。悬停查看详情，点击前四项打开 Mission Center，点击磁盘打开根目录。 |
| 托盘和音量 | 悬停展开托盘。在扬声器或麦克风按钮上滚动，每格调节对应音量 5%。左键和右键都切换所点设备的静音。静音时对应按钮只显示图标。扬声器和麦克风按钮的中键分别打开 Pavucontrol 的输出设备页和输入设备页。控制中心的音频页提供滑条。 |
| 副屏 | 台式机副屏按钮左键或 `Mod+F4` 切换。 |
| 主题、保持亮屏和电源计划 | 电源按钮左键正向循环，右键和中键反向循环。 |
| 饮水量 | 台式机主屏和副屏的 CO₂ 左侧，实时显示 HydraCup 今日饮水量与目标。提醒触发时变红，左键打开网页控制台。 |
| CO₂ | 台式机主屏和副屏的通知铃铛与时钟之间，随青萍蓝牙广播更新。变红时建议开窗通风。 |
| 通知 | 铃铛显示 Noctalia 通知数量与免打扰状态。左键打开控制中心的通知页，右键切换免打扰。 |
| 时钟 | 位于状态栏最右侧，显示 24 小时时间。悬停查看日期和星期，左键打开 GNOME 时钟，右键打开 GNOME 日历。 |

Noctalia 提供通知弹窗、通知历史，以及 Wi-Fi、蓝牙、音频与电源入口。Swayidle、桌面 CAVA、Wayclip 和 `desktop-theme` 继续运行。栏底全透明。单项与分组使用圆角底，状态栏使用主屏壁纸生成颜色。Noctalia 使用桌面外观偏好选择深浅版本。保持亮屏使用 Niri 的 ScreenSaver D-Bus 接口抑制 Swayidle 所依赖的 Wayland 空闲事件。ScreenSaver 重启后会重新申请，关闭保持亮屏时会主动释放。三台设备登录时均默认关闭保持亮屏。手动开关与面板角标默认分别每 8 秒和 10 秒读取状态，开启 `lowPowerPolling` 后均降至每 30 秒轮询，点击开关后立即读回。

台式机和 Surface 主屏放置时钟、天气和媒体小组件。打开 Niri 概览时由 `noctalia-desktop-widgets-overview.service` 监听概览事件并调用 Noctalia IPC 临时隐藏桌面小组件，退出概览后在原位恢复显示和交互（不再对 Noctalia 打本地补丁，直接复用二进制缓存）。天气固定查询广州。按 `Win+Alt+L` 可锁屏。关闭保持亮屏后，台式机和笔记本闲置 300 秒锁屏，Surface 闲置 180 秒锁屏。台式机主屏 DP-1 显示时间、日期和登录框，主屏缺席时 HDMI-A-1 使用自己的锁屏布局。Surface 在 eDP-1 显示时间、日期和登录框，随横竖屏映射小组件位置。两台设备均有 5 秒免密宽限期。笔记本使用 Noctalia 默认登录布局，锁屏后立即要求认证。启动器使用记录和界面覆盖位于 `~/.local/state/noctalia-launcher/noctalia/`。

桌面小组件叠在壁纸上、应用窗口下。Niri 的默认规则由各设备通过 `desktop.niri` 参数控制：台式机和笔记本保留背景模糊（关闭 Xray），Surface 关闭全局模糊并调高默认不透明度以减少核显合成功耗。

台式机的壁纸面板由 Noctalia 提供，笔记本和 Surface 使用 Waypaper。Niri 聚焦边框跟随 Noctalia 的壁纸取色和深浅模式。选图与轮换说明见[壁纸与 Overview 背景](wallpaper.md)。

## 性能采集

每个图形会话由 `noctalia-metrics.service` 统一采集。所有屏幕的性能组件都异步读取同一份 JSON 快照。快照保存在 `$XDG_RUNTIME_DIR/noctalia-metrics/snapshot.json`，通过 `${XDG_STATE_HOME:-$HOME/.local/state}/noctalia-metrics/snapshot.json` 访问。组件每 2 秒读一次，Surface 每 6 秒读一次。

| 指标 | 常规采样 | 低功耗采样 |
| --- | --- | --- |
| CPU、GPU | 2 秒 | 6 秒 |
| 内存、温度 | 3 秒 | 10 秒 |
| 网络 | 5 秒 | 10 秒 |
| 根分区 | 30 秒 | 60 秒 |

Surface 关闭 GPU 采集。其他设备发现独显处于休眠时跳过查询。同一轮的 GPU 和温度共用采样结果。CPU、GPU、内存与温度的告警升降级都有 6 秒迟滞。网络只统计默认路由上的物理接口，下载达到 1 MB/s 或上传达到 500 KB/s 时显示对应方向。连续两次低于阈值时隐藏该方向，断开连接时立即隐藏。

运行 `desktop-metrics cpu --once` 可查看一份 CPU 指标。 [采集脚本](../../modules/desktop/bar-tools/metrics.py)

## CO₂ 通风提醒

台式机通过本地蓝牙读取青萍 CGP22C。检测仪发来有效数值时，主屏和副屏都在通知铃铛与时钟之间显示最新的 `CO₂ 889 ppm`。90 秒没有新读数时，状态栏将上次的有效读数变灰并标出读数有多久，例如 `CO₂ 974/14m`。收到新读数后自动更新。还没有有效读数时显示 `CO₂ —`。通风提醒需要连续收到高读数，读数中断 90 秒时本轮超标计时清零。

读数严格高于 1,000 ppm 并持续 5 分钟后，数字变红，Noctalia 提醒开窗通风。回到 1,000 ppm 或以下时恢复默认颜色。同一次持续超标只提醒一次。两次提醒至少间隔 30 分钟。如果第二次超标发生在冷却期间，只要冷却结束时仍持续超标，就会等待下一条有效读数再提醒。

本机的 `~/.config/noctalia/co2.env` 用 `CO2_SENSOR_ADDRESS` 指定检测仪蓝牙地址。阈值、持续时间、冷却时间和失效时间由 `desktop.noctalia.co2` 选项控制。

## HydraCup 喝水提醒

台式机启用 `desktop.noctalia.hydracup` 后，`noctalia-hydracup.service` 每 5 秒轮询本地 HydraCup 设备（默认 `http://10.42.0.20/api/widget`），主屏和副屏在 CO₂ 左侧显示 `󰖌 喝水量mL/目标量mL`。30 秒未收到新数据时变灰显示上次读数和间隔，左键点击直接打开网页控制台。

当设备进入喝水提醒状态（`alerted`）时，图标与文字整体变红，并通过 D-Bus 发送常驻高优先级系统通知；完成喝水或设备退出提醒状态后自动关闭该通知，若用户先手动关闭，本轮提醒内不再重复弹出。

## 配置位置

- [Noctalia 用户模块](../../modules/desktop/noctalia/noctalia.home.nix)
- [概览隐藏桌面小组件脚本](../../modules/desktop/noctalia/desktop-widgets-overview.sh)
- [状态栏、手势与插件配置](../../modules/desktop/noctalia/bar.nix)
- [台式机桌面和锁屏小组件布局](../../modules/desktop/noctalia/widgets.nix)
- [Surface 桌面和锁屏小组件布局](../../hosts/surface-1/noctalia-widgets.nix)
- [Surface Niri 配置](../../hosts/surface-1/niri.kdl)
- [台式机 Niri 配置](../../hosts/desktop-1/niri.kdl)

[返回功能目录](_MOC_.md)
