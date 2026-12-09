{ config, lib, pkgs, ... }:
{
	# ====== Nix 设置 ======
	nix.daemonCPUSchedPolicy = "batch";
	nix.daemonIOSchedClass = "idle";

	nix.settings = {
		substituters = [
			"https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
			"https://cache.nixos.org/"
			"https://codex-desktop-linux.cachix.org"  # ChatGPT 桌面版（codex-desktop-linux）官方缓存
		];
		# 列表型设置会与默认值合并，cache.nixos.org-1 公钥由 NixOS 默认提供，无需重复列出
		trusted-public-keys = [
			"codex-desktop-linux.cachix.org-1:nX/xy6AdK9hQE24A8ALGjkCKj2ObFmcnemiL5Cid4nk="
		];
		experimental-features = [
			"nix-command"
			"flakes"
		];
		# 避免 GitHub API 限流（按需填写自己的只读 Personal Access Token，切勿提交到公开仓库）
		# access-tokens = [ "github.com=<YOUR_GITHUB_TOKEN>" ];

		# ====== 下载与磁盘空间 ======
		connect-timeout = 5;
		fallback = true;
		download-buffer-size = 524288000;
		min-free = 2147483648;
		max-free = 10737418240;

		# 写入 Store 时自动去重，允许回收仅供构建使用的路径。
		auto-optimise-store = true;
		trusted-users = [ "root" "@wheel" ];
		keep-outputs = false;
		keep-derivations = false;
	};

	# ====== Nixpkgs 设置 ======
	nixpkgs = {
		config = {
			allowUnfree = true;	#允许安装非自由软件（steam）
		};
	};
}
