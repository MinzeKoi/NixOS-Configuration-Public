{

description = "NixOS Flake Configuration";

inputs = {
	nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
	nixpkgs-kernel.url = "github:NixOS/nixpkgs/531670d871c0e29724a02f3cbcac170adc65b58c";  # Surface 补丁内核专用固定版本，勿随 nix flake update 更新（见 modules/hardware/surface-kernel/）
	nixpkgs-splayer.url = "github:NixOS/nixpkgs/f1e5c356f35d07e7b71a6b5e6c9338e0b029e0c0";
	home-manager.url = "github:nix-community/home-manager";
	home-manager.inputs.nixpkgs.follows = "nixpkgs";
	nur.url = "github:nix-community/nur";  # 添加 NUR 输入
	nixos-hardware.url = "github:NixOS/nixos-hardware";

	# 软件包
	codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";  # ChatGPT 桌面版（社区重打包），勿 follows nixpkgs（否则官方 cachix 缓存永不命中，见 AGENTS.md）
};

outputs = inputs: import ./flake/outputs.nix { inherit inputs; };
}
