{ pkgs, ... }:
let
  # ====== Wayland、输入法与缩放 ======
  # 在外层做轻量 symlinkJoin 包装，直接命中上游二进制缓存，避免复制整包或拉起 Qt 包装钩子。
  telegramWrapped = pkgs.symlinkJoin {
    name = "${pkgs.telegram-desktop.name}-wayland";
    paths = [ pkgs.telegram-desktop ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      			rm "$out/bin/Telegram"
      			makeWrapper "${pkgs.telegram-desktop}/bin/Telegram" "$out/bin/Telegram" \
      				--set QT_QPA_PLATFORM "wayland;xcb" \
      				--set QT_IM_MODULE "wayland" \
      				--set QT_SCALE_FACTOR_ROUNDING_POLICY "PassThrough"
      			if [ -d "$out/share/dbus-1/services" ]; then
      				rm -rf "$out/share/dbus-1/services"
      				mkdir -p "$out/share/dbus-1/services"
      				for f in "${pkgs.telegram-desktop}"/share/dbus-1/services/*; do
      					cp "$f" "$out/share/dbus-1/services/"
      					chmod u+w "$out/share/dbus-1/services/$(basename "$f")"
      					substituteInPlace "$out/share/dbus-1/services/$(basename "$f")" \
      						--replace-quiet "${pkgs.telegram-desktop}" "$out"
      				done
      			fi
      		'';
  };
in
{
  home.packages = [ telegramWrapped ];

  # ====== 默认 Telegram 链接处理器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications."x-scheme-handler/tg" = "org.telegram.desktop.desktop";
  };
}
