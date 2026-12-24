{
  config,
  lib,
  pkgs,
  ...
}:
let
  toggleMihomo = pkgs.writeShellApplication {
    name = "toggle-mihomo.sh";
    runtimeInputs = [
      pkgs.libnotify
      pkgs.util-linux
    ];
    text = builtins.readFile ./toggle-mihomo.sh;
  };
in
{
  # ====== 应用启动器 ======
  xdg.dataFile."applications/metacube.desktop".text = lib.concatLines [
    "[Desktop Entry]"
    "Type=Application"
    "Name=MetaCube"
    "Comment=打开 Mihomo 网页管理面板"
    ''Exec=${lib.getExe config.programs.firefox.finalPackage} --new-window "${import ./metacube-url.nix}"''
    "Icon=network-workgroup"
    "Categories=Network;"
    "Keywords=Mihomo;metacubexd;代理;"
  ];

  # ====== 保留快捷键和状态栏使用的部署路径 ======
  xdg.configFile."niri/scripts/toggle-mihomo.sh" = {
    force = true;
    executable = true;
    source = lib.getExe toggleMihomo;
  };
}
