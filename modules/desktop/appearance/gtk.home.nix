{ config, pkgs, ... }:
let
  font = config.gtk.font;
  # Qt 5 的 GTK3 插件不读控件配色，因此两代 Qt 都使用可切换的 Adwaita 样式。
  qtTheme =
    style: icons:
    pkgs.writeText "qt-${style}.conf" ''
      		[Appearance]
      		style=${style}
      		icon_theme=${icons}

      		[Fonts]
      		general="${font.name},${toString font.size}"
      	'';
in
{
  # ====== GTK 主题与字体 ======
  home.packages = with pkgs; [
    gnome-themes-extra
    papirus-icon-theme
  ];

  gtk = {
    enable = true;
    font = {
      name = "MiSans";
      size = 10;
    };
  };

  # ====== Qt 主题联动 ======
  qt = {
    enable = true;
    platformTheme.name = "qtct";
    style.package = with pkgs; [
      adwaita-qt
      adwaita-qt6
    ];
  };
  desktop.appearance.resources."qt.conf" = {
    dark = qtTheme "adwaita-dark" "Papirus-Dark";
    light = qtTheme "adwaita" "Papirus-Light";
  };
  # 两代 Qt 从同一份运行时配置读取配色，切换时只替换一次文件。
  xdg.configFile =
    let
      qtConfig = config.lib.file.mkOutOfStoreSymlink "${config.xdg.stateHome}/desktop-theme/qt.conf";
    in
    {
      "qt5ct/qt5ct.conf".source = qtConfig;
      "qt6ct/qt6ct.conf".source = qtConfig;
    };
}
