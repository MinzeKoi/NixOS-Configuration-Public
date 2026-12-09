{ pkgs, lib, configHome ? null, menuBackend ? "noctalia", excludedPowerProfiles ? [], nvidiaSmi ? null }:
let
	# ====== 用通知 ID 兼容只支持标准替换机制的 Noctalia ======
	notifyReplace = pkgs.writeShellApplication {
		name = "desktop-notify-replace";
		runtimeInputs = with pkgs; [ libnotify systemd util-linux ];
		text = ''
			module=$1
			shift
			hint="string:x-canonical-private-synchronous:$module"
			if [[ -z "''${XDG_RUNTIME_DIR:-}" ]]; then
				exec notify-send -h "$hint" "$@"
			fi
			state="$XDG_RUNTIME_DIR/desktop-notify-$module"
			exec 9>"$state.lock"
			flock 9
			owner=$(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus \
				org.freedesktop.DBus GetNameOwner s org.freedesktop.Notifications 2>/dev/null) || owner=
			replace=()
			if [[ -n "$owner" && -r "$state" ]]; then
				{
					IFS= read -r saved_owner
					IFS= read -r saved_id
				} < "$state" || true
				if [[ "$owner" == "$saved_owner" && "$saved_id" =~ ^[0-9]+$ ]]; then
					replace=(--replace-id "$saved_id")
				fi
			fi
			id=$(notify-send --print-id "''${replace[@]}" -h "$hint" "$@")
			if [[ -n "$owner" && "$id" =~ ^[0-9]+$ ]]; then
				printf '%s\n' "$owner" "$id" > "$state"
			fi
		'';
	};

	# ====== 按服务提供的顺序循环电源计划，跳过硬件不支持的模式 ======
	powerProfileCycle = pkgs.writeShellApplication {
		name = "power-profile-cycle";
		runtimeInputs = with pkgs; [ power-profiles-daemon gnused util-linux notifyReplace ];
		text = ''
			exec 9>"''${XDG_RUNTIME_DIR:?}/power-profile-cycle.lock"
			flock -n 9 || exit 0
			trap 'desktop-notify-replace power-profile-cycle "电源计划" "切换失败" || true' ERR
			current=$(powerprofilesctl get)
			available=$(LC_ALL=C powerprofilesctl list)
			mapfile -t availableProfiles < <(printf '%s\n' "$available" | sed -nE 's/^[ *]*(performance|balanced|power-saver):[[:space:]]*$/\1/p')
			excludedProfiles=(${lib.escapeShellArgs excludedPowerProfiles})
			profiles=()
			for profile in "''${availableProfiles[@]}"; do
				for excluded in "''${excludedProfiles[@]}"; do
					[[ "$profile" == "$excluded" ]] && continue 2
				done
				profiles+=("$profile")
			done
			if (( ''${#profiles[@]} == 0 )); then
				desktop-notify-replace power-profile-cycle "电源计划" "未找到可用的电源计划" || true
				exit 1
			fi
			step=1
			if [[ "''${1:-}" == "--reverse" ]]; then
				step=-1
			fi
			next="''${profiles[0]}"
			for index in "''${!profiles[@]}"; do
				if [[ "''${profiles[$index]}" == "$current" ]]; then
					next="''${profiles[$(( (index + step + ''${#profiles[@]}) % ''${#profiles[@]} ))]}"
					break
				fi
			done
			if [[ "$next" != "$current" ]]; then
				powerprofilesctl set "$next"
			fi
			case "$next" in
				performance) label="性能" ;;
				balanced) label="均衡" ;;
				power-saver) label="节能" ;;
			esac
			desktop-notify-replace power-profile-cycle "电源计划" "$label" || true
		'';
	};
	# ====== 性能采集器，固定解释器与命令路径 ======
	performance = pkgs.writeShellApplication {
		name = "waybar-performance";
		runtimeInputs = with pkgs; [ python3 iproute2 pciutils ];
		runtimeEnv = lib.optionalAttrs (nvidiaSmi != null) {
			NVIDIA_SMI = nvidiaSmi;
		};
		text = ''
			exec python3 ${pkgs.writeText "waybar-performance.py" (builtins.readFile ./waybar/config-files/scripts/performance.py)} "$@"
		'';
	};
	menuPackage = pkgs.${menuBackend};
	# ====== 窗口操作与截图共用设备所选的候选菜单 ======
	windowActions = pkgs.writeShellApplication {
		name = "waybar-window-actions";
		runtimeEnv = {
			WAYBAR_MENU_BACKEND = menuBackend;
		} // lib.optionalAttrs (menuBackend == "fuzzel") {
			WAYBAR_MENU_CONFIG = assert configHome != null; "${configHome}/fuzzel/waybar-menu.ini";
		};
		runtimeInputs = with pkgs; [ python3 niri menuPackage wl-clipboard notifyReplace ];
		text = ''
			exec python3 ${pkgs.writeText "waybar-window-actions.py" (builtins.readFile ./waybar/config-files/scripts/window-actions.py)} "$@"
		'';
	};
	powerScreenshot = pkgs.writeShellApplication {
		name = "waybar-power-screenshot";
		runtimeEnv.WAYBAR_MENU_BACKEND = menuBackend;
		runtimeInputs = with pkgs; [ menuPackage niri satty wl-clipboard libnotify ];
		text = builtins.readFile ./waybar/config-files/scripts/power-screenshot.sh;
	};
	# ====== 标题清理使用正则分步处理，保留原始标题供悬停与复制 ======
	windowTitle = pkgs.writeShellApplication {
		name = "waybar-window-title";
		runtimeInputs = with pkgs; [ python3 ];
		text = ''
			exec python3 ${pkgs.writeText "waybar-window-title.py" (builtins.readFile ./waybar/config-files/scripts/window-title.py)} "$@"
		'';
	};
in
{
	inherit notifyReplace powerProfileCycle performance windowActions windowTitle powerScreenshot;
}
