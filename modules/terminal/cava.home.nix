{ config, lib, ... }:
{
  # ====== PipeWire 单声道频谱与渐变 ======
  programs.cava = {
    enable = true;
    settings = {
      input.method = "pipewire";
      # 抑制频谱柱的细碎抖动，同时保留快歌鼓点之间的落差。
      smoothing.noise_reduction = 50;
      output = {
        channels = "mono";
        mono_option = "average";
      };
      color = {
        gradient = 1;
        gradient_count = 3;
        gradient_color_1 = "'#89b4fa'";
        gradient_color_2 = "'#94e2d5'";
        gradient_color_3 = "'#cba6f7'";
      };
    };
  };

  # ====== 接管前保留 CAVA 首次运行创建的本地配置 ======
  xdg.configFile."cava/config".force = true;
  home.activation.backupCavaConfig =
    lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ]
      ''
        		cavaConfig=${lib.escapeShellArg "${config.xdg.configHome}/cava/config"}
        		if [[ -f "$cavaConfig" || -L "$cavaConfig" ]]; then
        			case "$(readlink -- "$cavaConfig" || true)" in
        				${builtins.storeDir}/*-home-manager-files/*) ;;
        				*) run mv -T --backup=numbered -- "$cavaConfig" "$cavaConfig.before-home-manager" ;;
        			esac
        		fi
        	'';
}
