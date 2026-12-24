{
  config,
  lib,
  pkgs,
  ...
}:
let
  webPort = "3782";
  tailscale = lib.getExe config.services.tailscale.package;
  serveDependencies = [
    "docker-deeptutor.service"
    "tailscaled.service"
  ];
  stateDir = "/var/lib/deeptutor-mineru";
  socketDir = "/run/deeptutor-mineru";
  runtime = "${stateDir}/runtime/.venv/bin";
  client = pkgs.writeTextFile {
    name = "deeptutor-mineru-client";
    destination = "/bin/mineru";
    executable = true;
    text = builtins.readFile ./deeptutor-mineru/client.py;
  };
  server = pkgs.writeText "deeptutor-mineru-server.py" (
    builtins.readFile ./deeptutor-mineru/server.py
  );
in
{
  # ====== DeepTutor 网页服务 ======
  virtualisation.oci-containers = {
    backend = "docker";
    containers.deeptutor = {
      # 官方 1.7.4 的 Linux amd64 镜像。
      image = "ghcr.io/hkuds/deeptutor@sha256:58511db0cda062c1e90c3098d1def38dab32a556010afc6753376d119e87bea2";
      # Tailscale Serve 从本机转发网页请求。容器内的前端会转发后端请求。
      ports = [ "127.0.0.1:${webPort}:${webPort}" ];
      extraOptions = [
        "--memory=8g"
        "--pids-limit=512"
        "--security-opt=no-new-privileges:true"
      ];
      volumes = [
        "deeptutor-data:/app/data"
        "${socketDir}:${socketDir}:ro"
        "${client}/bin/mineru:/usr/local/bin/mineru:ro"
      ];
    };
  };

  # ====== 仅通过 Tailscale 私网转发网页 ======
  systemd.services.deeptutor-serve = {
    description = "Serve DeepTutor on the tailnet";
    wantedBy = [ "docker-deeptutor.service" ];
    after = serveDependencies ++ [ "qwen-roleplay-serve.service" ];
    partOf = serveDependencies;
    bindsTo = serveDependencies;
    serviceConfig = {
      # 等待 tailscaled 退出初始 NoState，并与其它 Serve 错开避免 etag 冲突。
      ExecStartPre = toString (
        pkgs.writeShellScript "deeptutor-serve-wait" ''
          				for ((attempt = 0; attempt < 30; attempt++)); do
          					if ${tailscale} status --json --peers=false 2>/dev/null | ${lib.getExe pkgs.jq} -e '.BackendState == "Running"' >/dev/null 2>&1; then
          						${lib.getExe' pkgs.coreutils "sleep"} 1
          						exit 0
          					fi
          					${lib.getExe' pkgs.coreutils "sleep"} 0.5
          				done
          				echo "等待 Tailscale 进入 Running 状态超时" >&2
          				exit 1
          			''
      );
      # 前台会话结束时，Tailscale 会撤回这条映射。
      ExecStart = "${tailscale} serve --yes --http=${webPort} --set-path=/ http://127.0.0.1:${webPort}";
      KillSignal = "SIGINT";
      Restart = "always";
      RestartSec = "10s";
    };
  };

  # ====== 主机上的 MinerU，容器通过本地套接字连接 ======
  systemd.services.docker-deeptutor = {
    after = [ "deeptutor-mineru.socket" ];
    requires = [ "deeptutor-mineru.socket" ];
  };
  systemd.sockets.deeptutor-mineru = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [ "${socketDir}/parse.sock" ];
    socketConfig = {
      SocketUser = "user";
      SocketMode = "0600";
      DirectoryMode = "0755";
      Backlog = 4;
      RemoveOnStop = true;
    };
  };
  systemd.services.deeptutor-mineru = {
    description = "Local MinerU parser for DeepTutor";
    environment = {
      HOME = stateDir;
      MINERU_HOME = "${stateDir}/state";
      XDG_CACHE_HOME = "${stateDir}/cache";
      XDG_RUNTIME_DIR = "${stateDir}/tmp";
      TMPDIR = "${stateDir}/tmp";
      VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json";
      LD_LIBRARY_PATH = lib.makeLibraryPath [
        pkgs.stdenv.cc.cc.lib
        pkgs.vulkan-loader
        pkgs.zlib
      ];
      DEEPTUTOR_MINERU_KIT = "${runtime}/mineru-kit";
      MINERU_TELEMETRY_DISABLED = "1";
      HF_HUB_DISABLE_IMPLICIT_TOKEN = "1";
      HF_HUB_DISABLE_TELEMETRY = "1";
    };
    path = [ pkgs.python312 ];
    preStart = "mkdir -p ${stateDir}/tmp";
    serviceConfig = {
      User = "user";
      StateDirectory = "deeptutor-mineru";
      StateDirectoryMode = "0700";
      ExecStart = "${runtime}/python ${server}";
      UMask = "0077";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectHome = true;
      ProtectSystem = "strict";
    };
  };
}
