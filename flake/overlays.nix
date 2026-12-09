{ inputs }:
[
	inputs.nur.overlays.default
	(import ../modules/development/vscode/overlay.nix)
	(import ../modules/desktop/niri/overlay.nix)
]
