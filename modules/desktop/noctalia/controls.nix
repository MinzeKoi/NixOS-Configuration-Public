{ lib, cfg, config, osConfig }:
{
	panelId = "user/diy-bar:background-services-panel";

	# ====== 按显示顺序为可切换项分配 F 键 ======
	panel = [
		{
			id = "mihomo";
			title = "Mihomo";
			toggle = true;
			statusCommand = [ "~/.config/niri/scripts/toggle-mihomo.sh" "--status" ];
			toggleCommand = [ "~/.config/niri/scripts/toggle-mihomo.sh" ];
			unit = [ "--system" "mihomo.service" ];
			url = import ../../network/mihomo/metacube-url.nix;
		}
	] ++ lib.optional ((osConfig.virtualisation.oci-containers.containers.deeptutor or null) != null) {
		id = "deeptutor"; title = "DeepTutor"; toggle = true;
	} ++ lib.optional ((osConfig.systemd.services.qwen-roleplay-serve or null) != null) {
		id = "qwen";
		title = "本地模型聊天";
		toggle = false;
		url = "http://127.0.0.1:${toString osConfig.services.sillytavern.port}/";
	} ++ lib.optional (config.services.codex-weixin.enable or false) {
		id = "weixin"; title = "微信 Codex"; toggle = true;
	} ++ [
		{ id = "tailscale"; title = "Tailscale"; toggle = false; }
		{
			id = "mishare";
			title = "小米互传";
			toggle = true;
			statusCommand = [ "mishare-status" ];
			toggleCommand = [ "mishare-toggle" ];
			unit = [ "--user" "mishare.service" ];
		}
	];

	bar = [
		{ id = "diy-theme"; title = "切换浅色/深色模式"; command = [ "desktop-theme" ]; }
		{ id = "diy-idle"; title = "切换自动锁屏和熄屏"; command = [ "noctalia-idle-control" "toggle" ]; }
		{ id = "power_profile"; title = "切换电源计划"; command = [ "power-profile-cycle" ]; }
	] ++ lib.optional (cfg.secondaryOutput != null) {
		id = "diy-secondary"; title = "开关副屏"; command = [ "secondary-display" "toggle" ];
	} ++ lib.optional cfg.rotationControl {
		id = "diy-rotation"; title = "切换屏幕方向锁"; command = [ "screen-rotation" "toggle" ];
	} ++ lib.optional (cfg.scutControl != null) {
		id = "diy-scut"; title = "重连校园网"; command = [ cfg.scutControl "reconnect" ];
	};
}
