{ lib, ... }:
{
  options.desktop.appearance = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "启用跨组件深浅色协调。";
    };
    resources = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            dark = lib.mkOption { type = lib.types.path; };
            light = lib.mkOption { type = lib.types.path; };
          };
        }
      );
      default = { };
      description = "组件贡献的深浅配色文件，以部署文件名为键。";
    };
    restartServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "模式切换时仅重启已经运行的组件服务。";
    };
  };
}
