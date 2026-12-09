{ lib, pkgs, ... }:
let
	videoPlugins = with pkgs.gst_all_1; [
		gst-plugins-bad
		gst-plugins-ugly
		gst-libav
	];
in
{
	# ====== 视频解码与空格预览 ======
	environment.systemPackages = [ pkgs.sushi ] ++ videoPlugins;
	environment.sessionVariables.GST_PLUGIN_PATH_1_0 = lib.makeSearchPath "lib/gstreamer-1.0" videoPlugins;
	services.dbus.packages = [ pkgs.sushi ];

	# ====== 终端右键菜单 ======
	programs.nautilus-open-any-terminal = {
		enable = true;
		terminal = "alacritty";
	};
}
