# Mihomo：代理与分流

Mihomo 通过 TUN 和本地代理端口提供网络代理、DNS 与分流。

适用设备：三台设备。

服务使用仓库中的 YAML，管理界面为 metacubexd，mixed-port 为 127.0.0.1:7890。仓库中的 `config.yaml` 仅提供占位订阅地址与 `Proxy` 策略组名称，实际使用时请在本地填入自己的订阅链接（勿将真实订阅提交到公开仓库）。

Mihomo 重启后会恢复选中的代理和 Fake IP 映射。自动选择每 600 秒测速，延迟差在 50 毫秒以内时保留当前节点。故障转移每 300 秒检查一次。两个分组都启用了按需检查。

Mihomo 运行时，按 `Mod+D` 搜索「MetaCube」，在新的 Firefox 窗口打开管理页。台式机和 Surface 也可以在「后台服务」面板的 Mihomo 一行点击「打开 MetaCube」。

台式机按 `Mod+Alt+F1` 切换，Surface 和笔记本按 `Mod+F1`。台式机与 Surface 也可通过「后台服务」切换，笔记本使用独立状态栏入口。

快捷键和状态栏共用 `~/.config/niri/scripts/toggle-mihomo.sh`，由 Home Manager 部署。切换期间忽略重复触发。启动或停止失败时会弹出桌面通知。sudo 授权仅限启动和停止 `mihomo.service`。`--status` 输出状态栏使用的 JSON，可在切换期间查询。

nix-daemon 随系统流量由 TUN 分流，关闭 Mihomo 后走系统网络。

NTP 域名和校园认证域名需要真实 DNS、直连规则；校园认证服务器还需排除 TUN，仅命中 DIRECT 仍可能经过 TUN。校园 DNS 本身不整体排除 TUN。代理侧使用 Cloudflare 和 Google 的 DNS over HTTPS，直连出口使用国内 DNS，认证域名通过 nameserver-policy 查询学校 DNS。

Mihomo 为 `tailscale.com` 域名返回真实地址。Tailscale 后台服务绕过 TUN 连接登录服务器和中继，无法使用 Mihomo 的 Fake IP。

修改时同时阅读[网络连接](networkmanager.md)、[校时](time.md)和[校园网](scut.md)，保留当前配套规则。

## 配置位置

- [modules/network/mihomo/mihomo.nixos.nix](../../modules/network/mihomo/mihomo.nixos.nix)
- [modules/network/mihomo/mihomo-control.nixos.nix](../../modules/network/mihomo/mihomo-control.nixos.nix)
- [modules/network/mihomo/mihomo.home.nix](../../modules/network/mihomo/mihomo.home.nix)
- [modules/network/mihomo/toggle-mihomo.sh](../../modules/network/mihomo/toggle-mihomo.sh)
- [modules/network/mihomo/config.yaml](../../modules/network/mihomo/config.yaml)

[返回功能目录](_MOC_.md)
