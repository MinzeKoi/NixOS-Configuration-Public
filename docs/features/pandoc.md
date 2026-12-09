# Pandoc

提供文档格式转换命令。

适用设备：三台设备。

本模块安装 Pandoc 和 `pandoc-crossref`。需要给图、表或公式编号并引用时，可以添加 `--filter pandoc-crossref`。

## 将 Markdown 导出为中文 PDF

中文 PDF 预设使用 XeLaTeX 和思源宋体，页边距为 2.5 cm，链接显示为彩色。导出依赖系统字体和 LaTeX 模块提供的 TeX Live 工具及宏包。[LaTeX](latex.md)

```bash
pandoc -d zh-pdf a.md -o a.pdf
```

预设文件位于 `$XDG_DATA_HOME/pandoc/defaults/zh-pdf.yaml`，默认在 `~/.local/share/pandoc/defaults/` 下。

## 配置位置

- [modules/apps/pandoc.home.nix](../../modules/apps/pandoc.home.nix)

[返回功能目录](_MOC_.md)
