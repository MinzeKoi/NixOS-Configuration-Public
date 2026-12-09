{ pkgs, lib, config, ... }:
{

# ███████╗██╗   ██╗ ██████╗██╗  ██╗    ██╗   ██╗ ██████╗ ██╗   ██╗
# ██╔════╝██║   ██║██╔════╝██║ ██╔╝    ╚██╗ ██╔╝██╔═══██╗██║   ██║
# █████╗  ██║   ██║██║     █████╔╝      ╚████╔╝ ██║   ██║██║   ██║
# ██╔══╝  ██║   ██║██║     ██╔═██╗       ╚██╔╝  ██║   ██║██║   ██║
# ██║     ╚██████╔╝╚██████╗██║  ██╗       ██║   ╚██████╔╝╚██████╔╝
# ╚═╝      ╚═════╝  ╚═════╝╚═╝  ╚═╝       ╚═╝    ╚═════╝  ╚═════╝ 
#                                                                 
# ███╗   ██╗██╗   ██╗██╗██████╗ ██╗ █████╗                        
# ████╗  ██║██║   ██║██║██╔══██╗██║██╔══██╗                       
# ██╔██╗ ██║██║   ██║██║██║  ██║██║███████║                       
# ██║╚██╗██║╚██╗ ██╔╝██║██║  ██║██║██╔══██║                       
# ██║ ╚████║ ╚████╔╝ ██║██████╔╝██║██║  ██║                       
# ╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═════╝ ╚═╝╚═╝  ╚═╝                       
#                                                                 


# 启动项设置
boot.kernelParams = [
  "modprobe.blacklist=nouveau"
  "nvidia-drm.modeset=1"
];

services.xserver.videoDrivers = [ "nvidia" ];

# 硬件设置
hardware = {
  graphics.enable = true;
  nvidia = {
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };

      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:2:0:0";
    };

    modesetting.enable = true;
    powerManagement = {
      enable = true;
      finegrained = true;
    };

    open = false;
    nvidiaSettings = true;
  };
};

}