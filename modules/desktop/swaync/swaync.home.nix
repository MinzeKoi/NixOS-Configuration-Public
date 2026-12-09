{ pkgs, ... }:
{
	home.packages = [ pkgs.libnotify ];

	# ====== 通知弹窗、历史与勿扰 ======
	services.mako.enable = false;
	services.swaync = {
		enable = true;
		settings = {
			positionX = "right";
			positionY = "top";
			control-center-positionY = "bottom";
			control-center-margin-bottom = 8;
			control-center-margin-right = 8;
			control-center-width = 380;
			control-center-height = 480;
			fit-to-screen = false;
			notification-window-width = 360;
			widgets = [ "title" "dnd" "notifications" ];
		};
		style = ''
			.control-center, .notification {
				font-family: MiSans, sans-serif;
				border-radius: 10px;
			}
		'';
	};
}
