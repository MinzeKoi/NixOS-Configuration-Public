_final: prev: {
  niri = prev.niri.overrideAttrs (old: {
    # 回移 niri #4711 和随后停稳坐标的修正，供壁纸检测工作区横移。
    # nixpkgs 的 niri 自带停稳坐标后，只移除坐标回移补丁。
    patches = (old.patches or [ ]) ++ [
      ./scrolling-tile-ipc-position.patch
      ./scrolling-layout-progress.patch
    ];
  });
}
