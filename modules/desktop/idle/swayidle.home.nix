{ config, pkgs, lib, ... }:
let
	dimTimeout = config.desktop.idle.dimTimeout;
	brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl --class=backlight";
	idleBacklight = pkgs.writeShellApplication {
		name = "idle-backlight";
		runtimeInputs = [ pkgs.coreutils ];
		text = ''
			state="$XDG_RUNTIME_DIR/swayidle-backlight"
			umask 077

			# 等待前一次亮度操作结束，重复触发也只保留第一次的亮度。
			exec 9>"$state.lock"
			${pkgs.util-linux}/bin/flock 9
			case "$1" in
				dim)
					[[ ! -f "$state" ]] || exit 0
					current=$(${brightnessctl} get)
					maximum=$(${brightnessctl} max)
					target=$(( (maximum * 15 + 50) / 100 ))
					# 背光原本就很暗时，无需预警，也避免调亮屏幕。
					(( target >= 1 && current > target )) || exit 0
					printf '%s\n' "$current" > "$state"
					${brightnessctl} --min-value=1 set "$target"
					;;
				restore)
					[[ -f "$state" ]] || exit 0
					read -r original < "$state"
					${brightnessctl} --min-value=1 set "$original"
					rm -- "$state"
					;;
			esac
		'';
	};
	restoreBacklight = "${idleBacklight}/bin/idle-backlight restore";
in
{
	# ====== 闲置超时选项 ======
	options.desktop.idle.lockCommand = lib.mkOption {
		type = lib.types.str;
		default = "${config.programs.hyprlock.package}/bin/hyprlock";
		description = "达到锁屏超时时执行的命令。";
	};

	options.desktop.idle.dimTimeout = lib.mkOption {
		type = lib.types.nullOr lib.types.ints.positive;
		default = null;
		description = "可选的闲置暗屏预警秒数。";
	};

	options.desktop.idle.suspendTimeout = lib.mkOption {
		type = lib.types.nullOr lib.types.ints.positive;
		default = null;
		description = "可选的闲置挂起秒数；锁屏与熄屏保持原有超时。";
	};

	config = {
		home.packages = [ pkgs.swayidle ];
		# ====== 闲置管理，与图形会话一同启停 ======
		services.swayidle = {
			enable = true;
			# 不使用默认的 -w，避免等待锁屏退出而积压熄屏和挂起事件。
			extraArgs = [ ];
			timeouts = lib.optional (dimTimeout != null) {
				timeout = dimTimeout;
				command = "${idleBacklight}/bin/idle-backlight dim";
				resumeCommand = restoreBacklight;
			} ++ [
				{
					timeout = 300;
					command = config.desktop.idle.lockCommand;
				}
				{
					timeout = 600;
					command = "${pkgs.niri}/bin/niri msg action power-off-monitors";
					resumeCommand = "${pkgs.niri}/bin/niri msg action power-on-monitors";
				}
			] ++ lib.optional (config.desktop.idle.suspendTimeout != null) {
				timeout = config.desktop.idle.suspendTimeout;
				command = "${pkgs.systemd}/bin/systemctl suspend";
			};
		};
		# 服务重启或退出时也恢复背光。
		systemd.user.services.swayidle.Service.ExecStopPost =
			lib.mkIf (dimTimeout != null) restoreBacklight;
	};
}
