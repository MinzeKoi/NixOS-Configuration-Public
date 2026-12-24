{ pkgs, ... }:
{
  # ====== Waydroid Android 容器 ======
  virtualisation.waydroid = {
    enable = true;
    # 内核 6.18 不含 legacy ip_tables 模块，且本机未启用 networking.nftables.enable；
    # 显式使用 waydroid-nftables，让 waydroid-net.sh 走 nftables 而非 iptables-legacy。
    package = pkgs.waydroid-nftables;
  };
}
