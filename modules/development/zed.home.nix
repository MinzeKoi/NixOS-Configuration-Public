{ lib, pkgs, ... }:
{
  # ====== Zed、ACP 与统一 MCP 接入 ======
  programs.zed-editor = {
    enable = true;
    mutableUserSettings = true;
    enableMcpIntegration = true;
    extraPackages = [
      pkgs.codex-acp
      pkgs.nixd
    ];
    extensions = [
      "nix"
      "toml"
      "fish"
      "kdl"
    ];
    userSettings = {
      vim_mode = true;
      cursor_animation.enabled = true;
      ui_font_size = 16;
      buffer_font_size = 15;
      theme = {
        mode = "system";
        light = "One Light";
        dark = "One Dark";
      };
      agent_servers = {
        Codex = {
          type = "custom";
          command = lib.getExe pkgs.codex-acp;
          args = [ ];
        };
        "Google Antigravity" = {
          type = "custom";
          command = lib.getExe pkgs.antigravity-acp;
          args = [ "--uid=" ];
        };
        OpenCode = {
          type = "custom";
          command = lib.getExe pkgs.opencode;
          args = [ "acp" ];
        };
      };
    };
  };

  # ====== 默认纯文本与代码文件编辑器 ======
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "text/plain"
      "application/x-zerosize"
      "text/markdown"
      "text/x-markdown"
      "text/csv"
      "text/tab-separated-values"
      "text/xml"
      "application/xml"
      "application/json"
      "application/ld+json"
      "application/toml"
      "text/x-toml"
      "application/yaml"
      "application/x-yaml"
      "text/yaml"
      "text/x-yaml"
      "text/x-ini"
      "application/x-ini"
      "text/css"
      "text/javascript"
      "application/javascript"
      "application/x-javascript"
      "text/typescript"
      "application/typescript"
      "text/x-c"
      "text/x-csrc"
      "text/x-chdr"
      "text/x-c++src"
      "text/x-c++hdr"
      "text/x-csharp"
      "text/x-java"
      "text/x-go"
      "text/rust"
      "text/x-rust"
      "text/x-python"
      "text/x-python3"
      "text/x-script.python"
      "text/x-ruby"
      "application/x-ruby"
      "text/x-lua"
      "text/x-nix"
      "text/x-shellscript"
      "application/x-shellscript"
      "application/x-perl"
      "application/x-php"
      "text/x-sql"
      "application/sql"
      "text/x-makefile"
      "text/x-cmake"
      "text/x-dockerfile"
      "text/x-diff"
      "text/x-patch"
      "text/x-log"
      "text/x-tex"
      "text/x-typst"
    ] (_: "dev.zed.Zed.desktop");
  };
}
