# Fish：交互式 Shell

Fish 负责终端中的交互命令、语法高亮和自动建议。

适用设备：三台设备。

系统模块启用 Fish，Home Manager 模块管理用户配置，config.fish 设置命令配色并关闭默认问候语。Alacritty 快捷键显式运行 Fish。

登录 Shell 由账户配置决定。开发模块提供 direnv 的 Fish 集成。

- Starship 显示当前目录、Git 分支与状态、Nix shell，以及耗时至少两秒的命令。
- fzf 用 `Ctrl+R` 搜索历史，`Ctrl+T` 选择文件，`Alt+C` 切换目录。文件和目录由 `fd` 查找。
- 用 `z <关键词>` 跳到常用目录，或用 `zi` 交互选择。
- done 在后台终端的长命令结束时发桌面通知。autopair 补齐括号和引号，sponge 清理失败命令的历史记录。
- 在提示符输入 `nrs`、`gs`、`gd`、`gl`、`ll`、`la` 或 `cat` 后按空格，Fish 会展开对应命令。例如 `nrs` 展开为 `nh os switch`，`cat` 展开为 `bat --plain`。脚本继续调用原命令。

## 配置位置

- [modules/terminal/fish/fish.nixos.nix](../../modules/terminal/fish/fish.nixos.nix)
- [modules/terminal/fish/fish.home.nix](../../modules/terminal/fish/fish.home.nix)
- [modules/terminal/fish/config.fish](../../modules/terminal/fish/config.fish)

[返回功能目录](_MOC_.md)
