# Guesthouse

通过 GPU 共享在 KVM 虚拟机中运行 Windows、Linux 等系统，无需 VFIO 直通。

适用设备：台式机。

## 配置与机制

- 通过 [flake.nix](../../flake.nix) 引入上游 `github:ruxnlabs/guesthouse`（follows 主 `nixpkgs`）。
- 模块导入 `inputs.guesthouse.nixosModules.default` 并开启 `programs.guesthouse.enable = true`；上游模块自动安装 `guesthouse` / `guesthouse-vm`（预编译 release 经 patchelf 适配）、`hwdata`、`libdrm`，注册 `/run/wrappers/bin/guesthouse-bridge-helper` 与 `guesthouse-clock-helper`，默认启用 `hardware.graphics`，并在 `/etc/qemu/firmware/` 下配置带 Secure Boot 的 OVMF 固件描述。
- 更新方式：随 `./scripts/update-inputs.sh`（或 `rebuild -u`）统一更新，也可单独执行 `nix flake update guesthouse` 后运行 `nh os switch`。

## 硬件注意

- 台式机使用 AMD 显卡（`amdgpu`），桌面会话会自动获得 `/dev/udmabuf` 访问权限；若需无桌面会话（如 SSH）启动虚拟机，可将用户名加入 `programs.guesthouse.users`。
- 启动虚拟机需要内核加载 `kvm-amd` 并暴露 `/dev/kvm`，须在主板 BIOS 中开启 SVM（AMD-V）。

## 配置位置

- [flake.nix](../../flake.nix)
- [modules/apps/guesthouse.nixos.nix](../../modules/apps/guesthouse.nixos.nix)
- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)

[返回功能目录](_MOC_.md)
