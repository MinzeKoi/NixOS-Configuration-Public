{ config, lib, pkgs, ... }:
let
	appearance = config.desktop.appearance;
	palettes = import ../appearance/palettes.nix;
	colors = name: import ./colors.nix { inherit pkgs name; colors = palettes.${name}; };
in
{
imports = [ ../appearance/interface.nix ];

home.packages = [ pkgs.fuzzel ];
desktop.appearance.resources = lib.mkIf appearance.enable {
	"fuzzel.ini" = { dark = colors "dark"; light = colors "light"; };
};

xdg.configFile."fuzzel/fuzzel.ini" = {
	force = true;
	# include 放在主配置之前，保留启动器原有布局与行为。
	text = lib.optionalString appearance.enable "include=${config.xdg.stateHome}/desktop-theme/fuzzel.ini\n" + builtins.readFile ./fuzzel.ini;
};

# 窗口列表和操作菜单应立即展示选项，其余外观继续继承主配置。
xdg.configFile."fuzzel/waybar-menu.ini".text = ''
	include=${config.xdg.configHome}/fuzzel/fuzzel.ini
	[main]
	hide-before-typing=no
'';

}
