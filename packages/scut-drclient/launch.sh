set -euo pipefail
umask 077

if (( EUID == 0 )); then
	printf '%s\n' '请以普通用户运行 DrClientLinux，不要使用 sudo；认证后端会自动提权。' >&2
	exit 1
fi

if [[ ! -u /run/wrappers/bin/drcomauthsvr ]]; then
	printf '%s\n' '校园网认证权限尚未部署，请先运行 nh os switch ~/Projects/NixOS-Configuration#nixos。' >&2
	exit 1
fi

# ====== 保存用户配置，升级只替换程序和资源 ======
stateDir="${XDG_DATA_HOME:-$HOME/.local/share}/scut-drclient"
mkdir -p "$stateDir/translator"

# 兼容升级前已启动的界面，避免它继续占用本地 UDP 2081。
if pgrep -u "$UID" -x DrClientLinux >/dev/null; then
	printf '%s\n' '校园网客户端已经运行，请使用现有窗口；如有报错窗口，请先关闭它再启动。' >&2
	exit 0
fi

# Nix store 中的资源只读；复制到临时文件再替换，重复启动和升级都不依赖旧文件可写。
copyResource() {
	local source="$1" target="$2" mode="$3" temporary
	if ! cmp -s "$source" "$target"; then
		temporary="$(mktemp "$stateDir/.resource.XXXXXX")"
		if ! install -m "$mode" "$source" "$temporary" \
			|| ! mv -fT "$temporary" "$target"; then
			rm -f "$temporary"
			return 1
		fi
	fi
}

copyResource "$DRCLIENT_PACKAGE/libexec/drclient/DrClientLinux" "$stateDir/DrClientLinux" 700
copyResource "$DRCLIENT_PACKAGE/libexec/drclient/DrClientLinux.rcc" "$stateDir/DrClientLinux.rcc" 600
for source in "$DRCLIENT_PACKAGE/libexec/drclient/translator/"*.qm; do
	copyResource "$source" "$stateDir/translator/${source##*/}" 600
done
ln -sfn /run/wrappers/bin/drcomauthsvr "$stateDir/drcomauthsvr"
cd "$stateDir"

# Qt 4 使用 XWayland/XIM，不能加载系统 Qt 5/6 的插件。
unset QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH
export QT_IM_MODULE=xim
# 并发启动也只运行一个界面；不把锁描述符传给认证后端。
flock -n -E 75 -o "$stateDir/.instance.lock" "$stateDir/DrClientLinux" "$@" || {
	status=$?
	if (( status == 75 )); then
		printf '%s\n' '校园网客户端已经运行，请使用现有窗口。' >&2
		exit 0
	fi
	exit "$status"
}
