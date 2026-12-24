{
  lib,
  pkgs,
  config,
  tools,
  backgroundServices,
  controls,
  co2StatusCommand,
  hydracupStatusCommand,
  hydracupOpenCommand,
  metricsSnapshot,
}:
let
  cfg = config.desktop.noctalia;
  showCodexWeixin = !cfg.backgroundServices && (config.services.codex-weixin.enable or false);
  pluginId = "user/diy-bar";
  servicePanel = "background-services-panel";
  serviceCommand = lib.getExe backgroundServices;
  metrics = [
    "cpu"
  ]
  ++ lib.optional cfg.showGpuMetrics "gpu"
  ++ [
    "memory"
    "temperature"
    "disk"
    "network"
  ];
  rawWidgets =
    lib.optionalAttrs (!cfg.backgroundServices) {
      mihomo = {
        command = "~/.config/niri/scripts/toggle-mihomo.sh --status";
        actions.left = "exec ~/.config/niri/scripts/toggle-mihomo.sh";
      };
      mishare = {
        command = "mishare-status";
        actions = {
          left = "exec mishare-toggle";
          right = "exec mishare-send";
        };
      };
    }
    // {
      theme = {
        command = "desktop-theme status";
        actions.left = "exec desktop-theme";
      };
      idle = {
        command = "noctalia-idle-control status";
        actions.left = "exec noctalia-idle-control toggle";
      };
      window = {
        command = "desktop-window-title";
        stream = true;
        window = true;
        actions = {
          left = "exec desktop-window-actions search";
          right = "panel-toggle control-center home";
          middle = "exec desktop-window-actions copy";
        };
      }
      // lib.optionalAttrs cfg.compactBar { titleLength = 15; };
      workspace = {
        script = ./workspace.luau;
        actions = {
          left = "exec niri msg action toggle-overview";
          scroll_up = "workspace-switch prev";
          scroll_down = "workspace-switch next";
        };
      };
    }
    // lib.optionalAttrs (!cfg.backgroundServices) {
      tailscale = {
        command = "tailscale-control status";
        actions.left = "exec tailscale-control toggle";
      };
    }
    // lib.optionalAttrs (cfg.secondaryOutput != null) {
      secondary = {
        command = "secondary-display status";
        actions.left = "exec secondary-display toggle";
      };
    }
    // lib.optionalAttrs showCodexWeixin {
      codex-weixin = {
        command = "codex-weixin-control status";
        actions.left = "exec codex-weixin-control toggle";
      };
    }
    // lib.optionalAttrs cfg.backgroundServices {
      background-services = {
        command = "${serviceCommand} bar";
        interval = if cfg.lowPowerPolling then 30000 else 10000;
        actions.left = "panel-toggle ${controls.panelId}";
      };
    }
    // lib.optionalAttrs cfg.rotationControl {
      rotation = {
        command = "screen-rotation status";
        actions.left = "exec screen-rotation toggle";
      };
    }
    // lib.optionalAttrs cfg.hydracup.enable {
      hydracup = {
        command = hydracupStatusCommand;
        interval = 5000;
        actions.left = "exec ${hydracupOpenCommand}";
      };
    }
    // lib.optionalAttrs cfg.co2.enable {
      co2 = {
        command = co2StatusCommand;
        interval = 10000;
        actions = { };
      };
    }
    // lib.genAttrs metrics (metric: {
      snapshotFile = metricsSnapshot;
      inherit metric;
      interval = if cfg.lowPowerPolling then 6000 else 2000;
      actions = lib.optionalAttrs (metric != "network") {
        left = if metric == "disk" then "exec arke /" else "exec missioncenter";
      };
    });

  # ====== 手动开关低频轮询，点击命令结束后立即读回状态 ======
  widgets = lib.mapAttrs (
    _: spec:
    if spec ? command && !(spec.stream or false) && !(spec ? interval) then
      let
        isCommand = lib.hasPrefix "exec ";
      in
      spec
      // {
        interval = if cfg.lowPowerPolling then 30000 else 8000;
        actions = lib.filterAttrs (_: action: !isCommand action) spec.actions;
        clickCommands = lib.mapAttrs (_: lib.removePrefix "exec ") (
          lib.filterAttrs (_: isCommand) spec.actions
        );
      }
    else
      spec
  ) rawWidgets;

  # ====== 状态组件的快照、命令与手势 ======
  toml = pkgs.formats.toml { };
  manifest = toml.generate "diy-bar-plugin.toml" (
    {
      id = pluginId;
      name = "DIY 状态栏";
      version = "1.0.0";
      plugin_api = 53;
      author = "user";
      widget = lib.mapAttrsToList (id: _: {
        inherit id;
        entry = "${id}.luau";
      }) widgets;
    }
    // lib.optionalAttrs cfg.backgroundServices {
      panel = [
        {
          id = servicePanel;
          entry = "${servicePanel}.luau";
          width = 380;
          height = "content";
          max_height = 520;
          placement = "floating";
          position = "top_right";
        }
      ];
    }
  );
  plugin = pkgs.linkFarm "noctalia-diy-bar-plugin" (
    [
      {
        name = "diy-bar/plugin.toml";
        path = manifest;
      }
    ]
    ++ lib.mapAttrsToList (id: spec: {
      name = "diy-bar/${id}.luau";
      path =
        spec.script or (pkgs.writeText "${id}.luau" (
          "local source = noctalia.json.decode([=[${builtins.toJSON (removeAttrs spec [ "actions" ])}]=])\n"
          + builtins.readFile ./status.luau
        ));
    }) widgets
    ++ lib.optional cfg.backgroundServices {
      name = "diy-bar/${servicePanel}.luau";
      path = pkgs.writeText "${servicePanel}.luau" (
        "local command = ${builtins.toJSON serviceCommand}\n"
        + "local entries = noctalia.json.decode([=[${builtins.toJSON controls.panel}]=])\n"
        + builtins.readFile ./background-services.luau
      );
    }
  );
  topStart =
    cava:
    [ "diy-workspace" ]
    ++ lib.optional cfg.portablePower "battery"
    ++ cava
    ++ [
      "media"
      "group:tools"
      "group:metrics"
    ];
  sensorWidgets =
    lib.optional cfg.hydracup.enable "diy-hydracup" ++ lib.optional cfg.co2.enable "diy-co2";
  topEnd =
    controls: afterNotifications:
    [ "tray" ]
    ++ lib.optional cfg.portablePower "brightness"
    ++ [ "group:audio" ]
    ++ controls
    ++ [ "notifications" ]
    ++ afterNotifications
    ++ [ "clock" ];
  group = id: members: {
    inherit id members;
    padding = 5;
    opacity = 0.9;
  };
  switchGroup =
    if cfg.backgroundServices then
      group "switches" (map (entry: entry.id) controls.bar)
    else
      (group "switches" (
        lib.optional (!cfg.compactBar) "switches"
        ++ [
          "diy-mihomo"
          "diy-theme"
          "diy-mishare"
          "diy-idle"
          "power_profile"
        ]
        ++ lib.optional (cfg.secondaryOutput != null) "diy-secondary"
        ++ lib.optional cfg.rotationControl "diy-rotation"
        ++ [ "diy-tailscale" ]
        ++ lib.optional showCodexWeixin "diy-codex-weixin"
      ))
      // lib.optionalAttrs (!cfg.compactBar) {
        accordion = true;
        accordion_direction = "start";
      };
  cava = output: {
    type = "audio_visualizer";
    bands = 24;
    width = 82;
    centered = false;
    mirrored = false;
    show_when_idle = false;
    actions = {
      left = "exec ${lib.getExe config.desktop.wallpaper.spectrumToggle} ${lib.escapeShellArg output}";
      right = "exec ghostty --title=CAVA -e cava";
    };
  };
  audioWidget = device: command: left: pavucontrolTab: {
    type = "volume";
    inherit device;
    hide_label_when_muted = true;
    actions = {
      inherit left;
      right = left;
      middle = "exec pavucontrol --tab=${toString pavucontrolTab}";
      scroll_up = "${command}-up 5%";
      scroll_down = "${command}-down 5%";
    };
  };
in
{
  bar.main = {
    enabled = true;
    position = "top";
    margin_ends = 0;
    background_opacity = 0.0;
    compositor_blur = false;
    shadow = false;
    thickness = 35;
    scale = 1.2;
    padding = 5;
    font_family = "JetBrainsMono Nerd Font";
    widget_spacing = 4;
    capsule = true;
    capsule_radius = 18.0;
    capsule_opacity = 0.9;
    actions.middle = "none";
    start = topStart [ ];
    center = [ "diy-window" ];
    end = topEnd [ ] [ ];
    monitor = {
      ${cfg.mainOutput} = {
        start = topStart (lib.optional (!cfg.compactBar) "cava-main");
        end = topEnd (
          [ "group:switches" ] ++ lib.optional cfg.backgroundServices "diy-background-services"
        ) sensorWidgets;
      };
    }
    // lib.optionalAttrs (cfg.secondaryOutput != null) {
      ${cfg.secondaryOutput} = {
        start = topStart [ "cava-secondary" ];
        center = [ ];
        end = topEnd [ ] sensorWidgets;
        thickness = 34;
        scale = 1.12;
      };
    };
    capsule_group = [
      (group "tools" [
        "capture"
        "color-picker"
      ])
      (
        (group "metrics" (map (metric: "diy-${metric}") metrics))
        // lib.optionalAttrs cfg.compactBar { accordion = true; }
      )
      (group "audio" [
        "volume"
        "microphone"
      ])
      switchGroup
    ];
  };
  plugins = {
    enabled = [ pluginId ];
    source = [
      {
        name = "diy";
        kind = "path";
        location = toString plugin;
      }
    ];
  };
  control_center = {
    hidden_tabs = lib.optional (!cfg.portablePower) "monitor";
    show_avatar_border = false;
    shortcuts = map (type: { inherit type; }) [
      "wifi"
      "bluetooth"
      "audio"
      "mic_mute"
      "power_profile"
    ];
  };
  widget =
    lib.mapAttrs' (
      id: spec:
      lib.nameValuePair "diy-${id}" {
        type = "${pluginId}:${id}";
        inherit (spec) actions;
      }
    ) widgets
    // {
      clock = {
        format = "{:%H:%M}";
        tooltip_format = "{:%Y/%m/%d %A}\n左键：时钟\n右键：日历";
        actions = {
          left = "exec gnome-clocks";
          right = "exec gnome-calendar";
        };
      };
      media = {
        album_art_only = true;
        hide_when_no_media = true;
        actions = {
          left = "media toggle";
          right = "media next";
          middle = "media previous";
        };
      };
      capture = {
        type = "custom_button";
        glyph = "screenshot";
        tooltip = "左键：区域截图（保存并复制）\n右键：截图菜单";
        actions = {
          left = "exec niri msg action screenshot";
          right = "exec desktop-power-screenshot";
        };
      };
      "color-picker" = {
        type = "custom_button";
        glyph = "color-picker";
        tooltip = "左键：提取颜色\n右键：打开壁纸切换器\n中键：搜索窗口 ID";
        actions = {
          left = "exec color-picker";
          right = if cfg.wallpaperPanel then "panel-toggle wallpaper" else "exec waypaper";
          middle = "exec ghostty --title=搜索窗口ID --wait-after-command=true -e niri msg pick-window";
        };
      };
      tray = {
        peek = true;
        glyph_position = "after";
        hide_passive = false;
      };
      volume = audioWidget "output" "volume" "volume-mute" 3;
      microphone = audioWidget "input" "mic-volume" "mic-mute" 4;
      power_profile.actions =
        let
          cycle = "exec ${lib.getExe tools.powerProfileCycle}";
        in
        {
          left = cycle;
          right = "${cycle} --reverse";
          middle = "${cycle} --reverse";
          scroll_up = "none";
          scroll_down = "none";
        };
    }
    // lib.optionalAttrs (!cfg.compactBar) {
      "cava-main" = cava cfg.mainOutput;
    }
    // lib.optionalAttrs (!cfg.compactBar && !cfg.backgroundServices) {
      switches = {
        type = "custom_button";
        glyph = "adjustments-horizontal";
        tooltip = "悬停展开 Mod+F1 至 Mod+F${if showCodexWeixin then "8" else "7"} 的开关";
      };
    }
    // lib.optionalAttrs (cfg.secondaryOutput != null) {
      "cava-secondary" = cava cfg.secondaryOutput;
    }
    // lib.optionalAttrs cfg.portablePower {
      battery = {
        show_label = true;
        hide_when_plugged = false;
        hide_when_full = false;
      };
      brightness.show_label = false;
    };
}
