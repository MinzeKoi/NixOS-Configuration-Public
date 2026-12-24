{ inputs, ... }:
{
  imports = [
    inputs.guesthouse.nixosModules.default
  ];

  # ====== Guesthouse GPU 虚拟机 ======
  # 上游 flake 以预编译 release 打包并配置 setuid bridge/clock helper、hwdata 与 OVMF 固件。
  programs.guesthouse.enable = true;
}
