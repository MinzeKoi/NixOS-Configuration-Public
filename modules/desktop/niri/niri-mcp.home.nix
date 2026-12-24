{ lib, pkgs, ... }:
let
  # 纯 Python 标准库直连 Niri JSON IPC，无需额外第三方依赖与后台守护进程。
  niriMcp = pkgs.writeShellApplication {
    name = "niri-mcp";
    runtimeInputs = [ pkgs.python3 ];
    text = ''
      exec python3 ${./niri-mcp.py} "$@"
    '';
  };
in
{
  # ====== Niri 桌面控制 MCP 服务（stdio）======
  home.packages = [ niriMcp ];
  programs.mcp = {
    enable = true;
    servers.niri = {
      command = lib.getExe niriMcp;
      args = [ ];
    };
  };
}
