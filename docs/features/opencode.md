# OpenCode：终端编程助手

提供 OpenCode 程序，并部署配套中文指令与提示词。

适用设备：三台设备。

OpenCode 由 Home Manager 启用，vendored opencode-zh-thinking-main 中的指定配置通过 force 部署到 ~/.config/opencode。

该第三方内容随功能目录存放。修改内部文件时遵循其 AGENTS.md 及 workflow.md；它们是 OpenCode 的运行指令，不应自动当作整个 NixOS 仓库的全局规则。

## 配置位置

- [modules/development/opencode/opencode.home.nix](../../modules/development/opencode/opencode.home.nix)
- [modules/development/opencode/opencode-zh-thinking-main/](../../modules/development/opencode/opencode-zh-thinking-main/)

[返回功能目录](_MOC_.md)
