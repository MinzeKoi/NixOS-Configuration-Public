# Fcitx5、Rime、万象 Pro 与墨奇音形

Fcitx5 是输入法框架，Rime 是输入引擎，中文输入方案有墨奇音形和万象 Pro。

desktop-1、laptop-1 和 surface-1 都将墨奇音形的小鹤双拼 + 墨奇辅助码列为首选方案，保留万象 Pro 和原用户词库。在中文输入状态按 Ctrl + 反引号（键盘左上角）打开方案菜单，选择要用的方案。

候选列表和菜单使用 MiSans 10 号，托盘文字使用同字体的粗体；保留 Wayland 分数缩放与设备指定的 XWayland DPI。

Fcitx5 与 Rime 默认每页显示 6 个候选。按 Page Up 或 Page Down 翻页，按 ↑ 或 ↓ 逐项选择。墨奇和万象仍支持用 `-` 和 `=` 翻页。Rime 在支持预编辑的应用内显示正在输入的拼写，切换输入法时清除未确认的内容。

Home Manager 仅在 `~/.config/fcitx5/profile` 缺失时初始化输入法列表，加入美式键盘和 Rime，并将 Rime 设为该组的默认输入法。已有的 profile 由用户继续管理。

万象方案使用万象 Pro v18.0.8、小鹤双拼与直接辅助码；主方案 wanxiang_pro，custom 文件名必须与主方案对应。运行时 `/zjf` 切直接辅助，`/jjf` 切间接辅助。旧 Base 词库 wanxiang.userdb 保留但不自动迁移。

系统模块下载 Pro release zip 与约 420MB 语法模型，用固定 URL/hash 声明。rimeDataPkgs 必须保持 `[ wanxiangProPkg rime-data wanxiangGramPkg ]`：lndir 合并先到先得，Pro 在前才能保留其 default.yaml 和 opencc 等文件。只把数据包放进 fcitx5.addons 不会注入 Rime 的编译期数据目录，必须 override fcitx5-rime 的 rimeDataPkgs。

墨奇的数据单独由 Home Manager 部署。固定上游提交和内容哈希，预设和表情映射使用墨奇自己的文件，万象继续使用共享目录的原配置。墨奇顶屏版只作为简码回显依赖编译，不加入方案菜单。墨奇小鹤版和顶屏版都声明了日语 `jp_sela` 与仓颉 `cangjie5` 依赖。日语词典随墨奇部署，仓颉由系统共享的 `rime-data` 提供。

Home Manager 激活时分别检查 Rime 数据包的 store 路径和受管 YAML 的内容摘要。系统共享数据或墨奇数据包变化时，清理 `build/` 顶层的 `*.yaml` 和 `*.bin`。启用两级签名后的首次激活也执行这一清理。仅修改受管 YAML 时，清理 `*.yaml` 和拼写索引 `*.prism.bin`，保留二进制词表、反查缓存和用户词库。

清理后，激活钩子通过 D-Bus 请求正在运行的 Fcitx5 热部署 Rime。会话不可用或请求失败时，Rime 可在下次启动时根据用户数据目录的新修改时间重建。Dry run 不写入文件，也不发送部署请求。

Surface 设备入口指定 XWayland DPI 240，模块生成 Xresources 与 xrdb 会话服务。系统设置 Qt、SDL 和 XIM 输入变量，覆盖 WPS 等通过 systemd 或 D-Bus 启动的 XWayland 应用。原生 Wayland 应用使用 text-input 协议。

升级 Pro 时同步版本 URL 与 SRI hash；LTS 文件可能被上游覆盖，hash 不匹配时先确认新文件。大文件使用多个第三方加速镜像并保留 GitHub 兜底，镜像失效时需要更换可用源或手动续传并核对文件，不取消固定 hash。

## 配置位置

- [modules/input/fcitx5/fcitx5.nixos.nix](../../modules/input/fcitx5/fcitx5.nixos.nix)
- [modules/input/fcitx5/fcitx5.home.nix](../../modules/input/fcitx5/fcitx5.home.nix)
- [modules/input/fcitx5/moqi-data.nix](../../modules/input/fcitx5/moqi-data.nix)
- [modules/input/fcitx5/default.custom.yaml](../../modules/input/fcitx5/default.custom.yaml)
- [modules/input/fcitx5/wanxiang_pro.custom.yaml](../../modules/input/fcitx5/wanxiang_pro.custom.yaml)
- [hosts/surface-1/home.nix](../../hosts/surface-1/home.nix)

[返回功能目录](_MOC_.md)
