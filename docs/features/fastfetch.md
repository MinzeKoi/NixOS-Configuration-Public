# Fastfetch：系统信息与欢迎窗口

Fastfetch 在终端展示系统信息，居中包装器用于登录欢迎窗口。

适用设备：三台设备。

系统工具模块提供 fastfetch；用户模块部署常规配置，同时打包 fastfetch-centered，通过 Python/pyte 和 welcome.jsonc 输出居中欢迎内容。

Niri 会话在 Ghostty 中启动欢迎窗口，应用 ID 为 `com.user.fastfetch`。常规 fastfetch 和欢迎窗口各自使用独立的 JSONC。

在欢迎窗口按 `q`、`Esc` 或 `Enter` 关闭窗口，按空格在当前窗口进入 Fish。调整窗口大小时，欢迎内容会重新居中。退出或切换到 Fish 前，包装器会恢复终端设置。

## 配置位置

- [modules/terminal/fastfetch/fastfetch.home.nix](../../modules/terminal/fastfetch/fastfetch.home.nix)
- [modules/terminal/fastfetch/config.jsonc](../../modules/terminal/fastfetch/config.jsonc)
- [modules/terminal/fastfetch/welcome.jsonc](../../modules/terminal/fastfetch/welcome.jsonc)
- [modules/terminal/fastfetch/center.py](../../modules/terminal/fastfetch/center.py)

[返回功能目录](_MOC_.md)
