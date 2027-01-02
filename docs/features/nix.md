# Nix、Flakes 与 Home Manager

Nix 管理软件与系统配置；Flakes 锁定输入；独立 Home Manager 管理用户程序与配置文件。

适用设备：三台设备。

- 根 flake 声明外部输入，`flake/outputs.nix` 分别装配 `nixosConfigurations` 与独立 `homeConfigurations`，`flake/overlays.nix` 注册包覆盖。系统与用户独立切换，互不耦合。
- 三台设备跟踪 `nixos-unstable`，`stateVersion` 保持 `25.11`。常规更新运行 `./scripts/update-inputs.sh`（排除冻结的 `nixpkgs-kernel` 以及独立壁纸资源输入 `wallpaper`）。
- `codex-desktop-linux` 和 `llm-agents` 不 follows 主 `nixpkgs` 以保留上游二进制缓存。默认 `substituters` 使用清华 TUNA、中科大 USTC、`cache.nixos.org`（已去重）与 `cache.numtide.com`；`codex-desktop-linux.cachix.org` 移出默认列表但保留公钥，更新 codex 时按需附加 `--extra-substituters https://codex-desktop-linux.cachix.org`。
- 顶层常用 flake 输入通过 `system.extraDependencies` 固定为 GC 根，配合 `keep-outputs = true`、`keep-derivations = true` 与关闭自动 `nh clean`，避免清理后重下源码或重编依赖。
- `nix-daemon` 使用 `other` CPU 调度和 `best-effort` I/O 调度；关闭写入期 `auto-optimise-store` 与慢速 `documentation.man.cache` / 系统文档生成，减少增量切换耗时；另启用每周后台硬链接去重（`nix.optimise.automatic = true`，`dates = [ "weekly" ]`）。
- 构建期间磁盘可用空间低于 5 GiB 时由 Nix 自动应急回收至 15 GiB；`trusted-users` 包含 `root` 与 `@wheel`。
- 公开壁纸输入 `wallpaper` 使用 `github:MinzeKoi/wallpaper`；若需要避免 GitHub API 限流，可在本地 `/etc/nix/nix.conf` 配置只读 Token 或使用 `--option access-tokens 'github.com=<新令牌>'` 临时覆盖部署。

## 配置位置

- [flake.nix](../../flake.nix)
- [flake/outputs.nix](../../flake/outputs.nix)
- [flake/overlays.nix](../../flake/overlays.nix)
- [modules/core/nix.nixos.nix](../../modules/core/nix.nixos.nix)
- [scripts/update-inputs.sh](../../scripts/update-inputs.sh)

[返回功能目录](_MOC_.md)
