{
  config,
  lib,
  pkgs,
  ...
}:
let
  # ====== Wayland 输入法、本机调试端口与密钥环 ======
  # agy-capsule 插件通过 CDP 注入底栏胶囊；端口随机分配并只绑定回环地址。
  # 参数写入包装器，桌面入口、终端和客户端自行重启都会带上。
  commandLineArgs =
    "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3"
    + " --remote-debugging-port=0 --remote-debugging-address=127.0.0.1"
    + lib.optionalString config.development.antigravity.useGnomeKeyring " --password-store=gnome-libsecret";

  # Hub 没有 commandLineArgs 参数。保留原包资源和桌面入口，替换入口调用的命令。
  hub = pkgs.symlinkJoin {
    name = "${pkgs.antigravity-hub.name}-wayland";
    paths = [ pkgs.antigravity-hub ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      			rm "$out/bin/antigravity"
      			makeWrapper ${lib.getExe pkgs.antigravity-hub} "$out/bin/antigravity" \
      				--add-flags ${lib.escapeShellArg commandLineArgs}
      		'';
  };
in
{
  options.development.antigravity.useGnomeKeyring = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "为 Antigravity 启用 gnome-libsecret 密钥环。";
  };

  config = {
    # 优先安装 Hub，缺少 Hub 时使用独立 IDE。
    home.packages = [
      (if pkgs ? antigravity-hub then hub else pkgs.antigravity-ide.override { inherit commandLineArgs; })
    ];
  };
}
