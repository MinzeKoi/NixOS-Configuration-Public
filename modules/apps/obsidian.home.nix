{ pkgs, ... }:
{
  # ====== Obsidian 与 Wayland 输入法 ======
  programs.obsidian = {
    enable = true;
    cli.enable = true;
    package = pkgs.obsidian.override {
      commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3";
    };
  };
}
