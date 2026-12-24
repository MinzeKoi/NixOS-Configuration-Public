# Mihomo：代理与分流

Mihomo 通过 TUN 和本地代理端口提供网络代理、DNS 与分流。

适用设备：三台设备。

服务使用仓库中的 YAML，管理界面为 metacubexd，mixed-port 为 127.0.0.1:7890。代理数据按用户选择保留在配置中，文档不复制订阅或凭据。

Mihomo 重启后会恢复选中的代理和 Fake IP 映射。自动选择每 600 秒测速，延迟差在 50 毫秒以内时保留当前节点。故障转移每 300 秒检查一次。

Mihomo 运行时，按 `Mod+D` 搜索「MetaCube」，在新的 Firefox 窗口打开管理页。三台设备也可以在「后台服务」面板的 Mihomo 一行点击「打开 MetaCube」。

台式机另通过 `mihomo-serve.service` 将 `127.0.0.1:9090` 仅向 Tailscale 私网转发（`http://nixos.<your-tailnet>.ts.net:9090/ui/`），`config.yaml` 仍仅监听回环地址；该服务跟随 `mihomo.service` 启停，停止时自动撤回 9090 映射。

三台设备均按 `Mod+Alt+F1` 或通过「后台服务」面板切换。

快捷键和状态栏共用 `~/.config/niri/scripts/toggle-mihomo.sh`，由 Home Manager 部署。切换期间忽略重复触发。启动或停止失败时会弹出桌面通知。sudo 授权仅限启动和停止 `mihomo.service`。`--status` 输出状态栏使用的 JSON，可在切换期间查询。

nix-daemon 随系统流量由 TUN 分流，关闭 Mihomo 后走系统网络。

NTP 域名和联网探测域名需要真实 DNS、直连规则；如需让特定内网或认证服务器绕过 TUN，请在 `tun.route-exclude-address` 中显式排除，仅命中 DIRECT 仍可能经过 TUN。代理侧使用 Cloudflare 和 Google 的 DNS over HTTPS，直连出口使用国内 DNS。`mihomo.nixos.nix` 同时开启 `net.ipv4.ip_forward = 1`，让 `Meta` TUN 接口能将回包转发给 NetworkManager `shared` 热点客户端。

Mihomo 为 `tailscale.com` 域名返回真实地址。Tailscale 后台服务绕过 TUN 连接登录服务器和中继，无法使用 Mihomo 的 Fake IP。

修改时同时阅读[网络连接](networkmanager.md)和[校时](time.md)，保留当前配套规则。

## 配置位置

- [modules/network/mihomo/mihomo.nixos.nix](../../modules/network/mihomo/mihomo.nixos.nix)
- [modules/network/mihomo/mihomo-control.nixos.nix](../../modules/network/mihomo/mihomo-control.nixos.nix)
- [modules/network/mihomo/mihomo-tailscale-serve.nixos.nix](../../modules/network/mihomo/mihomo-tailscale-serve.nixos.nix)
- [modules/network/mihomo/mihomo.home.nix](../../modules/network/mihomo/mihomo.home.nix)
- [modules/network/mihomo/toggle-mihomo.sh](../../modules/network/mihomo/toggle-mihomo.sh)
- [modules/network/mihomo/config.yaml](../../modules/network/mihomo/config.yaml)

[返回功能目录](_MOC_.md)
