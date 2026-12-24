# Neovim 与基础命令行工具

提供终端文本编辑、下载、文件浏览、空间统计和硬件信息工具。

适用设备：三台设备。

系统默认编辑命令是 `vim`。在桌面会话中，`vim 文件名` 打开 Neovide，关掉窗口后才返回终端，Git 等待编辑完成时也使用这个行为。没有图形会话时，`vim` 会在终端打开 Neovim。Neovide 使用 Neovim 处理编辑，可以用 `vi` 或 `nvim` 直接在终端打开它。

Neovim 显示当前行号和相对行号。搜索默认忽略大小写，查询中出现大写字母时区分大小写。Wayland 会话使用系统剪贴板。新撤销记录保存在 Neovim 的状态目录，重开文件后仍可撤销。

在 Fish 中运行 `y` 浏览文件。退出 Yazi 后，Fish 会切换到最后浏览的目录。Yazi 用 `vim` 编辑文本文件，用系统默认应用打开其他文件，并支持 PDF、图片、视频和压缩包预览。

用 `rg` 搜索文本、`fd` 查找文件、`bat` 阅读代码、`eza` 列出目录、`jq` 处理 JSON、`btop` 查看资源占用、`tldr` 查看命令示例。系统也提供 wget、curl、Git、Fastfetch、ncdu、tree 和 lshw。

运行 `cava` 查看音频频谱。它直接读取 PipeWire，将左右声道取平均，并用蓝、青、紫三色绘制渐变。

## 配置位置

- [modules/terminal/neovim.nixos.nix](../../modules/terminal/neovim.nixos.nix)
- [modules/terminal/neovim.home.nix](../../modules/terminal/neovim.home.nix)
- [modules/terminal/tools.nixos.nix](../../modules/terminal/tools.nixos.nix)
- [modules/terminal/yazi.home.nix](../../modules/terminal/yazi.home.nix)
- [modules/terminal/cava.home.nix](../../modules/terminal/cava.home.nix)

[返回功能目录](_MOC_.md)
