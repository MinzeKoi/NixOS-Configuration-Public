{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [ qview ];

  # ====== 图片查看设置 ======
  xdg.configFile."qView/qView.conf" = {
    force = true;
    text = lib.generators.toINI { } {
      General = {
        configversion = pkgs.qview.version;
        firstlaunch = true;
      };
      options = {
        updatenotifications = false;
        filteringenabled = true;
        scalingenabled = true;
        scalingtwoenabled = true;
      };
    };
  };

  # ====== 默认图片查看器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "image/apng"
      "image/avif"
      "image/bmp"
      "image/gif"
      "image/heic"
      "image/heif"
      "image/jpeg"
      "image/jxl"
      "image/png"
      "image/svg+xml"
      "image/tiff"
      "image/webp"
      "image/x-icon"
    ] (_: "com.interversehq.qView.desktop");
  };
}
