{ pkgs, ... }:
{
  # ====== PDF 阅读与本地转换 ======
  home.packages = with pkgs; [
    papers
    poppler-utils
    pdfcpu
  ];
}
