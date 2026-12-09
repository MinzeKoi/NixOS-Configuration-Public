# Fuzzel：应用启动器与菜单

Fuzzel 提供应用搜索启动，也作为窗口操作与组件选择菜单。

当前三台设备均使用 [Noctalia](noctalia.md)。以下说明适用于此备用模块。

`Mod+D` 打开启动器，终端应用使用 Alacritty。Waybar 窗口菜单使用单独 ini，立即展示候选项。

启动器及继承主配置的窗口菜单使用 MiSans，字号为 14。

启动器宽度为 48 字符，显示 5 行；水平/垂直内边距为 18/14，内部间距为 8，使用 1 像素边框和 12 像素圆角，与通知的外观协调。

组件自行生成深浅配色，通过 appearance 资源接口交给主题协调器；主配置引用 state 目录中的当前配色，布局与颜色分开维护。

## 配置位置

- [modules/desktop/fuzzel/fuzzel.home.nix](../../modules/desktop/fuzzel/fuzzel.home.nix)
- [modules/desktop/fuzzel/fuzzel.ini](../../modules/desktop/fuzzel/fuzzel.ini)
- [modules/desktop/fuzzel/colors.nix](../../modules/desktop/fuzzel/colors.nix)

[返回功能目录](_MOC_.md)
