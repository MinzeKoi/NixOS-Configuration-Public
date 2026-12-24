{ lib, pkgs, ... }:
let
  version = "3.2.0";
  neteasePluginVersion = "1.3.2";

  neteasePlugin = pkgs.fetchzip {
    url = "https://github.com/lymzzyh/ypm-plugin-netease/releases/download/v${neteasePluginVersion}/ypm-plugin-netease-${neteasePluginVersion}.zip";
    hash = "sha256-RpUoALnzGe32qEESMNwQPukbqoWd1kk2ZpAi47bwJ+E=";
  };

  runtimeLibs = map lib.getLib (
    with pkgs;
    [
      cairo
      fontconfig
      gdk-pixbuf
      glib
      gtk4
      gtk4-layer-shell
      harfbuzz
      libsecret
      libsoup_3
      libx11
      mpv-unwrapped
      pango
      vulkan-loader
      webkitgtk_6_0
    ]
  );

  yesplaymusic = pkgs.stdenv.mkDerivation {
    pname = "yesplaymusic";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/qier222/YesPlayMusic/releases/download/v${version}/YesPlayMusic-${version}-linux-x64.tar.gz";
      hash = "sha256-MY3UGByBsAwbLd9L5kzVHbzk/lq5qHnZAQ+UN/7t/t4=";
    };

    nativeBuildInputs = [
      pkgs.patchelf
      pkgs.wrapGAppsHook4
    ];

    # 仅传入运行所需输出，避免 buildInputs 默认拉取 webkitgtk 等包的 dev 输出。
    buildInputs =
      runtimeLibs
      ++ map (lib.getOutput "out") (
        with pkgs;
        [
          adwaita-icon-theme
          glib-networking
          gsettings-desktop-schemas
          hicolor-icon-theme
        ]
      );

    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;

    # Go 二进制使用 patchelf --set-rpath 会破坏段布局导致启动段错误，因此仅修改解释器并由 wrapper 注入 LD_LIBRARY_PATH。
    installPhase = ''
      			runHook preInstall

      			install -Dm755 yesplaymusic "$out/bin/yesplaymusic"
      			install -Dm644 yesplaymusic.desktop "$out/share/applications/yesplaymusic.desktop"
      			install -Dm644 yesplaymusic.png "$out/share/icons/hicolor/512x512/apps/yesplaymusic.png"

      			patchelf \
      				--set-interpreter "$(cat "$NIX_CC/nix-support/dynamic-linker")" \
      				"$out/bin/yesplaymusic"

      			runHook postInstall
      		'';

    preFixup = ''
      			gappsWrapperArgs+=(
      				--prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
      			)
      		'';

    meta = {
      description = "支持插件的桌面音乐播放器";
      homepage = "https://github.com/qier222/YesPlayMusic";
      platforms = [ "x86_64-linux" ];
      mainProgram = "yesplaymusic";
    };
  };
in
{
  # ====== YesPlayMusic 桌面音乐播放器 ======
  # 3.2.0 为 Go + MyGo 原生界面，运行时按需 dlopen GTK4、libmpv2、WebKitGTK 6.0 等库。
  home.packages = [ yesplaymusic ];

  # ====== 声明式插件 ======
  # 启动时自动扫描 plugins/ 下的目录与符号链接；插件运行时数据独立存放在 plugin-data/<id>。
  xdg.configFile."YesPlayMusic-go/plugins/netease".source = neteasePlugin;
}
