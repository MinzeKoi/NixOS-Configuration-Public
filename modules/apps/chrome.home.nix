{ lib, pkgs, ... }:
{
	# ====== Wayland 输入法与 VA-API 视频解码 ======
	home.packages = [
		(pkgs.google-chrome.override {
			commandLineArgs = lib.concatStringsSep " " [
				"--ozone-platform=wayland"
				"--enable-wayland-ime"
				"--wayland-text-input-version=3"
				"--use-gl=angle"
				"--use-angle=gl"
				"--enable-features=AcceleratedVideoDecodeLinuxGL"
			];
		})
	];
}
