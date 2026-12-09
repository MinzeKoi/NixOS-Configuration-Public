{ pkgs, name, colors }:
let
	c = colors;
	ini = pkgs.formats.ini { };
in
ini.generate "fuzzel-${name}.ini" {
				colors = {
					background = "${c.surface}f5";
					text = "${c.on_surface}ff";
					input = "${c.on_surface}ff";
					prompt = "${c.primary}ff";
					placeholder = "${c.outline}ff";
					selection = "${c.surface_container_high}ff";
					selection-text = "${c.on_surface}ff";
					selection-match = "${c.tertiary}ff";
					match = "${c.primary}ff";
					border = "${c.outline}ff";
				};
			}
