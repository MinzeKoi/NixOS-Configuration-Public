# Gemini 桌面应用

Google 官方 Gemini 桌面应用的非官方 Linux 移植版（[xxnuo/gemini-desktop-linux](https://github.com/xxnuo/gemini-desktop-linux)），当前使用 `1.27.8-1` 预编译包并复用 nixpkgs 的 `electron_44`。

适用设备：desktop-1、laptop-1、surface-1。

## 打包与运行说明

- 直接拉取上游 Release 中面向 Arch 的 `.pkg.tar.zst` 包（不含重复的 Electron 运行时），仅对 Rust 原生模块 `gemini_native.node` 设置 RPATH（`at-spi2-core`、`glib`、`stdenv.cc.cc.lib`）；`gemini-connector` 为静态链接 Go 二进制，不对其执行 `patchelf`。
- 启动器替换系统 Electron 路径为 `pkgs.electron_44`，并将自定义 `bwrap` 包装脚本与 `xdg-utils` 注入 `PATH` 供本地 Tasks 命令沙盒与系统链接跳转使用。
- `gemini-connector` 的 `BuildBwrapArgs` 仅按 FHS 挂载路径，且 `sanitizedEnv` 会将 `PATH` 重置为 FHS 默认值；`bwrap` 包装脚本在 `--` 之前且未整体绑定 `/` 时最小化补挂 `/nix/store`、`/nix/var/nix/profiles`（不暴露 `daemon-socket`）、`/run/current-system`、`/etc/profiles`、`/etc/static`（只读 `--ro-bind-try`），并在未显式 `--setenv PATH` 时补齐 NixOS `bin` 目录，同时对 `Available()` 的 `--ro-bind / / ... true` 探测直接透传。
- 将 `linux.cjs` 开机自启写入的 `/usr/bin/gemini-desktop` 替换为 `gemini-desktop`，避免写入随升级失效的 store 路径。
- 通过 `~/.config/gemini-desktop-flags.conf` 统一启用原生 Wayland、IME 与 `text-input-v3`。

## 配置位置

- [modules/apps/gemini-desktop.home.nix](../../modules/apps/gemini-desktop.home.nix)

[返回功能目录](_MOC_.md)
