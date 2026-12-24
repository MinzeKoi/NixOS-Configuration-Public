{
  config,
  lib,
  pkgs,
  ...
}:
let
  model = "OmniDimen-e-27B";
  modelDir = "/var/lib/qwen-roleplay-models";
  apiPort = 8088;
  webPort = 8876;
  # 推理端与 SillyTavern 的初始配置共用上下文上限，减少 KV 缓存占用。
  contextSize = 8192;
  modelPath = "${modelDir}/OmniDimen-e-Q4_K_M.gguf";
  api = "http://127.0.0.1:${toString apiPort}/v1";
  web = "http://127.0.0.1:${toString webPort}";
  tailscale = lib.getExe config.services.tailscale.package;
  stDefaults = "${config.services.sillytavern.package}/lib/node_modules/sillytavern/default";
  preset = pkgs.writeText "llama-cpp-omnidimen.ini" (
    lib.generators.toINI { } {
      ${model} = {
        model = modelPath;
        ctx-size = contextSize;
        threads = 6;
        threads-batch = 12;
        batch-size = 1024;
        ubatch-size = 512;
        # 按可用显存自动分层，尝试为桌面预留 768 MiB。
        fit-target = 768;
        cache-ram = 2048;
        ctx-checkpoints = 8;
        reasoning = "on";
        temp = "1.0";
        top-k = 20;
        top-p = "0.95";
        min-p = "0.0";
        parallel = 1;
        flash-attn = "on";
        cache-type-k = "q8_0";
        cache-type-v = "q8_0";
        # 空闲时释放显存，供桌面和 DeepTutor 使用。
        sleep-idle-seconds = 90;
      };
    }
  );
in
{
  # ====== 本机 Vulkan 推理 ======
  services.llama-cpp = {
    enable = true;
    package = pkgs.llama-cpp.override { vulkanSupport = true; };
    settings = {
      port = apiPort;
      models-preset = preset;
    };
  };
  systemd.services.llama-cpp = {
    environment.XDG_CACHE_HOME = "%C/llama-cpp";
    serviceConfig = {
      Nice = 10;
      IOSchedulingClass = "idle";
      # 沿用上游的只读系统与专用缓存目录，保留 GPU 设备访问。
      SupplementaryGroups = [ "render" ];
      ReadOnlyPaths = [ modelDir ];
    };
    unitConfig.ConditionPathExists = modelPath;
  };
  systemd.tmpfiles.rules = [ "d ${modelDir} 0755 root root -" ];

  # ====== 本地聊天页面和记录 ======
  services.sillytavern = {
    enable = true;
    port = webPort;
    configFile = "${stDefaults}/config.yaml";
  };
  systemd.services.sillytavern.restartTriggers = [ config.services.sillytavern.configFile ];
  systemd.services.sillytavern.environment = {
    SILLYTAVERN_LISTEN = "false";
    SILLYTAVERN_BROWSERLAUNCH_ENABLED = "false";
    SILLYTAVERN_WHITELISTMODE = "true";
    SILLYTAVERN_WHITELIST = builtins.toJSON [
      "127.0.0.1"
      "::1"
    ];
    SILLYTAVERN_ENABLEFORWARDEDWHITELIST = "false";
    SILLYTAVERN_PRIVATEADDRESSWHITELIST_ENABLED = "true";
    SILLYTAVERN_LOGGING_MINLOGLEVEL = "1";
  };
  systemd.services.sillytavern.preStart = ''
    		settings=/var/lib/SillyTavern/data/default-user/settings.json
    		if [ ! -e "$settings" ]; then
    			install -d -m 0700 "$(dirname "$settings")"
    			umask 077
    			${lib.getExe pkgs.jq} --arg url ${lib.escapeShellArg api} --arg model ${lib.escapeShellArg model} '
    				.main_api = "openai" |
    				.power_user.auto_connect = true |
    				.power_user.auto_load_chat = true |
    				.oai_settings |= (. + {
    					chat_completion_source: "custom",
    					custom_url: $url,
    					custom_model: $model,
    					openai_max_context: ${toString contextSize},
    					openai_max_tokens: 2048,
    					stream_openai: true,
    					new_chat_prompt: "",
    					new_group_chat_prompt: "",
    					new_example_chat_prompt: ""
    				} | .prompts |= map(.content = "") |
    				.prompt_order |= map(.order |= map(.enabled = (.identifier == "chatHistory"))))
    			' ${stDefaults}/content/settings.json > "$settings.new"
    			mv "$settings.new" "$settings"
    		fi
    	'';

  # ====== 仅通过 Tailscale 私网转发网页 ======
  systemd.services.qwen-roleplay-serve = {
    description = "Serve SillyTavern on the tailnet";
    wantedBy = [
      "multi-user.target"
      "sillytavern.service"
    ];
    after = [
      "tailscaled.service"
      "sillytavern.service"
    ];
    wants = [ "tailscaled.service" ];
    bindsTo = [ "sillytavern.service" ];
    partOf = [ "sillytavern.service" ];
    serviceConfig = {
      ExecStartPre = toString (
        pkgs.writeShellScript "qwen-roleplay-serve-wait" ''
          				for ((attempt = 0; attempt < 30; attempt++)); do
          					if ${lib.getExe' pkgs.coreutils "timeout"} 2s ${tailscale} status --json --peers=false 2>/dev/null | ${lib.getExe pkgs.jq} -e '.BackendState == "Running"' >/dev/null 2>&1; then
          						exit 0
          					fi
          					sleep 0.5
          				done
          				echo "等待 Tailscale 进入 Running 状态超时" >&2
          				exit 1
          			''
      );
      # 结束前台会话时只撤回本服务的 8876 映射。
      ExecStart = "${tailscale} serve --yes --http=${toString webPort} --set-path=/ ${web}";
      KillSignal = "SIGINT";
      Restart = "always";
      RestartSec = "10s";
    };
  };
}
