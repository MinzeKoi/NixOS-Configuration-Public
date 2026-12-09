# direnv 与 nix-direnv

进入项目目录时按项目声明加载开发环境。

适用设备：三台设备。

启用 Bash 和 Fish 集成，以及 nix-direnv 缓存。Home Manager 启用 Bash 以安装 direnv 钩子。静默模式关闭 direnv 的日常日志。

项目的 `.envrc` 决定加载哪些工具和依赖。使用 direnv 布局目录的缓存集中存放在 `$XDG_CACHE_HOME/direnv/layouts/`。如果未设置 `XDG_CACHE_HOME`，则使用 `~/.cache/direnv/layouts/`。每个项目按绝对路径计算 SHA-256，因此同名项目也有各自的目录。已有的项目内 `.direnv/` 缓存可以在确认新环境正常后手动清理。

## 配置位置

- [modules/development/direnv.home.nix](../../modules/development/direnv.home.nix)

[返回功能目录](_MOC_.md)
