# rebuild：本机与远程构建

`rebuild` 封装了 `nixos-rebuild`（系统层）与 Home Manager（`home` 动作），支持在每次更新时选择本机构建或借用远程主机（如 `desktop-1` 的 Tailscale IP）远程构建并复用其 `/nix/store` 产物（如本地补丁版 `niri`、`wayclip-gtk`、`gnome-clocks`）。

适用设备：三台设备。`desktop-1` 启用 `core.rebuild.remoteBuilder`；`laptop-1` 与 `surface-1` 在公开配置中默认使用本机构建（`defaultMode = "local"`），取消注释 `remoteHost` 并改为自己的构建机地址后即可启用远程模式；`surface-1` 同时开启 `autoConnectTailscale = true`，远程构建前会自动拉起按需模式的 Tailscale。因三台设备共用 `hostname = "nixos"`，远程目标建议使用 Tailscale IP，本机目标由各设备的 `core.rebuild.hostAttr` 指定。

## 日常使用

```bash
rebuild                     # 交互选择本机或远程构建并 switch（surface-1 / laptop-1 默认选远程）
rebuild home                # 交互选择本机或远程构建并切换 Home Manager
rebuild --local             # 本机构建并 switch
rebuild --remote            # 远程构建系统后本机 switch
rebuild --remote home       # 远程构建 Home Manager 后本机激活
rebuild --remote --update   # 先更新常规输入再远程构建系统
rebuild --remote --fallback-local
```

直接以普通用户 `user` 运行即可（复用 `~/.ssh` 密钥，仅在系统切换阶段自动附加 `--sudo`）。远程构建前会以 3s 超时探测目标是否在线且处于 NixOS（防 Windows 双系统卡死），并开启 `builders-use-substitutes`；拉取 Home Manager 产物时使用 `nix copy -s`，公共依赖直连镜像缓存，仅从台式机同步自定义编译产物。

## 首次使用

在 `laptop-1` / `surface-1` 配置到 `desktop-1` 的免密 SSH 即可：

```bash
ssh-copy-id user@100.x.y.z
```

## 配置位置

- [modules/core/rebuild/rebuild.nixos.nix](../../modules/core/rebuild/rebuild.nixos.nix)
- [modules/core/rebuild/rebuild.sh](../../modules/core/rebuild/rebuild.sh)
- [hosts/desktop-1/configuration.nix](../../hosts/desktop-1/configuration.nix)
- [hosts/laptop-1/configuration.nix](../../hosts/laptop-1/configuration.nix)
- [hosts/surface-1/configuration.nix](../../hosts/surface-1/configuration.nix)

[返回功能目录](_MOC_.md)
