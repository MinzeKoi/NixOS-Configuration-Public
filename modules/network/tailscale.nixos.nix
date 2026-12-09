{ config, lib, pkgs, ... }:
let
	tailscale = lib.getExe' config.services.tailscale.package "tailscale";
	timeout = lib.getExe' pkgs.coreutils "timeout";
in
{
	# ====== Tailscale 连接与桌面授权 ======
	services.tailscale.enable = true;

	# 守护进程按状态文件恢复连接；就绪后只更新本地操作员权限。
	systemd.services.tailscaled = {
		# 保留现有服务依赖，让它们直接等待守护进程就绪。
		aliases = [ "tailscale-reconnect.service" ];
		serviceConfig.ExecStartPost = "-${timeout} 5s ${tailscale} set --operator=user";
	};
}
