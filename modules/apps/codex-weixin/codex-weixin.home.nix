{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.codex-weixin;
  state = "${config.xdg.stateHome}/codex-weixin";
  release = "${config.home.homeDirectory}/.local/lib/codex-weixin/0.3.8";
  runtimes = pkgs.closureInfo {
    rootPaths = [
      pkgs.bash
      pkgs.bubblewrap
      pkgs.codex
      pkgs.nodejs_24
    ];
  };
  # 内层沙盒看不到微信账号文件及桥接进程的 /proc。
  codex = pkgs.writeShellScript "codex-weixin-codex" ''
    		exec ${lib.getExe pkgs.bubblewrap} --ro-bind / / \
    			--bind /codex-home /codex-home --tmpfs /state --tmpfs /tmp \
    			--dev /dev --unshare-pid --proc /proc --unsetenv CODEX_WEIXIN_STATE_DIR \
    			-- ${lib.getExe pkgs.codex} "$@"
    	'';
  settings = pkgs.writeText "codex-weixin-settings.json" (
    builtins.toJSON {
      defaultCwd = "/work";
      allowedWorkspaces = [ "/work" ];
      allowedSenderIds = [ ];
      codexBin = "/pilot-codex";
      codexBackend = "exec";
      codexExecSandbox = "read-only";
      streamReplies = false;
    }
  );
  launcher = pkgs.writeShellApplication {
    name = "codex-weixin-isolated";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    runtimeEnv = {
      PILOT_STATE = state;
      PILOT_RELEASE = release;
      PILOT_CLOSURE = "${runtimes}/store-paths";
      PILOT_BWRAP = lib.getExe pkgs.bubblewrap;
      PILOT_CODEX = codex;
      PILOT_SETTINGS = settings;
      PILOT_NODE = lib.getExe pkgs.nodejs_24;
      PILOT_SHELL = lib.getExe pkgs.bash;
    };
    text = builtins.readFile ./launch.sh;
  };
  control = pkgs.writeShellApplication {
    name = "codex-weixin-control";
    runtimeInputs = with pkgs; [
      systemd
      util-linux
      jq
      curl
    ];
    text = builtins.readFile ./control.sh;
  };
in
{
  options.services.codex-weixin.enable = lib.mkEnableOption "手动启停的隔离微信桥接";
  config = lib.mkIf cfg.enable {
    home.packages = [ control ];
    systemd.user.services.codex-weixin = {
      Unit.Description = "Codex Weixin";
      Service = {
        Type = "exec";
        ExecStart = lib.getExe launcher;
        UMask = "0077";
        LimitCORE = 0;
        StandardOutput = "null";
        StandardError = "null";
      };
    };
  };
}
