# Tailscale：私有网络

三台设备开机都会启动 Tailscale，并按上次保存的连接状态恢复。上次手动断开后，开机仍保持断开。Tailscale 后台服务就绪后会设置本地操作员 `user`，桌面脚本可以直接连接和断开。

- 台式机的「后台服务」仅显示连接状态和详情。在台式机运行 `tailscale-control connect`，其他设备可按 `Mod+F7` 连接。尝试连接时会立即显示「正在连接...」，后台连接最多等待 6 秒。需要登录时，打开的终端会显示等待提示。收到登录链接后，在浏览器中打开它。
- 左键点击状态栏上的 Tailscale 图标可连接或断开，悬停可查看当前状态。高亮表示已连接，断开成功后会显示「已断开」。状态读取失败时，状态栏显示「服务不可用」。
- 在终端运行 `tailscale status` 也能查看连接状态。

## 配置位置

- [modules/network/tailscale.nixos.nix](../../modules/network/tailscale.nixos.nix)
- [modules/network/tailscale.home.nix](../../modules/network/tailscale.home.nix)

[返回功能目录](_MOC_.md)
