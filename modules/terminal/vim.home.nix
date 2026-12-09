{ lib, ... }:
{
	# ====== 终端编辑与 Wayland 剪贴板 ======
	home.file.".vimrc".text = ''
		syntax on
		filetype plugin indent on
		set number relativenumber
		set ignorecase smartcase incsearch hlsearch
		set tabstop=4 shiftwidth=4 softtabstop=0 noexpandtab autoindent
		set mouse=a

		if has('clipboard') && (!empty($WAYLAND_DISPLAY) || !empty($DISPLAY))
			set clipboard=unnamedplus
		endif

		call mkdir(expand('~/.vim/undo'), 'p', 0700)
		set undodir=~/.vim/undo//
		set undofile
	'';

	# ====== 由 Alacritty 打开桌面文件，供 niri 匹配窗口 ======
	xdg.dataFile."applications/vim.desktop".text = lib.generators.toINI { } {
		"Desktop Entry" = {
			Name = "Vim";
			GenericName = "Text Editor";
			Comment = "Edit text files";
			TryExec = "alacritty";
			Exec = "alacritty --class vim-editor -e vim -- %F";
			Terminal = false;
			Type = "Application";
			Icon = "gvim";
			Categories = "Utility;TextEditor;";
			StartupNotify = false;
			MimeType = "text/english;text/plain;text/markdown;text/x-makefile;text/x-c++hdr;text/x-c++src;text/x-chdr;text/x-csrc;text/x-java;text/x-moc;text/x-pascal;text/x-tcl;text/x-tex;text/x-c;text/x-c++;text/x-python;text/javascript;application/json;application/yaml;application/x-yaml;application/toml;application/x-shellscript;";
		};
	};
}
