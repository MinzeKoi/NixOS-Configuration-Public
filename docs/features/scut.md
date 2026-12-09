# 华工校园网认证

Web 登录服务处理校园 Wi-Fi 认证，学校原版 DrClient 处理台式机客户端认证。

适用设备：三台设备。

## 使用入口

三台设备都用 scut-portal 用户服务处理 Web 登录。服务在 NetworkManager 报告连接或联网状态变化时检查校园 Wi-Fi，并取网卡的第一个 IPv4 地址识别当前连接。需要认证时打开登录页。联网状态变为 `portal` 或 `limited` 时会清空连接缓存，以便认证过期后再次弹出登录页。教学区为 https://p.scut.edu.cn/，宿舍为 http://s.scut.edu.cn/，两种会话不能互相替代。

原版 DrClient 及认证后端提权入口仅台式机安装。校园网卡接通时，NetworkManager 会立即启动有线认证检查。需要认证时，系统在 Xvfb 虚拟屏幕里启动 DrClient，使用客户端已有的自动登录设置。挂起唤醒后会重新启动客户端和认证后端。45 秒定时器继续检查后续失联。有线出口连续检测失败时会自动重连，反复失败时会延长重试间隔。

校园网图标位于台式机主屏 Noctalia 开关组最右。左键或 `Mod+F5` 重连，中键查看状态和最近结果，右键停止后台认证并暂停本次开机的自动连接。重连或关闭正在执行时，重复操作会被忽略。重连或下次开机可重新启用。需要改账号时，从校园网面板点「打开原版客户端设置」，后台认证会暂停。修改完成后从托盘完整退出原版客户端，后台服务会按之前的开关状态恢复。也可在应用启动器搜索「华工校园网认证」打开同一个用户级面板。

有线联网状态取自绑定校园网口的 HTTP 探测。笔记本和 Surface 继续使用各自的 Web 认证。图形界面用普通用户运行，不执行原包 privillege.sh，不 sudo 启动界面。

个人配置保存在 `${XDG_DATA_HOME:-~/.local/share}/scut-drclient/`，程序与资源随部署更新，保留个人认证配置。后端通过 NixOS security.wrappers 获得所需权限。除 root 外，仅 `services.scutDrClient.user` 指定的用户可通过该入口启动认证后端。

## 与代理、DNS 的配合

Mihomo 对认证域名使用校园 DNS 10.6.6.6 / 10.5.5.5，排除 fake-ip，并对认证服务器排除 TUN；DIRECT 规则本身不能保证绕过 TUN。学校服务器地址变化时同步调整 route-exclude-address 和直连规则。

台式机曾因本地连接的 /8 路由对校园 DNS 直接 ARP 失败，使用两条 DNS /32 主机路由经实际网关解决。此设置存在本机 NetworkManager 连接中，不在 Nix 配置里；重建连接时按实际网关恢复，不能照搬另一台机器的地址。当前记录的接口为 enp4s0、连接名“有线连接 1”、网关 10.100.23.254。示例：

```bash
nmcli connection modify '有线连接 1' +ipv4.routes '10.6.6.6/32 10.100.23.254,10.5.5.5/32 10.100.23.254'
```

## 后端兼容修复

旧界面使用 XWayland，打包时修补 ELF interpreter/RPATH，无需全局 nix-ld 或安装 Qt 4。后端网卡枚举增加空指针检查，移除强行启用 eth0～eth9 的旧逻辑，网卡仍由 NetworkManager 管理。

保活补丁只在来源为当前认证服务器、源端口 61440、插件接受新在线确认且 802.1X 已登录时刷新主计时，真实失联保留原 60 秒超时。曾出现“认证成功后每数分钟主动注销”，不能仅凭路由直连就删除此修复。

二进制补丁校验完整原始 hash 与入口指令。更换学校 zip 时必须重新适配，不能把旧偏移用于新后端。升级后从托盘完整退出旧客户端再重开，关闭窗口可能只隐藏旧进程。

界面使用本地 UDP 2081，后端使用 2080 与认证 UDP 61440；重复界面会端口冲突。启动器用文件锁防并发，后端固定只读资源与环境，不能改为执行用户可写目录的脚本。

## 配置位置

- [modules/network/scut/scut-portal.home.nix](../../modules/network/scut/scut-portal.home.nix)
- [modules/network/scut/scut-drclient.nixos.nix](../../modules/network/scut/scut-drclient.nixos.nix)
- [modules/network/scut/scut-drclient.home.nix](../../modules/network/scut/scut-drclient.home.nix)
- [校园网功能目录](../../modules/network/scut/)
- [packages/scut-drclient/](../../packages/scut-drclient/)
- [modules/network/mihomo/config.yaml](../../modules/network/mihomo/config.yaml)

[返回功能目录](_MOC_.md)
