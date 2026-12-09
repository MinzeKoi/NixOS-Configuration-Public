{ pkgs, ... }:
{
	home.packages = [
		pkgs.pandoc
		pkgs.haskellPackages.pandoc-crossref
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
