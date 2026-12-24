# Google Antigravity

台式机和 Surface 通过 Home Manager 安装 Antigravity。模块优先使用 `pkgs.antigravity-hub`，缺少 Hub 时使用 `pkgs.antigravity-ide`。

按 `Win+D` 搜索 **Antigravity**，也可在终端运行 `antigravity`。两个入口都用原生 Wayland 启动应用，通过 `text-input-v3` 接收输入法文字。

启动参数包含 `--remote-debugging-port=0 --remote-debugging-address=127.0.0.1`，供 agy-capsule 插件通过本机 DevTools 端口注入底栏胶囊。端口随机分配且只监听回环地址，但本机任意进程都能借此控制 Antigravity 窗口；不再使用该插件时可删除这两个参数。参数写入包装器，从任一入口启动都会生效，无需修改快捷方式。

Surface 的 Niri 会话默认启用 GNOME Keyring。启用时，Antigravity 通过 `--password-store=gnome-libsecret` 使用它提供的 Secret Service。

三台设备也可以在 Zed 的 Agent 面板中使用 Google Antigravity。登录入口见 [Zed 功能说明](zed.md)。

## 配置位置

- [用户模块](../../modules/development/antigravity.home.nix)
- [台式机用户入口](../../hosts/desktop-1/home.nix)
- [Surface 用户入口](../../hosts/surface-1/home.nix)

[返回功能目录](_MOC_.md)
