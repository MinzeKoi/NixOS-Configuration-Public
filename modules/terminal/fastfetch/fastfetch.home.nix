{ pkgs, ... }:
{

  # ====== 开机展示：按终端尺寸居中，保留普通 fastfetch 的行为 ======
  home.packages = [
    (pkgs.writeShellScriptBin "fastfetch-centered" ''
      	exec ${
         pkgs.python3.withPackages (ps: [ ps.pyte ])
       }/bin/python ${./center.py} ${pkgs.fastfetch}/bin/fastfetch --config ${./welcome.jsonc} "$@"
    '')
  ];

  xdg.configFile."fastfetch/config.jsonc" = {
    force = true;
    source = ./config.jsonc;
  };

}
