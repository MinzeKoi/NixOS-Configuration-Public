{ config, pkgs, ... }:
let
  network = "deeptutor-ollama";
  bridge = "br-dt-embed";
  subnet = "172.29.253.0/29";
  gateway = "172.29.253.1";
  containerIP = "172.29.253.2";
  port = toString config.services.ollama.port;
in
{
  # ====== 本机 Embedding 模型 ======
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
    host = "127.0.0.1";
    environmentVariables = {
      OLLAMA_NO_CLOUD = "1";
      OLLAMA_KEEP_ALIVE = "60s";
      OLLAMA_MAX_LOADED_MODELS = "1";
      OLLAMA_FLASH_ATTENTION = "1";
    };
  };

  # 容器由现有服务启动后再接入专用网桥，也适用于容器重建。
  systemd.services.deeptutor-ollama-network = {
    description = "Attach DeepTutor to its private Ollama network";
    wantedBy = [
      "multi-user.target"
      "docker-deeptutor.service"
    ];
    after = [
      "docker.service"
      "docker-deeptutor.service"
    ];
    partOf = [ "docker-deeptutor.service" ];
    path = [ config.virtualisation.docker.package ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "45s";
    };
    script = ''
      			if ! docker network inspect ${network} >/dev/null 2>&1; then
      				docker network create --driver bridge --internal --subnet ${subnet} \
      					--gateway ${gateway} --opt com.docker.network.bridge.name=${bridge} ${network}
      			fi
      			settings="$(docker network inspect -f '{{.Driver}} {{.Internal}} {{index .Options "com.docker.network.bridge.name"}} {{range .IPAM.Config}}{{.Subnet}} {{.Gateway}}{{end}}' ${network})"
      			if [ "$settings" != "bridge true ${bridge} ${subnet} ${gateway}" ]; then
      				echo "Docker network ${network} does not match the configured private bridge" >&2
      				exit 1
      			fi
      			# 容器进入 Running 后，Docker 的网络端点仍可能暂时不可用。
      			for ((attempt = 0; attempt < 20; attempt++)); do
      				state="$(docker inspect -f '{{.State.Running}} {{with index .NetworkSettings.Networks "${network}"}}{{.IPAddress}}{{end}}' deeptutor 2>/dev/null)" || state=""
      				case "$state" in
      					"true ${containerIP}") exit 0 ;;
      					"true ")
      						if docker network connect --ip ${containerIP} --gw-priority=-1 ${network} deeptutor; then
      							exit 0
      						fi
      						;;
      					"true "*)
      						echo "DeepTutor already has an unexpected address on ${network}" >&2
      						exit 1
      						;;
      				esac
      				sleep 1
      			done
      			echo "Timed out attaching DeepTutor to ${network}" >&2
      			exit 1
      		'';
  };

  # Docker 在 sockets.target 之后启动，转发入口需要等专用网桥就绪。
  systemd.sockets.deeptutor-ollama-proxy = {
    wantedBy = [ "multi-user.target" ];
    wants = [ "deeptutor-ollama-network.service" ];
    after = [ "deeptutor-ollama-network.service" ];
    before = [ "shutdown.target" ];
    conflicts = [ "shutdown.target" ];
    unitConfig.DefaultDependencies = false;
    listenStreams = [ "${gateway}:${port}" ];
    socketConfig.BindToDevice = bridge;
  };
  systemd.services.deeptutor-ollama-proxy = {
    after = [ "ollama.service" ];
    wants = [ "ollama.service" ];
    serviceConfig = {
      ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd 127.0.0.1:${port}";
      DynamicUser = true;
      NoNewPrivileges = true;
    };
  };
}
