# Google Antigravity

Surface 通过 Home Manager 安装 Antigravity。锁定的 Nixpkgs 提供 `pkgs.antigravity`。如果 Nixpkgs 提供 `pkgs.antigravity-hub`，配置会优先使用 Hub。

按 `Win+D` 搜索 **Antigravity**，也可在终端运行 `antigravity`。两个入口都用原生 Wayland 启动应用，通过 `text-input-v3` 接收输入法文字。

Surface 的 Niri 会话默认启用 GNOME Keyring。启用时，Antigravity 通过 `--password-store=gnome-libsecret` 使用它提供的 Secret Service。

## 配置位置

- [用户模块](../../modules/development/antigravity.home.nix)
- [Surface 用户入口](../../hosts/surface-1/home.nix)

[返回功能目录](_MOC_.md)
