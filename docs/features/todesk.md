# ToDesk

提供远程桌面服务，支持按需启停以降低电池待机与日常功耗。

适用设备：surface-1。

当前仅 Surface 启用 `services.todesk.enable`，与 OpenSSH 的远程终端用途分开。模块选项 `apps.todesk.autoStart` 默认为 `false`，不在开机时常驻运行 `todeskd.service`，并仅为当前用户配置针对 `todeskd.service` 的免密 `start`/`stop` 提权规则，供 [Noctalia](noctalia.md) 的「后台服务」面板或 `Mod+Alt+F4` 按需启停。

## 配置位置

- [modules/apps/todesk.nixos.nix](../../modules/apps/todesk.nixos.nix)
- [modules/desktop/noctalia/controls.nix](../../modules/desktop/noctalia/controls.nix)
- [hosts/surface-1/configuration.nix](../../hosts/surface-1/configuration.nix)

[返回功能目录](_MOC_.md)
