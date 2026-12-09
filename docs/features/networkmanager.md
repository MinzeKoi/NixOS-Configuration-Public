# NetworkManager：网络连接

NetworkManager 管理有线、Wi-Fi 与连接配置，托盘小程序提供图形入口。

适用设备：三台设备。

使用 networkmanagerapplet 托盘管理网络。系统通过明文 HTTP generate_204 探测联网状态，以识别校园网认证重定向；该域名在代理中配套直连和真实 DNS。

系统启动时跳过 `NetworkManager-wait-online.service`。NetworkManager 继续在后台连接网络。

当前三台设备的系统 hostName 都为 nixos，与 flake 设备标识不同。主机命名保持现有行为。

防火墙当前关闭：未适配 Mihomo TUN 入站及反向路径过滤前开启曾导致代理启动后断网。以后调整必须同时考虑代理路由；不能把网络模块中的关闭配置当作无用项删除。

校园网特殊 DNS 主机路由属于机器本地 NetworkManager 连接状态，见[校园网](scut.md)，不会仅因仓库同步而自动出现。

## 配置位置

- [modules/network/networkmanager.nixos.nix](../../modules/network/networkmanager.nixos.nix)
- [modules/network/networkmanager.home.nix](../../modules/network/networkmanager.home.nix)

[返回功能目录](_MOC_.md)
