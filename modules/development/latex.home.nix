{ pkgs, lib, config, ... }:
let
	# 轻量 texlive 组合：scheme-small 基础 + 中文写作所需包
	# 26.05 新 API：texlive.withPackages (ps: [ ... ])，已实测验证（2026-08-12）
	texlive-latex = pkgs.texlive.withPackages (ps: [
		ps.scheme-small	#TeX Live的小型安装方案
		ps.latexmk			#自动多次编译得到最终结果
		ps.biber				#参考文献引擎

		ps.amsmath			#数学公式排版核心
		ps.amsfonts			#提供mathbb等更多符号
		ps.graphics			#图片插入宏包

		ps.ctex					#中文排版\文档核心
		ps.xecjk				#CJK中日韩字体支持
		ps.fontspec			#自定义字体宏包
		ps.fandol				#一款开源字体

		ps.geometry			#页面边缘设置
		ps.hyperref			#超链接与PDF书签
		ps.booktabs			#三线表格宏包
		ps.listings			#代码插入与语法高亮
		ps.needspace		#一个避免分页宏包
		ps.titling			#title格式设置

		ps.biblatex			#参考文献管理核心

		# ====== 中文科研排版 ======
		ps.xcolor
		ps.enumitem
		ps.caption			# 提供 subcaption
		ps.float
		ps.multirow
		ps.tools			# 提供 tabularx 和 longtable
		ps.fancyhdr
		ps.siunitx
		ps.mathtools
		ps.cleveref
		ps.biblatex-gb7714-2015
		ps.tcolorbox

		# ====== Pandoc PDF 模板依赖 ======
		ps.ulem
		ps.xurl
		ps.bookmark
		ps.upquote
		ps.microtype
		ps.selnolig
		ps.footnotehyper
		ps.parskip
		ps.fancyvrb
	]);
in
{
	home.packages = [
		texlive-latex
	];

	programs.vscode.profiles.default = {
		extensions = with pkgs.vscode-extensions; [
			james-yu.latex-workshop
		];

		userSettings = {
			# ====== 编译输出与 PDF 定位 ======
			"latex-workshop.latex.outDir" = "%DIR%/build";
			# 编译工具定义：latexmk（xelatex 引擎，自动处理 biber/交叉引用多次编译）+ 单次 xelatex 备选
			"latex-workshop.latex.tools" = [
				{
					name = "latexmk";
					command = "latexmk";
					args = [
						"-xelatex"
						"-synctex=1"
						"-interaction=nonstopmode"
						"-file-line-error"
						"-outdir=%OUTDIR%"
						"-halt-on-error"
						"%DOC%"
					];
				}
				{
					name = "xelatex";
					command = "xelatex";
					args = [
						"-synctex=1"
						"-interaction=nonstopmode"
						"-file-line-error"
						"-output-directory=%OUTDIR%"
						"-halt-on-error"
						"%DOC%"
					];
				}
			];
			# 默认构建配方：latexmk（自动处理重编译次数），备选单次 xelatex
			"latex-workshop.latex.recipes" = [
				{
					name = "latexmk (xelatex)";
					tools = [ "latexmk" ];
				}
				{
					name = "xelatex 单次编译";
					tools = [ "xelatex" ];
				}
			];
			# 内置 PDF 预览（tab 内显示，无需外部阅读器）
			"latex-workshop.view.pdf.viewer" = "tab";
			"latex-workshop.view.pdf.internal.synctex.keybinding" = "double-click";
			# 保存即自动构建
			"latex-workshop.latex.autoBuild.run" = "onSave";
			# 宏包命令智能补全
			"latex-workshop.intellisense.package.enabled" = true;
		};
	};
}
