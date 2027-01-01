{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop.noctalia;
  controls = import ./controls.nix { inherit lib cfg config; };
  useLegacySwitches = !cfg.backgroundServices;
  serviceList = pkgs.writeText "noctalia-background-services.json" (builtins.toJSON controls.panel);
  panelSwitches = lib.filter (entry: entry.toggle) controls.panel;
  serviceCommand = lib.getExe backgroundServices;
  bind =
    key: title: argv:
    "\t${key} repeat=false hotkey-overlay-title=${builtins.toJSON title} { spawn ${
      lib.concatMapStringsSep " " builtins.toJSON argv
    }; }";
  numbered =
    modifier: entries:
    lib.imap1 (index: entry: bind "${modifier}F${toString index}" entry.title entry.command) entries;
  tools = import ../bar-tools.nix {
    inherit pkgs lib;
    inherit (cfg) excludedPowerProfiles nvidiaSmi;
  };
  metricsSnapshot = "${config.xdg.stateHome}/noctalia-metrics/snapshot.json";
  backgroundServices = pkgs.writeShellApplication {
    name = "noctalia-background-services";
    runtimeInputs = with pkgs; [
      python3
      curl
      systemd
      tailscale
      xdg-utils
      ghostty
      libnotify
    ];
    text = ''
      			exec python3 ${./background-services.py} ${serviceList} "$@"
      		'';
  };
  idleControl = pkgs.writeShellApplication {
    name = "noctalia-idle-control";
    runtimeInputs = [
      pkgs.systemd
      pkgs.util-linux
      tools.notifyReplace
    ];
    text = ''
      			# 保持亮屏的切换结果共用一条通知。
      			notify-send() {
      				desktop-notify-replace noctalia-idle-control "$@"
      			}
      		''
    + builtins.readFile ./idle-control.sh;
  };
  barToggle = pkgs.writeShellApplication {
    name = "noctalia-bar-toggle";
    runtimeInputs = with pkgs; [
      noctalia
      libnotify
    ];
    text = ''
      			if noctalia msg bar-toggle main; then
      				notify-send "状态栏" "已切换显示状态" || true
      			else
      				notify-send "状态栏" "切换失败" || true
      				exit 1
      			fi
      		'';
  };
  idlePython = pkgs.python3.withPackages (ps: [
    ps.dbus-python
    ps.pygobject3
  ]);
  co2Python = pkgs.python3.withPackages (ps: [ ps.dbus-fast ]);
  co2Script = "${./co2.py}";
  co2StatusCommand = "${lib.getExe pkgs.python3} ${co2Script} --stale ${toString cfg.co2.staleSeconds} status";
  co2EnvFile = "${config.xdg.configHome}/noctalia/co2.env";
  hydracupScript = "${./hydracup.py}";
  hydracupStatusCommand = "${lib.getExe pkgs.python3} ${hydracupScript} --stale ${toString cfg.hydracup.staleSeconds} status";
  hydracupOpenCommand = "${pkgs.xdg-utils}/bin/xdg-open ${cfg.hydracup.url}/";
  stateHome = "${config.xdg.stateHome}/noctalia-launcher";
  focusRingFile = "${config.xdg.stateHome}/noctalia-niri-focus-ring.kdl";
  wallpaperState = "${stateHome}/noctalia/settings.toml";
  waypaperState = "${config.xdg.stateHome}/waypaper/state.ini";
  wallpaperLibrary = "${config.home.homeDirectory}/Pictures/Wallpaper/Static";
  wallpaperSelection = pkgs.writeShellApplication {
    name = "noctalia-wallpaper-selection";
    runtimeInputs = with pkgs; [
      noctalia
      python3
    ];
    runtimeEnv = {
      NOCTALIA_WALLPAPER_STATE = wallpaperState;
      NOCTALIA_WALLPAPER_LIBRARY = wallpaperLibrary;
      NOCTALIA_WALLPAPER_MAIN_OUTPUT = config.desktop.noctalia.mainOutput;
    };
    text = ''
      			exec python3 ${../wallpaper/noctalia-selection.py} "$@"
      		'';
  };
  wallpaperPalette = pkgs.writeShellApplication {
    name = "noctalia-wallpaper-palette";
    runtimeInputs =
      with pkgs;
      [
        coreutils
        noctalia
      ]
      ++ lib.optional (!cfg.wallpaperPanel) python3;
    runtimeEnv =
      if cfg.wallpaperPanel then
        {
          NOCTALIA_WALLPAPER_SELECTION = lib.getExe wallpaperSelection;
        }
      else
        {
          WAYPAPER_CONFIG = "${config.xdg.configHome}/waypaper/config.ini";
          WAYPAPER_STATE = waypaperState;
        };
    text = builtins.readFile ./wallpaper-palette.sh;
  };
  themeSync = pkgs.writeShellApplication {
    name = "noctalia-theme-sync";
    runtimeInputs = with pkgs; [
      coreutils
      glib
      jq
      noctalia
    ];
    runtimeEnv = {
      GSETTINGS_BACKEND = "dconf";
      GIO_EXTRA_MODULES = "${lib.getLib pkgs.dconf}/lib/gio/modules";
      GSETTINGS_SCHEMA_DIR = "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}/glib-2.0/schemas";
    };
    text = builtins.readFile ./theme-sync.sh;
  };
  hasDesktopWidgets = cfg.widgetLayout.desktop_widgets.enabled or false;
  desktopWidgetsOverview = pkgs.writeShellApplication {
    name = "noctalia-desktop-widgets-overview";
    runtimeInputs = with pkgs; [
      coreutils
      jq
      niri
      noctalia
    ];
    text = builtins.readFile ./desktop-widgets-overview.sh;
  };
in
{
  options.desktop.noctalia = {
    mainOutput = lib.mkOption {
      type = lib.types.str;
      description = "显示折叠开关并提供壁纸取色来源的主屏接口。";
    };
    secondaryOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "副屏接口，用于将桌面频谱切换命令发给本屏。";
    };
    backgroundServices = lib.mkEnableOption "在主屏开关组显示后台服务面板";
    deeptutorControl = lib.mkEnableOption "在后台服务面板中显示 DeepTutor 控制项";
    todeskControl = lib.mkEnableOption "在后台服务面板中显示 ToDesk 控制项";
    notificationShortcuts = lib.mkEnableOption "打开消息中心和清除通知的快捷键";
    wallpaperPanel = lib.mkEnableOption "通过 Noctalia 壁纸面板选图";
    compactBar = lib.mkEnableOption "紧凑状态栏";
    portablePower = lib.mkEnableOption "电池和亮度状态栏入口";
    rotationControl = lib.mkEnableOption "屏幕方向锁状态栏入口";
    defaultIdleInhibit = lib.mkEnableOption "登录图形会话时默认保持亮屏";
    showGpuMetrics = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "在状态栏采样并显示 GPU 指标。";
    };
    lowPowerPolling = lib.mkEnableOption "降低状态栏监控与开关轮询频率以降低功耗";
    nvidiaSmi = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "可选的 NVIDIA 性能采集命令路径。";
    };
    excludedPowerProfiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "切换电源计划时跳过的计划。";
    };
    co2 = {
      enable = lib.mkEnableOption "在主屏和副屏显示青萍 CGP22C 的二氧化碳读数和通风提醒";
      threshold = lib.mkOption {
        type = lib.types.ints.between 400 9999;
        default = 1000;
        description = "二氧化碳提醒阈值，单位为 ppm。";
      };
      highSeconds = lib.mkOption {
        type = lib.types.ints.positive;
        default = 300;
        description = "触发通风提醒所需连续超标秒数。";
      };
      cooldownSeconds = lib.mkOption {
        type = lib.types.ints.positive;
        default = 1800;
        description = "通风提醒之间的最短间隔秒数。";
      };
      staleSeconds = lib.mkOption {
        type = lib.types.ints.positive;
        default = 90;
        description = "二氧化碳读数失效前允许的最长间隔秒数。";
      };
    };
    hydracup = {
      enable = lib.mkEnableOption "在主屏和副屏显示 HydraCup 喝水量和常驻喝水提醒";
      url = lib.mkOption {
        type = lib.types.str;
        default = "http://10.42.0.20";
        description = "HydraCup 设备的 HTTP 基址。";
      };
      intervalSeconds = lib.mkOption {
        type = lib.types.ints.positive;
        default = 5;
        description = "轮询 HydraCup 状态的间隔秒数。";
      };
      staleSeconds = lib.mkOption {
        type = lib.types.ints.positive;
        default = 30;
        description = "HydraCup 读数失效前允许的最长间隔秒数。";
      };
    };
    spectrumFrameRate = lib.mkOption {
      type = lib.types.ints.between 30 240;
      default = 60;
      description = "Noctalia 栏内音频频谱每秒更新次数。";
    };
    widgetLayout = lib.mkOption {
      inherit (pkgs.formats.toml { }) type;
      default = { };
      description = "设备的桌面与锁屏小组件布局。";
    };
  };

  config = {
    assertions = [
      {
        assertion = cfg.mainOutput != "";
        message = "desktop.noctalia.mainOutput 不能为空。";
      }
      {
        assertion = cfg.secondaryOutput == null || cfg.secondaryOutput != cfg.mainOutput;
        message = "desktop.noctalia.secondaryOutput 不能与 mainOutput 相同。";
      }
    ];

    # ====== 独立状态栏与应用启动器 ======
    home.packages = (builtins.attrValues tools) ++ [
      pkgs.cava
      idleControl
      barToggle
    ];
    # 控制中心提供网络与蓝牙入口，图形管理工具仍可按需打开。
    xdg.configFile =
      let
        hideAutostart = lib.generators.toINI { } {
          "Desktop Entry" = {
            Type = "Application";
            Hidden = true;
          };
        };
      in
      {
        "autostart/blueman.desktop".text = hideAutostart;
        "autostart/nm-applet.desktop".text = hideAutostart;
      };
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      settings =
        (import ./bar.nix {
          inherit
            lib
            pkgs
            config
            tools
            backgroundServices
            controls
            co2StatusCommand
            hydracupStatusCommand
            hydracupOpenCommand
            metricsSnapshot
            ;
        })
        // cfg.widgetLayout
        // {
          notification.enable_daemon = true;
          wallpaper = {
            enabled = false;
          }
          // lib.optionalAttrs cfg.wallpaperPanel {
            directory = wallpaperLibrary;
            default.path = "${wallpaperLibrary}/nix-wallpaper-nineish-dark-gray.png";
          };
          lockscreen = {
            blurred_desktop = true;
            enabled = true;
            grace_period_seconds = lib.mkDefault 5;
            monitors = [ cfg.mainOutput ];
          };
          idle.behavior = {
            lock.enabled = false;
            screen-off.enabled = false;
            suspend.enabled = false;
          };
          dock.enabled = false;
          audio = {
            enable_overdrive = true;
            spectrum_frame_rate = cfg.spectrumFrameRate;
          };
          location = {
            auto_locate = false;
            address = "Guangzhou, China";
          };
          osd = {
            enabled = true;
            orientation = "vertical";
            position_vertical = "center_right";
          };
          system.monitor.enabled = false;
          shell = {
            avatar_path = "${config.home.homeDirectory}/Pictures/Wallpaper/Static/nix-wallpaper-nineish-dark-gray.png";
            font_family = "MiSans Medium";
            screen_time_enabled = true;
            show_close_buttons = false;
            panel = {
              control_center_placement = "floating";
              launcher_position = "auto";
              session_placement = "floating";
              session_position = "center";
            };
            clipboard_enabled = false;
            polkit_agent = false;
            setup_wizard_enabled = false;
            launcher = {
              search_position = "top";
              show_navigation_labels = false;
              show_settings_button = false;
              show_session_button = false;
              fetch_exchange_rates = false;
            };
          };
          theme = {
            source = "wallpaper";
            mode = "dark";
            sync_color_scheme = true;
            templates = {
              enable_builtin_templates = false;
              enable_community_templates = false;
              user.niri-focus-ring = {
                input_path = "${./niri-focus-ring.kdl.tmpl}";
                output_path = focusRingFile;
              };
            };
          };
        };
    };

    desktop.niri.focusRingFile = focusRingFile;
    desktop.niri.switchBindings = lib.mkIf (cfg.notificationShortcuts || cfg.backgroundServices) (
      lib.optionalString useLegacySwitches "include \"./modules/legacy-switch-binds.kdl\"\n"
      + lib.concatStringsSep "\n" (
        [ "binds {" ]
        ++ lib.optionals cfg.notificationShortcuts [
          (bind "Mod+A" "打开消息中心" [
            "noctalia"
            "msg"
            "panel-toggle"
            "control-center"
            "notifications"
          ])
          (bind "Mod+Shift+A" "清除所有通知" [
            "sh"
            "-c"
            "noctalia msg notification-clear-active; noctalia msg notification-clear-history"
          ])
        ]
        ++ lib.optional cfg.backgroundServices (
          bind "Mod+S" "打开后台服务" [
            "noctalia"
            "msg"
            "panel-toggle"
            controls.panelId
          ]
        )
        ++ lib.optionals (!useLegacySwitches) (
          numbered "Mod+" controls.bar
          ++ numbered "Mod+Alt+" (
            map (entry: {
              title = "切换 ${entry.title}";
              command = [
                serviceCommand
                "toggle"
                entry.id
              ];
            }) panelSwitches
          )
        )
        ++ [ "}" ]
      )
    );

    # 和全套 Noctalia 的用户设置隔离，沿用启动器实验的使用记录。
    systemd.user.services.noctalia.Service.Environment = [ "NOCTALIA_STATE_HOME=${stateHome}" ];

    # ====== 所有屏幕共用一份性能快照 ======
    systemd.user.services.noctalia-metrics = {
      Unit = {
        Description = "统一采集状态栏系统性能指标";
        After = [ "noctalia.service" ];
        PartOf = [ "noctalia.service" ];
      };
      Service = {
        RuntimeDirectory = "noctalia-metrics";
        RuntimeDirectoryMode = "0700";
        StateDirectory = "noctalia-metrics";
        StateDirectoryMode = "0700";
        Restart = "on-failure";
        RestartSec = "2s";
        ExecStart =
          ''${lib.getExe tools.metrics} daemon --output %t/noctalia-metrics/snapshot.json --link "${metricsSnapshot}"''
          + lib.optionalString (!cfg.showGpuMetrics) " --no-gpu"
          + lib.optionalString cfg.lowPowerPolling " --low-power";
      };
      Install.WantedBy = [ "noctalia.service" ];
    };

    systemd.user.services.noctalia-co2 = lib.mkIf cfg.co2.enable {
      Unit = {
        Description = "采集青萍 CO₂ 读数并提醒通风";
        ConditionPathExists = co2EnvFile;
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        EnvironmentFile = co2EnvFile;
        RuntimeDirectory = "noctalia-co2";
        RuntimeDirectoryMode = "0700";
        RuntimeDirectoryPreserve = "restart";
        StateDirectory = "noctalia/co2";
        StateDirectoryMode = "0700";
        Restart = "on-failure";
        RestartSec = 15;
        # 无蓝牙适配器时按指数退避拉长重启间隔（15s -> 5min），避免每 15 秒持续刷爆 journald，同时保留适配器恢复后的自动自愈。
        RestartSteps = 5;
        RestartMaxDelaySec = "5min";
        ExecStart = lib.concatStringsSep " " [
          (lib.getExe co2Python)
          co2Script
          "--stale"
          (toString cfg.co2.staleSeconds)
          "collect"
          "--threshold"
          (toString cfg.co2.threshold)
          "--duration"
          (toString cfg.co2.highSeconds)
          "--cooldown"
          (toString cfg.co2.cooldownSeconds)
          "--notify"
          "${pkgs.libnotify}/bin/notify-send"
        ];
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    systemd.user.services.noctalia-hydracup = lib.mkIf cfg.hydracup.enable {
      Unit = {
        Description = "采集 HydraCup 喝水状态并推送常驻提醒";
        After = [ "noctalia.service" ];
        PartOf = [ "noctalia.service" ];
      };
      Service = {
        RuntimeDirectory = "noctalia-hydracup";
        RuntimeDirectoryMode = "0700";
        RuntimeDirectoryPreserve = "restart";
        Restart = "on-failure";
        RestartSec = 10;
        ExecStart = lib.concatStringsSep " " [
          (lib.getExe co2Python)
          hydracupScript
          "--stale"
          (toString cfg.hydracup.staleSeconds)
          "collect"
          "--url"
          (lib.escapeShellArg cfg.hydracup.url)
          "--interval"
          (toString cfg.hydracup.intervalSeconds)
        ];
      };
      Install.WantedBy = [ "noctalia.service" ];
    };

    # Noctalia 5.5.0 优先申请 logind 抑制，Swayidle 依赖 Niri 的 Wayland 空闲事件。
    systemd.user.services.noctalia-idle-inhibit = {
      Unit = {
        Description = "抑制 Niri 空闲事件";
        After = [ "niri.service" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "notify";
        ExecStart = "${lib.getExe idlePython} ${./idle-inhibit.py}";
        Environment = [ "GI_TYPELIB_PATH=${lib.getLib pkgs.glib}/lib/girepository-1.0" ];
        Restart = "on-failure";
        RestartSec = "2s";
      };
      Install.WantedBy = lib.optional cfg.defaultIdleInhibit "graphical-session.target";
    };

    # ====== Noctalia 保存选图，Quickshell 绘制 Niri 背景 ======
    desktop.wallpaper.selection = lib.mkIf cfg.wallpaperPanel {
      stateFile = wallpaperState;
      command = lib.getExe wallpaperSelection;
    };
    # Quickshell 从首个状态文件创建前开始监听。
    systemd.user.services.niri-wallpaper.Service = lib.mkIf cfg.wallpaperPanel {
      StateDirectory = "noctalia-launcher/noctalia";
      StateDirectoryMode = "0700";
    };
    systemd.user.paths.noctalia-wallpaper-palette = {
      Unit.PartOf = [ "noctalia.service" ];
      Path.PathChanged = if cfg.wallpaperPanel then wallpaperState else waypaperState;
      Install.WantedBy = [ "noctalia.service" ];
    };
    systemd.user.services.noctalia-wallpaper-palette = {
      Unit = {
        Description = if cfg.wallpaperPanel then "从 Noctalia 主屏壁纸生成配色" else "从 Waypaper 主屏壁纸同步 Noctalia 配色";
        After = [ "noctalia.service" ];
        PartOf = [ "noctalia.service" ];
        # 事件驱动的 oneshot 服务无 Restart 策略，豁免默认 10s/5 次启动限流，避免连续换图触发 start-limit-hit 连带锁死 .path 监听；异常风暴仍由 .path 的 TriggerLimit 兜底。
        StartLimitIntervalSec = 0;
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe wallpaperPalette} ${lib.escapeShellArg cfg.mainOutput}";
      };
      Install.WantedBy = [ "noctalia.service" ];
    };

    # 5.5.0 关闭壁纸绘制时也会停用内置轮换和 wallpaper-random。
    systemd.user.services.noctalia-wallpaper-random = lib.mkIf cfg.wallpaperPanel {
      Unit.Description = "随机选择 Noctalia 壁纸";
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe wallpaperSelection} random";
      };
    };
    systemd.user.timers.noctalia-wallpaper-random = lib.mkIf cfg.wallpaperPanel {
      Unit = {
        Description = "定时随机选择 Noctalia 壁纸";
        PartOf = [ "noctalia.service" ];
        After = [ "noctalia.service" ];
      };
      Timer = {
        OnActiveSec = "10s";
        OnUnitActiveSec = "5min";
        AccuracySec = "1s";
      };
      Install.WantedBy = [ "noctalia.service" ];
    };

    systemd.user.services.noctalia-theme-sync = {
      Unit = {
        Description = "同步 desktop-theme 到 Noctalia";
        After = [ "noctalia.service" ];
        PartOf = [ "noctalia.service" ];
      };
      Service = {
        ExecStart = lib.getExe themeSync;
        Restart = "on-failure";
        RestartSec = "2s";
      };
      Install.WantedBy = [ "noctalia.service" ];
    };

    # ====== 免补丁监听 Niri 概览，通过 IPC 隐藏或恢复桌面小组件 ======
    systemd.user.services.noctalia-desktop-widgets-overview = lib.mkIf hasDesktopWidgets {
      Unit = {
        Description = "在 Niri 概览期间临时隐藏 Noctalia 桌面小组件";
        After = [
          "niri.service"
          "noctalia.service"
        ];
        PartOf = [ "noctalia.service" ];
      };
      Service = {
        ExecStart = lib.getExe desktopWidgetsOverview;
        Restart = "on-failure";
        RestartSec = "2s";
      };
      Install.WantedBy = [ "noctalia.service" ];
    };
  };
}
