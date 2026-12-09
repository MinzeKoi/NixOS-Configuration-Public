# Codex 微信

台式机默认关闭微信 Codex。将 [台式机的用户配置](../../hosts/desktop-1/home.nix) 中的 `services.codex-weixin.enable` 改为 `true` 并应用后，可按 `Mod+Alt+F3` 或用「后台服务」面板手动启停。运行后可在 [本机管理页](http://127.0.0.1:8787/) 管理微信账号和联系人。

桥接使用独立的 Bubblewrap 文件系统视图。Codex 只能在空的只读 `/work` 中工作，内层沙盒隔离微信账号文件。只授权已核实的微信联系人。

用户模块固定使用 `~/.local/lib/codex-weixin/0.3.8/node_modules` 下的运行时。微信和 Codex 登录状态分别保存在 `~/.local/state/codex-weixin/` 的 `bridge` 与 `codex-home`，由用户私有目录保护。服务重启时使用这两份独立状态。

[返回功能目录](_MOC_.md)
