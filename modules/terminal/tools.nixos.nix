{ pkgs, ... }:
{
  # ====== 基础命令行工具 ======
  environment.systemPackages = with pkgs; [
    wget
    git
    curl
    fastfetch
    ncdu
    dysk
    tree
    lshw
    ripgrep
    fd
    bat
    eza
    jq
    btop
    tealdeer
  ];
}
