{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  selection = config.desktop.wallpaper.selection;
  useWaypaper = selection == null;

  # ====== Waypaper 保存选图，背景服务读取状态并绘制 ======
  waypaper = pkgs.waypaper.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./waypaper-niri.patch ];
  });
  backdrop = ./backdrop.qml;
  desktopCavaConfig = pkgs.replaceVars ./cava.ini {
    framerate = toString config.desktop.wallpaper.spectrumFramerate;
  };
  desktopCavaToggle = pkgs.writeShellScriptBin "desktop-cava-toggle" ''
    		exec ${lib.getExe pkgs.quickshell} ipc --path ${backdrop} call spectrum toggle "''${1:?缺少状态栏所在的显示输出}"
    	'';
in
{

  options.desktop.wallpaper.configFile = lib.mkOption {
    type = lib.types.path;
    description = "设备提供的 Waypaper 配置，指定壁纸目录和默认壁纸。";
  };

  options.desktop.wallpaper.selection = lib.mkOption {
    type = lib.types.nullOr (
      lib.types.submodule {
        options = {
          stateFile = lib.mkOption {
            type = lib.types.str;
            description = "Quickshell 监听的选图状态文件绝对路径。";
          };
          command = lib.mkOption {
            type = lib.types.str;
            description = "选图命令的绝对路径，list 子命令输出包含 monitor 和 wallpaper 的 JSON 数组。";
          };
        };
      }
    );
    default = null;
    description = "壁纸选图来源，未指定时使用 Waypaper。";
  };

  options.desktop.wallpaper.spectrumToggle = lib.mkOption {
    type = lib.types.package;
    readOnly = true;
    internal = true;
    description = "切换本屏桌面频谱的命令。";
  };

  options.desktop.wallpaper.spectrumFramerate = lib.mkOption {
    type = lib.types.ints.positive;
    default = 30;
    description = "桌面 CAVA 频谱每秒输出的帧数。";
  };

  config = lib.mkMerge [
    {
      desktop.wallpaper.spectrumToggle = desktopCavaToggle;
      home.packages = [ desktopCavaToggle ];

      # 直接链接私有壁纸库到对应位置
      home.file."${config.home.homeDirectory}/Pictures/Wallpaper/Static" = {
        source = "${inputs.wallpaper}/Static";
        recursive = true;
      };

      # ====== 在 Niri Overview 背景层绘制选中的壁纸 ======
      systemd.user.services.niri-wallpaper = {
        Unit = {
          Description = "Niri backdrop wallpaper";
          After = [ "niri.service" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          Environment = [
            "PATH=${
              lib.makeBinPath (
                lib.optional useWaypaper waypaper
                ++ [
                  pkgs.niri
                  pkgs.cava
                ]
              )
            }"
            "DESKTOP_CAVA_CONFIG=${desktopCavaConfig}"
            # Quickshell 默认不带 WebP 解码插件。
            "QT_PLUGIN_PATH=${pkgs.qt6.qtimageformats}/${pkgs.qt6.qtbase.qtPluginPrefix}"
          ]
          ++ lib.optionals (!useWaypaper) [
            "WALLPAPER_SELECTION_COMMAND=${selection.command}"
            "WALLPAPER_SELECTION_STATE=${selection.stateFile}"
          ];
          ExecStart = "${lib.getExe pkgs.quickshell} --path ${backdrop}";
          Restart = "on-failure";
          RestartSec = "2s";
        }
        // lib.optionalAttrs useWaypaper {
          StateDirectory = "waypaper";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };

    }
    (lib.mkIf useWaypaper {
      home.packages = [ waypaper ];

      # ====== 设备提供原生配置，部署路径保持不变 ======
      xdg.configFile."waypaper/config.ini" = {
        force = true;
        source = config.desktop.wallpaper.configFile;
      };

      # 随机更换壁纸的系统服务
      systemd.user.services.waypaper = {
        Unit = {
          Description = "Set a random wallpaper with waypaper";
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Service = {
          Type = "oneshot";
          ExecStart = "${lib.getExe waypaper} --random";
        };
      };

      # 定时触发随机更换壁纸的另一个系统服务
      systemd.user.timers.waypaper = {
        Unit = {
          Description = "Set a random wallpaper every five minutes";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Timer = {
          # 会话启动后等壁纸后端就绪，再每五分钟更换；退出会话后停止计时。
          OnActiveSec = "10s";
          OnUnitActiveSec = "5min";
        };
        Install = {
          WantedBy = [ "graphical-session.target" ];
        };
      };

    })
  ];
}
