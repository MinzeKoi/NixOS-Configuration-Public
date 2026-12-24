# Obsidian：笔记应用

提供本地 Markdown 笔记与知识管理应用。

适用设备：三台设备。

使用主 nixpkgs 版本，随常规输入更新；没有专用旧 nixpkgs overlay。

桌面菜单和 `obsidian` 命令默认用原生 Wayland 启动 Obsidian，通过 `text-input-v3` 接收输入法文字。

`programs.obsidian.cli.enable = true` 开启 Obsidian CLI。先打开 Obsidian，再运行 `obsidian-cli`。支持 `format=json` 的命令可以返回结构化结果，例如 `obsidian-cli search query="会议记录" format=json`。另见 [Obsidian CLI 命令参考](https://help.obsidian.md/cli)。

升级到 1.13 及以后版本时，callout 的 --callout-color 需要完整 CSS 颜色，如 rgb(255, 0, 0) 或 #ff0000。旧主题裸 RGB 三元组会造成显示问题，应修正主题或自定义 CSS，而不是默认降级。

## 配置位置

- [modules/apps/obsidian.home.nix](../../modules/apps/obsidian.home.nix)

[返回功能目录](_MOC_.md)
