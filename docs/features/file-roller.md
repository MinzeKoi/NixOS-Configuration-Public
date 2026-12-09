# File Roller

提供图形压缩包查看与解压操作。

适用设备：三台设备。

与 Nautilus 文件管理配合使用。模块同时安装 `7zz`、`unrar`、`unzip` 和 `unar`，供 File Roller 处理 7z、RAR、ZIP 等归档格式。

Home Manager 将 ZIP、7z、RAR、TAR 和常见压缩 TAR 文件默认交给 File Roller。各应用模块的默认关联共同生成 `~/.config/mimeapps.list`，并在 `~/.local/share/applications/mimeapps.list` 提供兼容入口。首次接管前，请备份这两个路径上已有的普通文件。

## 配置位置

- [modules/apps/file-roller.home.nix](../../modules/apps/file-roller.home.nix)

[返回功能目录](_MOC_.md)
