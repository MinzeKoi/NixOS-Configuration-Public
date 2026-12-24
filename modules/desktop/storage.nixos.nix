{ pkgs, ... }:
{
  # ====== 文件管理与回收站目录 ======
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  environment.systemPackages = with pkgs; [
    exfatprogs
    dosfstools
  ];
  systemd.tmpfiles.settings."10-trash" = {
    "/home/user/.local/share/Trash/files".d = {
      user = "user";
      group = "users";
      mode = "0700";
    };
    "/home/user/.local/share/Trash/info".d = {
      user = "user";
      group = "users";
      mode = "0700";
    };
  };
}
