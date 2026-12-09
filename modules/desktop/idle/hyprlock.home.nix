{ config, lib, pkgs, ... }:
let
	# ====== 以 Surface 的 3000×2000 布局为基准，尺寸与间距保持相同比例 ======
	layouts = map (output: {
		inherit (output) monitor;
		scale = lib.min (output.width / 3000.0) (output.height / 2000.0);
	}) config.desktop.hyprlock.layouts;
	pixels = scale: value: lib.max 1 (builtins.floor (value * scale + 0.5));
in
{
	options.desktop.hyprlock.layouts = lib.mkOption {
		type = lib.types.listOf (lib.types.submodule {
			options = {
				monitor = lib.mkOption {
					type = lib.types.str;
					default = "";
					description = "显示器接口名；留空将这套布局用于所有屏幕。";
				};
				width = lib.mkOption {
					type = lib.types.ints.positive;
					default = 1920;
					description = "显示模式的像素宽度，竖屏使用旋转后的宽度。";
				};
				height = lib.mkOption {
					type = lib.types.ints.positive;
					default = 1080;
					description = "显示模式的像素高度，竖屏使用旋转后的高度。";
				};
			};
		});
		default = [ { } ];
		description = "按显示模式缩放锁屏布局；多屏可逐个指定，不要混用全屏布局与单屏布局。";
	};

	config = {
		# ====== 模糊背景、上方时钟日期与下方圆角密码框 ======
		programs.hyprlock = {
			enable = true;
			settings = {
				general = {
					hide_cursor = true;
					ignore_empty_input = true;
				};

				background = [ {
					monitor = "";
					path = "screenshot";
					blur_passes = 3;
					blur_size = 8;
					brightness = 0.65;
				} ];

				label = lib.concatMap (layout: [
					{
						inherit (layout) monitor;
						text = "$TIME";
						font_family = "MiSans";
						font_size = pixels layout.scale 200;
						color = "rgba(e9e2d4ff)";
						position = "0, 10%";
						halign = "center";
						valign = "center";
					}
					{
						inherit (layout) monitor;
						text = "cmd[update:1000] ${pkgs.coreutils}/bin/date +%Y-%m-%d";
						font_family = "MiSans";
						font_size = pixels layout.scale 80;
						color = "rgba(d1c6a1ff)";
						position = "0, 0%";
						halign = "center";
						valign = "center";
					}
				]) layouts;

				# ====== 输入为暖金色，认证与错误分别使用浅绿和红色 ======
				input-field = map (layout: {
					inherit (layout) monitor;
					size = "${toString (pixels layout.scale 900)}, ${toString (pixels layout.scale 100)}";
					position = "0, -10%";
					halign = "center";
					valign = "center";
					rounding = pixels layout.scale 30;
					outline_thickness = pixels layout.scale 2;
					inner_color = "rgba(15130bbf)";
					outer_color = "rgba(dcc66eaa)";
					check_color = "rgba(aad0b3ff)";
					fail_color = "rgba(ffb4abff)";
					capslock_color = "rgba(dcc66eff)";
					font_color = "rgba(e9e2d4ff)";
					font_family = "MiSans";
					fade_on_empty = false;
					dots_center = true;
					placeholder_text = "请输入密码";
					check_text = "正在验证…";
					fail_text = "密码错误，请重试 ($ATTEMPTS)";
				}) layouts;
			};
		};
	};
}
