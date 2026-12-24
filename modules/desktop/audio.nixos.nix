{ pkgs, ... }:
{
  # ====== 音频服务及兼容工具 ======
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    audio.enable = true;
    pulse.enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    wireplumber.extraConfig."51-bluetooth-audio"."monitor.bluez.properties" = {
      "bluez5.enable-sbc-xq" = true;
      "bluez5.enable-msbc" = true;
      "bluez5.enable-hw-volume" = true;
    };
  };
  environment.systemPackages = with pkgs; [
    alsa-lib
    pulseaudio
    pavucontrol
  ];
}
