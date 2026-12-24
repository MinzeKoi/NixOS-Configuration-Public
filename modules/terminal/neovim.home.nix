{ lib, pkgs, ... }:
{
  # ====== 终端编辑与 Wayland 剪贴板 ======
  xdg.configFile."nvim/init.vim".text = ''
    		syntax on
    		filetype plugin indent on
    		set number relativenumber
    		set ignorecase smartcase incsearch hlsearch
    		set tabstop=4 shiftwidth=4 softtabstop=0 noexpandtab autoindent
    		set mouse=a

    		if !empty($WAYLAND_DISPLAY)
    			set clipboard=unnamedplus
    		endif

    		set undofile
    	'';

  # ====== Neovide 桌面入口和文件关联 ======
  home.packages = [ pkgs.neovide ];
  xdg.dataFile."applications/neovide.desktop".text = lib.generators.toINI { } {
    "Desktop Entry" = {
      Name = "Neovide";
      GenericName = "Text Editor";
      Comment = "Edit text files";
      TryExec = "neovide";
      Exec = "neovide -- %F";
      Terminal = false;
      Type = "Application";
      Icon = "neovide";
      Categories = "Utility;TextEditor;";
      StartupNotify = true;
      StartupWMClass = "neovide";
      MimeType = "text/english;text/plain;text/markdown;text/x-makefile;text/x-c++hdr;text/x-c++src;text/x-chdr;text/x-csrc;text/x-java;text/x-moc;text/x-pascal;text/x-tcl;text/x-tex;text/x-c;text/x-c++;text/x-python;text/javascript;application/json;application/yaml;application/x-yaml;application/toml;application/x-shellscript;";
    };
  };
}
