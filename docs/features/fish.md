# Fish：交互式 Shell

Fish 负责终端中的交互命令、语法高亮和自动建议。

适用设备：三台设备。

系统模块启用 Fish，Home Manager 模块管理用户配置，config.fish 设置命令配色并关闭默认问候语。`Mod+T` 在 Ghostty 中打开 Fish。

登录 Shell 由账户配置决定。开发模块提供 direnv 的 Fish 集成。

- Starship 显示当前目录、Git 分支与状态、Nix shell，以及耗时至少两秒的命令。
- Atuin 用 `Ctrl+R` 模糊搜索本机各目录的命令历史。按 `Enter` 执行选中的命令。上方向键仍由 Fish 处理。历史保存在本地，自动同步关闭。
- fzf 用 `Ctrl+T` 选择文件，`Alt+C` 切换目录。文件和目录由 `fd` 查找。
- 用 `z <关键词>` 跳到常用目录，或用 `zi` 交互选择。
- done 在后台终端的长命令结束时发桌面通知。autopair 补齐括号和引号，sponge 清理失败命令的历史记录。
- 在提示符输入 `nrs`、`nhs`、`gs`、`gd`、`gl`、`ll`、`la` 或 `cat` 后按空格，Fish 会展开对应命令（`nrs` → `nh os switch`，`nhs` → `nh home switch`，`cat` → `bat --plain`）。脚本继续调用原命令。
- 已关闭用户级 man 缓存（`programs.man.generateCaches`）与按手册生成 Fish 补全（`programs.fish.generateCompletions`），避免每次切换重算；Fish 内置补全不受影响。

## 配置位置

- [modules/terminal/fish/fish.nixos.nix](../../modules/terminal/fish/fish.nixos.nix)
- [modules/terminal/fish/fish.home.nix](../../modules/terminal/fish/fish.home.nix)
- [modules/terminal/fish/config.fish](../../modules/terminal/fish/config.fish)
- [Atuin 用户模块](../../modules/terminal/atuin.home.nix)

[返回功能目录](_MOC_.md)
