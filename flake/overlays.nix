{
  inputs,
  withNiriPatches ? true,
}:
[
  inputs.nur.overlays.default
]
++ inputs.nixpkgs.lib.optional withNiriPatches (import ../modules/desktop/niri/overlay.nix)
