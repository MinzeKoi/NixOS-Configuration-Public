{
  lib,
  stdenv,
  stdenvNoCC,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
let
  # 驱动和固件必须来自同一提交；不随主 nixpkgs 更新改变版本。
  src = fetchFromGitHub {
    owner = "manuel-irineu";
    repo = "aic8800d80";
    rev = "9d4f02f569f03ec336b34723a6c73d26e634f0c2";
    hash = "sha256-OnQJEtxvq0jDIXDJWXXL9eRlZew9TYKIvwh4YVlxn9E=";
  };
  firmware = stdenvNoCC.mkDerivation {
    pname = "aic8800-firmware";
    version = "unstable-2026-11-01";
    inherit src;
    dontBuild = true;
    installPhase = ''
      			runHook preInstall
      			mkdir -p "$out/lib/firmware"
      			cp -r fw/aic8800* "$out/lib/firmware/"
      			runHook postInstall
      		'';
  };
in
stdenv.mkDerivation {
  pname = "aic8800";
  version = "${kernel.version}-unstable-2026-11-01";
  inherit src;

  # 上游默认直接打开固件文件，而非全部通过 request_firmware 查找。
  # get_fw_path 同时向 Wi-Fi 模块传递此路径，不能只设置 hardware.firmware。
  postPatch = ''
    		substituteInPlace drivers/aic8800/aic_load_fw/aicbluetooth.c \
    			--replace-fail '"/lib/firmware"' '"${firmware}/lib/firmware"'
    	'';

  nativeBuildInputs = kernel.moduleBuildDependencies;
  hardeningDisable = [ "pic" ];
  enableParallelBuilding = true;
  makeFlags = kernelModuleMakeFlags ++ [
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "KVER=${kernel.modDirVersion}"
  ];
  preBuild = ''
    		cd drivers/aic8800
    	'';
  # 由 Kbuild 安装模块并生成 NixOS 模块聚合所需的签名证书。
  installFlags = [
    "-C"
    "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "M=$(PWD)"
    "INSTALL_MOD_PATH=${placeholder "out"}"
    "INSTALL_MOD_STRIP=1"
    "DEPMOD=true"
  ];
  installTargets = [ "modules_install" ];
  dontStrip = true;

  passthru = { inherit firmware; };
  meta = {
    description = "AIC8800 USB Wi-Fi driver with matched firmware";
    homepage = "https://github.com/manuel-irineu/aic8800d80";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}
