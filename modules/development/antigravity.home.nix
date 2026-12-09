{ lib, osConfig, pkgs, ... }:
let
	# ====== Wayland 输入法与密钥环 ======
	commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3"
		+ lib.optionalString osConfig.services.gnome.gnome-keyring.enable " --password-store=gnome-libsecret";

	# Hub 没有 commandLineArgs 参数。保留原包资源和桌面入口，替换入口调用的命令。
	hub = pkgs.symlinkJoin {
		name = "${pkgs.antigravity-hub.name}-wayland";
		paths = [ pkgs.antigravity-hub ];
		nativeBuildInputs = [ pkgs.makeWrapper ];
		postBuild = ''
			rm "$out/bin/antigravity"
			makeWrapper ${lib.getExe pkgs.antigravity-hub} "$out/bin/antigravity" \
				--add-flags ${lib.escapeShellArg commandLineArgs}
		'';
	};
in
{
	# 锁定的 Nixpkgs 版本只提供原版 Antigravity。
	home.packages = [
		(if pkgs ? antigravity-hub then hub else pkgs.antigravity.override { inherit commandLineArgs; })
	];
}
