{ pkgs, ... }:
{
  # ====== TUN 透明代理 ======
  services.mihomo = {
    enable = true;
    tunMode = true;
    configFile = ./config.yaml;
    webui = pkgs.metacubexd;
  };

  # ====== 开启全局 IPv4 转发以打通 TUN 回包 ======
  # NetworkManager shared 热点只对 wlan0/enp4s0 开启转发，Mihomo 的 Meta TUN
  # 接口默认 forwarding=0，导致热点客户端（如 ESP32）经 TUN 出站的回包被内核丢弃。
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;

}
