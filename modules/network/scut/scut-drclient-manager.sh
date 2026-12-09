# ====== 有线认证的自动检查和手动操作共用同一个锁 ======
state=/run/scut-drclient
unit=scut-drclient.service
exec 9>"$state/lock"
flock 9

status() {
	jq -n --arg state "$1" --arg result "$2" --arg time "$(date +%T)" \
		'{state: $state, result: $result, time: $time}' >"$state/status.new"
	mv "$state/status.new" "$state/status.json"
}

connected() {
	local connection
	connection=$(nmcli --escape no -g GENERAL.CONNECTION device show "$SCUT_INTERFACE") &&
		[[ "$connection" == "$SCUT_CONNECTION" ]]
}

online() {
	local code
	code=$(curl --silent --noproxy '*' --interface "$SCUT_INTERFACE" --max-time 3 \
		--output /dev/null --write-out '%{http_code}' http://connect.rom.miui.com/generate_204) &&
		[[ "$code" == 204 ]]
}

reset_retries() {
	rm -f "$state/failures" "$state/backoff"
}

retry() {
	local attempts=0 delay now _
	read -r now _ </proc/uptime
	now=${now%.*}
	if [[ -f "$state/backoff" ]]; then
		read -r attempts _ <"$state/backoff"
	fi
	attempts=$((attempts < 4 ? attempts + 1 : 4))
	delay=$((45 << attempts))
	if (( delay > 600 )); then delay=600; fi
	printf '%s %s\n' "$attempts" "$((now + delay))" >"$state/backoff"
}

reconnect() {
	local _probe
	if ! connected; then
		status offline "有线校园网尚未连接，接通后将自动尝试"
		return 1
	fi
	if ! systemctl --quiet is-active "$unit" && pgrep -u "$SCUT_USER" -x DrClientLinux >/dev/null; then
		status offline "原版客户端窗口仍在运行，请先从托盘完整退出"
		return 1
	fi
	rm -f "$state/wake" "$state/failures"
	status connecting "正在重新认证有线校园网"
	if systemctl restart "$unit"; then
		for _probe in 1 2 3 4 5; do
			sleep 2
			if systemctl --quiet is-active "$unit" && online; then
				reset_retries
				status online "有线校园网已连通"
				return 0
			fi
		done
	fi
	retry
	status offline "重连后仍无法通过有线校园网访问外网，稍后自动重试"
	return 1
}

check() {
	local failures=0 now retry_at _
	if [[ -f "$state/disabled" || -f "$state/settings" ]]; then return 0; fi
	if ! connected; then
		if systemctl --quiet is-active "$unit"; then systemctl stop "$unit"; fi
		reset_retries
		status offline "正在等待有线校园网"
		return 0
	fi
	if [[ ! -f "$state/wake" ]] && systemctl --quiet is-active "$unit" && online; then
		reset_retries
		# 保留上一次重连结果的时间，不用定时检查刷新它。
		if [[ $(jq -r '.state' "$state/status.json" 2>/dev/null) != online ]]; then
			status online "有线校园网已连通"
		fi
		return 0
	fi
	if [[ -f "$state/backoff" ]]; then
		read -r now _ </proc/uptime
		read -r _ retry_at <"$state/backoff"
		if (( ${now%.*} < retry_at )); then return 0; fi
	elif [[ ! -f "$state/wake" ]] && systemctl --quiet is-active "$unit"; then
		if [[ -f "$state/failures" ]]; then read -r failures <"$state/failures"; fi
		if (( failures < 1 )); then
			printf '1\n' >"$state/failures"
			status offline "有线联网检查失败，等待复查"
			return 0
		fi
	fi
	reconnect || true
}

case "${1:-}" in
	check)
		check
		;;
	wake)
		# 标记保留到网卡恢复，哪怕 NetworkManager 的恢复晚于此钩子。
		if [[ -f "$state/disabled" || -f "$state/settings" ]]; then exit 0; fi
		touch "$state/wake"
		reset_retries
		check
		;;
	reconnect)
		if [[ -f "$state/settings" ]]; then exit 1; fi
		rm -f "$state/disabled"
		reset_retries
		reconnect
		;;
	off)
		if [[ -f "$state/settings" ]]; then exit 1; fi
		touch "$state/disabled"
		rm -f "$state/wake"
		reset_retries
		status stopping "正在关闭校园网认证"
		if systemctl stop "$unit"; then
			status disabled "校园网认证已关闭，本次开机暂停自动重连"
		else
			status offline "停止校园网服务失败"
			exit 1
		fi
		;;
	settings-open)
		if [[ -f "$state/settings" ]]; then exit 1; fi
		systemctl stop "$unit"
		touch "$state/settings"
		status settings "原版客户端设置已打开，自动重连已暂停"
		;;
	settings-close)
		rm -f "$state/settings"
		if [[ -f "$state/disabled" ]]; then
			status disabled "校园网认证已关闭，本次开机暂停自动重连"
		else
			reset_retries
			check
		fi
		;;
	*)
		exit 2
		;;
esac
