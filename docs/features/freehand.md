# Freehand：终端编程助手

三台设备通过 Home Manager 打包安装 [microsoft/FreeHand](https://github.com/microsoft/FreeHand)（PyPI `freehand-ai`）的 CLI 与 Web 界面。

## 日常使用

- 应用启动器：在 Noctalia 启动器搜索 **Freehand**，通过 `freehand-web` 复用或拉起后台 `freehand web --background` 服务并在默认浏览器中打开（无活动页面且无任务运行 10 分钟后后台服务自动退出）。
- 登录账号或 API Key：`freehand login`（支持 ChatGPT、OpenAI、Anthropic 等）
- 在项目目录启动交互会话：`freehand`（`freehand -c` 继续上次会话）
- 启动浏览器 Web 界面：`freehand web`
- 无头模式执行单次任务：`freehand -p "任务描述"`

Freehand 默认不提供沙箱，模型执行的 `bash` 命令直接继承当前用户权限；处理不可信代码时建议在容器或虚拟机内运行。

## 打包说明

- 上游尚未进入当前锁定的 Nixpkgs 与 `llm-agents.nix`，模块直接从 PyPI 源码包（`freehand_ai`）构建。
- 上游显式要求 `anthropic>=1.13,<2`（SDK 2.x 改变了 API Key 认证行为），而当前 Nixpkgs 提供的是 `anthropic 2.x`，因此模块内局部覆写 `anthropic 1.17.0` 专供 Freehand 使用，不影响其他 Python 软件包。
- 模块内对 `src/freehand/daemon.py` 做了路径修补，使 `freehand web --background` 直接调用当前构建的 `$out/bin/freehand` 拉起后台服务，避免 Nix Python 包装器下子进程找不到 `freehand` 模块。

## 配置位置

- [Freehand 模块](../../modules/development/freehand.home.nix)

[返回功能目录](_MOC_.md)
