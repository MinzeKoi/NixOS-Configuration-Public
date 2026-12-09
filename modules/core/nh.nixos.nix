{ config, lib, pkgs, ... }:
{
	# ====== 系统部署与定期清理 ======
	programs.nh = {
		enable = true;
		flake = "/home/user/Projects/NixOS-Configuration-Public";
		clean = {
			enable = true;
			dates = "weekly";
			extraArgs = "--keep-since 7d --keep 3";
		};
	};
}
