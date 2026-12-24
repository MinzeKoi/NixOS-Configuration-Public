{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development.qmd.autoUpdate;
  qmd = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.qmd;

  # ====== 定时增量索引脚本 ======
  autoUpdateScript = pkgs.writeShellApplication {
    name = "qmd-auto-update";
    runtimeInputs = [ qmd ];
    text = lib.concatLines [
      "# 集合列表的每项包含 qmd://集合名/，未初始化时安静跳过。"
      "collections=$(qmd collection list 2>/dev/null || true)"
      "[[ $collections =~ qmd://[^/[:space:]]+/ ]] || exit 0"
      "qmd update"
      "qmd embed"
    ];
  };
in
{
  # ====== 增量索引选项 ======
  options.development.qmd.autoUpdate = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "是否启用定时增量索引更新。";
    };
    onCalendar = lib.mkOption {
      type = lib.types.str;
      default = "*:0/30";
      description = "定时更新的 systemd OnCalendar 触发周期。";
    };
    requireAcPower = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "是否仅在接通交流电源时运行更新任务。";
    };
  };

  config = lib.mkMerge [
    {
      # ====== QMD 与统一 MCP 接入 ======
      home.packages = [ qmd ];
      programs.mcp = {
        enable = true;
        servers.qmd = {
          command = lib.getExe qmd;
          args = [ "mcp" ];
        };
      };
    }
    (lib.mkIf cfg.enable {
      # ====== 用户级定时增量索引 ======
      systemd.user.services.qmd-update = {
        Unit = {
          Description = "QMD 知识库定时增量索引";
          ConditionACPower = lib.mkIf cfg.requireAcPower true;
        };
        Service = {
          Type = "oneshot";
          ExecStart = lib.getExe autoUpdateScript;
          Nice = 19;
          IOSchedulingClass = "idle";
          TimeoutStartSec = "15min";
        };
      };
      systemd.user.timers.qmd-update = {
        Unit.Description = "QMD 定时增量索引计时器";
        Timer = {
          OnCalendar = cfg.onCalendar;
          Persistent = false;
          RandomizedDelaySec = "2m";
        };
        Install.WantedBy = [ "timers.target" ];
      };
    })
  ];
}
