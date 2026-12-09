{ lib, osConfig, pkgs, ... }:
let
	tailscale = lib.getExe' osConfig.services.tailscale.package "tailscale";
	timeout = lib.getExe' pkgs.coreutils "timeout";
in
{
	# ====== niri 和 Waybar 共用 Tailscale 操作 ======
	home.packages = [
		(pkgs.writeShellApplication {
			name = "tailscale-control";
			runtimeInputs = with pkgs; [ alacritty jq libnotify util-linux ];
			text = ''
				read_state() {
					${timeout} 3s ${tailscale} status --json --peers=false 2>/dev/null | jq -er '.BackendState'
				}

				notify() {
					notify-send -h string:x-canonical-private-synchronous:tailscale "Tailscale" "$1" || true
				}

				action="''${1:-}"
				case "$action" in
					status)
						case "$(read_state || true)" in
							Running) class=active; label="已连接"; click="断开";;
							Stopped) class=inactive; label="已断开"; click="连接";;
							Starting) class=pending; label="正在连接"; click="取消连接";;
							NoState) class=inactive; label="初始化中或尚未登录"; click="连接";;
							NeedsLogin) class=inactive; label="需要登录"; click="打开登录终端";;
							NeedsMachineAuth) class=pending; label="等待设备审批"; click="查看审批提示";;
							*) class=failed; label="服务不可用"; click="重试";;
						esac
						jq -cn --arg class "$class" --arg tooltip "Tailscale · $label"$'\n'"左键：$click" \
							'{text: "󰖂", $class, $tooltip}'
						exit 0
						;;
					connect|toggle) ;;
					*) exit 2 ;;
				esac

				exec 9>"''${XDG_RUNTIME_DIR:?}/tailscale-control.lock"
				flock -n 9 || exit 0

				state=$(read_state || true)
				case "$state" in
					Running|Starting)
						if [[ "$action" == toggle ]]; then
							if ! ${tailscale} down >/dev/null 2>&1; then
								notify "断开失败，请运行 tailscale status 查看状态。"
								exit 1
							fi
							notify "已断开"
						elif [[ "$state" == Running ]]; then
							notify "已连接"
						else
							notify "正在连接..."
						fi
						exit 0
						;;
					Stopped)
						notify "正在连接..."
						if ${timeout} 6s ${tailscale} up >/dev/null 2>&1; then
							notify "已连接"
							exit 0
						fi
						state=$(read_state || true)
						;;
				esac

				case "$state" in
					Running) notify "已连接" ;;
					NoState|NeedsLogin|NeedsMachineAuth)
						notify "请在登录终端继续操作"
						alacritty --title "Tailscale 登录" -e ${lib.getExe pkgs.bash} -c '
							printf "%s\n" "正在请求 Tailscale 登录链接，若长时间没有响应，请检查网络连接。"
							if ! ${tailscale} up; then
								read -r -p "按回车关闭终端。"
							fi
						'
						;;
					Starting|Stopped)
						notify "连接未完成，请查看状态栏中的提示。"
						exit 1
						;;
					*)
						notify "后台服务不可用，请检查 tailscaled.service。"
						exit 1
						;;
				esac
			'';
		})
	];
}
