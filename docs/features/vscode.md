# VS Code：开发编辑器

提供图形代码编辑器及声明式扩展配置。

适用设备：三台设备。

默认终端为 Fish，主题为 Visual Studio Dark。编辑器和集成终端首选 JetBrainsMono Nerd Font。

桌面菜单和 `code` 命令默认用原生 Wayland 启动 VS Code，通过 `text-input-v3` 接收输入法文字。

Nix IDE 使用 `nixd` 提供语言服务，并用 `nixfmt` 格式化 Nix 文件。Ruff 扩展使用配置安装的 `ruff` 检查 Python 代码，并作为 Python 的默认格式化器。配置还包含简体中文语言包、Python、direnv 和 OpenCode 扩展。

`mutableExtensionsDir = false` 让 Nix store 管理只读扩展目录。编辑器和扩展的更新检查均已关闭。新增或更新扩展通过 Nix 配置完成。

LaTeX Workshop 和编译设置由 [LaTeX](latex.md) 模块补充。

VS Code 1.144.0 的官方 Linux 包将 ripgrep 移到 `@vscode/ripgrep-universal/bin/linux-x64/rg`。兼容覆盖只在 VS Code 版本达到 1.144.0、平台为 x86_64-linux 且 Nixpkgs 配方仍引用旧路径时修正路径。上游配方修正后即可移除此覆盖。

## 配置位置

- [modules/development/vscode/vscode.home.nix](../../modules/development/vscode/vscode.home.nix)
- [modules/development/vscode/overlay.nix](../../modules/development/vscode/overlay.nix)：上述打包兼容覆盖。

[返回功能目录](_MOC_.md)
