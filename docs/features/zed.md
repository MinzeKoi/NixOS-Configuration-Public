# Zed 代码编辑器

三台设备通过 Home Manager 的 `programs.zed-editor` 安装和配置 Zed。在应用启动器中搜索 Zed，或在终端运行 `zeditor .` 打开当前目录。

配置默认开启 Vim 模式和光标移动动画，界面字号为 16，编辑区字号为 15。主题跟随系统，在 One Light 和 One Dark 之间切换。Zed 自动安装 `nix`、`toml`、`fish` 和 `kdl` 扩展，并提供 `nixd`。

在 Zed 的 Agent 面板新建对话时，可通过 ACP 选择 Codex、Google Antigravity 或 OpenCode。Zed 分别运行 `codex-acp`、Nixpkgs 提供的 Google 官方 ACP 程序和 `opencode acp`。

选择 **Google Antigravity** 后，如果 Zed 提示登录，请按提示在浏览器登录 Google 账号。三台设备都可以在 Zed 中使用此入口。

Home Manager 同时把 [QMD](qmd.md) 注册到 Zed 的 MCP 配置，供 Zed 查询本机笔记索引。

`mutableUserSettings = true` 保持设置文件可写。Home Manager 在激活时把声明的设置合并到现有配置，其他个人设置保留。

配置入口为 [zed.home.nix](../../modules/development/zed.home.nix)。

[返回功能目录](_MOC_.md)
