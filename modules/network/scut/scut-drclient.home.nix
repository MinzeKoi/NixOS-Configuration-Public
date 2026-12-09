{ lib, pkgs, ... }:
let
	control = pkgs.writeShellApplication {
		name = "scut-drclient-control";
		runtimeInputs = with pkgs; [ coreutils jq libnotify util-linux zenity ];
		text = builtins.readFile ./scut-drclient-control.sh;
	};
in
{
	# ====== 校园网面板和状态栏共用一个用户入口 ======
	home.packages = [ control ];
	desktop.noctalia.scutControl = lib.getExe control;
	xdg.desktopEntries.scut-drclient = {
		name = "华工校园网认证";
		exec = "${lib.getExe control} panel";
		icon = "network-wired";
		categories = [ "Network" ];
	};
}
