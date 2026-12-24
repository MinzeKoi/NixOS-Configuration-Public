{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.core.rebuild;

  # ====== 声明式交互系统更新命令 ======
  rebuild = pkgs.writeShellApplication {
    name = "rebuild";
    # 注意：不要将 pkgs.sudo 放入 runtimeInputs，否则会遮蔽 /run/wrappers/bin/sudo 导致失去 setuid 权限。
    runtimeInputs = with pkgs; [
      coreutils
      gnused
      openssh
    ];
    runtimeEnv = {
      REBUILD_HOST_ATTR = cfg.hostAttr;
      REBUILD_FLAKE_PATH = cfg.flakePath;
      REBUILD_REMOTE_HOST = lib.optionalString (cfg.remoteHost != null) cfg.remoteHost;
      REBUILD_SSH_TIMEOUT = toString cfg.sshConnectTimeout;
      REBUILD_DEFAULT_MODE = cfg.defaultMode;
      REBUILD_AUTO_TAILSCALE = lib.boolToString cfg.autoConnectTailscale;
    };
    text = builtins.readFile ./rebuild.sh;
  };
in
{
  # ====== 系统构建工作流选项 ======
  options.core.rebuild = {
    hostAttr = lib.mkOption {
      type = lib.types.str;
      description = "当前设备在 flake nixosConfigurations 中的输出名（如 desktop-1、laptop-1、surface-1）。";
    };

    flakePath = lib.mkOption {
      type = lib.types.str;
      default = "/home/user/Projects/NixOS-Configuration-Public";
      description = "NixOS flake 仓库目录路径。";
    };

    remoteHost = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "默认远程构建主机（格式 user@host 或 user@TailscaleIP）；为 null 时不预设远程主机。";
    };

    defaultMode = lib.mkOption {
      type = lib.types.enum [
        "local"
        "remote"
      ];
      default = "local";
      description = "交互选择时的默认构建方式（local 或 remote）。";
    };

    autoConnectTailscale = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "远程构建探测前若 Tailscale 未连接，是否自动调用 tailscale-control connect 拉起。";
    };

    sshConnectTimeout = lib.mkOption {
      type = lib.types.ints.positive;
      default = 3;
      description = "远程构建前 SSH 在线与环境探测的超时秒数。";
    };

    remoteBuilder = {
      enable = lib.mkEnableOption "将本机配置为远程构建节点（仅补全最小构建权限）";

      allowedUsers = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "user" ];
        description = "允许以远程构建客户端身份连接本机 Nix daemon 的用户名列表。";
      };
    };
  };

  config = {
    assertions = [
      {
        assertion = cfg.hostAttr != "" && builtins.match "[a-zA-Z0-9._-]+" cfg.hostAttr != null;
        message = "core.rebuild.hostAttr 必须是非空且合法的 flake 属性名。";
      }
      {
        assertion = cfg.defaultMode != "remote" || cfg.remoteHost != null;
        message = "core.rebuild.defaultMode 为 remote 时，必须配置 core.rebuild.remoteHost。";
      }
      {
        assertion = !cfg.remoteBuilder.enable || cfg.remoteBuilder.allowedUsers != [ ];
        message = "启用 core.rebuild.remoteBuilder 时，allowedUsers 不能为空。";
      }
    ];

    # ====== 安装交互式 rebuild 命令 ======
    environment.systemPackages = [ rebuild ];

    # ====== 保持按需远程构建，不全局开启阻塞本机日常构建的 distributedBuilds ======
    nix.distributedBuilds = lib.mkDefault false;
    # 仅在发生远程构建时生效，让远程节点直接从二进制缓存拉取依赖，避免本机上传。
    nix.settings.builders-use-substitutes = lib.mkDefault true;

    # ====== 远程构建节点最小权限配置 ======
    nix.settings.trusted-users = lib.mkIf cfg.remoteBuilder.enable cfg.remoteBuilder.allowedUsers;

    services.openssh = lib.mkIf cfg.remoteBuilder.enable {
      enable = true;
      settings = {
        PubkeyAuthentication = lib.mkDefault true;
        PermitRootLogin = lib.mkDefault "no";
        # nixos-rebuild 与 nix-copy-closure 会复用 SSH ControlMaster 通道，适当放宽会话数。
        MaxSessions = lib.mkDefault 20;
      };
    };
  };
}
