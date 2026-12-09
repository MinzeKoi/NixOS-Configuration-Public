_final: prev:
{
	# ====== VS Code 1.144.0 起的 ripgrep 路径兼容 ======
	# 官方包改用 ripgrep-universal；仅修正仍引用旧路径的 x86_64-linux 配方。
	# 上游修正后可移除此覆盖。
	vscode = prev.vscode.overrideAttrs (old:
		let
			oldPath = "resources/app/node_modules/@vscode/ripgrep/bin/rg";
			newPath = "resources/app/node_modules/@vscode/ripgrep-universal/bin/linux-x64/rg";
		in
		prev.lib.optionalAttrs (
			prev.stdenv.hostPlatform.system == "x86_64-linux"
			&& prev.lib.versionAtLeast old.version "1.144.0"
			&& prev.lib.hasInfix oldPath (old.postPatch or "")
		) {
			postPatch = prev.lib.replaceStrings [ oldPath ] [ newPath ] old.postPatch;
		}
	);
}
