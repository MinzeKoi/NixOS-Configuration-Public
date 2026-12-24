{ lib, ... }:
{
  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
    # 必须使用明文 HTTP，才能检测校园网返回的认证重定向。
    # Mihomo 同步为此域名配置真实 DNS 与直连。
    networkmanager.settings.connectivity = {
      uri = "http://connect.rom.miui.com/generate_204";
      response = "";
      interval = lib.mkDefault 60;
    };
    # 保留原有网络行为：Mihomo 使用 TUN + auto-route/auto-redirect。
    # 未适配 TUN 入站与反向路径过滤前，直接开启防火墙会导致代理启动后断网。
    firewall.enable = false;
  };

  # ====== 启动时不等待 NetworkManager 完成联网 ======
  systemd.services.NetworkManager-wait-online.enable = false;

}
