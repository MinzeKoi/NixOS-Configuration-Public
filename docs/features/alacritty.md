# Alacritty：终端模拟器

Alacritty 提供图形终端窗口，承载 Fish 和终端程序。

适用设备：三台设备。

`Mod+T` 启动 Alacritty 并运行 Fish；Fuzzel 的终端入口、Nautilus 打开终端、Vim desktop entry 及 Waybar 窗口 ID 操作都使用 Alacritty。Kitty 已移除。

启动外观由 alacritty.toml 管理，普通终端背景不透明度为 0.7；niri 中 Alacritty 窗口不透明度为 1.0，保持文字清晰。登录欢迎窗口会显式覆盖背景不透明度为 0.65 和独立配色，使用 fastfetch-centered。系统深浅切换不自动覆盖终端自己的配色。

终端窗口水平内边距为 12、垂直内边距为 10，为文字与窗口边缘保留留白。

## 配置位置

- [modules/terminal/alacritty/alacritty.home.nix](../../modules/terminal/alacritty/alacritty.home.nix)
- [modules/terminal/alacritty/alacritty.toml](../../modules/terminal/alacritty/alacritty.toml)

[返回功能目录](_MOC_.md)
