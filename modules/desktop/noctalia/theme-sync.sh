# ====== 读取 desktop-theme 的模式，同步 Noctalia 外壳 ======
sync_shell_theme() {
	local state mode current
	state=$(desktop-theme status) || return 1
	mode=$(jq -er '.class | select(. == "dark" or . == "light")' <<< "$state") || return 1
	current=$(noctalia msg theme-mode-get) || return 1
	if [[ "$current" != "$mode" ]]; then
		noctalia msg theme-mode-set "$mode"
	fi
}

# 先订阅桌面偏好变更，再同步登录时的模式。
exec {monitor_fd}< <(gsettings monitor org.gnome.desktop.interface color-scheme)
for ((attempt = 0; ; attempt++)); do
	if sync_shell_theme 2>/dev/null; then
		break
	fi
	if ((attempt == 20)); then
		echo "Noctalia 初次主题同步超时" >&2
		exit 1
	fi
	sleep 0.5
done
while IFS= read -r -u "$monitor_fd"; do
	sync_shell_theme 2>/dev/null || echo "Noctalia 主题同步失败，继续监听" >&2
done
