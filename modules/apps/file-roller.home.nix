{ lib, pkgs, ... }:
{
  # ====== 图形归档工具与命令行后端 ======
  home.packages = with pkgs; [
    file-roller
    _7zz
    unrar
    unzip
    unar
  ];

  # ====== 默认压缩包处理器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "application/bzip2"
      "application/gzip"
      "application/vnd.rar"
      "application/x-7z-compressed"
      "application/x-bzip-compressed-tar"
      "application/x-compressed-tar"
      "application/x-tar"
      "application/x-xz"
      "application/x-xz-compressed-tar"
      "application/x-zstd-compressed-tar"
      "application/zip"
      "application/zstd"
    ] (_: "org.gnome.FileRoller.desktop");
  };
}
