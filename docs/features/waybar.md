# Waybar：状态栏

Waybar 显示工作区、窗口、系统状态并提供常用操作入口。

当前三台设备均使用 [Noctalia](noctalia.md)。以下说明适用于此备用模块。

启用备用模块时，设备入口需要通过 `desktop.waybar.configFile` 指定布局。模块、CSS、性能采集与窗口操作脚本随 Waybar 存放。

窗口操作、窗口搜索和截图菜单使用 Fuzzel。

CAVA 将左右声道取平均后输出 24 根频谱柱，从左至右依次显示低频、中频和高频。Waybar 的启动脚本为 CAVA 生成独立配置。 [CAVA 启动脚本](../../modules/desktop/waybar/config-files/scripts/cava.sh)

左键点击 CAVA 切换本屏幕的桌面频谱，各屏可独立开关。右键在普通平铺的 Alacritty 窗口中运行 CAVA，关闭窗口即退出。 [桌面频谱](wallpaper.md) · [终端频谱](audio.md)

Waybar 贴在屏幕顶部。栏底透明，模块与分组的常态底色为 90% 不透明，圆角为 18px。常规模块上下外边距为 2px，托盘图标为 18px。

`Mod+F2` 或栏内的主题按钮会同时切换系统外观和 Waybar 配色。Waybar 监听当前配色文件，热重载时保留模块状态。

中间的窗口指示器显示当前聚焦窗口的标题，长度上限为 25，短标题按自然宽度显示。

Alacritty 按应用标识统一显示为 `终端`，不随正在运行的命令或目录改变；悬停与中键复制仍保留完整原始标题。

SPlayer 的 `歌名 - 歌手 | SPlayer` 标题只显示歌名，去掉应用后缀后从最右侧的 ` - ` 分隔处移除歌手段；例如 `How will you live your 18 yo? - WillW | SPlayer` 显示为 `How will you live your 18 yo?`。

窗口标题通过 niri 事件流更新，使用自定义模块分步执行正则清理，不轮询。Firefox 标题去掉末尾的 ` - Mozilla Firefox` 或 ` — Mozilla Firefox`；B站首页固定显示 `哔哩哔哩 (゜-゜)つロ 干杯`。B站视频页从第一个下划线开始删除后续内容，再删除 `【…】`、`[…]`、`［…］` 中的标签并清理空白，圆括号保留。站点识别依据 `_哔哩哔哩…`、`_游戏热门视频`、`_APEX英雄_游戏集锦` 后缀；没有这些特征的网页仅去掉 Firefox 后缀。新增站点或分类时在标题脚本中扩展识别条件，避免误删其他网页或文件名中的下划线。

VS Code 的 `文件名 - 工作区 - Visual Studio Code` 标题只显示文件名，不保留工作区。Obsidian 的 `笔记名 - 库名 - Obsidian 版本号` 标题只显示笔记名，兼容没有版本号的应用后缀；文件名和笔记名中的下划线与中括号保留。WPS 去掉末尾的 ` - WPS Office` 和常见文档扩展名（Word、Excel、PowerPoint、WPS、OpenDocument、PDF、RTF、CSV、TXT 格式），扩展名匹配不区分大小写，保留名称中的其他句点，例如 `第九章：自然语言处理.pptx - WPS Office` 显示为 `第九章：自然语言处理`。Chrome 仅去掉末尾的 ` - Google Chrome`，保留网页标题本身。其他应用保留原始标题。所有窗口均可悬停查看完整原始标题，左键搜索窗口、右键打开窗口操作菜单、中键复制完整原始标题。

工作区指示器使用随主题变化的粗体文字，只显示当前屏幕正在显示的工作区，编号 1–12 使用罗马数字 Ⅰ–Ⅻ，其他编号回退为普通数字。命名工作区仍按序号匹配罗马数字，超出映射时显示名称。多屏分别显示各自当前的工作区，不展开完整列表；原生模块不提供工作区名称悬停提示。

NetworkManager 和 Blueman 通过托盘管理；独立网络状态项以当前 JSONC 为准。小米互传按钮左键切换接收，右键选文件发送；标题中键用 Alacritty 打开窗口 ID 选择。

右侧时钟前的快捷控制组共用圆角背景。控制组包含 Mihomo、深浅模式、小米互传、保持亮屏、电源模式和 Tailscale 按钮。眼睛睁开表示空闲抑制已开启，即暂停自动锁屏和熄屏；电源模式用闪电、仪表盘、叶子分别表示性能、均衡、节能。开关启用时用金色，关闭时降低透明度；性能模式及服务故障用告警色。

下载速度放在左侧设备监测组内，紧接硬盘空间右边，无流量时隐藏。内屏亮度图标左右内边距为 5px、外边距为 3px，展开的亮度滑条左右内边距为 4px，以减少调节区域的横向留白。

Tailscale 按钮位于快捷控制组最右边，左键连接或断开，悬停可查看状态。`Mod+F7` 用于连接。首次登录和开机行为见 [Tailscale](tailscale.md)。

`Mod+F1` 至 `Mod+F5` 依次对应五个快捷控制。`Mod+F4` 通过 Waybar 空闲抑制器的实时信号切换保持亮屏，与鼠标点击共用状态，需要 Waybar 正在运行；`Mod+F5` 通过 power-profile-cycle 和电源按钮共用切换命令，按服务返回的顺序循环可用计划。Waybar 原生空闲抑制器支持实时信号，电源按钮通过本地补丁执行配置中的切换命令。首次部署补丁后需重新启动 Waybar 或重新登录，以载入新的二进制。

时钟按时间文本自然宽度显示，左右内边距为 6px，不额外预留最小宽度。快捷控制组左右内边距为 3px，按钮左右内边距为 3px、最小内容宽度为 1em；时钟和控制组左右外边距均为 3px，以减少横向留白。

Home Manager 完成文件部署后，配置变化会向当前用户已运行的 Waybar 统一发送 SIGUSR2 重载，避免旧进程继续缓存已删除的点击命令。

`desktop.waybar.nvidiaSmi` 接收可选的 GPU 采集命令。

## 配置位置

- [modules/desktop/waybar/waybar.home.nix](../../modules/desktop/waybar/waybar.home.nix)
- [modules/desktop/waybar/modules-common.jsonc](../../modules/desktop/waybar/modules-common.jsonc)
- [modules/desktop/waybar/config-files/scripts/window-title.py](../../modules/desktop/waybar/config-files/scripts/window-title.py)

[返回功能目录](_MOC_.md)
