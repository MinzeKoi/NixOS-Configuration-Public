#!/usr/bin/env bash
set -euo pipefail

# ====== 串行化发送入口；仅恢复本入口暂停的接收服务 ======
notify_failure() {
	printf '%s\n' "$1。$2" >&2
	notify-send --app-name="小米互传" "$1" "$2" || true
}

exec 9>"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/mishare-send-session.lock"
if ! flock -n 9; then
	notify_failure '已有小米互传发送任务正在进行' '请先完成或关闭当前发送窗口。'
	exit 1
fi
restore_receiver=false
cleanup() {
	if "$restore_receiver" && ! systemctl --user start mishare.service; then
		notify_failure '小米互传接收恢复失败' '请手动开启小米互传接收。'
	fi
}
trap cleanup EXIT
child_pid=
terminate() {
	trap '' INT TERM
	if [[ -n "$child_pid" ]]; then
		kill -TERM "$child_pid" 2>/dev/null || true
		wait "$child_pid" || true
	fi
	exit 130
}
trap terminate INT TERM
if systemctl --user is-active --quiet mishare.service; then
	restore_receiver=true
	systemctl --user stop mishare.service
fi
"$@" &
child_pid=$!
wait "$child_pid"
