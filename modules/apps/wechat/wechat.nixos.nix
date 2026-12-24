{ pkgs, ... }:
{
  # ====== 固定微信源文件，避免 GC 后重新下载 ======
  system.extraDependencies = [ pkgs.wechat.src ];
}
