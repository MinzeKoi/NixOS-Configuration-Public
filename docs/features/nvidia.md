# NVIDIA 双显卡

为惠普笔记本配置 NVIDIA 显卡支持。

适用设备：laptop-1。

此模块仅由 laptop-1 导入；GPU 总线地址及驱动设置属于该设备，移植到其他机器需要重新确定。

Noctalia 状态栏的 NVIDIA 性能采集命令由笔记本的 home.nix 从系统 NVIDIA 包提供。

## 配置位置

- [modules/hardware/nvidia.nixos.nix](../../modules/hardware/nvidia.nixos.nix)
- [hosts/laptop-1/configuration.nix](../../hosts/laptop-1/configuration.nix)
- [hosts/laptop-1/home.nix](../../hosts/laptop-1/home.nix)

[返回功能目录](_MOC_.md)
