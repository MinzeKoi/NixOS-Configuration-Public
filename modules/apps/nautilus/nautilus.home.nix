{ pkgs, ... }:
{
	# ====== 文件管理与缩略图 ======
	home.packages = with pkgs; [ nautilus ffmpegthumbnailer gst_all_1.gst-plugins-base gst_all_1.gst-plugins-good ];

	# ====== 目录优先与名称排序 ======
	dconf.settings = {
		# Nautilus 与 GTK 4 文件选择器共用目录优先设置。
		"org/gtk/gtk4/settings/file-chooser".sort-directories-first = true;
		"org/gtk/settings/file-chooser".sort-directories-first = true;
		"org/gnome/nautilus/preferences" = {
			default-sort-order = "name";
			default-sort-in-reverse-order = false;
		};
	};
}
