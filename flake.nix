{
  description = "NixOS Flake Configuration (Public)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-kernel.url = "github:NixOS/nixpkgs/531670d871c0e29724a02f3cbcac170adc65b58c"; # Surface 补丁内核专用固定版本，勿随 nix flake update 更新（见 modules/hardware/surface-kernel/）
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nur.url = "github:nix-community/nur"; # 添加 NUR 输入
    nixos-hardware.url = "github:NixOS/nixos-hardware";

    # 软件包
    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux"; # ChatGPT 桌面版（社区重打包），勿 follows nixpkgs（否则官方 cachix 缓存永不命中，见 AGENTS.md）
    llm-agents.url = "github:numtide/llm-agents.nix"; # QMD 等 AI 工具打包，勿 follows nixpkgs（维持 cache.numtide.com 上游缓存命中，见 AGENTS.md）
    arke-packages = {
      url = "github:Koimsurai/arke-packages"; # Arke 官方 Nix flake（预编译 tarball，Linux 预览阶段跟踪 rc）
      inputs.nixpkgs.follows = "nixpkgs";
    };
    guesthouse = {
      url = "github:ruxnlabs/guesthouse"; # GPU-PV 虚拟机（预编译 release，NixOS 模块设置 wrapper 与 OVMF）
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 独立公开壁纸资源仓库
    wallpaper = {
      url = "github:MinzeKoi/wallpaper";
      flake = false;
    };
  };

  outputs = inputs: import ./flake/outputs.nix { inherit inputs; };
}
