{ pkgs, ... }:
{
# ====== TUN 透明代理 ======
services.mihomo = {
	enable = true;
	tunMode = true;
	configFile = ./config.yaml;
	webui = pkgs.metacubexd;
};

}
