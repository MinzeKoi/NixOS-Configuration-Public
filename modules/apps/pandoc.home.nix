{ pkgs, ... }:
let
  # nixpkgs 的 0.3.21 无法通过 Pandoc 3.11 的集成测试。默认包兼容后移除此覆盖。
  pandocCrossref = pkgs.haskell.lib.compose.overrideCabal (_: {
    version = "0.3.25";
    src = pkgs.fetchFromGitHub {
      owner = "lierdakil";
      repo = "pandoc-crossref";
      tag = "v0.3.25a";
      hash = "sha256-+RpgwW3AmNjTLVfMK7SYjFPi/DlxesuXUtsWGtnm9oM=";
    };
    revision = null;
    editedCabalFile = null;
    doCheck = true;
  }) pkgs.haskellPackages.pandoc-crossref;
in
{
  home.packages = [
    pkgs.pandoc
    pandocCrossref
  ];

  # ====== 中文 PDF 转换预设 ======
  xdg.dataFile."pandoc/defaults/zh-pdf.yaml".text = ''
    		pdf-engine: xelatex
    		variables:
    		  CJKmainfont: Source Han Serif SC
    		  geometry: margin=2.5cm
    		  colorlinks: true
    	'';
}
