{
  inputs,
  lib,
  ...
}:
let
  # 固定顶层常用 flake 输入为系统 GC 根，防止误清理后重下大仓库（不递归展开未用到的子输入）。
  pinnedInputs = builtins.attrValues (
    lib.removeAttrs inputs [
      "self"
      "nixpkgs-kernel"
    ]
  );
in
{
  # ====== Nix 设置 ======
  nix.daemonCPUSchedPolicy = "other";
  nix.daemonIOSchedClass = "best-effort";

  # 每周后台硬链接去重 /nix/store（零删除、不影响 flake 输入与构建缓存，同时避免写入期 auto-optimise-store 拖慢构建）。
  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  # 固定顶层 flake 输入为 GC 根，避免重下 nixpkgs 等源码。
  system.extraDependencies = lib.unique (
    map (input: input.outPath) (lib.filter (input: input ? outPath) pinnedInputs)
  );

  # 关闭慢速手册缓存与系统文档构建，避免小改动反复重建 man-cache。
  documentation = {
    man.cache.enable = false;
    nixos.enable = false;
    doc.enable = false;
    info.enable = false;
  };

  nix.settings = {
    # 用 mkForce 避免与 NixOS 默认的 cache.nixos.org 重复；
    # codex-desktop-linux.cachix.org 经常 TLS 超时，移出默认列表但保留公钥供更新 codex 时按需附加。
    substituters = lib.mkForce [
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://cache.nixos.org/"
      "https://cache.numtide.com" # llm-agents 上游二进制缓存
    ];
    # 列表型设置会与默认值合并，cache.nixos.org-1 公钥由 NixOS 默认提供，无需重复列出
    trusted-public-keys = [
      "codex-desktop-linux.cachix.org-1:nX/xy6AdK9hQE24A8ALGjkCKj2ObFmcnemiL5Cid4nk="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # 避免 GitHub API 限流（按需填写自己的只读 Personal Access Token，切勿提交到公开仓库）
    # access-tokens = [ "github.com=<YOUR_GITHUB_TOKEN>" ];

    # ====== 下载与磁盘空间 ======
    connect-timeout = 5;
    filetransfer-retry-attempts = 4;
    fallback = true;
    download-buffer-size = 524288000;
    # 仅在构建期间剩余空间低于 5 GiB 时触发应急 GC 并回收到 15 GiB，防止大闭包构建中途 ENOSPC。
    min-free = 5368709120;
    max-free = 16106127360;

    # 关闭写入期同步硬链接去重，保留构建输入与产物加速增量切换。
    auto-optimise-store = false;
    trusted-users = [
      "root"
      "@wheel"
    ];
    keep-outputs = true;
    keep-derivations = true;
  };

  # ====== Nixpkgs 设置 ======
  nixpkgs = {
    config = {
      allowUnfree = true; # 允许安装非自由软件（steam）
    };
  };
}
