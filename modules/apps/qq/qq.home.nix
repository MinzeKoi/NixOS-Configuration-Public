{ pkgs, ... }:
{
  # ====== Wayland 输入法 ======
  home.packages = [
    (pkgs.qq.override {
      commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3";
    })
  ];
}
