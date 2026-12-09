# LaTeX：中文排版与参考文献

TeX Live 提供排版工具链，VS Code LaTeX Workshop 提供编辑与预览。

适用设备：三台设备。

使用 scheme-small 加上中文、数学、字体与参考文献所需包，包含 latexmk、biber、ctex、xeCJK 等。

科研写作可使用 `siunitx` 排版单位、`cleveref` 生成交叉引用，以及 `biblatex-gb7714-2015` 排版国标参考文献。表格和子图宏包也已包含。`caption` 提供 `subcaption`，`tools` 提供 `tabularx` 和 `longtable`。系统字体包含思源宋体，TeX 中可用 `Source Han Serif SC` 指定简体中文字体。

保存时，LaTeX Workshop 默认用 latexmk 调用 XeLaTeX 并处理参考文献和交叉引用，也可以手动选择单次 XeLaTeX 配方。两套配方都在遇到首个编译错误时停止，并把 PDF、日志和 SyncTeX 文件写入主 `.tex` 文件旁的 `build/`。在编辑器的 PDF 预览里双击对应位置，即可跳回源文件。

TeX Live 组合同时包含中文 PDF 转换所需的宏包。转换命令见 [Pandoc](pandoc.md)。

本模块同时配置 VS Code，选择 LaTeX 功能时需要考虑这项编辑器关联。

## 配置位置

- [modules/development/latex.home.nix](../../modules/development/latex.home.nix)
- [modules/desktop/appearance/fonts.nixos.nix](../../modules/desktop/appearance/fonts.nixos.nix)

[返回功能目录](_MOC_.md)
