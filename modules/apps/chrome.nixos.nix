{ pkgs, ... }:
let
  firefoxBookmarks =
    (import ./firefox/bookmarks.nix { }).programs.firefox.profiles.default.bookmarks.settings;
  toolbarEntry = builtins.head firefoxBookmarks;

  convertBookmark =
    item:
    if item ? bookmarks then
      {
        inherit (item) name;
        children = convertList item.bookmarks;
      }
    else
      {
        inherit (item) name;
        url = if item.url == "about:config" then "chrome://flags" else item.url;
      };

  convertList = items: map convertBookmark (builtins.filter builtins.isAttrs items);

  # ====== OpenBlocks UI 离线 CRX3 打包 ======
  # 上游未上架 Chrome Web Store，仅在 GitHub Release 提供 ZIP 包。
  # 使用固定种子派生的 ECDSA P-256 密钥在构建期确定性生成 CRX3 与 update.xml，
  # 避免向仓库提交私钥，同时保持扩展 ID 跨版本升级不变以保留站点设置。
  openblocksVersion = "0.2.3";
  openblocksExtId = "mdiedifdljcipjkcdfeacmijagfpamhk";
  openblocksZip = pkgs.fetchurl {
    url = "https://github.com/XiaoDuoYa/openblocks-ui/releases/download/v${openblocksVersion}/openblocks-ui-extension-${openblocksVersion}.zip";
    hash = "sha256-8qyJWi0LoDABxAsg17eKJG6x5f8p8WSfXrJ3ydH9HfE=";
  };
  openblocksPacker = pkgs.python3.withPackages (ps: [ ps.cryptography ]);
  openblocksCrx = pkgs.runCommand "openblocks-ui-crx-${openblocksVersion}" { } ''
    mkdir -p "$out"
    ${openblocksPacker}/bin/python3 - "${openblocksZip}" "${openblocksExtId}" "${openblocksVersion}" "$out" <<'EOF'
    import hashlib
    import pathlib
    import struct
    import sys
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import ec

    zip_path, expected_id, version, out_dir = sys.argv[1:5]

    def varint(n: int) -> bytes:
        out = bytearray()
        while True:
            b = n & 0x7F
            n >>= 7
            if n:
                out.append(b | 0x80)
            else:
                out.append(b)
                return bytes(out)

    def field_bytes(num: int, data: bytes) -> bytes:
        return varint((num << 3) | 2) + varint(len(data)) + data

    seed = hashlib.sha256(b"openblocks-ui-local-crx3-key-v1").digest()
    order = 0xFFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551
    priv_val = (int.from_bytes(seed, "big") % (order - 1)) + 1
    priv = ec.derive_private_key(priv_val, ec.SECP256R1())
    spki = priv.public_key().public_bytes(
        serialization.Encoding.DER,
        serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    crx_id_bytes = hashlib.sha256(spki).digest()[:16]
    ext_id = "".join(chr(ord("a") + int(c, 16)) for c in crx_id_bytes.hex())
    assert ext_id == expected_id, f"ext_id mismatch: {ext_id} != {expected_id}"

    zip_bytes = pathlib.Path(zip_path).read_bytes()
    signed_header_data = field_bytes(1, crx_id_bytes)
    to_sign = (
        b"CRX3 SignedData\x00"
        + struct.pack("<I", len(signed_header_data))
        + signed_header_data
        + zip_bytes
    )
    sig = priv.sign(to_sign, ec.ECDSA(hashes.SHA256()))
    proof = field_bytes(1, spki) + field_bytes(2, sig)
    header = field_bytes(3, proof) + field_bytes(10000, signed_header_data)
    for tok in (b"PK\x05\x06", b"PK\x06\x06", b"PK\x06\x07"):
        assert tok not in header, f"forbidden ZIP token {tok!r} in CRX header"

    out = pathlib.Path(out_dir)
    crx_path = out / "openblocks-ui.crx"
    crx_path.write_bytes(b"Cr24" + struct.pack("<II", 3, len(header)) + header + zip_bytes)
    (out / "update.xml").write_text(
        "<?xml version='1.0' encoding='UTF-8'?>\n"
        "<gupdate xmlns='http://www.google.com/update2/response' protocol='2.0'>\n"
        f"  <app appid='{ext_id}'>\n"
        f"    <updatecheck codebase='file://{crx_path}' version='{version}' />\n"
        "  </app>\n"
        "</gupdate>\n",
        encoding="utf-8",
    )
    EOF
  '';
in
{
  # ====== Google Chrome 声明式策略（扩展 / 书签 / 隐私） ======
  # Home Manager 的 programs.chromium 扩展选项对 google-chrome 不生效，
  # 因此通过系统级 /etc/opt/chrome/policies/managed/policies.json 统一管理。
  environment.etc."opt/chrome/policies/managed/policies.json".text = builtins.toJSON {
    # 隐私与界面习惯（对应原 Firefox 配置）
    MetricsReportingEnabled = false;
    FeedbackAllowed = false;
    BookmarkBarEnabled = true;
    ShowFullUrlsInAddressBar = true;

    # 声明式自动安装扩展（仅填 Chrome Web Store ID 时默认走官方商店更新源）
    ExtensionInstallForcelist = [
      "hfjbmagddngcpeloejdejnfgbamkjaeg" # Vimium C
      "jinjaccalgkegednnccohejagnlnfdag" # Violentmonkey
      "ddkjiahejlhfcafbddmgiahcphecmpfh" # uBlock Origin Lite
      "${openblocksExtId};file://${openblocksCrx}/update.xml" # OpenBlocks UI (v${openblocksVersion})
    ];

    # 直接复用 modules/apps/firefox/bookmarks.nix 作为单一书签源，自动转换为 Chrome ManagedBookmarks
    ManagedBookmarks = [
      { toplevel_name = toolbarEntry.name; }
    ]
    ++ convertList toolbarEntry.bookmarks;
  };
}
