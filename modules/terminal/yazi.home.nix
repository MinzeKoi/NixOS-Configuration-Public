{ lib, pkgs, ... }:
{
  # ====== 文件浏览、预览和打开方式 ======
  programs.yazi = {
    enable = true;
    enableFishIntegration = true;
    shellWrapperName = "y";

    # 默认包已包含 ffmpeg、Poppler、7-Zip 和搜索工具。
    extraPackages = [ pkgs.xdg-utils ];
    settings.opener = {
      edit = [
        {
          run = "vim -- %s";
          desc = "编辑文本";
          block = true;
        }
      ];
      open = [
        {
          run = "${lib.getExe' pkgs.xdg-utils "xdg-open"} %s1";
          desc = "系统默认应用";
          orphan = true;
        }
      ];
    };
  };
}
