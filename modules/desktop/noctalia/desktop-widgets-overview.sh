# ====== 监听 Niri 概览状态，通过 IPC 临时隐藏或恢复桌面小组件 ======
sync_widgets() {
	local is_open="$1" action attempt
	if [[ "$is_open" == "true" ]]; then
		action="desktop-widgets-hide"
	else
		action="desktop-widgets-show"
	fi
	# 启动初期等待 Noctalia IPC 就绪，避免错过首条概览状态。
	for ((attempt = 0; ; attempt++)); do
		if noctalia msg "$action" >/dev/null 2>&1; then
			return 0
		fi
		if ((attempt == 20)); then
			echo "Noctalia 桌面小组件状态同步失败：${action}" >&2
			return 1
		fi
		sleep 0.25
	done
}

last_state=""
exec {events_fd}< <(
	niri msg --json event-stream | jq --unbuffered -r '
		select(.OverviewOpenedOrClosed != null) | .OverviewOpenedOrClosed.is_open
	'
)
while IFS= read -r -u "$events_fd" is_open; do
	if [[ "$is_open" == "$last_state" ]]; then
		continue
	fi
	if sync_widgets "$is_open"; then
		last_state="$is_open"
	fi
done
echo "Niri 概览事件流已断开" >&2
exit 1
