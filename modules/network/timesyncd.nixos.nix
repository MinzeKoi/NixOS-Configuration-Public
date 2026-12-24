{ ... }:
{
  # ====== 网络校时 ======
  # 优先使用国内公共时间源；Mihomo 配置同步排除 fake-ip 并直连 UDP 123。
  # 校时不依赖代理节点，避免时间错误导致代理认证失败后无法恢复。
  services.timesyncd = {
    enable = true;
    servers = [
      "ntp.aliyun.com"
      "ntp.tencent.com"
    ];
    settings.Time.ConnectionRetrySec = 10;
  };

}
