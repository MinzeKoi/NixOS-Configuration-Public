read_status() {
	local file=/run/scut-drclient/status.json
	if [[ -r "$file" ]]; then
		cat "$file"
	else
		printf '%s\n' '{"state":"offline","result":"正在等待有线校园网"}'
	fi
}

manage() {
	sudo -n -- "$(readlink -f /run/current-system/sw/bin/scut-drclient-manager)" "$1"
}

notify() {
	notify-send --app-name="华工校园网" --icon=network-wired \
		--hint=string:desktop-entry:scut-drclient "$@"
}

settings() {
	exec 8>"${XDG_RUNTIME_DIR:?}/scut-drclient-settings.lock"
	flock -n 8 || return 0
	if ! manage settings-open; then
		notify "无法打开原版客户端设置"
		return 1
	fi
	trap 'manage settings-close' EXIT
	trap 'exit 1' HUP INT TERM
	DrClientLinux 8>&-
}

case "${1:-}" in
	status)
		read_status | jq -c '{
			text: "󰈀",
			class: ({online: "active", offline: "failed", connecting: "warning", stopping: "warning"}[.state] // "inactive"),
			tooltip: ("华工校园网 · " + .result + "\n左键 / Mod+F5：重连 · 中键：面板 · 右键：关闭")
		}'
		;;
	reconnect|off)
		# 重连或关闭尚未结束时，忽略状态栏的重复操作。
		exec 9>"${XDG_RUNTIME_DIR:?}/scut-drclient-control.lock"
		flock -n 9 || exit 0
		notification_options=()
		if [[ "$1" == reconnect ]]; then
			notification_id=$(notify --print-id --expire-time=30000 "正在重连校园网" || true)
			if [[ "$notification_id" =~ ^[1-9][0-9]*$ ]]; then
				notification_options=(--replace-id="$notification_id")
			fi
		fi
		if manage "$1"; then
			message=$(read_status | jq -r .result)
		else
			message=$(read_status | jq -r .result)
			message="操作未完成：$message"
		fi
		notify "${notification_options[@]}" "$message"
		;;
	panel)
		message=$(read_status | jq -r '.result + (if .time then "\n状态更新时间：" + .time else "" end)')
		if zenity --question --title="华工校园网" --text="$message" --no-markup \
			--ok-label="打开原版客户端设置" --cancel-label="关闭面板"; then
			settings
		fi
		;;
	*)
		exit 2
		;;
esac
