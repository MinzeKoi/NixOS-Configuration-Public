{
  config,
  lib,
  pkgs,
  ...
}:
let
  tailscale = lib.getExe' pkgs.tailscale "tailscale";
  timeout = lib.getExe' pkgs.coreutils "timeout";
  autoStart = config.network.tailscale.autoStart;
in
{
  options.network.tailscale.autoStart = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "与系统侧保持一致，决定桌面脚本是否按需启停 tailscaled.service。";
  };

  config = {
    # ====== Niri 和 Noctalia 共用 Tailscale 操作 ======
    home.packages = [
      (pkgs.writeShellApplication {
        name = "tailscale-control";
        # 不将 pkgs.sudo 放入 runtimeInputs，避免遮蔽 /run/wrappers/bin/sudo。
        runtimeInputs = with pkgs; [
          ghostty
          coreutils
          jq
          libnotify
          util-linux
        ];
        text = ''
          				systemctl=/run/current-system/sw/bin/systemctl
          				sudo=/run/wrappers/bin/sudo
          				auto_start=${lib.boolToString autoStart}

          				service_state() {
          					"$systemctl" is-active tailscaled.service 2>/dev/null || true
          				}

          				read_state() {
          					${timeout} 3s ${tailscale} status --json --peers=false 2>/dev/null | jq -er '.BackendState'
          				}

          				notify() {
          					notify-send -h string:x-canonical-private-synchronous:tailscale "Tailscale" "$1" || true
          				}

          				action="''${1:-}"
          				case "$action" in
          					status)
          						svc_state=$(service_state)
          						if [[ "$svc_state" != "active" && "$auto_start" == "false" ]]; then
          							case "$svc_state" in
          								activating) class=pending; label="正在启动服务"; click="请稍候";;
          								deactivating) class=pending; label="正在停止服务"; click="请稍候";;
          								failed) class=failed; label="服务异常"; click="启动并连接";;
          								*) class=inactive; label="服务已停止"; click="启动并连接";;
          							esac
          							jq -cn --arg class "$class" --arg tooltip "Tailscale · $label"$'\n'"左键：$click" \
          								'{text: "󰖂", $class, $tooltip}'
          							exit 0
          						fi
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

          				started_service=false
          				if [[ "$(service_state)" != "active" && "$auto_start" == "false" ]]; then
          					notify "正在启动后台服务..."
          					if ! "$sudo" -n "$systemctl" start tailscaled.service >/dev/null 2>&1; then
          						notify "无法启动后台服务，请检查 tailscaled.service。"
          						exit 1
          					fi
          					started_service=true
          					for _ in 1 2 3 4 5 6 7 8 9 10; do
          						if read_state >/dev/null 2>&1; then
          							break
          						fi
          						sleep 0.5
          					done
          				fi

          				state=$(read_state || true)
          				case "$state" in
          					Running|Starting)
          						if [[ "$action" == toggle && "$started_service" == false ]]; then
          							if ! ${tailscale} down >/dev/null 2>&1; then
          								notify "断开失败，请运行 tailscale status 查看状态。"
          								exit 1
          							fi
          							if [[ "$auto_start" == "false" ]]; then
          								"$sudo" -n "$systemctl" stop tailscaled.service >/dev/null 2>&1 || true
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
          						ghostty --title="Tailscale 登录" -e ${lib.getExe pkgs.bash} -c '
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
  };
}
