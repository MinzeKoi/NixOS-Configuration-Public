{ pkgs, ... }:
{

  #鼠标指针使用google-cursor
  home.pointerCursor = {
    enable = true;
    package = pkgs.google-cursor;
    name = "GoogleDot-Black";
    size = 24;

    gtk.enable = true;
    x11.enable = true;
  };

  #配置系统默认指针
  home.sessionVariables = {
    XCURSOR_THEME = "GoogleDot-Black";
    XCURSOR_SIZE = "24";
  };

}
