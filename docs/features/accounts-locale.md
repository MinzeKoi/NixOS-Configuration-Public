# 用户、区域与虚拟化状态

配置登录用户、权限组、中文区域及时区，并保留当前虚拟化选择。

适用设备：三台设备。

系统用户为 `user`，用户目录 `/home/user`（使用前可按 README 替换为自己的用户名）。各设备 Home Manager 入口显式声明用户信息；系统用户模块负责普通用户与附加组。

公开版本已移除台式机的全量免密 sudo 规则；如需为本机维护配置 sudo 免密，请自行在对应设备的 `configuration.nix` 中按最小权限原则添加 `security.sudo.extraRules`。

默认区域 zh_CN.UTF-8，时区 Asia/Shanghai。RTC 使用本地时间以兼容 Windows，区域模块在 initrd 中加载 `rtc_cmos`。

PipeWire 通过 logind 为活动会话授予音频设备访问权限。

desktop-1 当前暂停启用 Docker，虚拟化模块仍保留。恢复时将设备入口的 `virtualisation.docker.enable` 设为 `true`，由模块启动 Docker 并安装 Compose。Docker 启用时才把 `user` 加入具有高权限的 `docker` 组。Docker 每周清理未使用的资源，默认保留数据卷。新建容器默认使用 `json-file` 日志，每个容器最多保留 3 个日志文件，每个文件达到 10 MB 时轮转。`live-restore` 让容器在 Docker daemon 暂时停机时继续运行。

微信试用容器及其数据独立维护。台式机也暂停启用本地模型聊天，恢复步骤见对应功能页。 [本地模型聊天](qwen-roleplay.md)

## 配置位置

- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)：台式机设备功能选择与分区挂载。
- [modules/core/users.nixos.nix](../../modules/core/users.nixos.nix)
- [modules/core/locale.nixos.nix](../../modules/core/locale.nixos.nix)
- [modules/core/virtualisation.nixos.nix](../../modules/core/virtualisation.nixos.nix)

[返回功能目录](_MOC_.md)
