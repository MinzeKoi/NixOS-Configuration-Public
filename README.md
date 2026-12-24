<div align="center">

# NixOS-Configuration-Public

**面向多设备的模块化 NixOS Flakes + 独立 Home Manager 配置仓库**

Niri · Noctalia · Quickshell 视差壁纸 · Zed ACP / Ghostty / Neovim · 交互式远程构建 · 自动化质量门禁

<p>
  <a href="https://nixos.org/"><img alt="NixOS Unstable" src="https://img.shields.io/badge/NixOS-unstable-5277C3?style=flat-square&logo=nixos&logoColor=white"></a>
  <a href="https://nixos.wiki/wiki/Flakes"><img alt="Flakes" src="https://img.shields.io/badge/Nix-Flakes-7EBAE4?style=flat-square&logo=nix&logoColor=white"></a>
  <a href="https://github.com/YaLTeR/niri"><img alt="Niri" src="https://img.shields.io/badge/WM-Niri-1E293B?style=flat-square&logo=wayland&logoColor=white"></a>
  <a href="https://github.com/MinzeKoi/NixOS-Configuration-Public/actions/workflows/checks.yml"><img alt="CI" src="https://github.com/MinzeKoi/NixOS-Configuration-Public/actions/workflows/checks.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="License MIT" src="https://img.shields.io/badge/License-MIT-green?style=flat-square"></a>
</p>

<p>
  <a href="#核心特性">核心特性</a> ·
  <a href="#架构与目录结构">架构与目录</a> ·
  <a href="#设备配置矩阵">设备矩阵</a> ·
  <a href="#使用前必改项">使用前必改项</a> ·
  <a href="#部署与日常维护">部署与维护</a> ·
  <a href="#交给-ai-agent-使用">AI Agent 指南</a> ·
  <a href="#功能说明">功能文档</a>
</p>

</div>

> [!IMPORTANT]
> 本仓库为脱敏后的公开版本，已移除个人凭据、代理订阅链接、私有 TLS 证书、校园网专用配置及默认全量免密 `sudo` 规则，并将壁纸库切换为公开仓库 [MinzeKoi/wallpaper](https://github.com/MinzeKoi/wallpaper)（克隆即用，无需私有 Token）。部署前请先对照 [使用前必改项](#使用前必改项) 完成本机适配。

---

## 核心特性

- **系统与用户彻底解耦**：NixOS（`*.nixos.nix`）与独立 Home Manager（`*.home.nix`）分离切换，日常调整桌面或开发工具只需 `nh home switch`，无需 `sudo`。
- **显式清单与参数化模块**：不设隐式 profiles 或自动扫描导入；每台设备显式声明功能清单，模块内部禁止判断设备名，所有差异通过选项参数传入。
- **Niri + Noctalia 现代 Wayland 桌面**：支持动态壁纸取色联动 Niri 聚焦边框、Quickshell 横向视差 Overview 背景、桌面/状态栏双端 CAVA 频谱、独立「后台服务」控制面板、Surface 自动旋转方向锁及 Arke 文件管理器。
- **AI 原生终端与开发工作流**：集成 Ghostty（含 `xdg-terminal-exec` 包装与光标拖尾）、Fish + Atuin、Neovim / Neovide / Lazygit、Zed（ACP 多编程代理与默认代码关联）、QMD 本地知识库语义检索，以及纯 Python 实现的 `niri-mcp` 桌面控制 MCP 服务。
- **交互式本机 / 远程构建**：内置 `rebuild` 命令封装 `nixos-rebuild` 与 Home Manager，支持按次选择本机构建或经 Tailscale 借用远程构建节点加速编译。
- **全流程自动化质量门禁**：内置 `scripts/check.sh` 与版本化 `.githooks/`，覆盖架构红线策略、`nixfmt`、`statix`、`deadnix`、`shellcheck`、`ruff`、JSON/YAML/Fish 语法、无豁免 `gitleaks` 密钥扫描，以及全设备跨机 Nix 求值与 Niri KDL 校验。

---

## 架构与目录结构

```mermaid
flowchart LR
    F["flake.nix<br/>(inputs / lock)"] --> O["flake/outputs.nix<br/>(系统 · 用户 · checks · devShell)"]
    O --> N["nixosConfigurations<br/>hosts/&lt;设备&gt;/configuration.nix"]
    O --> H["homeConfigurations<br/>hosts/&lt;设备&gt;/home.nix"]
    O --> C["checks / devShell<br/>flake/checks.nix"]
    OV["flake/overlays.nix"] --> N
    OV --> H
    N --> MN["modules/*/*.nixos.nix"]
    H --> MH["modules/*/*.home.nix"]
    W["github:MinzeKoi/wallpaper"] --> MH
```

```text
flake.nix                        Flake 输入声明（含公开壁纸仓库 MinzeKoi/wallpaper）
flake/outputs.nix                NixOS、独立 Home Manager、checks 与 devShell 输出装配
flake/checks.nix                 全设备纯求值、不变量断言、Niri 校验与静态检查定义
flake/overlays.nix               包覆盖注册，具体实现跟随对应功能模块
hosts/<设备>/configuration.nix   显式选择系统功能清单与本机硬件/挂载参数
hosts/<设备>/home.nix            显式选择用户功能清单与设备参数
hosts/<设备>/                    硬件生成文件、Niri KDL 与设备级 Noctalia 布局
hosts/minimal-installation/      需配合调用方硬件模块的最小安装配置
modules/core/                    引导、用户、Nix 缓存策略、nh 与交互式 rebuild
modules/hardware/                蓝牙、电源、NVIDIA 与冻结的 Surface 补丁内核
modules/desktop/                 Niri、niri-mcp、Noctalia、外观、视差壁纸、音频与存储
modules/input/                   Fcitx5、Rime 万象 Pro / 墨奇音形及语法模型同步
modules/network/                 NetworkManager、校时、Mihomo TUN、OpenSSH 与 Tailscale
modules/terminal/                Ghostty、Fish、Atuin、Neovim、Yazi、CAVA 与 Fastfetch
modules/development/             Git/gh、Zed、QMD MCP、Codex、OpenCode、Antigravity 与 LaTeX
modules/apps/                    Chrome 策略与 WebApp、Firefox、Arke、Obsidian、MiShare 等
scripts/update-inputs.sh         动态更新常规输入（自动跳过冻结内核与壁纸仓库）
scripts/check.sh                 本地统一质量门禁入口（供人工与 .githooks 调用）
scripts/policy-check.py          仓库架构约定、红线规则与 Markdown 链接检查
.githooks/                       版本化 Git Hooks（pre-commit 静态拦截 / pre-push 跨机求值）
.github/workflows/checks.yml     GitHub Actions 静态门禁与全设备求值流水线
docs/features/_MOC_.md           专题功能说明总目录
```

---

## 设备配置矩阵

仓库维护 3 台日常设备与 1 个最小安装基线（`nixos` / `user@nixos` 为 `desktop-1` 兼容别名，**不会自动识别当前设备**）：

| 设备 | 定位与硬件特征 | 桌面与外观参数 | 电源与网络策略 | 构建模式 |
| :--- | :--- | :--- | :--- | :--- |
| `desktop-1` | 台式机 · 双屏（`DP-1` + `HDMI-A-1`）· Windows 双系统 · AIC8800 无线 | 背景模糊、200 FPS 频谱、CO₂ 与 HydraCup 监控 | Tailscale 开机自启、`mihomo-serve` 私网转发 | 启用 `remoteBuilder` 节点 |
| `laptop-1` | 笔记本 · `eDP-1` · NVIDIA 独显指标 · 散热与固件管理 | 背景模糊、60 FPS 频谱、便携电源指标 | Tailscale 开机自启、QMD 仅交流电索引 | 默认本机构建（可配远程） |
| `surface-1` | Surface Pro · 冻结 `linux-surface` 补丁内核 · 触控与重力旋转 | 无本地 Niri 补丁复用缓存、关闭模糊降耗、30 FPS 频谱 | `defaultIdleInhibit = false`、`suspend-then-hibernate`、Tailscale/ToDesk 按需启停 | 默认本机构建（自动拉起 Tailscale） |
| `minimal-installation` | 最小安装基线 | 无桌面（需配合目标机 `hardware-configuration.nix`） | 仅保留基础网络与核心工具 | — |

<details>
<summary>查看设备参数传递示例（<code>hosts/laptop-1/home.nix</code>）</summary>

```nix
desktop = {
  niri.configFile = ./niri.kdl;
  noctalia = {
    mainOutput = "eDP-1";
    wallpaperPanel = true;
    backgroundServices = true;
    notificationShortcuts = true;
    portablePower = true;
    nvidiaSmi = "/run/current-system/sw/bin/nvidia-smi";
    widgetLayout = import ./noctalia-widgets.nix;
  };
  wallpaper.spectrumFramerate = 60;
  idle.lockCommand = "${pkgs.noctalia}/bin/noctalia msg session lock";
  idle.dimTimeout = 240;
  idle.suspendTimeout = 1200;
};
```

</details>

---

## 使用前必改项

首次构建与部署前，请按本机环境逐项检查并修改：

1. **硬件配置与磁盘挂载**
   - 用本机 `nixos-generate-config` 生成的文件替换 `hosts/<设备>/hardware-configuration.nix`。
   - 核对或移除 `hosts/desktop-1/configuration.nix` 与 `hosts/laptop-1/configuration.nix` 中的 NTFS 分区 UUID、休眠分区 `boot.resumeDevice` 及 Windows UEFI `efiDeviceHandle`。
   - 若不使用 NVIDIA 或 Surface 补丁内核，直接从对应设备的 `imports` 中移除。
2. **系统用户名（默认占位 `user`）**
   - 全局搜索替换 `user` / `/home/user`（涉及 `flake/outputs.nix`、`hosts/*/home.nix`、`modules/core/{users,nh,rebuild/rebuild}.nixos.nix`、`modules/desktop/storage.nixos.nix`、`modules/network/{mihomo/mihomo-control,tailscale}.nixos.nix`、`modules/apps/{deeptutor,todesk}.nixos.nix`、`modules/desktop/noctalia/{bar,controls}.nix`、`modules/terminal/fastfetch/welcome.jsonc` 等）。
3. **Git 身份信息**
   - 修改 `modules/development/git.home.nix` 中的 `user.name` 与 `user.email`。
4. **代理订阅与网络规则**
   - `modules/network/mihomo/config.yaml` 中订阅地址为占位符；若将配置维护在公开仓库，**切勿提交真实订阅**，建议改用本地私有文件或 `agenix` / `sops-nix`。
5. **显示器接口与桌面参数**
   - 核对 `hosts/<设备>/niri.kdl` 中的输出接口名（`DP-1`、`HDMI-A-1`、`eDP-1`）、分辨率与缩放，以及 `hosts/<设备>/home.nix` 中的 `desktop.noctalia.mainOutput` / `secondaryOutput`。
6. **可选配置与本地材料**
   - **自定义壁纸库**：默认指向公开仓库 `github:MinzeKoi/wallpaper`；如需使用自己的壁纸，修改 `flake.nix` 中的 `wallpaper.url` 后运行 `nix flake update wallpaper`。
   - **远程构建节点**：在 `hosts/laptop-1/configuration.nix` / `hosts/surface-1/configuration.nix` 按需取消注释 `core.rebuild.remoteHost` 并填写你的构建机 Tailscale 地址。
   - **GitHub API 限流**：可在 `modules/core/nix.nixos.nix` 的注释提示位置、本地 `/etc/nix/nix.conf` 或命令行 `--option access-tokens` 中提供只读 Token。
   - **小米互传发送端**：公开仓库不分发厂商提取的 TLS 证书，发送文件前请按 [小米互传文档](docs/features/mishare.md#证书准备) 使用 `mishare-import-certificate` 导入。
   - **Firefox / Chrome 书签**：`modules/apps/firefox/bookmarks.nix` 同时作为 Chrome 书签源，其中的 `Server` 书签使用 Tailnet 占位域名；Violentmonkey 脚本需在扩展内自行导入。

---

## 部署与日常维护

克隆仓库到默认路径 `~/Projects/NixOS-Configuration-Public`（可在 `modules/core/nh.nixos.nix` 中调整）：

```bash
# 仅改用户配置（*.home.nix）—— 无需 sudo、秒级切换
nh home switch                                        # desktop-1（user@nixos 别名）
nh home switch -c laptop-1                            # laptop-1
nh home switch -c surface-1                           # surface-1

# 改系统配置（*.nixos.nix）
nh os switch                                          # desktop-1（nixos 别名）
nh os switch -H laptop-1                              # laptop-1
nh os switch -H surface-1                             # surface-1

# 未改动 flake.lock 时跳过在线缓存查询，进一步提速
nh home switch -- --option substitute false
nh os switch -- --option substitute false
```

也可以使用交互式 `rebuild`（支持按次选择本机构建或远程构建，详见 [rebuild 功能说明](docs/features/rebuild.md)）或原生命令：

```bash
rebuild                # 交互选择本机或远程构建
rebuild --local        # 本机构建系统
rebuild --remote home  # 远程构建 Home Manager 后本机激活

# 原生命令示例
sudo nixos-rebuild switch --flake ~/Projects/NixOS-Configuration-Public#desktop-1
```

输入更新与日常提示：

- **常规输入更新**：`./scripts/update-inputs.sh`（自动排除冻结的 `nixpkgs-kernel` 与独立壁纸输入 `wallpaper`）。
- **单独更新**：`nix flake update wallpaper`；更新 ChatGPT 桌面端时可按需附加 `--extra-substituters https://codex-desktop-linux.cachix.org`。
- **新文件跟踪**：新增文件必须先 `git add -N <路径>` 加入 Git 索引，Nix flake 才能读取。
- **版本约束**：系统与用户 `stateVersion` 均保持 `25.11`；`codex-desktop-linux` 与 `llm-agents` 刻意不 `follows` 主 `nixpkgs`，以保持上游二进制缓存命中。
- **按需清理**：默认关闭自动 `nh clean` 与写入期 `auto-optimise-store`，磁盘紧张时手动运行 `nh clean all`。

---

## 交给 AI Agent 使用

本仓库已内置面向 AI 编程助手（Claude Code、Codex、OpenCode、Cursor、Antigravity 等）的规范与索引文件，让它先读这两份入口即可精准定位模块：

- [AGENTS.md](AGENTS.md)：仓库结构约定、模块拆分原则、门禁命令与脱敏红线。
- [docs/features/_MOC_.md](docs/features/_MOC_.md)：专题功能索引目录，按需查阅无需通读整个仓库。

<details>
<summary><b>模板 1：整套迁移到自己的机器（以本仓库为模板）</b></summary>

```text
请参考 NixOS 配置仓库 https://github.com/MinzeKoi/NixOS-Configuration-Public，帮我基于它适配一套适合我自己机器的配置。

先阅读该仓库的 README.md、AGENTS.md 和 docs/features/_MOC_.md，不要急着修改文件。

我的个人偏好：
- 目标主机名与用户名：[主机名] / [用户名]
- Git 信息：[你的名字] <[你的邮箱]>
- 明确想要/不需要的功能：[例如：保留 Niri + Noctalia 和 Fcitx5 Rime；移除 Surface 内核、NVIDIA、本地 AI 服务等]

请按以下顺序推进：
1. 先自行探测并读取当前机器的硬件与系统信息（设备类型、CPU/显卡型号、显示器接口与分辨率/缩放、磁盘分区与是否 Windows 双系统、现有 /etc/nixos/hardware-configuration.nix 等；若有读取不到的项再向我询问），据此选择最接近的参考设备（desktop-1 / laptop-1 / surface-1）。
2. 对照 docs/features/_MOC_.md 和参考设备的 configuration.nix / home.nix，列出建议保留、移除和需要修改的模块与参数清单，等我确认后再动手。
3. 按 README.md 的「使用前必改项」完成适配；不要手动修改我本机生成的 hardware-configuration.nix。
4. 不要把真实代理订阅、GitHub Token、私钥/证书、Tailnet 域名等敏感信息写入 Git 跟踪文件，涉及此类配置请留占位符并告诉我本地如何补齐。
5. 新建的 .nix 文件用 git add -N 加入跟踪；改完后先运行 ./scripts/check.sh --all 验证（跨机求值与 Niri 校验），未经我确认不要直接执行 switch 切换系统。
```

</details>

<details>
<summary><b>模板 2：只移植部分功能到你现有的 NixOS 配置</b></summary>

```text
我想把 https://github.com/MinzeKoi/NixOS-Configuration-Public 中的 [功能名称，例如：Niri + Noctalia 桌面 / Fcitx5 + Rime 输入法 / Ghostty + Zed 工作流 / 小米互传] 移植到我的 NixOS 配置仓库（[当前仓库或你的配置路径]）中。

请先阅读来源仓库的 AGENTS.md、docs/features/_MOC_.md 以及目标功能在 docs/features/ 下的说明页，梳理出完整依赖：
- 涉及的 NixOS 模块（*.nixos.nix）与 Home Manager 模块（*.home.nix）
- 是否依赖额外的 flake.nix 输入或 flake/overlays.nix 覆盖
- 是否需要从 hosts/*/home.nix 或原生配置文件传入设备参数（如显示器名、DPI、壁纸仓库等）

请先对比我现有仓库的结构给出移植方案和潜在冲突点，等我确认后再修改；修改后仅做构建检查，不直接 switch。
```

</details>

<details>
<summary><b>模板 3：日常维护与增删功能</b></summary>

```text
请先遵循仓库根目录的 AGENTS.md，并从 docs/features/_MOC_.md 查找相关功能文档再修改配置。
本次需求：[例如：给 laptop-1 新增某软件 / 调整 Niri 快捷键 / 排查 Noctalia 某项问题]。
新建 Nix 文件记得 git add -N；按改动范围提示我执行 nh home switch 或 nh os switch，改完后先运行 ./scripts/check.sh --staged 或 --all 并报告变更清单，确认后再应用。
```

</details>

---

## 自动化质量门禁

首次克隆后建议启用仓库内置的 Git Hooks：

```bash
git config core.hooksPath .githooks
```

| 入口 | 检查内容 |
| :--- | :--- |
| `./scripts/check.sh --staged`（`pre-commit`） | 架构约定与红线策略、Markdown 相对链接、`nixfmt`、`statix`、`deadnix`、`shellcheck`、`ruff`、JSON/YAML/Fish 语法、无豁免 `gitleaks` 密钥扫描 |
| `./scripts/check.sh --push`（`pre-push`） | 以上全部静态检查 + 按改动增量的跨机并行 Nix 求值与 Niri KDL `niri validate` |
| `./scripts/check.sh --all` / `nix flake check` | 全量静态检查 + 3 台设备与 `minimal-installation` 并行求值 + 3 设备 Niri 完整校验 |

GitHub Actions 会对每次 `push` 与 `pull_request` 自动运行上述全部静态检查、跨机 Nix 求值与 Niri KDL 校验。

---

## 功能说明

从 [系统功能目录 MOC](docs/features/_MOC_.md) 查看关键组件的设计原因、实机踩坑、快捷键与恢复步骤；配置简洁的常规软件不单独建页，直接以 [hosts/](hosts/) 与 [modules/](modules/) 源码为准。

## License

本项目采用 [MIT License](LICENSE) 开源。
