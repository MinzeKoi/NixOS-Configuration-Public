# 文件与移动存储

Arke 提供文件界面与全盘索引，GVfs 支持回收站等文件访问，udisks2 与 udiskie 提供移动存储管理。

适用设备：三台设备。

系统层启用 GVfs、udisks2，用 tmpfiles 为用户回收站创建权限 0700 的 `files` 和 `info` 目录，并安装 `exfatprogs` 与 `dosfstools`，用于格式化和检查 exFAT 与 FAT 文件系统。

udiskie 在用户会话中自动挂载移动存储并发送通知，有可操作的设备时显示托盘图标。托盘的文件浏览操作使用 Arke。

Arke 通过官方 [Koimsurai/arke-packages](https://github.com/Koimsurai/arke-packages) flake 提供（Linux 目前为预览阶段，跟踪 RC 通道）。系统层同时启用 `programs.arke.searchService`，通过 `arke-indexd`（fanotify，内存上限 1G）维持全盘搜索索引实时更新。

用户层保留 `ffmpegthumbnailer` 供共享缩略图缓存生成视频缩略图；Quick Look 的 GStreamer 插件已由上游打包注入 `arke-video-host`。Home Manager 声明式将 `inode/directory` 与 `x-directory/normal` 关联至 `io.github.koimsurai.Arke.desktop`，并通过带 Arke 识别标记与 `SystemdService=arke-file-manager.service` 的 `org.freedesktop.FileManager1` D-Bus 激活文件配合用户服务接管“在文件夹中显示”；同时在会话与 systemd 用户环境中设置 `ARKE_NO_FOLDER_HANDLER=1` 避免 Arke 尝试改写只读的 `mimeapps.list`。在当前目录打开终端由 Ghostty 模块提供的 `xdg-terminal-exec` 包装脚本承接（将 `--dir=` 转发为 `ghostty --working-directory=`，且 Ghostty 默认启动 Fish）。GTK 3、GTK 4 文件选择器继续默认把目录排在文件前面。

`Mod+E` 打开 Arke，Noctalia 磁盘指标左键打开 `arke /`。`niri` 的 `useNautilus` 已关闭，不再引入 Nautilus 或 `sushi`、`nautilus-open-any-terminal`。File Roller 作为独立归档工具由 [file-roller.home.nix](../../modules/apps/file-roller.home.nix) 管理。

## 配置位置

- [modules/desktop/storage.nixos.nix](../../modules/desktop/storage.nixos.nix)
- [modules/desktop/storage/udiskie.home.nix](../../modules/desktop/storage/udiskie.home.nix)
- [modules/apps/arke/arke.nixos.nix](../../modules/apps/arke/arke.nixos.nix)
- [modules/apps/arke/arke.home.nix](../../modules/apps/arke/arke.home.nix)

[返回功能目录](_MOC_.md)
