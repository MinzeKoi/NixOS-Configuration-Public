# OpenSSH：远程访问

OpenSSH 提供远程终端和 SSH 文件传输的系统服务。

适用设备：三台设备。

三台设备都启用 openssh 服务，模块没有额外声明账号登录策略。用户与权限由系统账户配置管理，实际能否连接还取决于网络与系统的其余有效设置。

远程访问服务与 GitHub CLI 的 HTTPS 登录是两套不同用途，不共用 Nix 下载令牌。

## 配置位置

- [modules/network/openssh.nixos.nix](../../modules/network/openssh.nixos.nix)

[返回功能目录](_MOC_.md)
