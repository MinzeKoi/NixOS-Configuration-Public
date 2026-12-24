# Tailscale：私有网络

台式机和笔记本（`network.tailscale.autoStart = true`）开机自动启动 `tailscaled.service`，并按上次保存的连接状态恢复；Surface 将 `network.tailscale.autoStart` 设为 `false`，开机默认不启动后台守护进程，以减少待机唤醒与无线耗电。Tailscale 后台服务就绪后会设置本地操作员 `user`，桌面脚本可以直接连接和断开。

- 台式机的「后台服务」仅显示连接状态和详情；Surface 的「后台服务」还提供启动和停止按钮，并在按需模式下配置针对 `tailscaled.service` 的免密 `start`/`stop` 提权规则。
- 在台式机运行 `tailscale-control connect`，其他设备可按 `Mod+F7` 连接。Surface 处于服务停止状态时，`tailscale-control connect` / `toggle` 会先拉起 `tailscaled.service` 再连接；使用 `tailscale-control toggle` 断开时也会同步停止守护进程。尝试连接时会立即显示「正在连接...」，后台连接最多等待 6 秒。需要登录时，Ghostty 会打开登录窗口并显示等待提示。收到登录链接后，在浏览器中打开它。
- 左键点击状态栏上的 Tailscale 图标可连接或断开，悬停可查看当前状态。高亮表示已连接，断开成功后会显示「已断开」。状态读取失败时，状态栏显示「服务不可用」；按需模式下服务未启动时显示「服务已停止」。
- 在终端运行 `tailscale status` 也能查看连接状态。

## 配置位置

- [modules/network/tailscale.nixos.nix](../../modules/network/tailscale.nixos.nix)
- [modules/network/tailscale.home.nix](../../modules/network/tailscale.home.nix)
- [hosts/surface-1/configuration.nix](../../hosts/surface-1/configuration.nix)

[返回功能目录](_MOC_.md)
