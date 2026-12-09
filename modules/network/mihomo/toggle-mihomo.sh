# ====== 状态栏查询无需持锁 ======
systemctl=/run/current-system/sw/bin/systemctl
if [[ "${1:-}" == "--status" ]]; then
	state=$("$systemctl" is-active mihomo.service || true)
	case "$state" in
		active|activating)
			printf '%s\n' '{"text":"󰒍","class":"active","tooltip":"Mihomo：已开启\n点击关闭代理服务"}'
			;;
		failed)
			printf '%s\n' '{"text":"󰒍","class":"failed","tooltip":"Mihomo：运行失败\n点击重新开启代理服务"}'
			;;
		*)
			printf '%s\n' '{"text":"󰒍","class":"inactive","tooltip":"Mihomo：已关闭\n点击开启代理服务"}'
			;;
	esac
	exit 0
fi

notify_failure() {
	printf '%s\n' "$1" >&2
	notify-send --urgency=critical --icon=dialog-error "Mihomo 切换失败" "$1" || true
}

# ====== 同一次切换期间忽略重复触发 ======
if [[ -z "${XDG_RUNTIME_DIR:-}" ]] || ! { exec 9>"$XDG_RUNTIME_DIR/toggle-mihomo.lock"; }; then
	notify_failure "无法打开 Mihomo 切换锁。"
	exit 1
fi

flock --nonblock --conflict-exit-code 75 9 || {
	status=$?
	if [[ "$status" == 75 ]]; then
		exit 0
	fi
	notify_failure "无法获取 Mihomo 切换锁。"
	exit "$status"
}

# ====== 使用 NixOS 的 sudo 包装器和 sudoers 授权的命令 ======
if "$systemctl" is-active --quiet mihomo.service; then
	action=stop
	label=停止
	icon=application-exit
else
	action=start
	label=启动
	icon=application-x-executable
fi

if /run/wrappers/bin/sudo -n "$systemctl" "$action" mihomo.service; then
	notify-send --icon="$icon" "服务切换" "已${label} Mihomo"
else
	status=$?
	notify_failure "无法${label} Mihomo。请查看 mihomo.service 的状态及日志。"
	exit "$status"
fi
