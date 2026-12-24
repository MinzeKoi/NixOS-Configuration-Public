# niri：窗口管理与图形会话

niri 是 Wayland 合成器，负责窗口布局、显示器、工作区、快捷键和图形会话。

适用设备：三台设备。

当前不启用 X server 或显示管理器，通过 niri-session 进入会话。XWayland 应用由 xwayland-satellite 支持，图形提权由 Polkit 和 polkit-gnome 提供。

Niri 会话为支持该变量的 Electron 应用设置 `NIXOS_OZONE_WL=1`。Qt 优先使用 Wayland，保留 X11 后备，并关闭 Wayland 客户端窗口装饰。登录时通过 `fcitx5 -d --replace` 启动输入法并替换已运行的实例。

Home Manager 的 `polkit-gnome.service` 随 `graphical-session.target` 启停，并在该目标活动时运行。认证代理只由这个单元启动，避免软件包的 XDG 自动启动项重复注册。

每台设备 home.nix 指定 niri.configFile，共用 KDL 在功能目录，显示器和专用规则在 hosts/<设备>/niri.kdl。设备的分辨率、缩放、位置与专用 struts 不写进共用实现。

聚焦边框使用 [Noctalia](noctalia.md) 的主题主色，非聚焦边框使用主题轮廓色。换壁纸或切换深浅模式时，Noctalia 生成配色，Niri 自动重载。

常用入口：`Mod+T` 终端、`Mod+D` Noctalia 启动器、`Mod+E` 文件管理器、`Mod+O` 总览、`Mod+B` 切换窗口浮动、`Mod+Shift+Slash` 打开中文快捷键说明。绑定见共用的 binds.kdl 和各设备的 niri.kdl。

## 输入、窗口与媒体

打字时暂停触控板输入并隐藏指针。用键盘切换焦点时，指针跟随焦点窗口。Niri 使用 `GoogleDot-Black` 光标主题，大小为 24。

qView、Steam 游戏、OBS、Mission Center、mpv 和画中画窗口以不透明方式显示，并关闭背景模糊。英文和中文画中画、Polkit 授权、Zenity、音量控制、蓝牙管理、计算器与 Waypaper 默认浮动。录屏或共享屏幕时，Niri 遮住 Wayclip 剪贴板历史窗口。全局模糊与默认窗口不透明度由 `desktop.niri` 参数（`blur`、`activeOpacity`、`inactiveOpacity`）生成到 `appearance-defaults.kdl` 并在 `config.kdl` 顶部前置导入，Surface 关闭全局模糊并将活跃/非活跃窗口不透明度调高至 `0.92` / `0.85`，同时改用关闭打开/关闭着色器、保留弹性窗口缩放与位移的轻量动画配置文件。

按 `Mod+G` 切换当前窗口静音。脚本先按进程关系查找音频流，找不到时再比较音频进程的程序名与窗口应用标识。连续操作会替换上一条静音通知。

播放、停止和切歌键由 `playerctl` 控制。多个播放器同时打开时，按住 Shift 再按下一首键可切换媒体键控制的播放器。计算器键打开 GNOME Calculator。

亮度键和 `Mod` 加音量键每次调节 5%，`Mod+Alt` 加鼠标滚轮每次调节 2%。调低亮度时，背光最低保留 1 个硬件亮度单位。全局布局的左右预留边距各为 8、顶部为 -5，台式机（左右 80、上 12、下 20）与 Surface 的专用布局由各自设备配置指定。

## 设备快捷键与显示器

三台设备统一采用 Noctalia 状态栏与「后台服务」面板自动分配的快捷键：`Mod+Shift+F1` 显示或隐藏状态栏；状态栏开关组从左到右对应 `Mod+F1` 起，前三项均为深浅模式（`Mod+F1`）、保持亮屏（`Mod+F2`）、电源计划（`Mod+F3`），其后台式机为副屏（`Mod+F4`），Surface 为屏幕方向锁（`Mod+F4`）。`Mod+S` 打开「后台服务」面板，可切换项按顺序对应 `Mod+Alt+F1` 起：台式机与笔记本为 Mihomo（`Mod+Alt+F1`）和小米互传（`Mod+Alt+F2`）；Surface 为 Mihomo（`Mod+Alt+F1`）、Tailscale（`Mod+Alt+F2`）、小米互传（`Mod+Alt+F3`）和 ToDesk（`Mod+Alt+F4`）。这些操作会发送系统通知。可通过应用启动器打开 Firefox 和 VS Code。

录屏与系统设置通过 [桌面 Portal](portals.md)；改会话依赖时须保留 graphical-session.target 的启动关系。

`Mod+Alt+K` 关闭所有显示屏，`Mod+Alt+J` 执行 `desktop.niri.suspendCommand`（默认 `systemctl suspend`，Surface 为 `systemctl suspend-then-hibernate`），`Mod+Alt+H` 立即关机。三个快捷键均先弹出确认框，默认选中确认，按 Enter 执行。

台式机用 `Mod+F4` 临时开关 HDMI-A-1 副屏，也可点击主屏 Noctalia 开关组的显示器图标。关闭副屏后，其工作区可能移到主屏。重新登录后按设备的显示器配置启动。

台式机的 DP-1 实测报告 `Variable refresh rate: not supported`，因此使用固定刷新率。

Surface 登录后默认开启内屏自动旋转。按 `Mod+F4` 或点击 Noctalia 状态栏的旋转按钮可锁定当前横屏或竖屏方向，再操作一次解锁。解锁后，下次检测到方向变化时，`iio-niri` 会更新 `eDP-1`。方向锁在本次会话内生效。

## 桌面控制 MCP（niri-mcp）

`niri-mcp.home.nix` 打包了一个纯 Python 标准库的 stdio MCP 服务 `niri-mcp`，直连 `$NIRI_SOCKET`（缺失或失效时自动扫描 `$XDG_RUNTIME_DIR/niri.*.sock` 最新 socket）执行窗口查询、工作区/显示器迁移、布局调整与批量整理，并通过 `programs.mcp.servers.niri` 统一暴露给 Zed、OpenCode 与 Codex CLI。

Antigravity 与 Gemini Desktop（默认启用 `useAntigravityMcp`）共用 `~/.gemini/config/mcp_config.json`，在该文件中以 `command: "/home/user/.nix-profile/bin/niri-mcp"` 接入即可避免因重建清理 store 路径而失效。

## 配置位置

- [modules/desktop/niri/niri.nixos.nix](../../modules/desktop/niri/niri.nixos.nix)
- [modules/desktop/niri/niri.home.nix](../../modules/desktop/niri/niri.home.nix)
- [modules/desktop/niri/niri-mcp.home.nix](../../modules/desktop/niri/niri-mcp.home.nix)
- [modules/desktop/niri/screen-rotation.home.nix](../../modules/desktop/niri/screen-rotation.home.nix)
- [modules/desktop/niri/modules/binds.kdl](../../modules/desktop/niri/modules/binds.kdl)
- [modules/desktop/niri/modules/environment.kdl](../../modules/desktop/niri/modules/environment.kdl)
- [modules/desktop/niri/modules/spawn-at-startup.kdl](../../modules/desktop/niri/modules/spawn-at-startup.kdl)
- [hosts/desktop-1/niri.kdl](../../hosts/desktop-1/niri.kdl)
- [hosts/laptop-1/niri.kdl](../../hosts/laptop-1/niri.kdl)
- [hosts/surface-1/niri.kdl](../../hosts/surface-1/niri.kdl)

[返回功能目录](_MOC_.md)
