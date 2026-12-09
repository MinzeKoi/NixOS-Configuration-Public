{ pkgs, ... }:
{
# ====== 校园网 Web 认证 ======
# niri 没有 GNOME Shell 的认证窗口；连上校园 Wi-Fi 时由用户会话打开浏览器。
systemd.user.services.scut-portal = let
	portal = pkgs.writeShellApplication {
		name = "scut-portal";
		runtimeInputs = with pkgs; [ networkmanager curl xdg-utils ];
		text = builtins.readFile ./scut-portal.sh;
	};
in {
	Unit = {
		Description = "校园网登录页";
		After = [ "graphical-session.target" ];
		PartOf = [ "graphical-session.target" ];
	};
	Service = {
		ExecStart = "${portal}/bin/scut-portal";
		Restart = "always";
		RestartSec = 5;
	};
	Install.WantedBy = [ "graphical-session.target" ];
};

}
