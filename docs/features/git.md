# Git 与 GitHub CLI

Git 管理版本，GitHub CLI 提供账号登录与 HTTPS 凭据助手。

适用设备：三台设备。

用户身份由 Git 模块声明。每台设备首次部署后，以普通用户运行：

```bash
gh auth login --hostname github.com --git-protocol https --web
```

浏览器授权后，若询问是否配置 Git 凭据，选 N，因为 Home Manager 已管理凭据助手。登录状态保存在本机，不随仓库分发；它与 Nix 下载使用的 GitHub token 独立。

在 Git 仓库里运行 `lazygit` 打开终端 Git 界面，可以查看差异、暂存文件和提交改动。在 Fish 中也可以用 `lg`。

## 命令行默认设置

- Delta 显示彩色差异。Git 直接显示中文文件名，并用 `histogram` 算法比较改动。
- 合并冲突使用 `zdiff3` 显示共同祖先。Git 会记住你解决过的冲突，遇到相同冲突时可以复用。
- `git pull` 默认用 rebase 整理本地提交。新分支首次运行 `git push` 时会自动设置远端跟踪分支。
- `git fetch` 清除远端已删除分支的本地跟踪记录。分支列表按最近提交时间排列。
- 全局忽略规则覆盖 Nix 的 `result` 和 `result-*`、`.direnv/`、LaTeX 中间文件、`.DS_Store` 和编辑器交换文件。

## 配置位置

- [modules/development/git.home.nix](../../modules/development/git.home.nix)
- [modules/development/lazygit.home.nix](../../modules/development/lazygit.home.nix)

[返回功能目录](_MOC_.md)
