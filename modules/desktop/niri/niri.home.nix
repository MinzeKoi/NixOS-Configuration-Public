{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../bar-tools.nix { inherit pkgs lib; }) notifyReplace;
in
{
  options.desktop.niri = {
    configFile = lib.mkOption {
      type = lib.types.path;
      description = "设备提供的 Niri 原生配置。";
    };
    switchBindings = lib.mkOption {
      type = lib.types.lines;
      default = builtins.readFile ./modules/legacy-switch-binds.kdl;
      description = "设备的状态栏开关与服务快捷键。";
    };
    focusRingFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "主题提供的聚焦边框配色文件路径。";
    };
    blur = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "是否启用全局背景模糊。";
    };
    activeOpacity = lib.mkOption {
      type = lib.types.float;
      default = 0.85;
      description = "聚焦窗口的默认不透明度。";
    };
    inactiveOpacity = lib.mkOption {
      type = lib.types.float;
      default = 0.75;
      description = "非聚焦窗口的默认不透明度。";
    };
    suspendCommand = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "systemctl"
        "suspend"
      ];
      description = "执行挂起操作时调用的命令及参数。";
    };
  };

  config = {
    assertions = [
      {
        assertion = 0.0 < config.desktop.niri.activeOpacity && config.desktop.niri.activeOpacity <= 1.0;
        message = "desktop.niri.activeOpacity 必须在 (0, 1] 范围内。";
      }
      {
        assertion = 0.0 < config.desktop.niri.inactiveOpacity && config.desktop.niri.inactiveOpacity <= 1.0;
        message = "desktop.niri.inactiveOpacity 必须在 (0, 1] 范围内。";
      }
      {
        assertion = config.desktop.niri.suspendCommand != [ ];
        message = "desktop.niri.suspendCommand 不能为空列表。";
      }
    ];

    # ====== 图形会话与共用 KDL ======
    # 由用户服务启动代理，避免软件包的 XDG 自动启动项再启动一份。
    services.polkit-gnome.enable = true;
    systemd.user.services.polkit-gnome.Unit.Requisite = [ "graphical-session.target" ];
    home.packages = with pkgs; [
      xwayland-satellite
      (writeShellApplication {
        name = "niri-toggle-window-mute";
        runtimeInputs = [
          niri
          pulseaudio
          python3
          xprop
          libnotify
          notifyReplace
        ];
        text = ''
          					exec python3 ${./toggle-window-mute.py}
          				'';
      })
      (writeShellApplication {
        name = "niri-confirm-power-action";
        runtimeInputs = [
          niri
          systemd
          util-linux
          zenity
        ];
        text = ''
          					case "${"$"}{1:-}" in
          						display-off)
          							label="关闭显示屏"
          							action=(niri msg action power-off-monitors)
          							;;
          						suspend)
          							label="挂起系统"
          							action=(${lib.escapeShellArgs config.desktop.niri.suspendCommand})
          							;;
          						shutdown)
          							label="立即关机"
          							action=(shutdown -h now)
          							;;
          						*) exit 2 ;;
          					esac

          					exec 9>"$XDG_RUNTIME_DIR/niri-confirm-power-action.lock"
          					flock -n 9 || exit 0

          					if zenity --question --title="$label" --text="确定要${"$"}{label}吗？" \
          						--ok-label="$label" --cancel-label="取消" --no-wrap; then
          						"${"$"}{action[@]}"
          					fi
          				'';
      })
    ];
    xdg.configFile = {
      "niri/appearance-defaults.kdl" = {
        force = true;
        text =
          let
            cfg = config.desktop.niri;
            blurBlock =
              if cfg.blur then
                ''
                  						blur {
                  							passes 1
                  							offset 3
                  							noise 0
                  							saturation 1.0
                  						}
                  					''
              else
                ''
                  						blur {
                  							off
                  						}
                  					'';
          in
          ''
            					// ====== 由 niri.home.nix 按设备参数生成的默认外观规则 ======
            					${blurBlock}
            					window-rule {
            						geometry-corner-radius 10
            						clip-to-geometry true
            						draw-border-with-background false
            						background-effect {
            							blur ${lib.boolToString cfg.blur}
            							xray false
            						}
            					}
            					window-rule {
            						opacity ${toString cfg.activeOpacity}
            					}
            					window-rule {
            						match is-active=false
            						opacity ${toString cfg.inactiveOpacity}
            					}
            				'';
      };
      "niri/config.kdl" = {
        force = true;
        # 配色由主题运行时生成，首次启动时可先加载基础配置。
        # 默认外观规则必须在设备与共用规则之前导入，以免覆盖应用特例。
        text =
          "include \"./appearance-defaults.kdl\"\n"
          + builtins.readFile config.desktop.niri.configFile
          + "\ninclude \"./switch-binds.kdl\"\n"
          + lib.optionalString (
            config.desktop.niri.focusRingFile != null
          ) "\ninclude optional=true ${builtins.toJSON config.desktop.niri.focusRingFile}\n";
      };
      "niri/switch-binds.kdl".text = config.desktop.niri.switchBindings;
      "niri/modules" = {
        force = true;
        source = ./modules;
      };
    };
  };
}
