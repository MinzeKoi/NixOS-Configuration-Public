{ lib, pkgs, ... }:
let
  mkWebApp =
    {
      name,
      url,
      comment,
      icon ? "google-chrome",
      categories ? [
        "Network"
        "WebBrowser"
      ],
    }:
    {
      inherit
        name
        comment
        icon
        categories
        ;
      exec = "google-chrome-stable --app=${url}";
      terminal = false;
      type = "Application";
    };
in
{
  # ====== Wayland 输入法与 VA-API 视频解码 ======
  home.packages = [
    (pkgs.google-chrome.override {
      commandLineArgs = lib.concatStringsSep " " [
        "--ozone-platform=wayland"
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
        "--use-gl=angle"
        "--use-angle=gl"
        "--enable-features=AcceleratedVideoDecodeLinuxGL"
      ];
    })
  ];

  # ====== 独立 WebApp（PWA 风格无外壳窗口） ======
  xdg.desktopEntries = {
    webapp-x = mkWebApp {
      name = "X";
      url = "https://x.com/home";
      comment = "X (Twitter) 独立应用窗口";
    };
    webapp-bilibili = mkWebApp {
      name = "Bilibili";
      url = "https://www.bilibili.com";
      comment = "Bilibili 独立应用窗口";
      categories = [
        "AudioVideo"
        "Video"
        "Network"
      ];
    };
    webapp-youtube = mkWebApp {
      name = "YouTube";
      url = "https://www.youtube.com";
      comment = "YouTube 独立应用窗口";
      categories = [
        "AudioVideo"
        "Video"
        "Network"
      ];
    };
    webapp-gemini = mkWebApp {
      name = "Gemini Web";
      url = "https://gemini.google.com";
      comment = "Google Gemini 网页端独立应用窗口";
    };
  };
}
