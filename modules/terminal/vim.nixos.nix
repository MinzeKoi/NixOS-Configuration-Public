{ pkgs, ... }:
{
	# ====== 启用 Vim 并设为系统默认编辑器（EDITOR=vim） ======
	programs.vim = {
		enable = true;
		# 完整版在 Linux 上编入 Wayland 剪贴板支持。
		package = pkgs.vim-full;
		defaultEditor = true;
	};
}
