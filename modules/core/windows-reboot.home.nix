{ pkgs, ... }:
{
  # ====== 台式机一键重启到 Windows ======
  # 当前本地图形会话可通过 logind 设置一次性启动项并重启，无需额外提权规则。
  home.packages = [
    (pkgs.writeShellApplication {
      name = "reboot-to-windows";
      runtimeInputs = with pkgs; [
        zenity
        systemd
        util-linux
        libnotify
      ];
      text = ''
        				# 防止连续按快捷键弹出多个确认窗口。
        				exec 9>"$XDG_RUNTIME_DIR/reboot-to-windows.lock"
        				flock -n 9 || exit 0

        				notify-send "重启到 Windows" "请在确认窗口选择是否重启" || true
        				if ! zenity --question \
        					--title="重启到 Windows" \
        					--text="确定立即重启并进入 Windows 10 吗？\n请先保存尚未保存的工作。" \
        					--ok-label="重启到 Windows" \
        					--cancel-label="取消" \
        					--no-wrap; then
        					exit 0
        				fi

        				# 与台式机 boot.loader.systemd-boot.windows."10" 生成的条目对应。
        				# 仅指定下一次启动，不修改默认启动项；保留系统正常的重启阻止机制。
        				if ! message=$(systemctl reboot --boot-loader-entry=windows_10.conf 2>&1); then
        					zenity --error --title="无法重启到 Windows" \
        						--text="重启请求失败：\n$message" --no-markup --width=480
        					exit 1
        				fi
        			'';
    })
  ];
}
