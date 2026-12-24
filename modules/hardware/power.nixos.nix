{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware.power;

  # ====== 电源插拔与唤醒后调整睿频及电源计划 ======
  acPowerTune = pkgs.writeShellApplication {
    name = "ac-power-tune";
    runtimeInputs = with pkgs; [
      coreutils
      power-profiles-daemon
    ];
    text = ''
      			on_ac=false
      			for supply in /sys/class/power_supply/*; do
      				[ -d "$supply" ] || continue
      				if [ "$(cat "$supply/type" 2>/dev/null || true)" = "Mains" ] \
      					&& [ "$(cat "$supply/online" 2>/dev/null || true)" = "1" ]; then
      					on_ac=true
      					break
      				fi
      			done

      			no_turbo="/sys/devices/system/cpu/intel_pstate/no_turbo"
      			if [ "$on_ac" = true ]; then
      				if [ -w "$no_turbo" ]; then
      					printf '0\n' > "$no_turbo" || true
      				fi
      				powerprofilesctl set balanced || true
      			else
      				if [ -w "$no_turbo" ]; then
      					printf '1\n' > "$no_turbo" || true
      				fi
      				powerprofilesctl set power-saver || true
      			fi
      		'';
  };
in
{
  # ====== 电源管理选项 ======
  options.hardware.power = {
    autoBatterySaving = lib.mkEnableOption "离电时自动切换节能模式并禁用 Intel 睿频，插电时恢复均衡模式";
    blockPlatformProfile = lib.mkEnableOption "屏蔽 power-profiles-daemon 的 platform_profile 驱动，改由 CPU 驱动单独管理电源计划";

    suspendThenHibernate = {
      enable = lib.mkEnableOption "启用先挂起后休眠到磁盘及电源键/合盖策略";

      hibernateDelay = lib.mkOption {
        type = lib.types.str;
        default = "30min";
        description = "挂起后自动转入休眠的等待时间。";
      };

      hibernateMode = lib.mkOption {
        type = lib.types.str;
        default = "shutdown";
        description = "写入休眠镜像后的内核休眠模式（shutdown 可规避部分设备 ACPI S4 唤醒睡死）。";
      };
    };
  };

  config = lib.mkMerge [
    {
      # ====== 电源模式 ======
      services.power-profiles-daemon.enable = true;
    }
    (lib.mkIf cfg.blockPlatformProfile {
      # 部分设备固件会将 platform_profile 的 low-power 静默回退为 balanced，
      # 导致 power-profiles-daemon 同步撤销 CPU 侧的 power-saver；屏蔽后由 CPU 驱动独立生效。
      systemd.services.power-profiles-daemon.serviceConfig.ExecStart = [
        ""
        "${config.services.power-profiles-daemon.package}/libexec/power-profiles-daemon --block-driver platform_profile"
      ];
    })
    (lib.mkIf cfg.autoBatterySaving {
      # ====== 插拔电源与唤醒自动调优 ======
      systemd.services.ac-power-tune = {
        description = "根据交流供电状态切换电源计划与 Intel 睿频";
        after = [
          "multi-user.target"
          "power-profiles-daemon.service"
          "suspend.target"
          "hibernate.target"
          "hybrid-sleep.target"
          "suspend-then-hibernate.target"
        ];
        wantedBy = [
          "graphical.target"
          "suspend.target"
          "hibernate.target"
          "hybrid-sleep.target"
          "suspend-then-hibernate.target"
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe acPowerTune;
        };
      };

      services.udev.extraRules = ''
        				SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}=="Mains", ACTION=="change", RUN+="${pkgs.systemd}/bin/systemctl --no-block start ac-power-tune.service"
        			'';
    })
    (lib.mkIf cfg.suspendThenHibernate.enable {
      # ====== 先挂起后休眠及合盖/电源键策略 ======
      systemd.sleep.settings.Sleep = {
        AllowSuspend = "yes";
        AllowHibernation = "yes";
        AllowSuspendThenHibernate = "yes";
        HibernateMode = cfg.suspendThenHibernate.hibernateMode;
        HibernateDelaySec = cfg.suspendThenHibernate.hibernateDelay;
        HibernateOnACPower = "no";
      };

      services.logind.settings.Login = {
        HandleLidSwitch = "suspend-then-hibernate";
        HandleLidSwitchExternalPower = "suspend";
        HandlePowerKey = "suspend-then-hibernate";
        HandlePowerKeyLongPress = "poweroff";
      };
    })
  ];
}
