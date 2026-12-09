# Surface 补丁内核

为 Surface 提供 linux-surface 补丁内核，并冻结整条内核构建链。

适用设备：surface-1。

Surface 同时导入 nixos-hardware 的 microsoft-surface-pro-intel 模块与仓库冻结内核模块。专用 nixpkgs-kernel 固定在 531670d8，vendored 构建逻辑和补丁源共同锁定现有 6.19.8 内核。

此前常规 nixpkgs 更新造成工具链变化，触发约 4 小时 45 分钟本地编译，因此不能只锁内核版本。常规更新使用 scripts/update-inputs.sh，不运行不带输入列表的 nix flake update。

升级内核按 surface-kernel.nixos.nix 头部说明同步 vendored 文件、版本和补丁常量，并接受一次内核编译；不要另加第二套 Surface 内核覆盖。

## 下次解冻升级内核待办清单

- 核对三个以 Nix 注释书写的 Kconfig 项。当前注释没有给 `structuredExtraConfig` 赋值，无法凭这些行确认最终内核关闭了对应功能。涉及 `CONFIG_SURFACE_AGGREGATOR_ERROR_INJECTION`、`CONFIG_INTEL_ATOMISP` 和 `CONFIG_CRYPTO_USER_API_AEAD`。[patches.nix 第 17 行](../../modules/hardware/surface-kernel/6.19/patches.nix#L17)、[第 77 行](../../modules/hardware/surface-kernel/6.19/patches.nix#L77)、[第 98 行](../../modules/hardware/surface-kernel/6.19/patches.nix#L98)
- 确认目标内核中相关选项仍存在并需要关闭后，使用 `lib.kernel.no` 明确表达，再检查最终生成的内核 `.config`。
- 评估将 `ignoreConfigErrors` 设为 `false`。试构建时检查 Kconfig 错误，处理过时、拼写错误或依赖不满足的选项。[surface-kernel.nixos.nix 第 54 行](../../modules/hardware/surface-kernel/surface-kernel.nixos.nix#L54)

## 配置位置

- [modules/hardware/surface-kernel/surface-kernel.nixos.nix](../../modules/hardware/surface-kernel/surface-kernel.nixos.nix)
- [hosts/surface-1/configuration.nix](../../hosts/surface-1/configuration.nix)
- [flake.nix](../../flake.nix)

[返回功能目录](_MOC_.md)
