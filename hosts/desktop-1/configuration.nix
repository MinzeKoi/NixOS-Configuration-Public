{ ... }:
{
  imports = [
    ./hardware-configuration.nix

    # ====== 核心系统 ======
    ../../modules/core/boot.nixos.nix
    ../../modules/core/users.nixos.nix
    ../../modules/core/nix.nixos.nix
    ../../modules/core/nh.nixos.nix
    ../../modules/core/rebuild/rebuild.nixos.nix
    ../../modules/core/locale.nixos.nix
    ../../modules/core/virtualisation.nixos.nix

    # ====== 硬件 ======
    ../../modules/hardware/bluetooth.nixos.nix
    ../../modules/hardware/xbox-bluetooth.nixos.nix
    ../../modules/hardware/power.nixos.nix
    ../../modules/hardware/aic8800/aic8800.nixos.nix

    # ====== 桌面与输入 ======
    ../../modules/desktop/niri/niri.nixos.nix
    ../../modules/desktop/audio.nixos.nix
    ../../modules/desktop/storage.nixos.nix
    ../../modules/desktop/appearance/fonts.nixos.nix
    ../../modules/input/fcitx5/fcitx5.nixos.nix

    # ====== 网络 ======
    ../../modules/network/networkmanager.nixos.nix
    ../../modules/network/timesyncd.nixos.nix
    ../../modules/network/mihomo/mihomo.nixos.nix
    ../../modules/network/mihomo/mihomo-control.nixos.nix
    ../../modules/network/mihomo/mihomo-tailscale-serve.nixos.nix
    ../../modules/network/openssh.nixos.nix
    ../../modules/network/tailscale.nixos.nix

    # ====== 终端 ======
    ../../modules/terminal/tools.nixos.nix
    ../../modules/terminal/fish/fish.nixos.nix
    ../../modules/terminal/neovim.nixos.nix

    # ====== 应用 ======
    ../../modules/apps/arke/arke.nixos.nix
    ../../modules/apps/calendar.nixos.nix
    ../../modules/apps/wechat/wechat.nixos.nix
    ../../modules/apps/steam.nixos.nix
    ../../modules/apps/obs.nixos.nix
    ../../modules/apps/guesthouse.nixos.nix
    ../../modules/apps/waydroid.nixos.nix
    ../../modules/apps/chrome.nixos.nix
    # 暂停启用 DeepTutor（恢复时取消注释，并按 docs/features/deeptutor.md 重建 MinerU 环境与拉取 Ollama 模型）
    # ../../modules/apps/deeptutor.nixos.nix
    # ../../modules/apps/deeptutor-ollama.nixos.nix
    # 暂停启用本地模型聊天（恢复时取消注释，并按 docs/features/qwen-roleplay.md 放置 GGUF 权重）
    # ../../modules/apps/qwen-roleplay.nixos.nix
  ];

  system.stateVersion = "25.11";

  # ====== 系统构建工作流与远程构建节点 ======
  core.rebuild = {
    hostAttr = "desktop-1";
    remoteBuilder = {
      enable = true;
      allowedUsers = [ "user" ];
    };
  };

  # ====== Windows 双系统引导项 ======
  # efiDeviceHandle 由 EDK2 UEFI Shell 的 map -c 探测得到；
  # 若更新 BIOS / 清 CMOS 后条目失效，重新探测并更新此值。
  boot.loader.systemd-boot.windows."10" = {
    title = "Windows 10";
    efiDeviceHandle = "HD0b";
  };
  # ====================================

  fileSystems = {
    "/mnt/win-c" = {
      device = "/dev/disk/by-uuid/9327D14A55AFB5EC";
      fsType = "ntfs3";
      options = [
        "ro"
        "nofail"
        "x-systemd.device-timeout=10s"
      ];
    };

    "/mnt/win-d" = {
      device = "/dev/disk/by-uuid/DAE24817A40ACDD0";
      fsType = "ntfs3";
      options = [
        "rw"
        "uid=1000"
        "gid=100"
        "umask=022"
        "nofail"
        "x-systemd.device-timeout=10s"
      ];
    };
  };
}
