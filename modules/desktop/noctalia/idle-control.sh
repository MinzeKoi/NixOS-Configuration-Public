# ====== 状态栏和 Mod+F4 共用同一个会话抑制器 ======
unit=noctalia-idle-inhibit.service
case "$1" in
	toggle)
		exec 9>"${XDG_RUNTIME_DIR:?}/noctalia-idle-inhibit.lock"
		flock -n 9 || exit 0
		case "$(systemctl --user is-active "$unit" || true)" in
			active|activating) action=stop; message="已恢复自动锁屏、熄屏和闲置挂起" ;;
			*) action=start; message="已暂停自动锁屏、熄屏和闲置挂起" ;;
		esac
		if systemctl --user "$action" "$unit"; then
			notify-send "保持亮屏" "$message" || true
		else
			notify-send "保持亮屏" "切换失败" || true
			exit 1
		fi
		;;
	status)
		case "$(systemctl --user is-active "$unit" || true)" in
			active) printf '%s\n' '{"text":"󰈈","class":"active","tooltip":"自动锁屏、熄屏和闲置挂起已暂停\n左键：恢复"}' ;;
			failed) printf '%s\n' '{"text":"󰈉","class":"error","tooltip":"空闲抑制启动失败\n左键：重试"}' ;;
			*) printf '%s\n' '{"text":"󰈉","class":"inactive","tooltip":"空闲抑制已关闭\n左键：保持亮屏"}' ;;
		esac
		;;
	*) exit 2 ;;
esac
