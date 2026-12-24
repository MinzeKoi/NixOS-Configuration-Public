# 系统功能目录（MOC）

本目录仅保留**有非显而易见设计原因、实机踩坑、跨组件联动、自定义快捷键或手工恢复步骤**的专题说明；配置简洁明了的常规软件不建文档，直接以 [hosts](../../hosts/) 与 [modules](../../modules/) 源码为准。

## 系统基础

- [Nix、Flakes 与 Home Manager](nix.md)：Nix 缓存策略、GC 根、Flakes 锁定与独立 Home Manager。
- [rebuild：本机与远程构建](rebuild.md)：声明式交互更新命令 `rebuild`，支持按次选择本机构建或通过 Tailscale 借用台式机远程构建。
- [引导、挂载与 Windows 重启](boot.md)：systemd-boot 引导、Windows EFI 句柄与分区挂载、台式机 `Mod+F12` 重启到 Windows。
- [用户、区域与虚拟化状态](accounts-locale.md)：登录用户、中文区域与暂停中的 Docker 恢复方式。

## 硬件支持

- [Surface 补丁内核](surface-kernel.md)：为 Surface 提供 linux-surface 补丁内核，冻结整条内核构建链及升级待办清单。
- [AIC8800 USB 无线网卡](aic8800.md)：台式机 AIC8800D80 驱动、光盘弹出、固定固件源与实机排障记录。
- [蓝牙与电源模式](bluetooth-power.md)：蓝牙、Xbox 手柄配对兼容与 Surface 省电休眠策略。

## 桌面与交互

- [niri：窗口管理与图形会话](niri.md)：窗口布局、显示器、快捷键、设备参数生成与 Surface 自动旋转方向锁。
- [桌面 Portal 与图形授权](portals.md)：GNOME/GTK Portal 选型原因（避开 Nautilus 崩溃）、TTY 会话依赖与 Polkit。
- [Noctalia：启动器与状态栏](noctalia.md)：应用启动器、状态栏、后台服务面板、青萍 CO₂ 与 HydraCup 监控。
- [主题、字体与深浅模式](appearance.md)：GTK/Qt 深浅联动、MiSans 固定摘要与中文字体回退。
- [壁纸与 Overview 背景](wallpaper.md)：Noctalia 选图与 Quickshell 横向视差背景。
- [锁屏、熄屏与闲置挂起](idle.md)：Noctalia 锁屏、swayidle 分级超时与 Surface `suspend-then-hibernate`。
- [PipeWire：音频与媒体控制](audio.md)：PipeWire 音频、应用静音快捷键、媒体键与 CAVA 频谱联动。
- [截图、取色与剪贴板](capture.md)：niri 截图、Satty 编辑、Hyprpicker 取色与 Wayclip 剪贴板。
- [文件与移动存储](storage.md)：Arke 文件管理与全盘索引、D-Bus 文件接口、GVfs 与 udiskie。

## 输入与网络

- [Fcitx5、Rime、万象 Pro 与墨奇音形](fcitx5-rime.md)：输入法框架、双方案切换与构建资源说明。
- [NetworkManager：网络连接](networkmanager.md)：联网探测、跳过 wait-online 与当前关闭防火墙的原因。
- [Mihomo：代理与分流](mihomo.md)：TUN 代理、DNS 分流规则与控制权限。
- [时区、RTC 与网络校时](time.md)：initrd 提前加载 `rtc_cmos` 防时间偏移、NTP 与代理直连配合。
- [Tailscale：私有网络](tailscale.md)：开机恢复与 Surface 按需启停、免密提权与登录入口。

## 终端与开发

- [Fish：交互式 Shell](fish.md)：Fish 交互配置与 Atuin 本地命令历史搜索。
- [Fastfetch：系统信息与欢迎窗口](fastfetch.md)：登录居中欢迎窗口交互键与 pyte 包装器。
- [Neovim 与基础命令行工具](vim-tools.md)：`vim` 自动调用 Neovide 行为、Yazi 切目录与常用 CLI。
- [Git 与 GitHub CLI](git.md)：`gh auth login` 首次授权注意项与 Git/Lazygit 默认工作流。
- [Zed：代码编辑器](zed.md)：ACP 多编程代理（Codex / Antigravity / OpenCode）与 QMD MCP 接入。
- [QMD：本地知识库检索](qmd.md)：本地 Markdown 索引服务与多编辑器统一 MCP 入口。
- [Google Antigravity](antigravity.md)：Wayland 启动、DevTools 远程调试端口安全边界与 Keyring 集成。
- [Codex 微信](codex-weixin.md)：默认关闭的微信桥接、Bubblewrap 隔离与启停方式。
- [Freehand：终端编程助手](freehand.md)：Freehand CLI 与 Web 界面配置说明。
- [OpenCode：终端编程助手](opencode.md)：第三方中文提示词合并与 `opencode.jsonc` 覆盖排障。

## 应用

- [Firefox：浏览器](firefox.md)：声明式语言包、书签、设置与扩展配置。
- [ChatGPT／Codex 桌面应用](codex-desktop.md)：不 follows 原因、Wayland IME 与托盘重启生效注意项。
- [Gemini 桌面应用](gemini-desktop.md)：上游 Arch 预编译包适配、RPATH 限制与 Electron 复用。
- [YesPlayMusic：桌面音乐播放器](yesplaymusic.md)：Go 二进制禁止 `patchelf --set-rpath` 踩坑与声明式插件挂载。
- [Obsidian：笔记应用](obsidian.md)：Obsidian CLI 用法与 1.13+ `--callout-color` 兼容性说明。
- [OBS：录屏与直播](obs.md)：PipeWire 捕获源与不启用 `wlrobs` 的崩溃记录。
- [DeepTutor](deeptutor.md)：已暂停启用的 AI 学习助手与完整恢复步骤。
- [本地模型聊天](qwen-roleplay.md)：已暂停启用的本机对话服务与权重恢复步骤。
- [ToDesk](todesk.md)：Surface 按需启停、免密提权与快捷键控制。
- [Guesthouse](guesthouse.md)：GPU-PV 虚拟机机制与主板 BIOS SVM 硬件要求。
- [小米互传](mishare.md)：Linux 与小米设备互传协议实现与桌面收发入口。
