# nh：部署与清理

nh 是本仓库日常使用的 NixOS 部署和旧 generation 清理工具。

适用设备：三台设备。

台式机惯用命令：

```bash
nh os switch ~/Projects/NixOS-Configuration-Public#nixos
```

笔记本和 Surface 分别使用 `nh os switch ~/Projects/NixOS-Configuration-Public -H laptop-1`、`-H surface-1`。`nixos` 只是 desktop-1 的别名，不会自动识别设备。

系统更新并完成检查后，可按需依次执行：

```bash
nh clean all
nix store optimise
```

`nh clean all` 当前默认至少保留每个 profile 的 1 个 generation，保留时间为 0h；会移除其余旧 generation 及可回收的 store 路径，不继承每周任务的七天保留参数。执行前查看清理预览，完成后记录结果及可用空间。`nix store optimise` 通过硬链接合并相同文件，减少重复占用。更新失败时先保留现场、诊断并处理问题，完成更新与检查后再进入这两步收尾。

每周自动任务使用 `--keep-since 7d --keep 3`，保留 7 天内的 generation，每个 profile 至少保留 3 个。清理后，可回退的版本取决于仍保留的 generation。

三台设备的 nh 默认 flake 路径为 `/home/user/Projects/NixOS-Configuration-Public`。部署时按设备选择对应输出。

## 配置位置

- [modules/core/nh.nixos.nix](../../modules/core/nh.nixos.nix)

[返回功能目录](_MOC_.md)
