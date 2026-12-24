{ lib, pkgs, ... }:
let
  version = "1.27.8-1";

  runtimeLibs = map lib.getLib (
    with pkgs;
    [
      at-spi2-core
      glib
      stdenv.cc.cc.lib
    ]
  );

  # 上游 gemini-connector 的 BuildBwrapArgs 仅按传统 FHS 挂载，缺少 NixOS 必需的 store/system/profile/static，
  # 且 sanitizedEnv 会将 PATH 重置为 FHS 默认值；因此用包装脚本在 `--` 前最小化补挂只读路径并补齐 PATH。
  # 这里只挂 /nix/store 与 /nix/var/nix/profiles 而非整个 /nix，避免将宿主 /nix/var/nix/daemon-socket 暴露进沙箱。
  bwrapWrapper = pkgs.writeShellApplication {
    name = "bwrap";
    text = ''
      prefix=()
      rest=()
      has_sep=0
      has_root_bind=0
      has_setenv_path=0
      args=("$@")
      i=0

      while ((i < ''${#args[@]})); do
        arg="''${args[i]}"
        if [[ $arg == "--" ]]; then
          has_sep=1
          rest=("''${args[@]:i}")
          break
        fi
        case "$arg" in
          --ro-bind | --bind | --dev-bind | --ro-bind-try | --bind-try | --dev-bind-try)
            if ((i + 2 < ''${#args[@]})) && [[ ''${args[i + 1]} == "/" && ''${args[i + 2]} == "/" ]]; then
              has_root_bind=1
            fi
            ;;
          --setenv)
            if ((i + 1 < ''${#args[@]})) && [[ ''${args[i + 1]} == "PATH" ]]; then
              has_setenv_path=1
            fi
            ;;
        esac
        prefix+=("$arg")
        i=$((i + 1))
      done

      # Available() 探测会运行 `bwrap --ro-bind / / ... true`（无 `--` 且已绑定根），
      # 此时直接透传，避免在符号链接目标（如 /run/current-system）上挂载失败。
      if ((has_sep && !has_root_bind)); then
        extra_args=(
          --ro-bind-try /nix/store /nix/store
          --ro-bind-try /nix/var/nix/profiles /nix/var/nix/profiles
          --ro-bind-try /run/current-system /run/current-system
          --ro-bind-try /etc/profiles /etc/profiles
          --ro-bind-try /etc/static /etc/static
        )
        if ((!has_setenv_path)); then
          new_path="''${PATH:-}"
          for dir in \
            /nix/var/nix/profiles/default/bin \
            /run/current-system/sw/bin \
            "''${USER:+/etc/profiles/per-user/''${USER}/bin}"; do
            if [[ -n $dir && -d $dir && ":''${new_path}:" != *":''${dir}:"* ]]; then
              new_path="''${dir}''${new_path:+:''${new_path}}"
            fi
          done
          if [[ $new_path != "''${PATH:-}" ]]; then
            extra_args+=(--setenv PATH "$new_path")
          fi
        fi
        exec ${lib.getExe pkgs.bubblewrap} "''${prefix[@]}" "''${extra_args[@]}" "''${rest[@]}"
      fi

      exec ${lib.getExe pkgs.bubblewrap} "$@"
    '';
  };

  runtimeBins = [
    bwrapWrapper
    pkgs.xdg-utils
  ];

  gemini-desktop = pkgs.stdenv.mkDerivation {
    pname = "gemini-desktop";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/xxnuo/gemini-desktop-linux/releases/download/v${version}/gemini-desktop-linux-${version}-x86_64.pkg.tar.zst";
      hash = "sha256-dfkRnCzZzIOJey/LsyWVQkiQXg13f/XXwLvHYRWdRQc=";
    };

    nativeBuildInputs = [
      pkgs.patchelf
      pkgs.zstd
    ];

    dontBuild = true;
    dontStrip = true;
    dontPatchELF = true;

    unpackPhase = ''
      			runHook preUnpack
      			tar --zstd -xf "$src"
      			runHook postUnpack
      		'';

    installPhase = ''
      			runHook preInstall

      			install -d "$out/lib/gemini-desktop"
      			cp -a usr/lib/gemini-desktop/. "$out/lib/gemini-desktop/"

      			# gemini_native.node 为 Rust 原生模块，修正动态库 RPATH；gemini-connector 为静态 Go 二进制，无需处理。
      			patchelf \
      				--set-rpath "${lib.makeLibraryPath runtimeLibs}" \
      				"$out/lib/gemini-desktop/src/gemini_native.node"

      			# 开机自启项改用 PATH 中的命令名，避免写入会随升级失效的 store 路径。
      			substituteInPlace "$out/lib/gemini-desktop/src/linux.cjs" \
      				--replace-fail 'Exec=/usr/bin/gemini-desktop --hide' 'Exec=gemini-desktop --hide' \
      				--replace-fail 'TryExec=/usr/bin/gemini-desktop' 'TryExec=gemini-desktop'

      			# 复用上游启动脚本，替换系统 Electron 44 与资源目录路径并补齐运行工具 PATH。
      			install -Dm755 usr/bin/gemini-desktop "$out/bin/gemini-desktop"
      			substituteInPlace "$out/bin/gemini-desktop" \
      				--replace-fail '#!/bin/bash' '#!${lib.getExe pkgs.bash}' \
      				--replace-fail 'export ELECTRON_FORCE_IS_PACKAGED=true' \
      					$'export ELECTRON_FORCE_IS_PACKAGED=true\nexport PATH="${lib.makeBinPath runtimeBins}:$PATH"' \
      				--replace-fail '/usr/bin/electron44' '${lib.getExe pkgs.electron_44}' \
      				--replace-fail '/usr/lib/gemini-desktop' "$out/lib/gemini-desktop"

      			install -Dm644 usr/share/applications/com.google.Gemini.desktop \
      				"$out/share/applications/com.google.Gemini.desktop"
      			install -Dm644 usr/share/icons/hicolor/256x256/apps/gemini-desktop.png \
      				"$out/share/icons/hicolor/256x256/apps/gemini-desktop.png"
      			install -Dm644 usr/share/licenses/gemini-desktop-linux/LICENSE \
      				"$out/share/licenses/gemini-desktop/LICENSE"
      			install -Dm644 usr/share/licenses/gemini-desktop-linux/UPSTREAM-NOTICE \
      				"$out/share/licenses/gemini-desktop/UPSTREAM-NOTICE"
      			install -Dm644 usr/share/doc/gemini-desktop-linux/README.md \
      				"$out/share/doc/gemini-desktop/README.md"

      			runHook postInstall
      		'';

    meta = {
      description = "Google 官方 Gemini 桌面应用的非官方 Linux 移植版";
      homepage = "https://github.com/xxnuo/gemini-desktop-linux";
      platforms = [ "x86_64-linux" ];
      mainProgram = "gemini-desktop";
    };
  };
in
{
  # ====== Gemini 桌面应用（非官方 Linux 移植版）======
  # 上游提供基于系统 Electron 44 的 Arch 预编译包（不含重复 Electron 运行时）。
  home.packages = [ gemini-desktop ];

  # ====== 三设备共用原生 Wayland 输入 ======
  # 启动器读取 ~/.config/gemini-desktop-flags.conf；启用原生 Wayland 与 text-input-v3 输入法支持。
  xdg.configFile."gemini-desktop-flags.conf" = {
    force = true;
    text = lib.concatStringsSep "\n" [
      "--ozone-platform=wayland"
      "--enable-wayland-ime=true"
      "--wayland-text-input-version=3"
      ""
    ];
  };
}
