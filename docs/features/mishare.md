# 小米互传

通过手机自带小米互传进行 Linux 与设备间文件收发，提供桌面入口。

适用设备：三台设备。

## 接收与发送

启动器搜索“小米互传”切换接收，服务不默认自启，退出图形会话时停止。台式机在 Noctalia 的「后台服务」中切换接收和选择文件发送，默认快捷键是 `Mod+Alt+F3`。其他设备状态栏的 󰒗 左键切换接收、右键选文件发送，`Mod+F3` 切换接收。

蓝牙广播和扫描就绪后，桌面只提示一次“小米互传已开启”。通知会显示发送设备应选择的电脑名称。启动失败时，切换入口会提示查看服务日志。

收到请求时，确认框显示发送方的设备名和四位十六进制 ID。确认框会清除设备名里的控制字符和换行，并限制显示长度。默认选中“拒绝”。关闭窗口、按 Esc 或等待 20 秒都会拒绝请求。接收任务结束后，手机可以用同一请求重试。发现阶段的广播去重窗口为 25 秒。

接收文件保存至 `~/Downloads/MiShare`，遇到同名文件时加前缀。文件名超过 180 个 UTF-8 字节时，优先缩短主文件名，保留 `.pdf`、`.tar.gz` 等扩展名。传输按声明长度和可用的 MD5 核对，失败时清理临时文件。

启动器搜索“小米互传发送”，选择文件、接收设备并确认临时占用 Wi-Fi。手机应打开互传“接收”并保持亮屏；只有控制中心开关可能没有电脑通道广播。设备列表为空时重新开启手机接收再试。

选文件时先检查能否打开文件及其大小。选定接收设备并确认后，发送端会提示“正在校验文件…”，并在后台计算 MD5。切换到临时热点前完成校验。发送期间若源文件读不到或发生变化，发送端会提示失败并结束传输。

Nautilus 本地普通文件右键提供“小米互传到其他设备…”，跳过文件选择。支持多选普通文件，目录、符号链接、远程位置不提供菜单；目录先打包。首次部署扩展后 `nautilus -q` 并重开文件管理器。

当前单次最多 255 个普通文件、总大小 2 GiB；多文件、不同手机及网卡兼容不等同于既有单文件真机结果。已确认的收发设备包括 Redmi Note 14 系列 HyperOS 3，发送记录为 Surface 至 Redmi Note 14 Pro+。

对方接受后最多等待 60 秒建立连接。连接后连续 60 秒没有传输活动会结束发送。默认总时长上限为 1800 秒，从对方接受时算起，可用 `--transfer-seconds` 调整。

## 证书准备

发送需使用手机互传组件 APK 中的厂商内置信任材料。出于安全与版权原因，本公开仓库不随代码分发提取后的 `tls.pem`。

使用发送功能前（或手机互传组件更新后不再信任旧证书时），可用 `adb` 从手机拉取互传组件 APK 并导入到本机 `$XDG_DATA_HOME/mishare-linux/tls/tls.pem`（默认位于 `~/.local/share/mishare-linux/tls/tls.pem`）：

```bash
nix shell nixpkgs#android-tools -c bash -c '
  apk_path=$(adb shell pm path com.miui.mishare.connectivity | head -n1 | cut -d: -f2 | tr -d "\r")
  adb pull "$apk_path" /tmp/mishare.apk
'
mishare-import-certificate /tmp/mishare.apk
rm -f /tmp/mishare.apk
```

导入器识别 BKS v2，校验完整性并检查证书和私钥是否匹配，校验通过后原子写入本地 `tls.pem`。厂商内置材料仅用于本机协议兼容，请勿提交到公开仓库。

## 临时网络与维护

收发共用单实例锁。发送暂停已运行的接收服务，退出时只恢复原先开启的服务。临时连接通过 NetworkManager D-Bus 创建，退出自动清理，并尝试恢复原 Wi-Fi；若用户主动切网，不覆盖其选择。

已有发送任务或接收服务恢复失败时，发送入口会弹出桌面通知。

手机电脑接收分支固定访问 192.168.137.1:9999，发送热点网段不能随意改。HTTPS 服务绑定所选接口与热点地址，只提供所选文件，匹配设备/任务及用户同意后开放；NetworkManager 共享模式也可能给热点客户端提供上网。

接收手机文件时，HTTPS 证书身份不验证；下载禁用环境代理和重定向，限制直连网段与实际 Wi-Fi 路由。手机 VPN 曾导致连接热点后下载超时，关闭手机 VPN 后在电脑 Mihomo 开启时完成接收。不能只根据发现成功判断后续传输链路正常。

服务日志入口为 `journalctl --user -u mishare.service`。仓库只保留已部署桌面入口及共用实现，不恢复临时 nix shell 手动启动包装器。

## 配置位置

三台电脑在各自的 `home.nix` 中设置 `apps.mishare.deviceName`，分别使用 `desktop-1`、`laptop-1` 和 `surface-1`。名称用于收发两端生成设备 ID，长度为 1 到 12 个 UTF-8 字节。

`apps.mishare.toggleShortcut` 控制状态提示里的快捷键，默认是 `Mod+F3`。台式机设置为 `Mod+Alt+F3`。实际绑定由 Niri 配置提供。

- [modules/apps/mishare/mishare.home.nix](../../modules/apps/mishare/mishare.home.nix)
- [modules/apps/mishare/scripts/](../../modules/apps/mishare/scripts/)

[返回功能目录](_MOC_.md)
