{ pkgs, ... }:
let
  wps = pkgs.symlinkJoin {
    name = "wpsoffice-cn-wrapped";
    paths = [ pkgs.wpsoffice-cn ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    # WPS 自带 Qt 5，通过 XWayland 启动并沿用系统的 Fcitx 输入设置。
    postBuild = ''
      			for app in wps et wpp wpspdf; do
      				rm "$out/bin/$app"
      				makeWrapper "${pkgs.wpsoffice-cn}/bin/$app" "$out/bin/$app" \
      					--set QT_QPA_PLATFORM xcb \
      					--set QT_ENABLE_HIGHDPI_SCALING 1 \
      					--set QT_SCALE_FACTOR_ROUNDING_POLICY PassThrough
      			done
      		'';
  };
in
{
  home.packages = [ wps ];

  # ====== 默认 Office 文件关联 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/msword" = "wps-office-wps.desktop";
      "application/rtf" = "wps-office-wps.desktop";
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" =
        "wps-office-wps.desktop";
      "application/wps-office.wps" = "wps-office-wps.desktop";

      "application/vnd.ms-excel" = "wps-office-et.desktop";
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = "wps-office-et.desktop";
      "application/wps-office.et" = "wps-office-et.desktop";

      "application/vnd.ms-powerpoint" = "wps-office-wpp.desktop";
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" =
        "wps-office-wpp.desktop";
      "application/vnd.openxmlformats-officedocument.presentationml.slideshow" = "wps-office-wpp.desktop";
      "application/wps-office.dps" = "wps-office-wpp.desktop";
    };
  };
}
