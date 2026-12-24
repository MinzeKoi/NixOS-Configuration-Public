# 截图、取色与剪贴板

niri 提供截图，Satty 编辑截图，Hyprpicker 取色，wl-clipboard 连接 Wayland 剪贴板，Wayclip 保存剪贴板历史。

适用设备：三台设备。

`Print` 或 `Mod+Shift+S` 打开 niri 截图交互，Ctrl+Print 截全屏，Alt+Print 截窗口。Noctalia 状态栏提供截图菜单与取色入口。

Satty 用 MiSans 添加文字标注，按 `Enter` 将结果复制到剪贴板并退出。点击状态栏取色按钮选中颜色后，HEX 色值会复制到剪贴板并显示在通知中。取消取色时安静退出。录屏由 [OBS](obs.md) 配合 [Portal](portals.md) 完成。

wev 是查看 Wayland 按键事件的诊断工具，brightnessctl 是背光工具；它们分别由 diagnostics、backlight 模块安装。

## 剪贴板历史

先把光标放在目标输入框，再按 `Win+V` 打开 Wayclip。在搜索框按 `Enter` 确认筛选后的第一条。也可以按方向键移到列表，选中后按 `Enter`，或双击条目。筛选结果为空时，按 `Enter` 不会插入内容。

确认单行纯文本后，Wayclip 关闭面板，等焦点回到原窗口，再通过虚拟键盘输入文字。系统剪贴板保留原内容。原窗口已关闭时，Wayclip 会取消输入。输入途中，Wayclip 收到 Niri 的焦点变化通知后会停止发送后续按键。虚拟键盘跟随实时焦点，通知到达前已发送的按键仍可能落到刚切换到的窗口。

确认图片时，Wayclip 会把图片放回剪贴板。确认含换行、制表符等控制字符的文字，或虚拟键盘无法启动或返回失败时，Wayclip 会复制原文并提示按 `Ctrl+V` 粘贴。任何条目都可用 `Ctrl+Enter` 手动复制。`Win+B` 切换窗口浮动。

Wayclip 随 Niri 会话启动。每台设备各自保存历史，默认数据库位于 `~/.local/share/wayclip/history.db`。

## 终端输出复制（yc）

`yc` 用于在管道末尾同时把输出回显到终端并复制到 Wayland 剪贴板。终端回显保留原有彩色输出，写入剪贴板前自动清理 ANSI 颜色转义码，并透传所有参数给 `wl-copy`。

- `cmd | yc`：在终端打印标准输出的同时复制到剪贴板
- `cmd |& yc`：同时包含标准输出与标准错误
- `pwd | yc -n`：透传 `-n` 给 `wl-copy`，去掉末尾换行

## 配置位置

- [modules/desktop/capture.home.nix](../../modules/desktop/capture.home.nix)
- [modules/desktop/wayclip/package.nix](../../modules/desktop/wayclip/package.nix)
- [Noctalia 截图菜单](../../modules/desktop/bar-tools/power-screenshot.sh)
- [modules/desktop/diagnostics.home.nix](../../modules/desktop/diagnostics.home.nix)
- [modules/desktop/backlight.home.nix](../../modules/desktop/backlight.home.nix)

[返回功能目录](_MOC_.md)
