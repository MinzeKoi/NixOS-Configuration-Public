{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wrapGAppsHook4,
  gtk4,
  coreutils,
  sqlite,
  wl-clipboard,
  wtype,
}:

rustPlatform.buildRustPackage {
  pname = "wayclip-gtk";
  version = "0.1.1";

  src = fetchFromGitHub {
    owner = "destructatron";
    repo = "wayclip";
    rev = "74c814b4996f3a4745b4b521adcda2601a47c97c";
    hash = "sha256-UuoGUdJemtvR765bM+uqk6vzlJB2QJgmnkxTjxfPd1s=";
  };

  patches = [ ./direct-insert.patch ];

  # ====== 锁定上游未提交的 Rust 依赖 ======
  cargoLock.lockFile = ./Cargo.lock;
  postPatch = ''
    		cp ${./Cargo.lock} Cargo.lock
    	'';

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
  ];
  buildInputs = [
    gtk4
    sqlite
  ];

  dontWrapGApps = true;
  postFixup = ''
    		# 剪贴板内容和预览不进入默认日志。
    		wrapProgram "$out/bin/wayclip" "''${gappsWrapperArgs[@]}" \
    			--prefix PATH : ${lib.makeBinPath [ wtype ]} \
    			--set-default RUST_LOG 'wayclip::ipc=warn,wayclip::window=warn'
    		wrapProgram "$out/bin/wayclip-daemon" \
    			--prefix PATH : ${
         lib.makeBinPath [
           wl-clipboard
           coreutils
         ]
       } \
    			--set-default RUST_LOG wayclip_daemon=warn
    	'';

  meta = {
    description = "Clipboard history manager for Wayland with a GTK 4 client";
    homepage = "https://github.com/destructatron/wayclip";
    license = lib.licenses.mit;
    mainProgram = "wayclip";
    platforms = lib.platforms.linux;
  };
}
