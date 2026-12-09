# qView

提供图形图片查看器。

适用设备：三台设备。

Home Manager 将 JPEG、PNG、GIF、WebP、SVG、TIFF 和其他常见图片默认交给 qView。

Home Manager 通过只读的 `~/.config/qView/qView.conf` 关闭自动检查更新，开启双线性过滤和高质量缩放。qView 的界面偏好、窗口大小和最近打开记录无法写入该文件。首次接管前，若该路径已有普通文件，请先备份原文件。

## 配置位置

- [modules/apps/qview.home.nix](../../modules/apps/qview.home.nix)

[返回功能目录](_MOC_.md)
