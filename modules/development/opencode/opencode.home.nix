{ ... }:
{
  # ====== OpenCode、中文指令集与统一 MCP 接入 ======
  programs.opencode = {
    enable = true;
    enableMcpIntegration = true;
    settings = builtins.fromJSON (builtins.readFile ./opencode-zh-thinking-main/opencode.json);
  };

  # 让 OpenCode 以中文思考及输出，项目地址 https://github.com/skxingyu/opencode-zh-thinking
  xdg.configFile = {
    "opencode/AGENTS.md" = {
      force = true;
      source = ./opencode-zh-thinking-main/AGENTS.md;
    };
    "opencode/instructions/workflow.md" = {
      force = true;
      source = ./opencode-zh-thinking-main/instructions/workflow.md;
    };
    "opencode/prompts/compose-zh.md" = {
      force = true;
      source = ./opencode-zh-thinking-main/prompts/compose-zh.md;
    };
    "opencode/prompts/build-zh.txt" = {
      force = true;
      source = ./opencode-zh-thinking-main/prompts/build-zh.txt;
    };
  };
}
