{ lib, pkgs, ... }:
{
  # ====== Wayland 播放、进度预览与媒体控制 ======
  programs.mpv = {
    enable = true;
    scripts = with pkgs.mpvScripts; [
      uosc
      thumbfast
      mpris
    ];
    config = {
      vo = "gpu-next";
      gpu-context = "wayland";
      hwdec = "auto-safe";
      osc = false;
      osd-bar = false;
      border = false;
      sub-font = "Noto Sans CJK SC";
      keep-open = true;
      save-position-on-quit = true;
    };
    scriptOpts.thumbfast = {
      network = false;
      hwdec = true;
    };
  };

  # ====== 默认视频播放器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "video/3gpp"
      "video/mp2t"
      "video/mp4"
      "video/mpeg"
      "video/ogg"
      "video/quicktime"
      "video/webm"
      "video/x-flv"
      "video/x-m4v"
      "video/x-matroska"
      "video/x-ms-wmv"
      "video/x-msvideo"
    ] (_: "mpv.desktop");
  };
}
