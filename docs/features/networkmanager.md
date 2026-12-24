# NetworkManager：网络连接

NetworkManager 管理有线网络、Wi-Fi 与连接配置。

适用设备：三台设备。

日常 Wi-Fi 连接从 Noctalia 控制中心管理。会话关闭 `nm-applet` 托盘的自动启动。需要编辑连接配置时，可运行 `nm-connection-editor`。系统通过明文 HTTP generate_204 探测联网状态，以识别 Captive Portal 认证重定向；该域名在代理中配套直连和真实 DNS。

系统启动时跳过 `NetworkManager-wait-online.service`。NetworkManager 继续在后台连接网络。

当前三台设备的系统 hostName 都为 nixos，与 flake 设备标识不同。主机命名保持现有行为。

防火墙当前关闭：未适配 Mihomo TUN 入站及反向路径过滤前开启曾导致代理启动后断网。以后调整必须同时考虑代理路由；不能把网络模块中的关闭配置当作无用项删除。

## 配置位置

- [modules/network/networkmanager.nixos.nix](../../modules/network/networkmanager.nixos.nix)
- [modules/network/networkmanager.home.nix](../../modules/network/networkmanager.home.nix)

[返回功能目录](_MOC_.md)
