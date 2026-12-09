#!/usr/bin/env bash

# ====== 校园网认证入口 ======
# 缓存已检查的校园 Wi-Fi 连接，联网受限时允许重新认证。
last_connection=""
portal_url="http://connect.rom.miui.com/generate_204"

check_connection() {
	local device type state _rest uuid ssid address key status
	local current_connection=""
	while IFS=: read -r device type state _rest; do
		[[ "$type" == wifi && "$state" == connected ]] || continue
		uuid=$(nmcli -g GENERAL.CON-UUID device show "$device") || continue
		ssid=$(nmcli -g 802-11-wireless.ssid connection show uuid "$uuid") || continue
		[[ "$ssid" == scut || "$ssid" == scut-student ]] || continue
		address=$(nmcli -g IP4.ADDRESS device show "$device" | head -n1) || continue
		[[ -n "$address" ]] || continue
		key="$uuid:$address"
		current_connection="$key"
		[[ "$key" != "$last_connection" ]] || continue
		# 204 表示已联网；重定向、超时等状态都提供手动认证入口。
		status=$(curl --noproxy '*' --silent --output /dev/null \
			--connect-timeout 3 --max-time 6 --write-out '%{http_code}' \
			"$portal_url") || status=000
		if [[ "$status" != 204 ]]; then
			if [[ "$status" != 000 ]]; then
				# 让校园网生成带当前接入点参数的重定向地址。
				xdg-open "$portal_url" || true
			# 探测失败时也直接提供对应入口，不依赖公共网站再次重定向。
			elif [[ "$ssid" == scut ]]; then
				xdg-open "https://p.scut.edu.cn/" || true
			else
				xdg-open "http://s.scut.edu.cn/" || true
			fi
		fi
	done < <(LC_ALL=C nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device)
	last_connection="$current_connection"
}

# 先订阅事件，再检查初始连接，避免启动期间漏掉网络切换。
exec 3< <(LC_ALL=C nmcli monitor)
check_connection
while IFS= read -r event <&3; do
	case "${event,,}" in
		"connectivity is now 'portal'"|"connectivity is now 'limited'")
			last_connection=""
			;;
		*": connected"|*": disconnected"|*": using connection "*|"connectivity is now "*) ;;
		*) continue ;;
	esac
	check_connection
done
