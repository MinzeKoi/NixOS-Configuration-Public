{ inputs, ... }:
{
  imports = [
    inputs.arke-packages.nixosModules.default
  ];

  # ====== Arke 文件管理器与全盘索引服务 ======
  programs.arke = {
    enable = true;
    searchService.enable = true;
  };
}
