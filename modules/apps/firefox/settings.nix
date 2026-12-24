{ config, ... }:
{
  programs.firefox.profiles.default.settings = {
    "intl.locale.requested" = "zh-CN"; # 默认语言中文

    "browser.tabs.closeWindowWithLastTab" = false; # 关闭最后一个标签页时不关闭浏览器
    "browser.urlbar.clickSelectsAll" = false; # 单击地址栏不全选
    "browser.urlbar.doubleClickSelectsAll" = true; # 双击地址栏时全选
    "browser.urlbar.trimURLs" = false; # 地址栏显示 http://
    "browser.download.dir" = "${config.home.homeDirectory}/Downloads";

    # ====== 视频与文件选择 ======
    "media.ffmpeg.vaapi.enabled" = true;
    "widget.use-xdg-desktop-portal.file-picker" = 1;
    "media.videocontrols.picture-in-picture.enabled" = true;
    "media.videocontrols.picture-in-picture.video-toggle.enabled" = true;

    # ====== 侧栏 ======
    "sidebar.verticalTabs" = true;
    "sidebar.visibility" = "expand-on-hover";
    "sidebar.openTabsPanel.enabled" = true; # 注册打开的标签页工具
    "sidebar.main.tools" = "opentabs,bookmarks,history";
    "sidebar.position_start" = false; # 侧栏放在右侧
  };
}
