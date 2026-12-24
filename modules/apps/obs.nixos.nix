{
  pkgs,
  ...
}:
{

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      # 注意：不要添加 wlrobs —— 其 dmabuf 源在 niri 上渲染时崩溃（无效 wayland proxy）
      # niri 录屏请用 OBS 内置的"屏幕捕获 (PipeWire)"源（需 xdg-desktop-portal-gnome）
      obs-pipewire-audio-capture # 音频捕获支持
      # 根据需要添加其他插件...
    ];
  };

}
