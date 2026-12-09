# 仅把所需运行时、桥接安装目录及专用状态挂进沙盒。
umask 077
test -f "$PILOT_RELEASE/node_modules/codex-weixin/dist/server/index.js"
install -d -m 0700 "$PILOT_STATE" "$PILOT_STATE/bridge" "$PILOT_STATE/codex-home"
exec 9>"$PILOT_STATE/.launcher.lock"
flock -n 9
# 应用锁记录沙盒内 PID，退出后不能据此判断上一代进程。
rm -f -- "$PILOT_STATE/bridge/service.lock"
mounts=()
while IFS= read -r path; do
	mounts+=(--ro-bind "$path" "$path")
done < "$PILOT_CLOSURE"
ca=/etc/ssl/certs/ca-certificates.crt
"$PILOT_BWRAP" --die-with-parent --unshare-pid --unshare-ipc --new-session --clearenv \
	"${mounts[@]}" \
	--ro-bind "$PILOT_RELEASE/node_modules" /pilot/node_modules \
	--ro-bind "$PILOT_CODEX" /pilot-codex \
	--bind "$PILOT_STATE/bridge" /state \
	--ro-bind "$PILOT_SETTINGS" /state/config.json \
	--bind "$PILOT_STATE/codex-home" /codex-home \
	--ro-bind /etc/resolv.conf /etc/resolv.conf --ro-bind "$ca" "$ca" \
	--dev /dev --proc /proc --tmpfs /tmp --tmpfs /work --remount-ro /work \
	--symlink "$PILOT_SHELL" /bin/sh \
	--setenv PATH "$(dirname "$PILOT_SHELL"):$(dirname "$PILOT_BWRAP"):$(dirname "$PILOT_NODE")" \
	--setenv SHELL "$PILOT_SHELL" --setenv HOME /codex-home --setenv XDG_RUNTIME_DIR /codex-home \
	--setenv SSL_CERT_FILE "$ca" --setenv NODE_EXTRA_CA_CERTS "$ca" \
	--setenv CODEX_WEIXIN_OPEN 0 --setenv CODEX_WEIXIN_PORT 8787 \
	--setenv CODEX_WEIXIN_STATE_DIR /state --chdir /work \
	-- "$PILOT_NODE" /pilot/node_modules/codex-weixin/dist/server/index.js
