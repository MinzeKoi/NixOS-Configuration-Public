# Firefox：浏览器

提供日常网页浏览，并声明语言包、书签、设置和扩展。

适用设备：三台设备。

在三台设备上都可按 `Mod+Shift+F3` 启动 Firefox。Home Manager 管理中英文语言包、Vimium C、Violentmonkey 和 uBlock Origin，并将 HTML、XHTML 和 HTTP、HTTPS 链接默认交给 Firefox。

Firefox 启用 VA-API 视频硬解和桌面 Portal 文件选择器。视频可打开独立的画中画窗口，Niri 已有匹配中英文窗口标题的规则。浏览器策略禁用遥测、Firefox 实验、Pocket 和新标签页的推荐文章与赞助内容。`surface-1` 额外启用 `auto-tab-discard` 扩展，禁用硬件不支持的 AV1 解码（`media.av1.enabled = false`，配合系统 `LIBVA_DRIVER_NAME=iHD` 走 VA-API 硬解），并开启低内存标签卸载与 60 秒会话保存间隔，以降低 8 GB 内存机器的持续耗电。

右侧栏提供打开的标签页、书签和历史记录。Home Manager 管理搜索引擎，并在应用配置时覆盖本地搜索设置。地址栏默认用 Bing 搜索，输入 `@np` 加空格可搜索 Nix 软件包。

配置显式使用 ~/.config/mozilla/firefox，旧 ~/.mozilla/firefox 的数据已迁移。profiles.ini、user.js、扩展和书签都跟随 configPath；以后改变路径需要同步迁移真实数据，避免 mv 把源目录嵌进已有目标目录。

Violentmonkey 脚本数据仍需手动导入，备份位于功能目录 extensions。不要将扩展安装与扩展内部数据同步混为一谈。

## 配置位置

- [modules/apps/firefox/firefox.home.nix](../../modules/apps/firefox/firefox.home.nix)
- [modules/apps/firefox/settings.nix](../../modules/apps/firefox/settings.nix)
- [modules/apps/firefox/bookmarks.nix](../../modules/apps/firefox/bookmarks.nix)
- [modules/apps/firefox/extensions/](../../modules/apps/firefox/extensions/)
- [hosts/surface-1/home.nix](../../hosts/surface-1/home.nix)

[返回功能目录](_MOC_.md)
