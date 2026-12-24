{ lib, pkgs, ... }:
let
  # ====== Windows 中文字体替代 ======
  windowsChineseFonts = {
    "Noto Sans CJK SC" = [
      "Microsoft YaHei"
      "Microsoft YaHei UI"
      "微软雅黑"
      "SimHei"
      "黑体"
      "DengXian"
      "等线"
    ];
    "Noto Serif CJK SC" = [
      "SimSun"
      "宋体"
      "NSimSun"
      "新宋体"
      "FangSong"
      "仿宋"
      "KaiTi"
      "楷体"
    ];
  };
in
{
  fonts.packages = with pkgs; [
    # ====== 桌面界面统一字体 ======
    # 官网 ZIP 地址不带版本号，上游内容变化后需同步解压内容的 hash。
    # 保留 NUR 的字体安装逻辑，覆盖其失效的下载摘要。
    (nur.repos.guanran928.misans.overrideAttrs (_: {
      src = fetchzip {
        url = "https://hyperos.mi.com/font-download/MiSans.zip";
        hash = "sha256-MH4t7oXDUiH1TAm0xKa0AENmB1zoedd8X5BcQFNw8GM=";
        stripRoot = false;
      };
    }))
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    source-han-sans
    source-han-serif
    nerd-fonts.jetbrains-mono
    fira-sans
    lxgw-wenkai-tc
    lxgw-wenkai-screen
    nur.repos.rewine.ttf-wps-fonts
  ];

  # ====== 默认字体与渲染 ======
  fonts.fontconfig = {
    enable = true;
    antialias = true;
    hinting = {
      enable = true;
      style = "slight";
    };
    # 屏幕旋转后物理子像素方向会变化，使用灰度抗锯齿避免彩边。
    subpixel.rgba = "none";
    defaultFonts = {
      sansSerif = [
        "MiSans"
        "Source Han Sans SC"
      ];
      serif = [ "LXGW WenKai Screen" ];
      monospace = [
        "JetBrainsMono Nerd Font"
        "MiSans"
      ];
      emoji = [ "Noto Color Emoji" ];
    };
    localConf = ''
      <?xml version="1.0"?>
      		<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      		<fontconfig>
      		${
          lib.concatStrings (
            lib.mapAttrsToList (
              replacement: originals:
              lib.concatMapStrings (original: ''
                				<alias binding="same">
                					<family>${original}</family>
                					<accept><family>${replacement}</family></accept>
                				</alias>
                			'') originals
            ) windowsChineseFonts
          )
        }
      		</fontconfig>
      	'';
  };

}
