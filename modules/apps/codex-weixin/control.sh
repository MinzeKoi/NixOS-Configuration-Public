unit=codex-weixin.service
case "${1:-}" in
	status)
		state=$(systemctl --user show "$unit" --property=ActiveState --value 2>/dev/null || true)
		case "$state" in
			active)
				if curl --noproxy '*' --max-time 1 -fsS -o /dev/null http://127.0.0.1:8787/; then
					class=active; label="运行中"
				else
					class=warning; label="服务已启动，管理页未就绪"
				fi ;;
			activating) class=warning; label="正在启动" ;;
			deactivating) class=warning; label="正在停止" ;;
			inactive) class=inactive; label="已停止" ;;
			*) class=failed; label="服务不可用" ;;
		esac
		jq -cn --arg class "$class" --arg tooltip "Codex 微信 · $label"$'\n'"左键或 Mod+F8：启动 / 停止" \
			'{text: "󰭹", $class, $tooltip}'
		;;
	toggle)
		exec 9>"${XDG_RUNTIME_DIR:?}/codex-weixin-control.lock"
		flock -n 9 || exit 0
		case "$(systemctl --user show "$unit" --property=ActiveState --value)" in
			active|activating) systemctl --user stop "$unit" ;;
			deactivating) ;;
			*) systemctl --user start "$unit" ;;
		esac
		;;
	*) exit 2 ;;
esac
