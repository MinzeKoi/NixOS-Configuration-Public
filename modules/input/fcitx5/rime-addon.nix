{ pkgs }:
let
  # 万象拼音语法模型（wanxiang-lts-zh-hans.gram，约 366 MB）由上游浮动 LTS
  # 标签原地覆盖发布，不再在 Nix 构建期 fetchurl，改为由 fcitx5.home.nix 提供的
  # `update-wanxiang-gram` 脚本与 wanxiang-gram-sync.timer 在运行期校验 GitHub
  # Release digest 后同步到 ~/.local/share/fcitx5/rime/。

  # 万象拼音 Pro（小鹤辅助码版）完整数据包
  # 上游只以 GitHub release zip 分发（nixpkgs 无此包，git 快照不含 Pro 文件），
  # 与语法模型同理固定 URL 版本 + hash；升级时修改版本号并重新执行
  # `nix store prefetch-file --hash-type sha256 <新 URL>` 取 SRI hash 替换。
  # 下载同样走加速镜像 urls 列表（见上方语法模型注释）。
  wanxiangProZip = pkgs.fetchurl {
    urls = [
      "https://ghfast.top/https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
      "https://gh.ddlc.top/https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
      "https://github.com/amzxyz/rime-wanxiang/releases/download/v18.0.8/rime-wanxiang-flypy-fuzhu.zip"
    ];
    sha256 = "sha256-p3wHhmWneOQW+fLV8MognsFAtZwJtIrpjQc6rvIpxoc=";
  };

  # zip 顶层即 rime 数据文件（无包装目录），直接解压到 share/rime-data
  wanxiangProPkg =
    pkgs.runCommand "rime-wanxiang-pro-18.0.8" { nativeBuildInputs = [ pkgs.unzip ]; }
      ''
        		mkdir -p $out/share/rime-data
        		unzip -q ${wanxiangProZip} -d $out/share/rime-data
        	'';
in
# 注意：rimeDataPkgs 注入顺序即文件优先级（lndir 先到先得），
# Pro 包必须排在 rime-data 前，确保万象自带的 default.yaml、opencc
# 等同名配置优先于 rime-data 的基础版生效。
pkgs.fcitx5-rime.override {
  rimeDataPkgs = [
    wanxiangProPkg
    pkgs.rime-data
  ];
}
