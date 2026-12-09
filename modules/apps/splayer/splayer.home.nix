{ inputs, pkgs, ... }:
let
	legacyPkgs = inputs.nixpkgs-splayer.legacyPackages.${pkgs.stdenv.hostPlatform.system};
	# Electron 与系统的 Mesa 驱动使用同一套 Nixpkgs，避免 glibc 版本不兼容。
	splayerWithSystemElectron = (legacyPkgs.splayer.override { electron_41 = pkgs.electron; }).overrideAttrs (old: {
		buildPhase = ''
			for sqliteModule in node_modules/.pnpm/better-sqlite3@*/node_modules/better-sqlite3; do
				test -f "$sqliteModule/src/better_sqlite3.cpp"
				patch --batch --fuzz=0 -d "$sqliteModule" -p1 < ${./better-sqlite3-v8.patch}
			done
		'' + old.buildPhase;
	});

	# ====== Wayland 与输入法 ======
	# 在外层做轻量包装，避免修改上游 derivation 触发整包重编译。
	splayerWrapped = pkgs.symlinkJoin {
		name = "${splayerWithSystemElectron.name}-wayland";
		paths = [ splayerWithSystemElectron ];
		nativeBuildInputs = [ pkgs.makeWrapper ];
		postBuild = ''
			rm "$out/bin/splayer"
			makeWrapper "${splayerWithSystemElectron}/bin/splayer" "$out/bin/splayer" \
				--add-flags "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3"
		'';
	};
in
{
	home.packages = [ splayerWrapped ];
}
