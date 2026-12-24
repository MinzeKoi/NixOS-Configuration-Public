{ pkgs, ... }:
{
  home.packages = with pkgs; [ gnome-calendar ];
}
