{ pkgs, ... }:
let
	# 从 VS Code 扩展市场构建 OpenCode 扩展。
	vscode-ext-opencode = pkgs.vscode-utils.extensionFromVscodeMarketplace {
		name = "opencode";
		publisher = "sst-dev";
		version = "1.0.0";
		sha256 = "sha256-3eyBWrmkpIGzUeHqKXmWaIpEPZrALLIbfZtCPOMV4MQ=";
	};
in
{
	# ====== Nix 与 Python 工具 ======
	home.packages = with pkgs; [
		nixd
		nixfmt
		ruff
	];

	# ====== 编辑器与声明式扩展 ======
	programs.vscode = {
		enable = true;
		package = pkgs.vscode.override {
			commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3";
		};

		# 扩展目录由 Nix store 提供，避免自动更新覆盖扩展注册。
		mutableExtensionsDir = false;

		profiles.default = {
			enableUpdateCheck = false;
			enableExtensionUpdateCheck = false;

			userSettings = {
				"terminal.integrated.defaultProfile.linux" = "fish";
				"workbench.colorTheme" = "Visual Studio Dark";
				"editor.fontFamily" = "'JetBrainsMono Nerd Font', monospace";
				"terminal.integrated.fontFamily" = "'JetBrainsMono Nerd Font', monospace";

				"nix.enableLanguageServer" = true;
				"nix.serverPath" = "nixd";
				"nix.formatterPath" = "nixfmt";
				"nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];

				"ruff.path" = [ "${pkgs.ruff}/bin/ruff" ];
				"[python]"."editor.defaultFormatter" = "charliermarsh.ruff";
			};
			extensions = with pkgs.vscode-extensions; [
				jnoortheen.nix-ide
				ms-ceintl.vscode-language-pack-zh-hans
				vscode-ext-opencode
				mkhl.direnv
				ms-python.python
				charliermarsh.ruff
			];
		};
	};
}
