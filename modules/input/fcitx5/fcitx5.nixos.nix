{ pkgs, lib, config, ... }:
let
	# 万象拼音语法模型（420MB）
	# 上游每次发布都会覆盖旧版本文件，无法打包进 nixpkgs，这里固定 hash 声明。
	# 若上游更新导致构建时 hash 校验失败，重新下载并更新 sha256 即可。
	# 2026-08 实测：本机网络对 GitHub releases 大文件限速断流（直连/代理均
	# 在数 MB 处 SSL unexpected eof），改用加速镜像。ghfast.top / gh.ddlc.top
	# 为第三方服务，可能随时失效，urls 列表依次尝试，GitHub 原始 URL 兜底。
	wanxiangGram = pkgs.fetchurl {
		urls = [
			"https://ghfast.top/https://github.com/amzxyz/RIME-LMDG/releases/download/LTS/wanxiang-lts-zh-hans.gram"
			"https://gh.ddlc.top/https://github.com/amzxyz/RIME-LMDG/releases/download/LTS/wanxiang-lts-zh-hans.gram"
			"https://github.com/amzxyz/RIME-LMDG/releases/download/LTS/wanxiang-lts-zh-hans.gram"
		];
		sha256 = "sha256-1PZDViMXZP8nt5ybDbec2dZlATRkz1VE4vvZpx4PHFo=";
	};

	# 把语法模型包装成 rime 数据包，与 Pro 数据包一起注入 fcitx5-rime
	wanxiangGramPkg = pkgs.runCommand "rime-wanxiang-gram" { } ''
		mkdir -p $out/share/rime-data
		cp ${wanxiangGram} $out/share/rime-data/wanxiang-lts-zh-hans.gram
	'';

	# 万象拼音 Pro（小鹤辅助码版）完整数据包
	# 上游只以 GitHub release zip 分发（nixpkgs 无此包，git 快照不含 Pro 文件），
	# 与语法模型同理固定 URL 版本 + hash；升级时修改版本号并重新执行
	# `nix store prefetch-file --hash-type sha256 <新 URL>` 取 SRI hash 替换。
	# 下载同样走加速镜像 urls 列表（见上方语法模型注释）。
	wanxiangProZip = pkgs.fetchurl {
		urls = [
			"https://ghfast.top/https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
			"https://gh.ddlc.top/https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
			"https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
		];
		sha256 = "sha256-p3wHhmWneOQW+fLV8MognsFAtZwJtIrpjQc6rvIpxoc=";
	};

	# zip 顶层即 rime 数据文件（无包装目录），直接解压到 share/rime-data
	wanxiangProPkg = pkgs.runCommand "rime-wanxiang-pro-18.0.8" { nativeBuildInputs = [ pkgs.unzip ]; } ''
		mkdir -p $out/share/rime-data
		unzip -q ${wanxiangProZip} -d $out/share/rime-data
	'';
in
{

i18n = {
	
	# 输入法
	inputMethod = {
		enable = true;
		type = "fcitx5";
		# 注意：rime 数据包必须通过 override rimeDataPkgs 注入，
		# 只放进 addons 列表不会进入 fcitx5-rime 实际读取的数据目录
		# 注意：rimeDataPkgs 注入顺序即文件优先级（lndir 先到先得），
		# Pro 包必须排在 rime-data 前，确保万象自带的 default.yaml、opencc
		# 等同名配置优先于 rime-data 的基础版生效。
		fcitx5.addons = with pkgs; [
			(fcitx5-rime.override {
				rimeDataPkgs = [ wanxiangProPkg rime-data wanxiangGramPkg ];
			})
		];
		fcitx5.waylandFrontend = true;
	};
};

# ===== 输入法环境变量（系统级兜底）=====
# 陷阱：i18n.inputMethod 在 fcitx5.waylandFrontend = true 时不会设置
# GTK_IM_MODULE / QT_IM_MODULE（鼓励 Wayland 原生应用改走 text-input 协议）。
# 但 WPS 这类自带 Qt 的 XWayland 应用必须靠 QT_IM_MODULE=fcitx 才会加载 fcitx
# 输入法插件；且 WPS 由 systemd / D-Bus（qing 服务）激活启动（实测 wpscloudsvr
# 的父进程是 systemd），不继承 niri 会话的 environment 块，因此缺失这些变量，
# 导致 rime 等 fcitx5 输入法在 WPS 中失效。
# 放到系统 environment.variables 会写入 /etc/set-environment 并进入 systemd user
# 环境，覆盖所有启动路径，而不仅限于 niri 直接 spawn 的应用。
environment.variables = {
	XMODIFIERS = "@im=fcitx";
	QT_IM_MODULE = "fcitx";
	SDL_IM_MODULE = "fcitx";
};

}
