{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  arkePkg = inputs.arke-packages.packages.${pkgs.stdenv.hostPlatform.system}.arke;
  arkeDesktopId = "io.github.koimsurai.Arke.desktop";
in
{
  # ====== 视频缩略图与运行环境变量 ======
  # arke-video-host 已由上游打包注入 GStreamer 插件；保留 ffmpegthumbnailer 供共享缩略图缓存使用。
  home.packages = [ pkgs.ffmpegthumbnailer ];
  # Home Manager 管理只读 mimeapps.list 与 D-Bus 激活文件，禁止 Arke 启动时尝试改写。
  # 不再设置 TERMINAL=ghostty，让 Arke 优先命中内置的 xdg-terminal-exec --dir=<目录>。
  home.sessionVariables = {
    ARKE_NO_FOLDER_HANDLER = "1";
  };
  systemd.user.sessionVariables = {
    ARKE_NO_FOLDER_HANDLER = "1";
  };

  # ====== 默认目录处理器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = arkeDesktopId;
      "x-directory/normal" = arkeDesktopId;
    };
  };

  # ====== org.freedesktop.FileManager1 会话总线激活 ======
  # 首行注释需与 Arke folder_handler.rs 的 MARK 完全一致，Arke 启动后才会接管总线名称。
  # 配合 SystemdService 单元让 dbus-broker 在图形会话环境下按需激活 Arke。
  xdg.dataFile."dbus-1/services/org.freedesktop.FileManager1.service" = {
    force = true;
    text = lib.concatLines [
      ''# Written by Arke, which answers for the file manager while "Open folders in Arke" is on; it removes this file when that is turned off.''
      "[D-BUS Service]"
      "Name=org.freedesktop.FileManager1"
      "Exec=${lib.getExe arkePkg} --file-manager-service"
      "SystemdService=arke-file-manager.service"
    ];
  };

  systemd.user.services.arke-file-manager = {
    Unit = {
      Description = "Arke FileManager1 D-Bus 激活服务";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "org.freedesktop.FileManager1";
      ExecStart = "${lib.getExe arkePkg} --file-manager-service";
    };
  };

  # ====== GTK 文件选择器目录优先 ======
  dconf.settings = {
    "org/gtk/gtk4/settings/file-chooser".sort-directories-first = true;
    "org/gtk/settings/file-chooser".sort-directories-first = true;
  };
}
