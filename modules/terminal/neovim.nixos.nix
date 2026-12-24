{
  config,
  lib,
  pkgs,
  ...
}:
let
  nvim = lib.getExe config.programs.neovim.finalPackage;
  vim = pkgs.writeShellScriptBin "vim" ''
    		if [[ -z "$WAYLAND_DISPLAY" && -z "$DISPLAY" ]]; then
    			exec ${nvim} "$@"
    		fi
    		# 在文件分隔符前启用嵌入模式，避免把参数当成文件名。
    		exec ${lib.getExe pkgs.neovide} --no-fork --no-tabs --neovim-bin ${nvim} -- --embed "$@"
    	'';
in
{
  # ====== 图形会话优先使用 Neovide ======
  programs.neovim = {
    enable = true;
    viAlias = true;
  };
  environment.systemPackages = [ vim ];
  environment.sessionVariables.EDITOR = "vim";
}
