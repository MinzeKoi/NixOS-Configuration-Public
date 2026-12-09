# WPS Office

提供文档、表格与演示文稿办公应用。

适用设备：三台设备。

Home Manager 将 DOC、DOCX 和 RTF 默认交给 WPS 文字，将 XLS 和 XLSX 交给 WPS 表格，将 PPT 和 PPTX 交给 WPS 演示。三者也分别处理对应的 WPS 原生格式。

WPS 自带的 Qt 5 通过 XWayland 启动，并启用高 DPI 缩放和分数缩放。WPS 沿用系统的 Fcitx 输入设置，中文字体由系统字体模块提供。相关配置见[输入法](fcitx5-rime.md)和[主题与字体](appearance.md)。

## 配置位置

- [modules/apps/wps.home.nix](../../modules/apps/wps.home.nix)
- [modules/desktop/appearance/fonts.nixos.nix](../../modules/desktop/appearance/fonts.nixos.nix)

[返回功能目录](_MOC_.md)
