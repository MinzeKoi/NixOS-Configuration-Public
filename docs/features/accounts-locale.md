# 用户、区域与虚拟化状态

配置登录用户、权限组、中文区域及时区，并保留当前虚拟化选择。

适用设备：三台设备。

系统用户默认占位为 `user`，用户目录 `/home/user`（实际使用时请按需替换为本机用户名）。各设备 Home Manager 入口显式声明用户信息；系统用户模块负责普通用户与附加组。

默认不配置全局全量免密 sudo（仅由代理或校园网等功能模块按最小权限授权必需命令）。

默认区域 zh_CN.UTF-8，时区 Asia/Shanghai。RTC 使用本地时间以兼容 Windows，区域模块在 initrd 中加载 `rtc_cmos`。

PipeWire 通过 logind 为活动会话授予音频设备访问权限。

desktop-1 启用 Docker 并安装 Compose。Docker 启用时才把 `user` 加入具有高权限的 `docker` 组。Docker 每周清理未使用的资源，默认保留数据卷。新建容器默认使用 `json-file` 日志，每个容器最多保留 3 个日志文件，每个文件达到 10 MB 时轮转。`live-restore` 让容器在 Docker daemon 暂时停机时继续运行。

从本仓库应用台式机配置：`nh os switch ~/Projects/NixOS-Configuration-Public#nixos`。容器登录凭据及运行数据独立维护，不写入系统配置仓库。

## 配置位置

- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)：台式机系统功能选择。
- [modules/core/users.nixos.nix](../../modules/core/users.nixos.nix)
- [modules/core/locale.nixos.nix](../../modules/core/locale.nixos.nix)
- [modules/core/virtualisation.nixos.nix](../../modules/core/virtualisation.nixos.nix)

[返回功能目录](_MOC_.md)
