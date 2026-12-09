{ lib, pkgs, ... }:
let
	vlc = pkgs.symlinkJoin {
		name = "vlc-wrapped";
		paths = [ pkgs.vlc ];
		nativeBuildInputs = [ pkgs.makeWrapper ];
		postBuild = ''
			rm "$out/bin/vlc"
			# VLC 3 的 Qt 5 界面通过 XWayland 嵌入视频。
			makeWrapper "${pkgs.vlc}/bin/vlc" "$out/bin/vlc" \
				--set QT_QPA_PLATFORM xcb \
				--add-flags "--one-instance --embedded-video --freetype-font='Noto Sans CJK SC'"

			# 桌面文件与辅助命令中的绝对路径也要指向包装后的 VLC。
			for entry in "$out"/share/applications/vlc*.desktop "$out"/bin/{cvlc,nvlc,qvlc,rvlc,svlc}; do
				source="$(readlink "$entry")"
				rm "$entry"
				cp --dereference "$source" "$entry"
				chmod u+w "$entry"
				substituteInPlace "$entry" --replace-fail "${pkgs.vlc}/bin/vlc" "$out/bin/vlc"
			done
		'';
	};
in
{
	home.packages = [ vlc ];

	# ====== 默认视频播放器 ======
	xdg.mimeApps = {
		enable = true;
		defaultApplications = lib.genAttrs [
			"video/3gpp"
			"video/mp2t"
			"video/mp4"
			"video/mpeg"
			"video/ogg"
			"video/quicktime"
			"video/webm"
			"video/x-flv"
			"video/x-m4v"
			"video/x-matroska"
			"video/x-ms-wmv"
			"video/x-msvideo"
		] (_: "vlc.desktop");
	};
}
