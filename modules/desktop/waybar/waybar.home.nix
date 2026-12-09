{ pkgs, lib, config, ... }:
let
	# ====== 生成 Waybar 使用的深浅色资源 ======
	appearance = config.desktop.appearance;
	palettes = import ../appearance/palettes.nix;
	colors = mode: lib.concatStringsSep "\n" (lib.mapAttrsToList
		(name: value: "@define-color ${name} #${value};") palettes.${mode}) + "\n"
		+ "@define-color tray_icon_outline ${if mode == "light" then "alpha(@on_surface, 0.7)" else "transparent"};\n";
	# ====== 电源按钮共用切换命令，自定义模块点击命令接收屏幕名 ======
	waybar = pkgs.waybar.overrideAttrs (old: {
		patches = (old.patches or []) ++ [ ./controls.patch ./custom-click-output.patch ];
	});
	inherit (import ../bar-tools.nix {
		inherit pkgs lib;
		inherit (config.desktop.waybar) menuBackend excludedPowerProfiles nvidiaSmi;
		inherit (config.xdg) configHome;
	}) powerProfileCycle performance windowActions windowTitle powerScreenshot;
in
{

imports = [ ../appearance/interface.nix ];

options.desktop.waybar = {
	configFile = lib.mkOption { type = lib.types.path; description = "设备提供的 Waybar 布局。"; };
	modulesFile = lib.mkOption { type = lib.types.path; default = ./modules-common.jsonc; description = "Waybar 模块覆盖。"; };
	menuBackend = lib.mkOption {
		type = lib.types.enum [ "fuzzel" "noctalia" ];
		default = "fuzzel";
		description = "窗口操作与截图候选菜单使用的程序。";
	};
	excludedPowerProfiles = lib.mkOption {
		type = lib.types.listOf (lib.types.enum [ "performance" "balanced" "power-saver" ]);
		default = [];
		description = "设备切换电源计划时跳过的模式。";
	};
	nvidiaSmi = lib.mkOption { type = lib.types.nullOr lib.types.str; default = null; description = "可选的 NVIDIA 性能采集命令路径。"; };
};

config = {
home.packages = with pkgs; [ waybar cava performance windowActions windowTitle powerProfileCycle powerScreenshot ];

desktop.appearance.resources."waybar.css" = lib.mkIf appearance.enable {
	dark = pkgs.writeText "waybar-dark.css" (colors "dark");
	light = pkgs.writeText "waybar-light.css" (colors "light");
};

# 所有文件部署完成后再统一重载，避免进程继续使用旧的脚本路径。
xdg.configFile = lib.mapAttrs (_: value: value // {
	onChange = "waybarConfigChanged=1";
}) {
	"waybar/config.jsonc" = {
		force = true;
		source = config.desktop.waybar.configFile;
	};

	"waybar/modules.jsonc" = {
		force = true;
		source = config.desktop.waybar.modulesFile;
	};

	"waybar/modules-common.jsonc" = {
		force = true;
		source = ./modules-common.jsonc;
	};

	"waybar/scripts" = {
		force = true;
		source = ./config-files/scripts;
	};

	"waybar/style.css" = {
		force = true;
		# Waybar 监听当前配色文件的变化，切换时只重载样式。
		text = (if appearance.enable
			then ''@import "${config.xdg.stateHome}/desktop-theme/waybar.css";'' + "\n"
			else colors "dark") + builtins.readFile ./config-files/style.css;
	};
};

home.activation.reloadWaybar = lib.hm.dag.entryAfter [ "onFilesChange" "desktopTheme" ] ''
	# Nix 的包装程序实际进程名为 .waybar-wrapped，需兼容两种名称。
	if [[ "''${waybarConfigChanged:-0}" == 1 ]] \
		&& ${pkgs.procps}/bin/pgrep --uid "$UID" --exact 'waybar|\.waybar-wrapped' >/dev/null; then
		run ${pkgs.procps}/bin/pkill --signal USR2 --uid "$UID" --exact 'waybar|\.waybar-wrapped' \
			|| warnEcho "Waybar 重载失败，请手动重新启动状态栏。"
	fi
'';

};
}
