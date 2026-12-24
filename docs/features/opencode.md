# OpenCode：终端编程助手

提供 OpenCode 程序，并部署配套中文指令与提示词。

适用设备：三台设备。

Home Manager 通过 `programs.opencode.settings` 读入第三方目录中的 `opencode.json`，保留默认代理、自定义代理、插件和指令引用，并合并 `programs.mcp` 声明的 [QMD](qmd.md)。中文指令和提示词文件继续部署到 `~/.config/opencode`，`opencode-zh-thinking-main/` 中的第三方文件保持原样。

如果 `~/.config/opencode/` 内多出空的 `opencode.jsonc`，将它移出配置目录，避免它覆盖 Home Manager 生成的 `opencode.json`。

## 配置位置

- [modules/development/opencode/opencode.home.nix](../../modules/development/opencode/opencode.home.nix)
- [modules/development/opencode/opencode-zh-thinking-main/](../../modules/development/opencode/opencode-zh-thinking-main/)

[返回功能目录](_MOC_.md)
