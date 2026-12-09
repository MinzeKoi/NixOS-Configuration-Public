# ====== 切换系统外观并同步组件配色 ======
# 由 writeShellApplication 提供解释器、严格模式及运行依赖。
action="${1:-toggle}"
case "$action" in
	toggle|sync)
		# 激活时可能没有 XDG_RUNTIME_DIR，统一在状态目录加锁。
		mkdir -p -- "$DESKTOP_THEME_STATE"
		exec 9>"$DESKTOP_THEME_STATE/.lock"
		if [[ "$action" == sync ]]; then
			flock 9
		else
			flock -n -E 75 9 || { rc=$?; [[ "$rc" == 75 ]] && exit 0; exit "$rc"; }
		fi
		;;
	status) ;;
	*)
		printf '用法：desktop-theme [toggle|sync|status]\n' >&2
		exit 2
		;;
esac

schema=org.gnome.desktop.interface
scheme="$(gsettings get "$schema" color-scheme)"
# 状态查询仅供 Waybar 显示，不写配置或重启服务。
if [[ "$action" == status ]]; then
	if [[ "$scheme" == "'prefer-dark'" ]]; then
		printf '%s\n' '{"text":"󰖔","class":"dark","tooltip":"外观：深色模式\n左键：切换为浅色模式"}'
	else
		printf '%s\n' '{"text":"󰖨","class":"light","tooltip":"外观：浅色模式\n左键：切换为深色模式"}'
	fi
	exit 0
fi

if [[ "$action" == toggle ]]; then
	if [[ "$scheme" == "'prefer-dark'" ]]; then
		scheme="'prefer-light'"
	else
		scheme="'prefer-dark'"
	fi
fi

if [[ "$scheme" == "'prefer-dark'" ]]; then
	mode=prefer-dark
	theme=Adwaita-dark
	icons=Papirus-Dark
	label=深色模式
	palette="$DESKTOP_THEME_DARK"
else
	# 首次使用没有偏好时采用浅色模式。
	mode=prefer-light
	theme=Adwaita
	icons=Papirus-Light
	label=浅色模式
	palette="$DESKTOP_THEME_LIGHT"
fi

# 更新组件的当前配色，Waybar 监听配色文件并热重载样式。
for resource in "$palette"/*; do
	[[ -f "$resource" ]] || continue
	file="$DESKTOP_THEME_STATE/${resource##*/}"
	if ! cmp -s -- "$resource" "$file"; then
		# 先在同目录写完，再替换文件，避免热重载读到半份配色。
		temp="$(mktemp -- "$DESKTOP_THEME_STATE/.palette.XXXXXX")"
		trap 'rm -f -- "$temp"' EXIT
		cat -- "$resource" > "$temp"
		mv -fT -- "$temp" "$file"
		trap - EXIT
	fi
done

# 激活时可能尚未登录，用临时 D-Bus 会话写入当前模式的 GTK 设置。
settings=(gsettings)
if [[ "$action" == sync && -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
	settings=(dbus-run-session -- gsettings)
fi
if [[ "$(gsettings get "$schema" gtk-theme)" != "'$theme'" ]]; then
	"${settings[@]}" set "$schema" gtk-theme "$theme"
fi
if [[ "$(gsettings get "$schema" icon-theme)" != "'$icons'" ]]; then
	"${settings[@]}" set "$schema" icon-theme "$icons"
fi
if [[ "$action" == sync ]]; then
	exit 0
fi

# color-scheme 经 portal 通知跟随系统的应用。
gsettings set "$schema" color-scheme "$mode"

# 重启会关闭当前通知；仅重启正在运行的服务，不额外启动通知进程。
for service in $DESKTOP_THEME_RESTART_SERVICES; do
	if systemctl --user is-active --quiet "$service"; then
		systemctl --user restart "$service"
	fi
done
notify-send -a 系统外观 -h string:x-canonical-private-synchronous:desktop-theme "已切换为${label}" || true
