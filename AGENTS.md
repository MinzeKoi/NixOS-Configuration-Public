# AGENTS.md — NixOS-Configuration-Public

多设备 NixOS Flakes + 独立 Home Manager 公开配置，包含 `desktop-1`、`laptop-1`、`surface-1` 三台设备示例与 `minimal-installation` 最小安装配置（`nixos` / `user@nixos` 为 `desktop-1` 兼容别名）。

## 修改约定

- Nix 文件统一采用官方 `nixfmt`（2 空格缩进），配合中文注释和 `# ======` 节分隔线；改动 `.nix` 后运行 `nix fmt`（排除 `hardware-configuration.nix` 及 `surface-kernel` 上游移植文件）。
- 入口：`flake.nix` → `flake/outputs.nix` → `hosts/<设备>/configuration.nix`（NixOS）与 `hosts/<设备>/home.nix`（独立 Home Manager）。系统与用户各自显式列出完整功能清单，不设 profiles 或自动扫描导入。
- 功能按 `core/hardware/desktop/input/network/terminal/development/apps` 分类，命名 `<功能>.nixos.nix` / `<功能>.home.nix`；模块内部不判断设备名，设备差异通过选项参数传入。
- `flake/outputs.nix` 只装配设备、Home Manager、检查与 devShell，`flake/checks.nix` 定义仓库检查，`flake/overlays.nix` 只注册覆盖；不手动修改 `hardware-configuration.nix`；`stateVersion` 保持 `25.11`。
- **严禁提交真实凭据**：不得向仓库写入真实 GitHub Token、代理订阅链接、私钥/TLS 证书、个人邮箱、Tailnet 域名、内网固定 IP 或默认全量免密 sudo 规则；输出与报告中同样隐藏实际凭据。
- 精简配置时，确认无用的内容直接删除；用途不明的内容先问用户。

## 切换与维护流程

- 按改动范围选择目标命令：
  - 仅改 `*.home.nix`：`nh home switch`（其他设备加 `-c laptop-1` / `-c surface-1`）
  - 改 `*.nixos.nix`：`nh os switch`（其他设备加 `-H laptop-1` / `-H surface-1`）
  - 未改动 `flake.lock` 时，附加 `-- --option substitute false` 跳过在线缓存探测。
- 仓库内置 `.githooks/`（首次克隆后运行 `git config core.hooksPath .githooks` 启用）：
  - `pre-commit` 运行 `./scripts/check.sh --staged`：拦截红线违规（`flake.lock` 冻结项、`hardware-configuration.nix`、`stateVersion`、`.nixos`/`.home` 混装、未 `git add` 引用、`.agent-work/` 暂存）、`nixfmt`、`statix`、`deadnix`、`shellcheck`、`ruff`、JSON/YAML/Fish 语法与无豁免 `gitleaks` 密钥扫描。
  - `pre-push` 运行 `./scripts/check.sh --push`：追加全部 3 台设备 + `minimal-installation` 的 Nix 跨机纯求值与 Niri KDL `niri validate` 校验。
  - 也可随时运行 `./scripts/check.sh --all` 或 `nix flake check` 执行完整验收；如确需升级 Surface 内核或更新真机 `hardware-configuration.nix`，分别显式附加 `ALLOW_KERNEL_BUMP=1` / `ALLOW_HW_EDIT=1`。
- 常规输入更新用 `scripts/update-inputs.sh`（不随日常改动自动触发），保留 `nixpkgs-kernel` 与公开壁纸仓库 `wallpaper` 的独立锁定；`codex-desktop-linux` 和 `llm-agents` 不 follows 主 `nixpkgs`。
- 关键设备约束：Surface 的 Noctalia 空闲抑制器默认关闭（由 swayidle + suspend-then-hibernate 控耗）；`desktop-1` 兼容别名不会自动识别当前设备。

## 文档维护

- 正式文档保持精简：`README.md` 写结构、脱敏必改项与部署，`docs/features/` 仅记录有非显而易见设计原因、实机踩坑、跨组件联动、自定义快捷键或手工恢复步骤的专题说明；增删专题文档时同步更新 `docs/features/_MOC_.md`。
- 修改 `modules/development/opencode/opencode-zh-thinking-main/` 时遵循其内部 `AGENTS.md`；该目录是随配置部署的第三方内容。
