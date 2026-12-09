{ inputs }:
let
	inherit (inputs) nixpkgs home-manager nixos-hardware;

	# ====== 只装配设备入口、包覆盖和 Home Manager ======
	mkHost = host: nixpkgs.lib.nixosSystem {
		specialArgs = { inherit inputs nixos-hardware; };
		modules = [
			(../hosts + "/${host}/configuration.nix")
			home-manager.nixosModules.home-manager
			{
				nixpkgs.overlays = import ./overlays.nix { inherit inputs; };
				home-manager = {
					useGlobalPkgs = true;
					useUserPackages = true;
					extraSpecialArgs = { inherit inputs; };
					users.user.imports = [ (../hosts + "/${host}/home.nix") ];
				};
			}
		];
	};
	hosts = nixpkgs.lib.genAttrs [ "laptop-1" "desktop-1" "surface-1" ] mkHost;
in
{
	nixosConfigurations = hosts // {
		# 保留原有 .#nixos / nh os switch 用法。
		nixos = hosts.desktop-1;
	};
}
