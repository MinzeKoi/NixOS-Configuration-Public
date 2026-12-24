# ============ Surface 补丁内核锁定模块 ============
# 背景：nixos-hardware 的 microsoft-surface-pro-intel 模块强制使用打了
# linux-surface 补丁的自定义内核（6.19.8），该内核在 cache.nixos.org 与
# 清华镜像上均不存在，且每次 `nix flake update`（更新 nixpkgs）后构建工具链
# 变化都会导致内核 derivation 变化，从而触发约 4h45m 的本地编译。
#
# 本模块用独立的固定版本 nixpkgs（flake input: nixpkgs-kernel）构建同一内核，
# 所有构建输入恒定 → derivation 恒定 → 永不重新编译。
#
# 上游逻辑 vendored 自 nixos-hardware@24cfdc1f9344b90a1eee329a3906e2f39f4d0f1e
# （microsoft/surface/common/）。升级内核时需手动同步：
#   1. 更新 linux-package.nix 与 <版本>/patches.nix（从新版 nixos-hardware 复制）
#   2. 更新下方 kernelVersion / kernelSrcHash / linuxSurfaceRev / linuxSurfaceHash
#   3. 更新 patchFn 中的版本目录（若无新版本目录则沿用旧的）
# 然后 `nh os switch`，接受一次编译；编译完成后即再次锁定。
# ==================================================
{
  lib,
  pkgs,
  inputs,
  ...
}:

let
  # ===== 冻结的构建参数（与 vendored 时上游一致） =====
  kernelVersion = "6.19.8";
  kernelSrcHash = "sha256-qtpHItuLz6C5cyhRhW1AUIK2pPouOrBnvo2xfN0RWzg=";
  linuxSurfaceRev = "bf1921fc63f33d03a007fb38c4f88ff7e7bc1a55";
  linuxSurfaceHash = "sha256-AV+J1iKpA4PEsX9oVUTGlzGerTWTermia3aJSZxuu/w=";
  kernelMajorMinor = lib.versions.majorMinor kernelVersion;

  # 专用 nixpkgs：内容由 flake.lock 固定，不受常规 `nix flake update` 影响
  # （更新命令需显式排除 nixpkgs-kernel，见 AGENTS.md）
  kernelPkgs = import inputs.nixpkgs-kernel {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };

  # linux-surface 补丁源（固定 rev + hash）
  linux-surface = kernelPkgs.fetchFromGitHub {
    owner = "linux-surface";
    repo = "linux-surface";
    rev = linuxSurfaceRev;
    hash = linuxSurfaceHash;
  };

  surfaceKernel = kernelPkgs.callPackage ./linux-package.nix { };

  kernelPatches = surfaceKernel.surfacePatches {
    version = kernelVersion;
    patchFn = ./6.19/patches.nix;
    patchSrc = linux-surface + "/patches/${kernelMajorMinor}";
  };

  surfaceKernelPackages = surfaceKernel.linuxPackage {
    inherit kernelPatches;
    version = kernelVersion;
    sha256 = kernelSrcHash;
    ignoreConfigErrors = true;
  };
in
{
  # 覆盖 nixos-hardware surface 模块用主 nixpkgs 构建的内核（普通赋值 < mkForce）
  boot.kernelPackages = lib.mkForce surfaceKernelPackages;
}
