# 壁纸与 Overview 背景

三台设备统一使用 Noctalia 壁纸面板选图，Quickshell 在 Niri 的 Overview 背景层绘制壁纸。工作区底色完全透明，平时也能透出同一张壁纸。

适用设备：三台设备。

右键点击状态栏的取色按钮打开壁纸面板，在全部屏幕或指定屏幕选图，也可运行 `noctalia msg panel-open wallpaper`。会话启动约 10 秒后随机换图，此后每 5 分钟切换，退出会话停止计时；手动换图可运行 `systemctl --user start noctalia-wallpaper-random.service`。

Noctalia 5.5.0 关闭自身壁纸绘制后，面板仍保存选图，但内置轮换和 `wallpaper-random` 会停用。用户定时器 `noctalia-wallpaper-random.timer` 从共享壁纸库选图，通过 `wallpaper-set` 应用到当前接入的全部屏幕。

Quickshell 从 Noctalia 的 `~/.local/state/noctalia-launcher/noctalia/settings.toml` 恢复选图。每块屏幕优先使用自己的记录，缺少有效记录时使用全局壁纸。显示器重新接入时沿用该输出保存的选择。“全部”更新当前接入的输出和全局壁纸。两屏的 Noctalia 配色跟随主屏 DP-1。

`niri-wallpaper.service` 读取对应选图工具保存的状态，并按原比例填满一块至少比屏幕宽 30% 的画布。超宽图会扩大画布至整张图的显示宽度，保留左右边缘。服务通过 Qt 图像插件解码 WebP，也支持 GIF 和静态图片。换图时等新图加载成功再淡入，读图失败时保留已显示的壁纸。图片按屏幕物理高度解码（逻辑高度乘以缩放比），避免高分或分数缩放屏幕上被降采样发虚。

壁纸跟随 Niri 提供的工作区横滚进度。工作区滚到最左或最右时，会露出壁纸对应的边缘。两个半屏窗口之间切换焦点时，如果工作区没有横滚，壁纸就保持原位。工作区无需横滚、没有平铺窗口或打开 Overview 时，壁纸居中。Surface 不应用本地 `niri` 补丁，直接复用官方二进制缓存：壁纸保持居中；若上游 `nixpkgs` 的 `niri` 尚未包含停稳坐标，则不会在窗口铺满屏幕时自动暂停动态壁纸与频谱。

台式机和笔记本用 Noctalia 的频谱按钮切换本屏幕的桌面频谱。48 根频谱柱固定在屏幕中心、上下镜像，绘制在壁纸之上、应用窗口之下，总览中也可见。点击会穿过频谱。各屏独立开关，共用一份 CAVA 采样。活动窗口盖满屏幕时，本屏的频谱和动态壁纸暂停，最后一块可见频谱暂停后停止采样。离开全屏或打开 Overview 时恢复，Niri 事件流中断时也会恢复播放。

桌面频谱在台式机上以 200 FPS 输出，在笔记本上以 60 FPS 输出。CAVA 将 `noise_reduction` 设为 50，减轻频谱柱的细碎抖动，并保留相邻鼓点之间的落差。

Home Manager 将公开壁纸仓库 `MinzeKoi/wallpaper`（flake 输入 `wallpaper`）中的 `Static/` 链接到 `~/Pictures/Wallpaper/Static`。如需替换为自己的壁纸库，修改 `flake.nix` 中的 `wallpaper.url` 后运行 `nix flake update wallpaper` 并 `nh home switch`。

## 配置位置

- [modules/desktop/wallpaper/wallpaper.home.nix](../../modules/desktop/wallpaper/wallpaper.home.nix)
- [modules/desktop/wallpaper/backdrop.qml](../../modules/desktop/wallpaper/backdrop.qml)
- [modules/desktop/niri/modules/layer-rule.kdl](../../modules/desktop/niri/modules/layer-rule.kdl)
- [Noctalia 配置](../../modules/desktop/noctalia/noctalia.home.nix)
- [Noctalia 选图状态与定时轮换](../../modules/desktop/wallpaper/noctalia-selection.py)

[返回功能目录](_MOC_.md)
