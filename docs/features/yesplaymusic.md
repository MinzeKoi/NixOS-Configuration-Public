# YesPlayMusic：桌面音乐播放器

使用上游官方发布的 YesPlayMusic 3.2.0 Linux x64 预编译包（Go + MyGo 原生界面，支持插件系统）。

适用设备：desktop-1、laptop-1、surface-1。

## 运行依赖与打包说明

- 二进制通过 `dlopen` 按需加载动态库；对 Go 预编译二进制使用 `patchelf --set-rpath` 会导致启动段错误，因此仅修改解释器，并通过 `wrapGAppsHook4` 的 `gappsWrapperArgs` 注入 `LD_LIBRARY_PATH`（包含 `gtk4`、`gtk4-layer-shell`、`mpv-unwrapped`（`libmpv.so.2`）、`webkitgtk_6_0`（插件网页登录）、`libsoup_3`、`libsecret`、`vulkan-loader`、`libx11` 等运行时库）。
- 使用 `wrapGAppsHook4` 包装启动器，补齐 `glib-networking`、`gsettings-desktop-schemas`、图标主题与 GIO 模块环境。

## 声明式插件

- 通过 `xdg.configFile."YesPlayMusic-go/plugins/netease"` 声明式挂载 [lymzzyh/ypm-plugin-netease](https://github.com/lymzzyh/ypm-plugin-netease)（`v1.3.2`）。
- YesPlayMusic 启动时会扫描 `plugins/` 下的目录与符号链接，运行时数据存放在独立的 `plugin-data/netease`。该插件仅声明网易云域名网络权限，无需额外授权 `spawn` 或 `player.control`。

## 配置位置

- [modules/apps/yesplaymusic.home.nix](../../modules/apps/yesplaymusic.home.nix)

[返回功能目录](_MOC_.md)
