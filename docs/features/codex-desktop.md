# ChatGPT／Codex 桌面应用

通过 codex-desktop-linux 社区打包与 Home Manager 模块提供桌面应用。

适用设备：三台设备。

三台设备均显式选择应用模块。该模块导入上游 Home Manager 支持，并声明托盘用量、编辑器文件链接等 linuxFeatures。

input 刻意不 follows 主 nixpkgs，使上游锁定输入对应的二进制缓存能够命中；缓存配置在 Nix 系统模块。应用与 nixpkgs chatgpt 包共享 ~/.codex profile，当前用此应用替代后者，不同时运行。

应用专用 ~/.config/codex-desktop/electron-flags.conf 设置原生 Wayland、IME 与 text-input-v3，避免 XWayland 候选窗口闪烁和快速输入漏字。改 flags 无需重打包，但须从托盘完整退出再重开；仅关窗口不生效。改 linuxFeatures 会触发包重建。

单独更新入口为 `nix flake update codex-desktop-linux`，之后可由获授权的 bot 按当前任务范围重建并应用，操作边界见仓库 AGENTS.md。

## 配置位置

- [modules/apps/codex-desktop.home.nix](../../modules/apps/codex-desktop.home.nix)
- [flake.nix](../../flake.nix)

[返回功能目录](_MOC_.md)
