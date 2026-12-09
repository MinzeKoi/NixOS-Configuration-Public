# NixOS-Configuration-Public

面向多设备的 NixOS 配置（Flakes + Home Manager + Niri + Noctalia）。仓库包含 `desktop-1`、`laptop-1`、`surface-1` 三台设备的完整示例配置，通过显式清单复用功能模块，同时保留各自的硬件、显示器、挂载和专用软件设置。

> 本仓库为脱敏后的公开版本，已移除个人凭据、订阅链接、私有证书与默认全量免密 sudo 规则。使用前请先完成下方的「使用前必改项」。

## 目录结构

```text
flake.nix                        Flake 输入及版本分支
flake/outputs.nix                三台设备输出及 nixos 兼容别名的装配
flake/overlays.nix               包覆盖注册，实现跟随各功能模块
hosts/<设备>/configuration.nix   显式选择系统功能，保留本机硬件参数
hosts/<设备>/home.nix            显式选择用户功能，提供设备文件与参数
hosts/<设备>/                    硬件生成文件、Niri/Waypaper 原生配置
hosts/minimal-installation/      需配合本机硬件模块的最小安装配置
modules/core/                    引导、用户、Nix、nh 等系统基础
modules/hardware/                驱动、蓝牙、电源及冻结的 Surface 内核
modules/desktop/                 图形会话、Niri、Noctalia、外观、音频与存储
modules/input/                   Fcitx5、Rime 及词库配置
modules/network/                 网络管理、校时、Mihomo、Tailscale 和校园网
modules/terminal/                终端、Fish、Vim、Fastfetch 与命令行工具
modules/development/             Git、VS Code、OpenCode、LaTeX 等开发工具
modules/apps/                    常用桌面应用、小米互传、本地 AI 服务等
packages/                        独立打包（如 DrClient 校园网客户端）
scripts/update-inputs.sh         更新常规输入，排除内核专用输入
docs/features/_MOC_.md           功能说明总目录
```

## 使用前必改项

在首次构建与部署前，请按本机环境检查并修改以下内容：

1. **硬件配置与磁盘挂载**
   - 用本机 `nixos-generate-config` 生成的 `hardware-configuration.nix` 替换 `hosts/<设备>/hardware-configuration.nix`。
   - 核对或移除 `hosts/desktop-1/configuration.nix` 与 `hosts/laptop-1/configuration.nix` 中的 NTFS 分区 UUID、休眠分区 `boot.resumeDevice` 及 Windows UEFI `efiDeviceHandle`。
   - 若不使用 NVIDIA 或 Surface 补丁内核，按需从对应设备的 `imports` 中移除。
2. **系统用户名（默认占位 `user`）**
   - 如需改为自己的用户名，全局检查并替换 `user` / `/home/user`（涉及 `flake/outputs.nix`、`hosts/*/home.nix`、`hosts/*/waypaper.ini`、`modules/core/{users,nh}.nixos.nix`、`modules/desktop/storage.nixos.nix`、`modules/network/{mihomo/mihomo-control,tailscale}.nixos.nix`、`modules/apps/deeptutor.nixos.nix`、`modules/terminal/fastfetch/welcome.jsonc` 等）。
3. **Git 身份信息**
   - 在 `modules/development/git.home.nix` 中将 `user.name` 和 `user.email` 改为你自己的信息。
4. **代理与网络配置**
   - `modules/network/mihomo/config.yaml` 中的订阅地址为占位符，请替换为自己的代理订阅（若将配置维护在公开仓库，请勿把真实订阅提交到 Git，建议改为本地私有文件或使用 `agenix` / `sops-nix`）。
   - 如不在华南理工大学（SCUT）校园网环境，可从 `hosts/<设备>/{configuration,home}.nix` 移除 `modules/network/scut/*` 导入，并按需清理 `modules/network/mihomo/config.yaml` 中的校园网直连规则。
5. **可选凭据与本地材料**
   - **GitHub API 限流**：如需在 `nix flake update` / 构建时避免限流，可在 `modules/core/nix.nixos.nix` 或本地 `/etc/nix/nix.conf` / 命令行参数中提供自己的只读 `access-tokens`。
   - **小米互传发送端**：公开仓库不分发厂商提取的 TLS 证书，发送文件前请按 [小米互传文档](docs/features/mishare.md#证书准备) 使用 `mishare-import-certificate` 自行从手机 APK 提取导入。
   - **Firefox 书签与扩展**：`modules/apps/firefox/bookmarks.nix` 中的 `Server` 书签使用 Tailnet 占位域名；Violentmonkey 脚本数据需在扩展内自行导入。
6. **显示器与桌面参数**
   - 核对 `hosts/<设备>/niri.kdl` 中的输出接口名称（如 `DP-1`、`HDMI-A-1`、`eDP-1`）、分辨率与缩放，以及 `hosts/<设备>/home.nix` 中的 `desktop.noctalia.mainOutput`。

## 功能选择与设备参数

每台设备分别在 `hosts/<设备>/configuration.nix` 与 `home.nix` 中维护完整的显式导入清单。系统入口使用 `<功能>.nixos.nix`，用户入口使用 `<功能>.home.nix`；没有共用 profiles 或自动扫描导入。增加或移除功能时，直接修改对应设备的清单即可。

设备文件与参数由 Home Manager 入口传入，例如：

```nix
# hosts/laptop-1/home.nix 中的设备参数
desktop = {
	niri.configFile = ./niri.kdl;
	noctalia.mainOutput = "eDP-1";
	wallpaper.configFile = ./waypaper.ini;
	idle.suspendTimeout = 1200;
};
```

三台设备都使用 Niri + Noctalia：台式机显式配置主副屏，Surface 提供紧凑状态栏、高 DPI 输入法设置和默认开启的空闲抑制器，笔记本提供 NVIDIA 指标采集命令。`appearance` 保存桌面深浅模式并通过资源接口协调组件配色，Noctalia 同步深浅模式并将当前配色提供给 Niri 聚焦边框。

## 部署与更新

克隆仓库到本地（默认 `nh` 路径为 `~/Projects/NixOS-Configuration-Public`，可在 `modules/core/nh.nixos.nix` 调整）：

```bash
# 部署台式机（nixos 是 desktop-1 的兼容别名，不会自动识别当前设备）
nh os switch ~/Projects/NixOS-Configuration-Public#nixos

# 部署笔记本或 Surface
nh os switch ~/Projects/NixOS-Configuration-Public -H laptop-1
nh os switch ~/Projects/NixOS-Configuration-Public -H surface-1
```

也可以直接使用原生命令：

```bash
sudo nixos-rebuild switch --flake ~/Projects/NixOS-Configuration-Public#desktop-1
```

常规输入更新使用 `./scripts/update-inputs.sh`（自动排除冻结的 `nixpkgs-kernel`）；单独更新桌面应用使用 `nix flake update codex-desktop-linux`。旧 generation 清理可执行 `nh clean all` 与 `nix store optimise`，系统也默认启用了每周自动清理任务。

新增 Nix 文件必须加入 Git 跟踪，Git flake 才能读取（暂不提交时可用 `git add --intent-to-add <新文件>`）。系统与用户 `stateVersion` 保持 `25.11`。

## 功能说明

从 [系统功能目录 MOC](docs/features/_MOC_.md) 查阅各组件职责、快捷键、配置位置、设备差异与维护说明。
