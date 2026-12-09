# 系统功能目录（MOC）

按功能查阅当前配置：组件负责什么、如何使用、配置位置和必要的维护原因。设备的完整启用清单以 [hosts](../../hosts/) 下的系统与用户入口为准；安装成功不代表所有应用和硬件场景均经实机确认。

## 系统基础

- [Nix、Flakes 与 Home Manager](nix.md)：Nix 管理软件与系统配置；Flakes 锁定输入；Home Manager 声明用户程序与配置文件。
- [nh：部署与清理](nh.md)：nh 是本仓库日常使用的 NixOS 部署和旧 generation 清理工具。
- [引导、挂载与 Windows 重启](boot.md)：systemd-boot 提供 UEFI 系统引导；设备入口声明磁盘挂载与专用启动参数。
- [用户、区域与虚拟化状态](accounts-locale.md)：配置登录用户、权限组、中文区域及时区，并保留当前虚拟化选择。
- [最小安装配置](minimal-installation.md)：提供可配合新机器硬件模块使用的最小配置入口。

## 硬件支持

- [NVIDIA 双显卡](nvidia.md)：为惠普笔记本配置 NVIDIA 显卡支持。
- [Surface 补丁内核](surface-kernel.md)：为 Surface 提供 linux-surface 补丁内核，并冻结整条内核构建链。
- [AIC8800 USB 无线网卡](aic8800.md)：为台式机 AIC8800D80 二合一网卡提供外部 Wi-Fi 驱动和配套固件。
- [蓝牙与电源模式](bluetooth-power.md)：蓝牙连接外设，三台设备均启用 Xbox Series 手柄配对兼容设置，power-profiles-daemon 提供系统电源模式。

## 桌面与交互

- [niri：窗口管理与图形会话](niri.md)：窗口布局、显示器、工作区、快捷键和图形会话，含 Surface 内屏自动旋转与方向锁。
- [桌面 Portal 与图形授权](portals.md)：桌面 Portal 向应用提供录屏、文件选择和系统外观等桌面接口；Polkit 处理受控的图形授权。
- [Noctalia：启动器与状态栏](noctalia.md)：三台设备的应用启动器、状态栏、通知与锁屏。台式机主屏和副屏显示青萍 CO₂ 并提醒通风。
- [主题、字体与深浅模式](appearance.md)：管理 GTK、图标、鼠标指针、字体，并协调组件的系统深浅模式。
- [壁纸与 Overview 背景](wallpaper.md)：台式机用 Noctalia 选图，笔记本和 Surface 用 Waypaper。Quickshell 绘制带横向视差的 Niri 背景。
- [锁屏、熄屏与闲置挂起](idle.md)：Noctalia 提供锁屏，swayidle 管理闲置超时。
- [PipeWire：音频与媒体控制](audio.md)：PipeWire 提供系统音频和应用静音快捷键，PulseAudio 兼容层支持传统应用，playerctl 控制媒体播放器。
- [截图、取色与剪贴板](capture.md)：niri 提供截图，Satty 编辑截图，Hyprpicker 取色，Wayclip 提供剪贴板历史和文本插入。
- [文件与移动存储](storage.md)：Nautilus 提供文件界面，GVfs 支持回收站等文件访问，udisks2 与 udiskie 提供移动存储管理。

## 输入与网络

- [Fcitx5、Rime、万象 Pro 与墨奇音形](fcitx5-rime.md)：三台设备均启用墨奇音形和万象 Pro，可在 Rime 方案菜单切换。
- [NetworkManager：网络连接](networkmanager.md)：NetworkManager 管理有线、Wi-Fi 与连接配置，托盘小程序提供图形入口。
- [Mihomo：代理与分流](mihomo.md)：Mihomo 通过 TUN 和本地代理端口提供网络代理、DNS 与分流。
- [时区、RTC 与网络校时](time.md)：systemd-timesyncd 联网校时，RTC 设置保证与 Windows 双系统的时间约定一致。
- [OpenSSH：远程访问](openssh.md)：OpenSSH 提供远程终端和 SSH 文件传输的系统服务。
- [Tailscale：私有网络](tailscale.md)：三台设备开机恢复上次连接状态，支持快捷键和 Waybar 控制。
- [华工校园网认证](scut.md)：Web 登录服务处理校园 Wi-Fi 认证，台式机在后台运行学校原版 DrClient 并提供状态栏重连入口。

## 终端与开发

- [Alacritty：终端模拟器](alacritty.md)：Alacritty 提供图形终端窗口，承载 Fish 和终端程序。
- [CAVA](audio.md)：三台设备均可在终端显示单声道频谱。台式机和笔记本可通过 [Noctalia](noctalia.md) 切换本屏的桌面频谱。
- [Fish：交互式 Shell](fish.md)：Fish 负责终端中的交互命令、语法高亮和自动建议。
- [Fastfetch：系统信息与欢迎窗口](fastfetch.md)：Fastfetch 在终端展示系统信息，居中包装器用于登录欢迎窗口。
- [Vim 与基础命令行工具](vim-tools.md)：提供终端文本编辑、下载、文件浏览、空间统计和硬件信息工具。
- [Git 与 GitHub CLI](git.md)：Git 管理版本，GitHub CLI 提供账号登录与 HTTPS 凭据助手。
- [direnv 与 nix-direnv](direnv.md)：进入项目目录时按项目声明加载开发环境。
- [VS Code：开发编辑器](vscode.md)：提供图形代码编辑器及声明式扩展配置。
- [Google Antigravity](antigravity.md)：Surface 的 Google Antigravity 桌面应用。
- [Codex CLI](codex.md)：在台式机终端运行 Codex。
- [Codex 微信](codex-weixin.md)：台式机默认关闭的微信桥接。
- [OpenCode：终端编程助手](opencode.md)：提供 OpenCode 程序，并部署配套中文指令与提示词。
- [LaTeX：中文排版与参考文献](latex.md)：TeX Live 提供排版工具链，VS Code LaTeX Workshop 提供编辑与预览。
- [scanmem：进程内存工具](scanmem.md)：提供进程内存搜索工具，用于需要时的本机调试。

## 应用

- [Firefox：浏览器](firefox.md)：提供日常网页浏览，并声明语言包、书签、设置和扩展。
- [ChatGPT／Codex 桌面应用](codex-desktop.md)：通过 codex-desktop-linux 社区打包与 Home Manager 模块提供桌面应用。
- [SPlayer：音乐播放器](splayer.md)：通过独立固定的 Nixpkgs 输入提供经典版 `splayer`。
- [Obsidian：笔记应用](obsidian.md)：提供本地 Markdown 笔记与知识管理应用。
- [OBS：录屏与直播](obs.md)：OBS Studio 负责屏幕录制与直播，音频捕获插件补充 PipeWire 支持。
- [微信](wechat.md)：提供微信通讯。
- [QQ](qq.md)：提供 QQ 通讯。
- [Telegram](telegram.md)：提供 Telegram 桌面通讯。
- [WPS Office](wps.md)：提供文档、表格与演示文稿办公应用。
- [Pandoc](pandoc.md)：提供文档格式转换命令。
- [VLC](vlc.md)：提供本地及网络媒体播放。
- [DeepTutor](deeptutor.md)：台式机运行 AI 学习助手，通过 Ollama 在本机生成 Embedding，手机通过 Tailscale 打开网页。
- [本地模型聊天](qwen-roleplay.md)：台式机通过 AMD Vulkan 运行 OmniDimen-e-27B，手机和电脑经 Tailscale 打开 SillyTavern。
- [Google Chrome](chrome.md)：提供另一套网页浏览器。
- [Steam](steam.md)：提供游戏平台及 NixOS 集成。
- [HMCL](hmcl.md)：提供 Minecraft 启动器。
- [ToDesk](todesk.md)：提供远程桌面服务。
- [File Roller](file-roller.md)：提供图形压缩包查看与解压操作。
- [计算器](calculator.md)：GNOME Calculator 提供图形计算器。
- [时钟](clocks.md)：GNOME Clocks 提供时钟、闹钟与计时工具。
- [日历](calendar.md)：GNOME Calendar 提供图形日历。
- [Mission Center](mission-center.md)：提供图形任务与系统资源管理界面。
- [qView](qview.md)：提供图形图片查看器。
- [小米互传](mishare.md)：通过手机自带小米互传进行 Linux 与设备间文件收发，提供桌面入口。

