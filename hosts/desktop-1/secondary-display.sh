# ====== 查询 Niri 的实际输出状态，快捷键和状态栏共用切换命令 ======
output=HDMI-A-1
case "$1" in
	status) ;;
	toggle)
		exec 9>"${XDG_RUNTIME_DIR:?}/secondary-display.lock"
		flock -n 9 || exit 0
		trap 'notify-send "副屏" "切换失败" || true' ERR
		;;
esac

outputs=$(niri msg --json outputs)
state=$(jq -r --arg output "$output" '
	if .[$output] == null then "disconnected"
	elif .[$output].logical == null then "off"
	else "on"
	end
' <<< "$outputs")

case "$1:$state" in
	toggle:on)
		niri msg output "$output" off
		notify-send "副屏" "已关闭" || true
		;;
	toggle:off)
		# 输出已断开时，niri 可能保留一条延后生效的设置，因此仅对已连接的副屏发命令。
		niri msg output "$output" on
		notify-send "副屏" "已开启" || true
		;;
	toggle:disconnected) notify-send "副屏" "未连接" || true ;;
	status:on) printf '%s\n' '{"text":"󰍹","class":"active","tooltip":"副屏已开启，点击或按 Mod+F4 关闭"}' ;;
	status:off) printf '%s\n' '{"text":"󰍹","class":"inactive","tooltip":"副屏已关闭，点击或按 Mod+F4 开启"}' ;;
	status:disconnected) exit 0 ;;
esac
