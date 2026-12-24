# PipeWire：音频与媒体控制

PipeWire 提供系统音频，PulseAudio 兼容层支持传统应用，playerctl 控制媒体播放器。

适用设备：三台设备。

系统关闭 PulseAudio 服务，由 PipeWire 提供 PulseAudio 与 ALSA 兼容层，并通过 rtkit 提供实时调度。ALSA 兼容层也支持 32 位程序。alsa-lib、pulseaudio 客户端工具和 pavucontrol 随音频功能安装。

WirePlumber 为兼容的蓝牙耳机启用 SBC-XQ、mSBC 和硬件音量控制。实际使用的编解码器取决于耳机与当前音频模式。

niri 的音量、扬声器静音与麦克风静音快捷键使用 wpctl，播放、暂停、上一首和下一首使用 playerctl。Noctalia 的媒体信息与控制依赖播放器提供的 MPRIS 接口。

按 `Win+G` 切换当前窗口所属应用的静音状态，解除静音后恢复之前的音量。快捷键作用于该应用已有的播放流。多个窗口共用应用进程时会一起切换，当前应用没有可识别的播放流时按键无动作。

在任一设备的终端运行 `cava` 即可查看单声道频谱。CAVA 将左右声道取平均。首次部署将已有的 `~/.config/cava/config` 备份为 `config.before-home-manager`，同名旧备份会保留为带编号的文件。

终端 CAVA 将 `noise_reduction` 设为 50，减轻频谱柱的细碎抖动，并保留快歌鼓点之间的落差。

## 配置位置

- [modules/desktop/audio.nixos.nix](../../modules/desktop/audio.nixos.nix)
- [modules/desktop/media.home.nix](../../modules/desktop/media.home.nix)
- [modules/terminal/cava.home.nix](../../modules/terminal/cava.home.nix)
- [modules/desktop/niri/modules/binds.kdl](../../modules/desktop/niri/modules/binds.kdl)

[返回功能目录](_MOC_.md)
