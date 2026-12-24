{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.desktop.appearance;
  palette =
    mode:
    pkgs.linkFarm "desktop-theme-${mode}" (
      lib.mapAttrsToList (name: resource: {
        inherit name;
        path = resource.${mode};
      }) cfg.resources
    );
  # ====== 系统外观协调 ======
  desktopTheme = pkgs.writeShellApplication {
    name = "desktop-theme";
    runtimeInputs = with pkgs; [
      glib
      systemd
      util-linux
      libnotify
      coreutils
      diffutils
      dbus
    ];
    runtimeEnv = {
      GSETTINGS_BACKEND = "dconf";
      DESKTOP_THEME_RESTART_SERVICES = lib.concatStringsSep " " cfg.restartServices;
      DESKTOP_THEME_DARK = "${palette "dark"}";
      DESKTOP_THEME_LIGHT = "${palette "light"}";
      DESKTOP_THEME_STATE = "${config.xdg.stateHome}/desktop-theme";
      GIO_EXTRA_MODULES = "${lib.getLib pkgs.dconf}/lib/gio/modules";
      GSETTINGS_SCHEMA_DIR = "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}/glib-2.0/schemas";
    };
    text = builtins.readFile ./desktop-theme.sh;
  };
in
{
  imports = [ ./interface.nix ];
  desktop.appearance.enable = true;
  home.packages = [ desktopTheme ];
  # 部署时初始化，组件第一次打开即可读取完整配色。
  home.activation.desktopTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    		run ${lib.getExe desktopTheme} sync
    	'';
}
