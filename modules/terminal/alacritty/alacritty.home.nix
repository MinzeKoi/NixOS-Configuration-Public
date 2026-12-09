{ pkgs, ... }:
{
	# ====== 终端程序与配置 ======
	home.packages = [ pkgs.alacritty ];
	xdg.configFile."alacritty/alacritty.toml" = {
		force = true;
		source = ./alacritty.toml;
	};
}
