{ config, pkgs, ... }:
{

  imports = [
    ./settings.nix # 设置
    ./bookmarks.nix # 书签
  ];

  programs.firefox = {
    enable = true;
    # home-manager 26.05 起默认改为 ${config.xdg.configHome}/mozilla/firefox（即 ~/.config/mozilla/firefox），
    # 因 stateVersion < 26.05 仍走旧默认值 ~/.mozilla/firefox 会产生警告，这里显式采用新路径。
    # 迁移时需把旧数据目录 mv 到新位置（书签/密码/扩展数据都在 profiles 里，整体搬移不丢失）：
    #   mv ~/.mozilla/firefox ~/.config/mozilla/firefox && rmdir ~/.mozilla
    configPath = "${config.xdg.configHome}/mozilla/firefox";

    #语言包
    languagePacks = [
      "zh-CN"
      "en-US"
    ];

    # ====== 隐私与新标签页 ======
    policies = {
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      FirefoxHome = {
        SponsoredTopSites = false;
        Stories = false;
        SponsoredStories = false;
        Locked = true;
      };
    };

    # ====== 搜索引擎 ======
    profiles.default.search = {
      force = true;
      default = "bing";
      engines.nix-packages = {
        name = "Nix Packages";
        urls = [
          {
            template = "https://search.nixos.org/packages";
            params = [
              {
                name = "type";
                value = "packages";
              }
              {
                name = "query";
                value = "{searchTerms}";
              }
            ];
          }
        ];
        definedAliases = [ "@np" ];
      };
    };

    # 插件
    profiles.default.extensions = {
      force = true;
      packages = with pkgs.nur.repos.rycee.firefox-addons; [
        violentmonkey # 由于暴力猴的插件没法使用nixos来同步，只能手动导入zip配置文件了
        vimium-c # 把浏览器变成vim风格
        ublock-origin
      ];
    };
  };

  # ====== 默认浏览器 ======
  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "application/x-extension-htm" = "firefox.desktop";
      "application/x-extension-html" = "firefox.desktop";
      "application/x-extension-shtml" = "firefox.desktop";
      "application/x-extension-xhtml" = "firefox.desktop";
      "application/x-extension-xht" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };

}
