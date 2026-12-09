{ config, lib, ... }:
{
	# ====== 用户 ======
	users.users.user = {
		isNormalUser = true;
		description = "user";
		extraGroups = [
			"wheel"
			"networkmanager"
			"lp"
			"video"
		] ++ lib.optional config.virtualisation.docker.enable "docker";
	};
}
