# SPlayer：音乐播放器

使用经典版 `splayer`，不安装 `splayer-next`。`nixpkgs-splayer` 固定在迁移到 `nixos-unstable` 前的 Nixpkgs 提交，仅供 SPlayer 使用。

适用设备：desktop-1、laptop-1、surface-1。

使用系统 Nixpkgs 的 Electron 构建原生模块并启动应用。Electron 和 Mesa 驱动需要兼容的 glibc，否则驱动加载失败，界面会退回软件渲染。构建时给 `better-sqlite3` 应用 V8 兼容补丁，包含 WiseLibs/better-sqlite3#1475 的改动，以及 V8 14.7 起的 API 名称调整。

启动器让 Electron 使用原生 Wayland，并开启 Wayland 输入法和 text-input-v3 协议。

## 配置位置

- [modules/apps/splayer/splayer.home.nix](../../modules/apps/splayer/splayer.home.nix)

[返回功能目录](_MOC_.md)
