# 文件与移动存储

Nautilus 提供文件界面，GVfs 支持回收站等文件访问，udisks2 与 udiskie 提供移动存储管理。

适用设备：三台设备。

系统层启用 GVfs、udisks2，用 tmpfiles 为用户回收站创建权限 0700 的 `files` 和 `info` 目录，并安装 `exfatprogs` 与 `dosfstools`，用于格式化和检查 exFAT 与 FAT 文件系统。

udiskie 在用户会话中自动挂载移动存储并发送通知，有可操作的设备时显示托盘图标。托盘的文件浏览操作使用 Nautilus。

Nautilus 使用 FFmpeg 生成视频缩略图。系统提供 GStreamer 视频解码插件和 Sushi，选中文件后按空格即可预览。Nautilus 和 GTK 3、GTK 4 文件选择器默认把目录排在文件前面。

Nautilus 配有 Alacritty 终端扩展与 nautilus-python 加载器。小米互传在此加载器上提供文件右键菜单。首次部署扩展后需关闭并重开 Nautilus。

`Mod+E` 打开 Nautilus。File Roller 是独立归档工具，见[归档管理](file-roller.md)。

## 配置位置

- [modules/desktop/storage.nixos.nix](../../modules/desktop/storage.nixos.nix)
- [modules/desktop/storage/udiskie.home.nix](../../modules/desktop/storage/udiskie.home.nix)
- [modules/apps/nautilus/nautilus.nixos.nix](../../modules/apps/nautilus/nautilus.nixos.nix)
- [modules/apps/nautilus/nautilus.home.nix](../../modules/apps/nautilus/nautilus.home.nix)

[返回功能目录](_MOC_.md)
