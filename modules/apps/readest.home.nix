{ pkgs, ... }:
{
  # ====== 电子书阅读与文件关联 ======
  home.packages = [ pkgs.readest ];
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/epub+zip" = "readest.desktop";
      "application/x-mobipocket-ebook" = "readest.desktop";
    };
  };
}
