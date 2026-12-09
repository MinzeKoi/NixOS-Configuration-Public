#!@shell@
set -eu
export LC_ALL=C
# 旧客户端需要 Net/IP/MAC 格式；使用 ip 获取现代 NixOS 网卡信息。
for interface in /sys/class/net/*; do
	[ -e "$interface/device" ] || continue
	[ "$(cat "$interface/type")" = 1 ] || continue
	name="${interface##*/}"
	mac="$(cat "$interface/address")"
	ip -o -4 address show dev "$name" scope global | awk -v mac="$mac" '
		{ split($4, address, "/"); printf "Net\t%s\t%s\t0.0.0.0\n", address[1], mac }
	'
done
uname -snr | awk '{ printf "%s\t%s\t%s\n", $1, $2, $3 }'
