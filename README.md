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

## 交给 AI Agent 使用

如果你打算把本仓库直接交给 AI 编程助手（如 Claude Code、Codex、OpenCode、Cursor、Antigravity 等）来帮你迁移配置、借鉴某个模块或做日常改造，推荐先将本仓库克隆到本地，或直接向 Agent 提供仓库地址。

本仓库已内置面向 Agent 的说明文档，让它先读这两份入口文件即可少走弯路：

- [AGENTS.md](AGENTS.md)：仓库结构约定、模块拆分原则与脱敏维护边界。
- [docs/features/_MOC_.md](docs/features/_MOC_.md)：全量功能索引目录，便于 Agent 按需定位对应模块，无需通读整个仓库。

按你的使用目的，可以直接复制下面的提示词模板并替换 `[]` 中的内容：

### 1. 整套迁移到自己的机器（以本仓库为模板）

```text
请参考 NixOS 配置仓库 https://github.com/MinzeKoi/NixOS-Configuration-Public，帮我基于它适配一套适合我自己机器的配置。

先阅读该仓库的 README.md、AGENTS.md 和 docs/features/_MOC_.md，不要急着修改文件。

我的个人偏好：
- 目标主机名与用户名：[主机名] / [用户名]
- Git 信息：[你的名字] <[你的邮箱]>
- 明确想要/不需要的功能：[例如：保留 Niri + Noctalia 和 Fcitx5 Rime；移除华工校园网 scut、Surface 内核、NVIDIA、本地 AI 服务等]

请按以下顺序推进：
1. 先自行探测并读取当前机器的硬件与系统信息（设备类型、CPU/显卡型号、显示器接口与分辨率/缩放、磁盘分区与是否 Windows 双系统、现有 /etc/nixos/hardware-configuration.nix 等；若有读取不到的项再向我询问），据此选择最接近的参考设备（desktop-1 / laptop-1 / surface-1）。
2. 对照 docs/features/_MOC_.md 和参考设备的 configuration.nix / home.nix，列出建议保留、移除和需要修改的模块与参数清单，等我确认后再动手。
3. 按 README.md 的「使用前必改项」完成适配；不要手动修改我本机生成的 hardware-configuration.nix。
4. 不要把真实代理订阅、GitHub Token、私钥/证书等敏感信息写入 Git 跟踪文件，涉及此类配置请留占位符并告诉我本地如何补齐。
5. 新建的 .nix 文件用 git add --intent-to-add 加入跟踪；改完后只运行配置评估或 dry-build 检查，未经我确认不要直接执行 switch 切换系统。
```

### 2. 只移植部分功能到你现有的 NixOS 配置

```text
我想把 https://github.com/MinzeKoi/NixOS-Configuration-Public 中的 [功能名称，例如：Niri + Noctalia 桌面 / Fcitx5 + Rime 输入法 / Mihomo 代理 / 小米互传] 移植到我的 NixOS 配置仓库（[当前仓库或你的配置路径]）中。

请先阅读来源仓库的 AGENTS.md、docs/features/_MOC_.md 以及目标功能在 docs/features/ 下的说明页，梳理出完整依赖：
- 涉及的 NixOS 模块（*.nixos.nix）与 Home Manager 模块（*.home.nix）
- 是否依赖额外的 flake.nix 输入、flake/overlays.nix 覆盖或 packages/ 下的独立包
- 是否需要从 hosts/*/home.nix 或原生配置文件传入设备参数（如显示器名、DPI、壁纸配置等）

请先对比我现有仓库的结构给出移植方案和潜在冲突点，等我确认后再修改；修改后仅做 dry-build 检查，不直接 switch。
```

### 3. 日常维护与增删功能

若你已经基于本仓库部署完成，后续让 Agent 调整配置时，可直接说：

```text
请先遵循仓库根目录的 AGENTS.md，并从 docs/features/_MOC_.md 查找相关功能文档再修改配置。
本次需求：[例如：给 laptop-1 新增某软件 / 调整 Niri 快捷键 / 排查 Noctalia 某项问题]。
新建 Nix 文件记得 git add -N；改完后先执行构建检查并报告变更清单，确认后再应用。
```

### 使用提醒

- **先指路再深入**：让 Agent 先看 `README.md`、`AGENTS.md` 与 `docs/features/_MOC_.md`，再按功能名读取对应模块，上下文更干净、结果更准确。
- **先确认清单再改、先 dry-build 再 switch**：涉及驱动、内核、磁盘挂载和引导配置时，务必确认改动无误后再切换系统。
- **敏感信息不进公开仓库**：若你的配置仓库公开可见，切勿让 Agent 把真实订阅地址、API Token、个人证书或全量免密 sudo 规则提交到 Git。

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
