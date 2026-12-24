{ pkgs, ... }:
{
  # ====== 环境加载与项目缓存 ======
  programs.direnv = {
    enable = true;
    silent = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    nix-direnv.enable = true;

    # direnv 在 Bash 中执行此函数，Fish 也使用同一套 stdlib。
    stdlib = ''
      			direnv_layout_dir() {
      				local layout_hash
      				layout_hash=$(printf '%s' "$PWD" | ${pkgs.coreutils}/bin/sha256sum) || return
      				printf '%s/direnv/layouts/%s\n' "''${XDG_CACHE_HOME:-$HOME/.cache}" "''${layout_hash%% *}"
      			}
      		'';
  };
  # 由 Home Manager 安装 Bash 钩子。
  programs.bash.enable = true;
}
