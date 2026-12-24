{ ... }:
{
  # ====== Codex CLI 与统一 MCP 接入 ======
  programs.codex = {
    enable = true;
    mutableSettings = true;
    enableMcpIntegration = true;
  };
}
