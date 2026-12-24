{ lib, pkgs, ... }:
let
  fd = lib.getExe pkgs.fd;
in
{
  # ====== Fish 的交互缩写与插件 ======
  home.packages = [
    pkgs.libnotify
    pkgs.fishPlugins.done
    pkgs.fishPlugins.autopair
    pkgs.fishPlugins.sponge
  ];

  # 关闭用户级 man 缓存、手册生成与按 manpage 生成 fish 补全（fish 内置补全不受影响）
  programs.man.generateCaches = false;
  manual.manpages.enable = false;

  programs.fish = {
    enable = true;
    generateCompletions = false;
    interactiveShellInit = builtins.readFile ./config.fish;
    shellAbbrs = {
      nrs = "nh os switch";
      nhs = "nh home switch";
      gs = "git status --short --branch";
      gd = "git diff";
      gl = "git log --oneline --graph --decorate";
      ll = "eza -lh";
      la = "eza -lah";
      cat = "bat --plain";
    };
  };

  # ====== 提示符、模糊查找与目录跳转 ======
  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";
      scan_timeout = 20;
      command_timeout = 300;
      directory.truncation_length = 3;
      cmd_duration.min_time = 2000;
    };
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    defaultCommand = "${fd} --type f --hidden --exclude .git";
    fileWidget.command = "${fd} --type f --hidden --exclude .git";
    changeDirWidget.command = "${fd} --type d --hidden --exclude .git";
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };
}
