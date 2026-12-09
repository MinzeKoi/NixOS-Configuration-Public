{ pkgs, ... }:
{
	# ====== Wayland、输入法与缩放 ======
	home.packages = [
		(pkgs.telegram-desktop.overrideAttrs (old: {
			# 沿用包的 Qt 包装，桌面入口和 D-Bus 激活共用同一个程序。
			qtWrapperArgs = (old.qtWrapperArgs or [ ]) ++ [
				"--set" "QT_QPA_PLATFORM" "wayland;xcb"
				"--set" "QT_IM_MODULE" "wayland"
				"--set" "QT_SCALE_FACTOR_ROUNDING_POLICY" "PassThrough"
			];
		}))
	];

	# ====== 默认 Telegram 链接处理器 ======
	xdg.mimeApps = {
		enable = true;
		defaultApplications."x-scheme-handler/tg" = "org.telegram.desktop.desktop";
	};
}
