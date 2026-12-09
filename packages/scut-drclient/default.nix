{ lib, stdenv, unzip, patchelf, makeWrapper, python3
, bash, coreutils, gawk, iproute2, net-tools, procps, util-linux, glibc
, libX11, libXext, libXrender, fontconfig, freetype, zlib
, allowedUser ? "user"
}:
let
	# ====== 静态 Qt 4 界面仍动态依赖 X11、字体及 C/C++ 运行库 ======
	libraries = [
		libX11 libXext libXrender fontconfig freetype zlib
		stdenv.cc.cc.lib glibc
	];
	runtimePath = lib.makeBinPath [ bash coreutils gawk iproute2 net-tools procps util-linux ];
in
stdenv.mkDerivation {
	pname = "scut-drclient";
	version = "school-linux64";
	src = ./scut-linux64.zip;
	sourceRoot = "DrClient";
	nativeBuildInputs = [ unzip patchelf makeWrapper python3 ];
	dontStrip = true;
	dontPatchELF = true;
	strictDeps = true;

	# ====== 只安装程序与学校资源，不执行压缩包中的提权脚本 ======
	installPhase = ''
		runHook preInstall
		clientDir="$out/libexec/drclient"
		mkdir -p "$clientDir/translator" "$out/bin"
		install -m755 DrClientLinux drcomauthsvr "$clientDir/"
		python3 ${./patch-backend.py} "$clientDir/drcomauthsvr"
		install -m644 DrClientLinux.rcc *.drsc "$clientDir/"
		install -m644 translator/*.qm "$clientDir/translator/"
		patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} \
			--set-rpath ${lib.makeLibraryPath libraries} "$clientDir/DrClientLinux"
		substitute ${./hostinfo.sh} "$clientDir/hostinfo.sh" \
			--subst-var-by shell ${bash}/bin/bash
		chmod 755 "$clientDir/hostinfo.sh"
		substitute ${./auth-launcher.c} auth-launcher.c \
			--subst-var-by clientDir "$clientDir" \
			--subst-var-by runtimePath ${runtimePath}
		$CC -O2 -Wall -Wextra -Werror ${lib.escapeShellArg "-DSCUT_ALLOWED_USER=${builtins.toJSON allowedUser}"} \
			auth-launcher.c -o "$out/bin/scut-drclient-auth"
		runHook postInstall
	'';

	# Qt 4 把用户配置放在 executable 旁边，必须使用可写的真实程序副本。
	postInstall = ''
		makeWrapper ${bash}/bin/bash "$out/bin/DrClientLinux" \
			--add-flags ${./launch.sh} \
			--set DRCLIENT_PACKAGE "$out" \
			--prefix PATH : ${runtimePath}
		ln -s DrClientLinux "$out/bin/scut-drclient"
	'';

	meta = {
		description = "华南理工大学提供的 DrClient 校园网认证客户端";
		license = lib.licenses.unfree;
		platforms = [ "x86_64-linux" ];
		mainProgram = "DrClientLinux";
	};
}
