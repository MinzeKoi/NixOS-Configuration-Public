{ pkgs }:
let
  # 固定为独立试用已验证的小鹤双拼 + 墨奇辅助码版本。
  source = pkgs.fetchFromGitHub {
    owner = "gaboolic";
    repo = "rime-shuangpin-fuzhuma";
    rev = "8c3142bc91dd5faf8b45874f39a4c503ee9925c6";
    hash = "sha256-ZPZbbT5wJkRLxF1dBGETSwY72ax6oBDvkpp/ZFKdNck=";
  };
  # 墨奇主方案和顶屏方案均依赖 jp_sela 与 cangjie5。
  # 日语词典随墨奇部署，仓颉由系统共享 rime-data 提供。
  schemas = [
    "moqi_wan_flypymo"
    "moqi_single_xh"
    "reverse_moqima"
    "radical_flypy"
    "emoji"
    "easy_en"
    "jp_sela"
    "zrlf"
  ];
  files = (map (name: "${name}.schema.yaml") schemas) ++ [
    "moqi.yaml"
    "moqi_speller.yaml"
    "moqi_wan.extended.dict.yaml"
    "moqi_single.dict.yaml"
    "reverse_moqima.dict.yaml"
    "radical_flypy.dict.yaml"
    "emoji.dict.yaml"
    "easy_en.dict.yaml"
    "jp_sela.dict.yaml"
    "zrlf.dict.yaml"
    "symbols_caps_v.yaml"
    "zh-moqi.gram"
  ];
  directories = [
    "cn_dicts"
    "cn_dicts_cell"
    "cn_dicts_common"
    "custom_phrase"
    "lua"
    "opencc"
  ];
  overlays = [
    "moqi_defaults.yaml"
    "moqi_stroke.schema.yaml"
  ];
  package = pkgs.runCommand "rime-moqi-flypymo" { } ''
    		mkdir -p "$out"
    		cd ${source}
    		cp -r ${pkgs.lib.escapeShellArgs (files ++ directories)} "$out/"
    		chmod -R u+w "$out"
    		cp default.yaml "$out/moqi_defaults.yaml"
    		sed 's|schema_id: stroke|schema_id: moqi_stroke|' 			${pkgs.rime-data}/share/rime-data/stroke.schema.yaml > "$out/moqi_stroke.schema.yaml"
    		sed -i 's|^    - stroke$|    - moqi_stroke|' 			"$out/moqi_wan_flypymo.schema.yaml" "$out/moqi_single_xh.schema.yaml"
    		rm -- "$out/opencc/emoji.json"
    		cp opencc/emoji.json "$out/opencc/moqi_emoji.json"
    		# 墨奇单用自己的预设和表情，避免覆盖万象的共享资源。
    		sed -i -e 's|default:/|moqi_defaults:/|g' \
    			-e 's|import_preset: default|import_preset: moqi_defaults|g' \
    			-e 's|opencc_config: emoji.json|opencc_config: moqi_emoji.json|g' \
    			"$out"/*.schema.yaml "$out/moqi.yaml"
    		# 只编译顶屏词典，方案菜单里仍只有墨奇鹤拼和万象。
    		sed -i '/^    - jp_sela$/a\    - moqi_single_xh' "$out/moqi_wan_flypymo.schema.yaml"
    	'';
in
{
  inherit
    package
    files
    directories
    overlays
    ;
}
