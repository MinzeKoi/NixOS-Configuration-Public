# OBS：录屏与直播

OBS Studio 负责屏幕录制与直播，音频捕获插件补充 PipeWire 支持。

适用设备：desktop-1、laptop-1。

台式机和笔记本启用，Surface 不安装该模块。niri 下使用 OBS 内置“屏幕捕获（PipeWire）”源，并保留 GNOME Portal。

不添加 wlrobs：既有记录中其 dmabuf 源在 niri 上因无效 Wayland proxy 崩溃。音频插件为 obs-pipewire-audio-capture。

## 配置位置

- [modules/apps/obs.nixos.nix](../../modules/apps/obs.nixos.nix)
- [modules/desktop/niri/niri.nixos.nix](../../modules/desktop/niri/niri.nixos.nix)

[返回功能目录](_MOC_.md)
