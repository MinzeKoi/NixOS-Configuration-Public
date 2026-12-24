{ pkgs, ... }:
{
  # ====== 需与本机生成的硬件模块一起导入 ======
  imports = [
    ../../modules/core/boot.nixos.nix
    ../../modules/network/networkmanager.nixos.nix
    ../../modules/network/timesyncd.nixos.nix
    ../../modules/network/mihomo/mihomo.nixos.nix
    ../../modules/core/nix.nixos.nix
    ../../modules/core/users.nixos.nix
  ];

  environment.systemPackages = with pkgs; [
    wget
    git
    curl
    yazi
  ];
  programs.fish.enable = true;
  system.stateVersion = "25.11";
}
