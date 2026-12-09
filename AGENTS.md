# AGENTS.md — NixOS-Configuration-Public

多设备 NixOS Flakes + Home Manager 公开配置，包含 `laptop-1`、`desktop-1`、`surface-1` 三台设备示例，`nixos` 是 `desktop-1` 的兼容别名。

## 修改约定

- 使用 tab 缩进、中文注释和 `# ======` 节分隔线。
- 当前入口：`flake.nix` → `flake/outputs.nix` → `hosts/<设备>/configuration.nix`；Home Manager 入口为对应的 `hosts/<设备>/home.nix`。两份入口各自显式列出完整功能清单。
- 功能按 `core/hardware/desktop/input/network/terminal/development/apps` 分类，入口命名 `<功能>.nixos.nix` 或 `<功能>.home.nix`；复杂功能的资源与实现并置。设备通过 `imports` 选择功能并提供文件、DPI、超时等参数；功能内部不判断设备名，不设 profiles、共用功能入口或自动扫描导入。
- `flake/outputs.nix` 只装配设备和 Home Manager，`flake/overlays.nix` 只注册覆盖；覆盖实现随功能，组件管理自身样式，`appearance` 通过资源接口协调。
- `hardware-configuration.nix` 是自动生成文件，不手动修改。系统与用户的 `stateVersion` 保持 `25.11`。
- **严禁提交真实凭据**：不得向仓库写入真实 GitHub Token、代理订阅链接、私钥/TLS 证书、个人邮箱、Tailnet 域名或默认全量免密 sudo 规则；输出与报告中同样隐藏实际凭据。

## 维护边界

- 常规输入更新使用 `scripts/update-inputs.sh`，保留 `nixpkgs-kernel`、`modules/hardware/surface-kernel/` 与补丁源的冻结状态。
- `codex-desktop-linux` input 刻意不 follows 主 nixpkgs，以维持上游缓存命中。
- 应用系统前务必核实当前设备与目标 flake 输出；`nixos` 仅为 `desktop-1` 别名，不自动识别设备。
- Surface 的 Noctalia 空闲抑制器默认开启；校园网原版客户端及其提权入口仅用于 `desktop-1`。
- Waybar 只维护已启用功能，不保留无用示例。

## 文档维护

- 正式文档描述当前系统：`README.md` 说明架构、脱敏适配项与部署，`docs/features/` 说明各功能，必要实现原因写在相邻注释或对应功能页。
- 新增或删除功能时同步更新功能页及 `docs/features/_MOC_.md`。

## 按需查阅

- 查看架构、适配项与部署方式：读 `README.md`。
- 查看功能职责、设备差异与维护约束：从 `docs/features/_MOC_.md` 进入对应功能页。
- 修改 `modules/development/opencode/opencode-zh-thinking-main/`：遵循其内部 `AGENTS.md`；该目录是随配置部署的第三方内容。
