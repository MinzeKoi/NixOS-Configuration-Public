# Nix、Flakes 与 Home Manager

Nix 管理软件与系统配置；Flakes 锁定输入；Home Manager 声明用户程序与配置文件。

适用设备：三台设备。

根 flake 声明外部输入，outputs 连接设备与 Home Manager，overlays 注册包覆盖。包覆盖只改变包的定义，是否安装仍由设备入口选择。

三台设备的系统跟踪 `nixos-unstable`，Home Manager 跟踪上游主分支并使用同一份 Nixpkgs。系统和用户的 `stateVersion` 均为 `25.11`。每台设备分别维护完整的系统和用户导入清单。

常规更新运行 `./scripts/update-inputs.sh`，排除 Surface 专用 nixpkgs-kernel。codex-desktop-linux 刻意不 follows 主 nixpkgs，保持其上游缓存输入。缓存、下载设置由 Nix 系统模块管理；如遇 GitHub API 限流，可按需在本机配置只读 `access-tokens`。nix-daemon 的代理环境由 Mihomo 模块提供。

Nix daemon 使用 `batch` CPU 调度和 `idle` 磁盘 I/O 调度，减少后台构建对桌面操作的影响。下载连接超时为 5 秒，缓冲区上限为 500 MiB。二进制缓存获取失败时允许回退到本地构建。

Nix Store 所在文件系统的可用空间低于 2 GiB 时，Nix 会尝试回收无引用路径，目标为 10 GiB 可用空间。`keep-outputs` 和 `keep-derivations` 均关闭，仅供构建使用的路径可被回收，后续构建可能需要重新下载或编译。`auto-optimise-store` 用硬链接合并相同文件。`trusted-users` 将 `root` 和 `wheel` 组成员设为 Nix 信任用户。

若 GitHub token 过期导致下载返回 Bad credentials，可在重建时用 `--option access-tokens 'github.com=<新令牌>'` 临时覆盖旧设置，使新的声明配置得以部署。不要删除 `/etc/nix/nix.conf`，也不要把实际令牌提交到公开仓库或写入文档。Git 推送登录与此令牌互相独立，见 [Git](git.md)。

过期的 Electron 依赖使用 Nixpkgs 默认的安全检查。

## 配置位置

- [flake.nix](../../flake.nix)
- [flake/outputs.nix](../../flake/outputs.nix)
- [flake/overlays.nix](../../flake/overlays.nix)
- [modules/core/nix.nixos.nix](../../modules/core/nix.nixos.nix)
- [scripts/update-inputs.sh](../../scripts/update-inputs.sh)

[返回功能目录](_MOC_.md)
