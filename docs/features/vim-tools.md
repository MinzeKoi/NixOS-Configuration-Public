# Vim 与基础命令行工具

提供终端文本编辑、下载、文件浏览、空间统计和硬件信息工具。

适用设备：三台设备。

系统默认编辑器是 `vim`。完整版本支持 Wayland 剪贴板，图形会话中的复制和粘贴与系统剪贴板相通。Vim 显示当前行号和相对行号，搜索默认忽略大小写，查询中出现大写字母时区分大小写。撤销记录保存在 `~/.vim/undo`，重开文件后仍可撤销。桌面入口使用类名为 `vim-editor` 的 Alacritty 窗口打开常见文本和代码文件。

在 Fish 中运行 `y` 浏览文件。退出 Yazi 后，Fish 会切换到最后浏览的目录。Yazi 用 Vim 编辑文本文件，用系统默认应用打开其他文件，并支持 PDF、图片、视频和压缩包预览。

用 `rg` 搜索文本、`fd` 查找文件、`bat` 阅读代码、`eza` 列出目录、`jq` 处理 JSON、`btop` 查看资源占用、`tldr` 查看命令示例。系统也提供 wget、curl、Git、Fastfetch、ncdu、tree 和 lshw。

运行 `cava` 查看音频频谱。它直接读取 PipeWire，将左右声道取平均，并用蓝、青、紫三色绘制渐变。

## 配置位置

- [modules/terminal/vim.nixos.nix](../../modules/terminal/vim.nixos.nix)
- [modules/terminal/vim.home.nix](../../modules/terminal/vim.home.nix)
- [modules/terminal/tools.nixos.nix](../../modules/terminal/tools.nixos.nix)
- [modules/terminal/yazi.home.nix](../../modules/terminal/yazi.home.nix)
- [modules/terminal/cava.home.nix](../../modules/terminal/cava.home.nix)

[返回功能目录](_MOC_.md)
