# 主题、字体与深浅模式

管理 GTK、Qt、图标、鼠标指针、字体，并协调组件的系统深浅模式。

适用设备：三台设备。

GTK 与 Qt 随深浅模式联动：深色模式使用 `Adwaita-dark` + `Papirus-Dark`，浅色模式使用 `Adwaita` + `Papirus-Light`（由 `gnome-themes-extra` 提供）。Qt 5 与 Qt 6 均通过 `qtct` 平台主题和 `adwaita-qt` / `adwaita-qt6` 共用同一份运行时配色文件，切换时原子替换并加锁，避免热重载读到半份文件。鼠标使用 `GoogleDot-Black`、大小 24，并在 Niri 的 `cursor` 块显式声明相同主题与大小；字体包含中文、Emoji、编程字体、思源宋体和 WPS 字体。各组件的具体样式仍在自身目录。

MiSans 通过现有 NUR 的 guanran928.misans 安装，GTK、Noctalia 和 Fcitx5 界面使用该字体。GTK 使用 10 号，其他组件保留各自字号与粗细层级。

文档引用的 Windows 字体缺失时，Fontconfig 为微软雅黑、黑体、等线及其英文名称提供 Noto Sans CJK SC，为宋体、新宋体、仿宋、楷体及其英文名称提供 Noto Serif CJK SC。

小米官网的 MiSans.zip 地址不带版本号，下载内容可能被覆盖。fonts.nixos.nix 在保留 NUR 安装逻辑的同时覆盖下载源及固定 hash，处理 NUR 原摘要失效的问题；后续再次不匹配时先核对来源与内容变化，再更新摘要，不关闭校验。

台式机按 `Mod+F1` 切换深浅模式，笔记本和 Surface 按 `Mod+F2`。模式保存在 dconf，重新登录和部署后保留。Noctalia 读取 dconf 的模式变化，更新状态栏、面板和 Niri 聚焦边框配色。

GNOME Portal 发布系统外观偏好。应用应选择跟随系统，部分应用需要重开。Alacritty 继续使用独立配色。

添加参与联动的组件时，在组件目录实现样式并注册 resources / restartServices，不把其他组件实现塞进 appearance。

## 配置位置

- [modules/desktop/appearance/appearance.home.nix](../../modules/desktop/appearance/appearance.home.nix)
- [modules/desktop/appearance/interface.nix](../../modules/desktop/appearance/interface.nix)
- [modules/desktop/appearance/palettes.nix](../../modules/desktop/appearance/palettes.nix)
- [modules/desktop/appearance/gtk.home.nix](../../modules/desktop/appearance/gtk.home.nix)
- [modules/desktop/appearance/cursor.home.nix](../../modules/desktop/appearance/cursor.home.nix)
- [modules/desktop/appearance/fonts.nixos.nix](../../modules/desktop/appearance/fonts.nixos.nix)

[返回功能目录](_MOC_.md)
