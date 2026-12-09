{ config, lib, pkgs, ... }:
let
	inherit (import ../bar-tools.nix { inherit pkgs lib; }) notifyReplace;
in
{
	options.desktop.niri = {
		configFile = lib.mkOption {
			type = lib.types.path;
			description = "设备提供的 Niri 原生配置。";
		};
		switchBindings = lib.mkOption {
			type = lib.types.lines;
			default = builtins.readFile ./modules/legacy-switch-binds.kdl;
			description = "设备的状态栏开关与服务快捷键。";
		};
		focusRingFile = lib.mkOption {
			type = lib.types.nullOr lib.types.str;
			default = null;
			description = "主题提供的聚焦边框配色文件路径。";
		};
	};

	config = {
		# ====== 图形会话与共用 KDL ======
		# 由用户服务启动代理，避免软件包的 XDG 自动启动项再启动一份。
		services.polkit-gnome.enable = true;
		systemd.user.services.polkit-gnome.Unit.Requisite = [ "graphical-session.target" ];
		home.packages = with pkgs; [
			xwayland-satellite
			(writeShellApplication {
				name = "niri-toggle-window-mute";
				runtimeInputs = [ niri pulseaudio python3 xprop libnotify notifyReplace ];
				text = ''
					exec python3 ${./toggle-window-mute.py}
				'';
			})
			(writeShellApplication {
				name = "niri-confirm-power-action";
				runtimeInputs = [ niri systemd util-linux zenity ];
				text = ''
					case "${"$"}{1:-}" in
						display-off)
							label="关闭显示屏"
							action=(niri msg action power-off-monitors)
							;;
						suspend)
							label="挂起系统"
							action=(systemctl suspend)
							;;
						shutdown)
							label="立即关机"
							action=(shutdown -h now)
							;;
						*) exit 2 ;;
					esac

					exec 9>"$XDG_RUNTIME_DIR/niri-confirm-power-action.lock"
					flock -n 9 || exit 0

					if zenity --question --title="$label" --text="确定要${"$"}{label}吗？" \
						--ok-label="$label" --cancel-label="取消" --no-wrap; then
						"${"$"}{action[@]}"
					fi
				'';
			})
		];
		xdg.configFile = {
			"niri/config.kdl" = {
				force = true;
				# 配色由主题运行时生成，首次启动时可先加载基础配置。
				text = builtins.readFile config.desktop.niri.configFile + "\ninclude \"./switch-binds.kdl\"\n"
					+ lib.optionalString (config.desktop.niri.focusRingFile != null)
						"\ninclude optional=true ${builtins.toJSON config.desktop.niri.focusRingFile}\n";
			};
			"niri/switch-binds.kdl".text = config.desktop.niri.switchBindings;
			"niri/modules" = { force = true; source = ./modules; };
		};
	};
}
