{
  config,
  pkgs,
  lib,
  ...
}:
let
  moqi = import ./moqi-data.nix { inherit pkgs; };
  rimeAddon = import ./rime-addon.nix { inherit pkgs; };
  enableMoqi = config.input.fcitx5.moqi.enable;
  defaultYaml =
    if enableMoqi then
      lib.concatStringsSep "\n" [
        "patch:"
        "  menu/page_size: 6"
        "  schema_list:"
        "    - schema: moqi_wan_flypymo"
        "    - schema: wanxiang_pro"
        ""
      ]
    else
      builtins.readFile ./default.custom.yaml;
  rimeDataAddons = lib.optional (rimeAddon ? rimeDataDrv) rimeAddon;
  dataSignature = pkgs.writeText "rime-data-signature" (
    lib.concatStringsSep "\n" (
      (map (addon: toString addon.rimeDataDrv) rimeDataAddons)
      ++ lib.optional enableMoqi (toString moqi.package)
    )
  );
  yamlSignature = pkgs.writeText "rime-yaml-signature" (
    lib.concatStringsSep "\n" (
      map (builtins.hashString "sha256") [
        defaultYaml
        (builtins.readFile ./wanxiang_pro.custom.yaml)
      ]
    )
  );
  moqiFiles =
    names: recursive:
    lib.listToAttrs (
      map (name: {
        name = "fcitx5/rime/${name}";
        value = {
          source = "${moqi.package}/${name}";
          inherit recursive;
          force = true;
        };
      }) names
    );

  # 运行期同步万象 LTS 语法模型（上游浮动标签原地覆盖，不参与 Nix 构建期 fetchurl）。
  updateWanxiangGram = pkgs.writeShellApplication {
    name = "update-wanxiang-gram";
    runtimeInputs = [
      pkgs.curl
      pkgs.jq
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      runtime_dir="''${XDG_DATA_HOME:-$HOME/.local/share}/fcitx5/rime"
      target="$runtime_dir/wanxiang-lts-zh-hans.gram"
      api_url="https://api.github.com/repos/amzxyz/rime-wanxiang-data/releases/tags/LTS"
      tmp=""

      cleanup() {
        if [[ -n "$tmp" && -e "$tmp" ]]; then
          rm -f -- "$tmp"
        fi
      }
      trap cleanup EXIT

      release_json=$(curl -fsSL --connect-timeout 15 --max-time 30 \
        -H "Accept: application/vnd.github+json" "$api_url")

      url=$(jq -r '.assets[] | select(.name == "wanxiang-lts-zh-hans.gram") | .browser_download_url' <<<"$release_json" | head -n 1)
      digest=$(jq -r '.assets[] | select(.name == "wanxiang-lts-zh-hans.gram") | .digest // empty' <<<"$release_json" | head -n 1)
      expected_sha256="''${digest#sha256:}"

      if [[ -z "$url" || "$url" == "null" ]]; then
        echo "错误：未在上游 LTS Release 中找到 wanxiang-lts-zh-hans.gram 下载地址。" >&2
        exit 1
      fi
      if [[ ! "$expected_sha256" =~ ^[0-9a-f]{64}$ ]]; then
        echo "错误：未获取到有效的 sha256 digest（实际：$digest）。" >&2
        exit 1
      fi

      if [[ -f "$target" ]]; then
        current_sha256=$(sha256sum -- "$target" | cut -d' ' -f1)
        if [[ "$current_sha256" == "$expected_sha256" ]]; then
          echo "万象语法模型已是最新（$expected_sha256）。"
          exit 0
        fi
      fi

      mkdir -p -- "$runtime_dir"
      tmp=$(mktemp "$runtime_dir/.wanxiang-lts-zh-hans.gram.XXXXXX")
      echo "正在下载万象语法模型：$url"
      curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$tmp" "$url"

      actual_sha256=$(sha256sum -- "$tmp" | cut -d' ' -f1)
      if [[ "$actual_sha256" != "$expected_sha256" ]]; then
        echo "错误：下载文件 sha256 校验失败（期望：$expected_sha256，实际：$actual_sha256）。" >&2
        exit 1
      fi

      chmod 0644 -- "$tmp"
      mv -f -- "$tmp" "$target"
      tmp=""

      # librime 以秒比较目录 mtime，确保离线更新在下次启动时也能被发现。
      touch -d '+1 second' -- "$runtime_dir"
      XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$UID}" \
        busctl --user --auto-start=no --timeout=3s call \
          org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 \
          SetConfig sv fcitx://config/addon/rime/deploy 'a{sv}' 0 >/dev/null 2>&1 || true

      echo "万象语法模型已更新并校验通过（$expected_sha256）。"
    '';
  };
in
{

  options.input.fcitx5.xwaylandDpi = lib.mkOption {
    type = lib.types.nullOr lib.types.ints.positive;
    default = null;
    description = "可选的 XWayland 候选窗口字体 DPI。";
  };

  options.input.fcitx5.moqi.enable = lib.mkEnableOption "墨奇音形小鹤版，保留万象 Pro 供切换";

  config = {
    home.packages = [ updateWanxiangGram ];

    systemd.user.services.wanxiang-gram-sync = {
      Unit = {
        Description = "Sync Wanxiang LTS grammar model for Fcitx5 Rime";
        After = [ "network-online.target" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = lib.getExe updateWanxiangGram;
      };
    };

    systemd.user.timers.wanxiang-gram-sync = {
      Unit = {
        Description = "Weekly sync for Wanxiang LTS grammar model";
      };
      Timer = {
        OnCalendar = "weekly";
        Persistent = true;
        RandomizedDelaySec = "10m";
      };
      Install.WantedBy = [ "timers.target" ];
    };

    # ====== 高分屏下的 XWayland 候选窗口缩放 ======
    # GPT 等 XWayland 应用的候选框由 fcitx5 的 X11 界面绘制，需显式提供字体 DPI。
    # DPI 由设备入口提供，保留 Wayland 自动缩放及共用字号。
    xresources.properties = lib.mkIf (config.input.fcitx5.xwaylandDpi != null) {
      "Xft.dpi" = config.input.fcitx5.xwaylandDpi;
    };

    # niri 不运行 Xsession 的初始化脚本，会话启动后单独加载 Xresources。
    systemd.user.services.fcitx5-xwayland-dpi = lib.mkIf (config.input.fcitx5.xwaylandDpi != null) {
      Unit = {
        Description = "XWayland font DPI for Fcitx5";
        After = [ "niri.service" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "oneshot";
        TimeoutStartSec = "12s";
        ExecStart = toString (
          pkgs.writeShellScript "fcitx5-xwayland-dpi" ''
            			if [ -z "$DISPLAY" ]; then
            				echo "Fcitx5：Niri 会话未提供 XWayland DISPLAY" >&2
            				exit 1
            			fi
            			# XWayland 按需启动，查询成功后再写入 Xresources。
            			for ((attempt = 0; attempt < 40; attempt++)); do
            				if ${lib.getExe pkgs.xrdb} -query >/dev/null 2>&1; then
            					exec ${lib.getExe pkgs.xrdb} -merge ${lib.escapeShellArg config.xresources.path}
            				fi
            				${lib.getExe' pkgs.coreutils "sleep"} 0.25
            			done
            			echo "Fcitx5：等待 XWayland 响应超时，未写入 Xresources" >&2
            			exit 1
            		''
        );
        RemainAfterExit = true;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    # ====== Rime 方案和词典 ======
    xdg.dataFile = {
      "fcitx5/rime/default.custom.yaml" = {
        force = true;
        text = defaultYaml;
      };

      "fcitx5/rime/wanxiang_pro.custom.yaml" = {
        force = true;
        source = ./wanxiang_pro.custom.yaml;
      };
    }
    // lib.optionalAttrs enableMoqi (
      moqiFiles (moqi.files ++ moqi.overlays) false // moqiFiles moqi.directories true
    );

    # ====== 首次使用和缓存更新 ======
    home.activation.fcitx5Profile = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      	fcitx_profile=${lib.escapeShellArg "${config.xdg.configHome}/fcitx5/profile"}
      	if [ ! -e "$fcitx_profile" ] && [ ! -L "$fcitx_profile" ]; then
      		run mkdir -p -- "$(dirname -- "$fcitx_profile")"
      		run cp -T --update=none --no-preserve=mode -- ${./profile} "$fcitx_profile"
      	fi
    '';

    # 配置链接指向 mtime 固定的 store 文件，用内容摘要和数据包路径判断变化。
    home.activation.fcitx5RimeRebuild = lib.hm.dag.entryAfter [ "fcitx5Profile" ] ''
      	runtime_dir=${lib.escapeShellArg "${config.xdg.dataHome}/fcitx5/rime"}
      	build_dir="$runtime_dir/build"
      	state_dir=${lib.escapeShellArg "${config.xdg.stateHome}/fcitx5"}
      	data_signature=${dataSignature}
      	yaml_signature=${yamlSignature}
      	binary_cache=
      	if ! cmp -s "$data_signature" "$state_dir/rime-data-signature"; then
      		binary_cache='*.bin'
      	elif ! cmp -s "$yaml_signature" "$state_dir/rime-yaml-signature"; then
      		# 拼写索引随方案变化，反查索引与词表一起缓存。
      		binary_cache='*.prism.bin'
      	fi
      	if [ -n "$binary_cache" ]; then
      		if [ -d "$build_dir" ]; then
      			run find "$build_dir" -maxdepth 1 -type f \( -name '*.yaml' -o -name "$binary_cache" \) -delete
      		fi
      		# librime 以秒比较目录 mtime，确保离线更新在下次启动时也能被发现。
      		run touch -d '+1 second' -- "$runtime_dir"
      		# 控制器仅向已运行的 Fcitx5 发送部署请求，无会话时交给下次启动。
      		XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$UID}" \
      			run ${lib.getExe' pkgs.systemd "busctl"} --user --auto-start=no --timeout=3s call \
      				org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 \
      				SetConfig sv fcitx://config/addon/rime/deploy 'a{sv}' 0 >/dev/null 2>&1 || true
      		run mkdir -p -- "$state_dir"
      		run install -m 600 -T -- "$data_signature" "$state_dir/rime-data-signature"
      		run install -m 600 -T -- "$yaml_signature" "$state_dir/rime-yaml-signature"
      	fi
    '';

    # ====== Fcitx5 用户配置 ======
    xdg.configFile = {
      "fcitx5/config" = {
        force = true;
        source = ./config;
      };

      "fcitx5/conf/classicui.conf" = {
        force = true;
        source = ./classicui.conf;
      };

      "fcitx5/conf/rime.conf" = {
        force = true;
        source = ./rime.conf;
      };

      "fcitx5/conf/notifications.conf" = {
        force = true;
        source = ./notifications.conf;
      };
    };

  };
}
