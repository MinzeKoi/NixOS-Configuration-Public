{ lib, pkgs, ... }:
let
  py = pkgs.python3Packages;

  # ====== 兼容依赖 ======
  # Freehand 显式约束 anthropic>=1.13,<2（SDK 2.x 调整了 API Key 认证行为），
  # 局部固定 1.17.0 以免影响系统内其他 Python 包。
  anthropic-1 = py.anthropic.overridePythonAttrs {
    version = "1.17.0";
    src = py.fetchPypi {
      pname = "anthropic";
      version = "1.17.0";
      hash = "sha256-3Pd6dN3omp/RJAX8p5iwEnJaEH98lIhFQjSnTidcIWM=";
    };
    doCheck = false;
  };

  # ====== Freehand CLI 与 Web 界面 ======
  freehand = py.buildPythonApplication rec {
    pname = "freehand-ai";
    version = "0.1.5";
    pyproject = true;

    src = py.fetchPypi {
      pname = "freehand_ai";
      inherit version;
      hash = "sha256-9WF6mzpYEI8ZFKGKYbIoFOuwxP83rvl1MxVtgepogDc=";
    };

    # Nix 包装器仅在入口脚本中注入 sys.path，不导出 PYTHONPATH；
    # 将后台守护进程启动命令指向当前构建的 $out/bin/freehand，避免子进程找不到模块，也避免向 Agent 的 bash 环境泄露 PYTHONPATH。
    postPatch = ''
      			substituteInPlace src/freehand/daemon.py \
      				--replace-fail \
      					'prefix = [sys.executable] if getattr(sys, "frozen", False) else [sys.executable, "-m", "freehand"]' \
      					"prefix = [\"$out/bin/freehand\"]"
      		'';

    build-system = [ py.setuptools ];
    dependencies = [
      py.prompt-toolkit
      py.rich
      anthropic-1
    ];

    pythonImportsCheck = [ "freehand" ];
    doCheck = false;

    meta = {
      description = "An agent harness that leaves the decisions to the model";
      homepage = "https://github.com/microsoft/FreeHand";
      license = lib.licenses.mit;
      mainProgram = "freehand";
    };
  };

  # ====== 启动器脚本：复用或启动后台 Web 服务并用浏览器打开 ======
  freehandWeb = pkgs.writeShellApplication {
    name = "freehand-web";
    runtimeInputs = [
      freehand
      pkgs.coreutils
      pkgs.jq
      pkgs.xdg-utils
      pkgs.libnotify
    ];
    text = ''
      			err_file=$(mktemp)
      			trap 'rm -f "$err_file"' EXIT
      			if ! info=$(freehand web --background 2>"$err_file"); then
      				err=$(cat "$err_file")
      				notify-send --app-name="Freehand" "Freehand 启动失败" "''${err:-未知错误}"
      				exit 1
      			fi
      			url=$(printf '%s\n' "$info" | jq -r '.url // empty')
      			if [ -z "$url" ]; then
      				notify-send --app-name="Freehand" "Freehand 启动失败" "未获取到 Web 服务地址"
      				exit 1
      			fi
      			exec xdg-open "$url"
      		'';
  };
in
{
  # ====== Freehand CLI 与启动器入口 ======
  home.packages = [
    freehand
    freehandWeb
  ];

  xdg.dataFile."icons/hicolor/scalable/apps/freehand.svg".source =
    "${freehand}/${pkgs.python3.sitePackages}/freehand/web/favicon.svg";

  xdg.desktopEntries.freehand = {
    name = "Freehand";
    genericName = "AI 编程助手";
    comment = "启动或复用 Freehand 后台 Web 服务并在浏览器打开";
    exec = lib.getExe freehandWeb;
    icon = "freehand";
    terminal = false;
    categories = [ "Development" ];
    settings.Keywords = "Freehand;AI;Agent;Coding;Web;";
  };
}
