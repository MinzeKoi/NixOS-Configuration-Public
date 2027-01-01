{
  inputs,
  pkgs,
  system,
  hosts,
  homes,
  overlays,
}:
let
  inherit (pkgs) lib;
  src = ../.;

  # 仅求值不触发大包编译：保留 .drvPath 求值以强制校验全部选项、类型与 assertions。
  minimalHost = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {
      inherit inputs;
      inherit (inputs) nixos-hardware;
    };
    modules = [
      ../hosts/minimal-installation/configuration.nix
      {
        nixpkgs.hostPlatform = system;
        nixpkgs.overlays = overlays;
        fileSystems."/" = {
          device = "/dev/null";
          fsType = "ext4";
        };
      }
    ];
  };

  assertTrue = cond: msg: if cond then true else throw "仓库跨机约束校验失败：${msg}";

  evalInvariants =
    assert assertTrue (
      hosts.desktop-1.config.system.stateVersion == "25.11"
    ) "desktop-1 system.stateVersion 必须为 25.11";
    assert assertTrue (
      hosts.laptop-1.config.system.stateVersion == "25.11"
    ) "laptop-1 system.stateVersion 必须为 25.11";
    assert assertTrue (
      hosts.surface-1.config.system.stateVersion == "25.11"
    ) "surface-1 system.stateVersion 必须为 25.11";
    assert assertTrue (
      minimalHost.config.system.stateVersion == "25.11"
    ) "minimal-installation system.stateVersion 必须为 25.11";
    assert assertTrue (
      homes.desktop-1.config.home.stateVersion == "25.11"
    ) "desktop-1 home.stateVersion 必须为 25.11";
    assert assertTrue (
      homes.laptop-1.config.home.stateVersion == "25.11"
    ) "laptop-1 home.stateVersion 必须为 25.11";
    assert assertTrue (
      homes.surface-1.config.home.stateVersion == "25.11"
    ) "surface-1 home.stateVersion 必须为 25.11";
    assert assertTrue (
      !homes.surface-1.config.desktop.noctalia.defaultIdleInhibit
    ) "surface-1 的 desktop.noctalia.defaultIdleInhibit 必须为 false";
    true;

  hostEvalSummary =
    assert evalInvariants;
    lib.concatStringsSep "\n" (
      (lib.mapAttrsToList (
        name: host:
        "nixos:${name}=${builtins.unsafeDiscardStringContext host.config.system.build.toplevel.drvPath}"
      ) hosts)
      ++ (lib.mapAttrsToList (
        name: home: "home:${name}=${builtins.unsafeDiscardStringContext home.activationPackage.drvPath}"
      ) homes)
      ++ [
        "nixos:minimal-installation=${builtins.unsafeDiscardStringContext minimalHost.config.system.build.toplevel.drvPath}"
      ]
    );

  mkNiriBundle =
    hostName: home:
    let
      files = home.config.xdg.configFile;
      configText = pkgs.writeText "${hostName}-niri-config.kdl" files."niri/config.kdl".text;
      appearanceText =
        pkgs.writeText "${hostName}-niri-appearance.kdl"
          files."niri/appearance-defaults.kdl".text;
      switchText = pkgs.writeText "${hostName}-niri-switch.kdl" files."niri/switch-binds.kdl".text;
    in
    ''
      echo "验证 Niri 配置：${hostName}"
      dir="$TMPDIR/niri-${hostName}"
      mkdir -p "$dir"
      cp ${configText} "$dir/config.kdl"
      cp ${appearanceText} "$dir/appearance-defaults.kdl"
      cp ${switchText} "$dir/switch-binds.kdl"
      cp -r ${../modules/desktop/niri/modules} "$dir/modules"
      ${lib.getExe pkgs.niri} validate -c "$dir/config.kdl"
    '';
  mkNiriCheck =
    hostName: home:
    pkgs.runCommand "check-niri-validate-${hostName}" { } ''
      set -euo pipefail
      ${mkNiriBundle hostName home}
      touch "$out"
    '';

  perHostNiriChecks = lib.mapAttrs' (
    hostName: home: lib.nameValuePair "niri-validate-${hostName}" (mkNiriCheck hostName home)
  ) homes;
in
{
  checks = perHostNiriChecks // {
    # ====== 全部主机（3 台设备 + 最小安装）纯求值与跨机不变量 ======
    eval-all-hosts = pkgs.runCommand "check-eval-all-hosts" { } ''
      cat > "$out" <<'EOF'
      ${hostEvalSummary}
      EOF
    '';

    # ====== 细粒度纯求值（供 scripts/check.sh 多核并行与按改动增量调用） ======
    eval-invariants =
      assert evalInvariants;
      pkgs.runCommand "check-eval-invariants" { } ''
        touch "$out"
      '';

    eval-minimal = pkgs.runCommand "check-eval-minimal" { } ''
      cat > "$out" <<'EOF'
      nixos:minimal-installation=${builtins.unsafeDiscardStringContext minimalHost.config.system.build.toplevel.drvPath}
      EOF
    '';

    # ====== 三台设备的 Niri KDL 完整配置校验 ======
    niri-validate = pkgs.runCommand "check-niri-validate" { } ''
      set -euo pipefail
      ${lib.concatStringsSep "\n" (lib.mapAttrsToList mkNiriBundle homes)}
      touch "$out"
    '';

    # ====== Nix 格式检查（官方 nixfmt） ======
    nixfmt = pkgs.runCommand "check-nixfmt" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
      set -euo pipefail
      cd ${src}
      find . -name '*.nix' \
        -not -name 'hardware-configuration.nix' \
        -not -path './modules/hardware/surface-kernel/6.19/patches.nix' \
        -not -path './modules/hardware/surface-kernel/linux-package.nix' \
        -print0 | xargs -0 nixfmt --check
      touch "$out"
    '';

    # ====== Nix 静态分析（statix + deadnix） ======
    nix-lint =
      pkgs.runCommand "check-nix-lint"
        {
          nativeBuildInputs = [
            pkgs.statix
            pkgs.deadnix
          ];
        }
        ''
          set -euo pipefail
          cd ${src}
          statix check .
          deadnix --fail \
            --exclude \
              hosts/desktop-1/hardware-configuration.nix \
              hosts/laptop-1/hardware-configuration.nix \
              hosts/surface-1/hardware-configuration.nix \
              modules/hardware/surface-kernel/6.19/patches.nix \
              modules/hardware/surface-kernel/linux-package.nix \
            -- .
          touch "$out"
        '';

    # ====== Shell 脚本语法与 ShellCheck ======
    shellcheck =
      pkgs.runCommand "check-shellcheck"
        {
          nativeBuildInputs = [ pkgs.shellcheck ];
        }
        ''
          set -euo pipefail
          cd ${src}
          mapfile -t sh_files < <(
            {
              find .githooks -maxdepth 1 -type f 2>/dev/null || true
              find scripts hosts modules -name '*.sh'
            } | sort
          )
          for f in "''${sh_files[@]}"; do
            bash -n "$f"
          done
          shellcheck -s bash -S warning "''${sh_files[@]}"
          touch "$out"
        '';

    # ====== Python 静态检查（Ruff） ======
    ruff = pkgs.runCommand "check-ruff" { nativeBuildInputs = [ pkgs.ruff ]; } ''
      set -euo pipefail
      cd ${src}
      ruff check --no-cache --config ruff.toml modules/ hosts/ scripts/
      touch "$out"
    '';

    # ====== JSON / YAML / Fish 配置文件语法检查 ======
    config-syntax =
      pkgs.runCommand "check-config-syntax"
        {
          nativeBuildInputs = [
            pkgs.jq
            pkgs.yq-go
            pkgs.fish
          ];
        }
        ''
          set -euo pipefail
          cd ${src}
          export HOME="$TMPDIR"
          while IFS= read -r f; do
            jq empty "$f"
          done < <(find modules hosts scripts -name '*.json' | sort)
          while IFS= read -r f; do
            yq eval '.' "$f" >/dev/null
          done < <(find modules hosts scripts .github -type f \( -name '*.yaml' -o -name '*.yml' \) 2>/dev/null | sort)
          while IFS= read -r f; do
            fish -n "$f"
          done < <(find modules hosts scripts -name '*.fish' | sort)
          touch "$out"
        '';

    # ====== 仓库架构约定与红线策略检查 ======
    repo-policy = pkgs.runCommand "check-repo-policy" { nativeBuildInputs = [ pkgs.python3 ]; } ''
      set -euo pipefail
      python3 ${../scripts/policy-check.py} --root ${src}
      touch "$out"
    '';

    # ====== 密钥泄漏扫描（Gitleaks） ======
    gitleaks = pkgs.runCommand "check-gitleaks" { nativeBuildInputs = [ pkgs.gitleaks ]; } ''
      set -euo pipefail
      export HOME="$TMPDIR"
      cd ${src}
      gitleaks detect --no-git --config .gitleaks.toml --source .
      touch "$out"
    '';
  };

  devShell = pkgs.mkShellNoCC {
    name = "nixos-config-checks";
    packages = [
      pkgs.nixfmt
      pkgs.statix
      pkgs.deadnix
      pkgs.shellcheck
      pkgs.ruff
      pkgs.gitleaks
      pkgs.jq
      pkgs.yq-go
      pkgs.fish
      pkgs.python3
    ];
  };
}
