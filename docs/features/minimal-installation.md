# 最小安装配置

提供可配合新机器硬件模块使用的最小配置入口。

适用设备：安装时按需使用。

该入口保留引导、用户、Nix、网络、代理及校时等原有安装需求，不是完整 flake 输出，也不自动引入桌面和 Home Manager。

使用时由调用方同时提供目标机器生成的硬件模块。不能把它当成已有三台设备之一直接部署，也不应复用其他机器的磁盘 UUID。

## 配置位置

- [hosts/minimal-installation/configuration.nix](../../hosts/minimal-installation/configuration.nix)

[返回功能目录](_MOC_.md)
