# 微信

提供微信通讯。

适用设备：三台设备。

Home Manager 安装锁定版本 nixpkgs 中的 `pkgs.wechat`。该软件包在 Wayland 会话中自动使用原生 Wayland，启用 Qt 高分屏缩放，并修补小程序运行组件 `WeChatAppEx` 的依赖。

系统模块通过 `system.extraDependencies` 保留 `pkgs.wechat.src` 对应的安装包，避免垃圾回收后重复下载。

## 配置位置

- [modules/apps/wechat/wechat.home.nix](../../modules/apps/wechat/wechat.home.nix)
- [modules/apps/wechat/wechat.nixos.nix](../../modules/apps/wechat/wechat.nixos.nix)

[返回功能目录](_MOC_.md)
