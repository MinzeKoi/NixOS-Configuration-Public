{
  ...
}:
{
  # ====== 系统部署工具（关闭定期自动清理，避免误删输入源与构建缓存） ======
  programs.nh = {
    enable = true;
    flake = "/home/user/Projects/NixOS-Configuration-Public";
    clean.enable = false;
  };
}
