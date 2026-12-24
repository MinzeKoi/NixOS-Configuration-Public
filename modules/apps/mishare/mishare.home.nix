{
  config,
  lib,
  pkgs,
  ...
}:
let
  # ====== 按需运行的小米互传收发 ======
  deviceName = lib.escapeShellArg config.apps.mishare.deviceName;
  python = pkgs.python3.withPackages (ps: [
    ps.dbus-next
    ps.pycryptodome
  ]);
  source = pkgs.runCommand "mishare-linux-source" { } ''
    		mkdir -p "$out"
    		cp ${./scripts/mishare-discovery.py} "$out/mishare-discovery.py"
    		cp ${./scripts/mishare_transfer.py} "$out/mishare_transfer.py"
    		cp ${./scripts/mishare_notifications.py} "$out/mishare_notifications.py"
    		cp ${./scripts/mishare_bluetooth.py} "$out/mishare_bluetooth.py"
    		cp ${./scripts/mishare_send.py} "$out/mishare_send.py"
    		cp ${./scripts/mishare_send_server.py} "$out/mishare_send_server.py"
    		cp ${./scripts/mishare_certificate.py} "$out/mishare_certificate.py"
    		cp ${./scripts/mishare-send-session.sh} "$out/mishare-send-session.sh"
    	'';
  receiver = pkgs.writeShellApplication {
    name = "mishare-receive";
    runtimeInputs = [
      python
      pkgs.iproute2
      pkgs.zenity
    ];
    text = ''
      			exec python3 -B ${source}/mishare-discovery.py --desktop --seconds 0 --name=${deviceName} "$@"
      		'';
  };
  sender = pkgs.writeShellApplication {
    name = "mishare-send";
    runtimeInputs = [
      python
      pkgs.zenity
      pkgs.systemd
      pkgs.util-linux
      pkgs.libnotify
    ];
    text = ''
      			exec bash ${source}/mishare-send-session.sh python3 -B ${source}/mishare_send.py --desktop --name=${deviceName} "$@"
      		'';
  };
  certificateImporter = pkgs.writeShellApplication {
    name = "mishare-import-certificate";
    runtimeInputs = [ python ];
    text = ''
      			exec python3 -B ${source}/mishare_certificate.py "$@"
      		'';
  };
  toggle = pkgs.writeShellApplication {
    name = "mishare-toggle";
    runtimeInputs = [
      pkgs.systemd
      pkgs.libnotify
    ];
    text = ''
      			if systemctl --user is-active --quiet mishare.service; then
      				systemctl --user stop mishare.service
      				notify-send --app-name="小米互传" "小米互传已关闭" "接收服务和临时连接已停止。"
      			else
      				# 首次启动时 unit 可能尚未加载；无条件 reset-failed 会报错并触发 set -e。
      				if systemctl --user is-failed --quiet mishare.service; then
      					systemctl --user reset-failed mishare.service
      				fi
      				if ! systemctl --user start mishare.service; then
      					notify-send --app-name="小米互传" "小米互传启动失败" "请查看 journalctl --user -u mishare.service"
      					exit 1
      				fi
      			fi
      		'';
  };
  # ====== 状态栏按钮 ======
  statusJson =
    class: tooltip:
    lib.escapeShellArg (
      builtins.toJSON {
        text = "󰒗";
        inherit class tooltip;
      }
    );
  toggleShortcut = config.apps.mishare.toggleShortcut;
  status = pkgs.writeShellApplication {
    name = "mishare-status";
    runtimeInputs = [ pkgs.systemd ];
    text = ''
      			state=$(systemctl --user is-active mishare.service || true)
      			case "$state" in
      				active)
      					printf '%s\n' ${statusJson "active" "小米互传：已开启\n左键 / ${toggleShortcut}：关闭接收\n右键：选择文件发送"}
      					;;
      				activating)
      					printf '%s\n' ${statusJson "inactive" "小米互传：正在启动接收"}
      					;;
      				failed)
      					printf '%s\n' ${statusJson "failed" "小米互传：运行失败\n左键 / ${toggleShortcut}：重新开启\n右键：选择文件发送"}
      					;;
      				*)
      					printf '%s\n' ${statusJson "inactive" "小米互传：已关闭\n左键 / ${toggleShortcut}：开启接收\n右键：选择文件发送"}
      					;;
      			esac
      		'';
  };
in
{
  options.apps.mishare.deviceName = lib.mkOption {
    type = lib.types.addCheck lib.types.str (
      name: builtins.stringLength name >= 1 && builtins.stringLength name <= 12
    );
    default = "NixOS-PC";
    description = "小米互传收发使用的设备名称，需占 1–12 个 UTF-8 字节。";
  };
  options.apps.mishare.toggleShortcut = lib.mkOption {
    type = lib.types.str;
    default = "Mod+F3";
    description = "小米互传状态提示显示的接收开关快捷键，须与设备实际绑定一致。";
  };

  config = {
    home.packages = [
      receiver
      sender
      certificateImporter
      toggle
      status
    ];
    # ====== 电脑通道 TLS 材料不随公开仓库分发；发送文件前请运行 mishare-import-certificate 手动导入 ======
    # 不设置 WantedBy，由启动器手动开启；退出图形会话时停止。
    systemd.user.services.mishare = {
      Unit = {
        Description = "小米互传接收端";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "notify";
        ExecStart = "${receiver}/bin/mishare-receive";
        UMask = "0077";
        TimeoutStopSec = 45;
      };
    };
    xdg.desktopEntries.mishare = {
      name = "小米互传";
      genericName = "设备文件接收";
      comment = "开启或关闭接收；弹窗确认设备传输请求";
      exec = "${toggle}/bin/mishare-toggle";
      icon = "folder-download";
      terminal = false;
      categories = [
        "Network"
        "FileTransfer"
      ];
      settings.Keywords = "MiShare;Xiaomi;Redmi;";
    };
    # ====== 启动器选文件发送；与 Noctalia 共用发送入口 ======
    xdg.desktopEntries.mishare-send = {
      name = "小米互传发送";
      genericName = "发送文件到其他设备";
      comment = "选择文件和设备；发送将临时占用 Wi-Fi";
      exec = "${sender}/bin/mishare-send";
      icon = "folder-upload";
      terminal = false;
      categories = [
        "Network"
        "FileTransfer"
      ];
      settings.Keywords = "MiShare;Xiaomi;Redmi;发送;";
    };
  };
}
