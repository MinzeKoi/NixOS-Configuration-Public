{ config, lib, pkgs, ... }:
let
	cfg = config.services.scutDrClient;
	client = pkgs.callPackage ../../../packages/scut-drclient { allowedUser = cfg.user; };
	manager = pkgs.writeShellApplication {
		name = "scut-drclient-manager";
		runtimeInputs = with pkgs; [ coreutils curl jq networkmanager procps systemd util-linux ];
		runtimeEnv = {
			SCUT_INTERFACE = cfg.interface;
			SCUT_CONNECTION = cfg.connection;
			SCUT_USER = cfg.user;
		};
		text = builtins.readFile ./scut-drclient-manager.sh;
	};
in
{
	options.services.scutDrClient = {
		interface = lib.mkOption {
			type = lib.types.str;
			description = "校园网有线网卡。";
		};
		connection = lib.mkOption {
			type = lib.types.str;
			description = "校园网有线连接的 NetworkManager 名称。";
		};
		user = lib.mkOption {
			type = lib.types.str;
			description = "持有 DrClient 登录设置的本地用户。";
		};
	};

	config = {
		# ====== 校园网认证：界面普通用户运行，仅固定认证后端提权 ======
		environment.systemPackages = [ client manager ];
		security.wrappers.drcomauthsvr = {
			source = "${client}/bin/scut-drclient-auth";
			owner = "root";
			group = "root";
			setuid = true;
			permissions = "u+rx,g+rx,o+rx";
		};

		systemd.tmpfiles.rules = [ "d /run/scut-drclient 0755 root root -" ];
		systemd.services.scut-drclient = {
			description = "华工有线校园网认证";
			after = [ "NetworkManager.service" "systemd-tmpfiles-setup.service" "suid-sgid-wrappers.service" ];
			serviceConfig = {
				User = cfg.user;
				Type = "exec";
				PrivateTmp = true;
				RuntimeDirectory = "scut-drclient-display";
				RuntimeDirectoryMode = "0700";
				Environment = "TMPDIR=/run/scut-drclient-display";
				ExecStart = "${lib.getExe pkgs.xvfb-run} -a -s '-screen 0 640x480x24 -nolisten tcp' ${client}/bin/DrClientLinux";
				TimeoutStopSec = "12s";
			};
		};

		# ====== 有线网卡接通时立即检查，定时器继续检查后续失联 ======
		networking.networkmanager.dispatcherScripts = [{
			source = pkgs.writeShellScript "scut-drclient-up" ''
				if [[ "''${1:-}" == ${lib.escapeShellArg cfg.interface} && "''${2:-}" == up ]]; then
					${lib.getExe' pkgs.systemd "systemctl"} --no-block start scut-drclient-check.service
				fi
			'';
		}];
		systemd.services.scut-drclient-check = {
			description = "检查华工有线校园网并在失联时恢复";
			after = [ "NetworkManager.service" "systemd-tmpfiles-setup.service" ];
			serviceConfig = {
				Type = "oneshot";
				ExecStart = "${lib.getExe manager} check";
			};
		};
		systemd.timers.scut-drclient-check = {
			wantedBy = [ "timers.target" ];
			timerConfig = {
				OnActiveSec = "5s";
				OnUnitInactiveSec = "45s";
				AccuracySec = "5s";
			};
		};

		systemd.services.scut-drclient-resume = {
			description = "唤醒后重新连接华工有线校园网";
			serviceConfig = {
				Type = "oneshot";
				ExecStart = "${lib.getExe manager} wake";
			};
		};
		powerManagement.resumeCommands = ''
			${lib.getExe' pkgs.systemd "systemctl"} --no-block start scut-drclient-resume.service
		'';

		security.sudo.extraRules = [{
			users = [ cfg.user ];
			runAs = "root";
			commands = map (action: {
				command = "${lib.getExe manager} ${action}";
				options = [ "NOPASSWD" ];
			}) [ "reconnect" "off" "settings-open" "settings-close" ];
		}];
	};
}
