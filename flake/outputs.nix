{ inputs }:
let
  inherit (inputs) nixpkgs home-manager nixos-hardware;
  system = "x86_64-linux";
  overlays = import ./overlays.nix { inherit inputs; };
  overlaysWithoutNiriPatches = import ./overlays.nix {
    inherit inputs;
    withNiriPatches = false;
  };
  mkPkgs =
    hostOverlays:
    import nixpkgs {
      inherit system;
      overlays = hostOverlays;
      config.allowUnfree = true;
    };
  hmPkgs = mkPkgs overlays;
  # Surface 不应用 niri 本地补丁，直接复用二进制缓存。
  surfacePkgs = mkPkgs overlaysWithoutNiriPatches;
  hostOverlays = {
    surface-1 = overlaysWithoutNiriPatches;
  };
  homePkgs = {
    surface-1 = surfacePkgs;
  };

  # ====== NixOS 系统配置（与 Home Manager 解耦，系统与用户独立切换） ======
  mkHost =
    host:
    nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs nixos-hardware; };
      modules = [
        (../hosts + "/${host}/configuration.nix")
        { nixpkgs.overlays = hostOverlays.${host} or overlays; }
      ];
    };

  # ====== 独立 Home Manager 配置（配合 nh home switch 快速切换用户环境） ======
  mkHome =
    host:
    home-manager.lib.homeManagerConfiguration {
      pkgs = homePkgs.${host} or hmPkgs;
      extraSpecialArgs = { inherit inputs; };
      modules = [
        (../hosts + "/${host}/home.nix")
      ];
    };

  hostNames = [
    "laptop-1"
    "desktop-1"
    "surface-1"
  ];
  hosts = nixpkgs.lib.genAttrs hostNames mkHost;
  homes = nixpkgs.lib.genAttrs hostNames mkHome;
  quality = import ./checks.nix {
    inherit
      inputs
      system
      hosts
      homes
      overlays
      ;
    pkgs = hmPkgs;
  };
in
{
  nixosConfigurations = hosts // {
    # 保留原有 .#nixos / nh os switch 用法。
    nixos = hosts.desktop-1;
  };

  homeConfigurations = homes // {
    "user@desktop-1" = homes.desktop-1;
    "user@laptop-1" = homes.laptop-1;
    "user@surface-1" = homes.surface-1;
    # 三台设备 hostname 均为 nixos，保留台式机默认别名供 nh home switch 直接识别。
    "user@nixos" = homes.desktop-1;
  };

  formatter.${system} = hmPkgs.nixfmt;
  checks.${system} = quality.checks;
  devShells.${system}.default = quality.devShell;
}
