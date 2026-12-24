# DeepTutor

> 当前 `desktop-1` 已暂停启用 DeepTutor 与本机 Ollama，并已清理容器、镜像、数据卷、MinerU 运行环境与 Ollama 模型。本页与对应 NixOS 模块保留作日后重新启用和配置参考；恢复时在 [台式机系统入口](../../hosts/desktop-1/configuration.nix) 取消注释对应模块，重建系统后按本页步骤重建 MinerU 环境并拉取 Ollama 模型即可。

`desktop-1` 启用后用 Docker 运行 DeepTutor，开机自动启动。网页入口绑定到 `127.0.0.1:3782`，Docker 卷 `deeptutor-data` 保存模型设置、知识库和工作区。通过网页设置接入模型，API 密钥保存在数据卷里。

容器的内存上限为 8 GiB，进程和线程合计最多 512 个。容器内的进程不能通过执行程序获得新权限。主机上的 MinerU 和 Ollama 独立运行。

## 打开网页

- 在台式机上打开 `http://127.0.0.1:3782`。
- 在手机上连接同一个 Tailscale 网络，再打开 `http://<台式机域名>:3782/`。台式机需要开机且处于唤醒状态。用 `sudo tailscale serve status` 查看完整的 `.ts.net` 地址。

## Tailscale 入口

`deeptutor-serve.service` 在 DeepTutor 和 `tailscaled.service` 启动后运行。它将私网 HTTP 的 `3782` 端口下的 `/` 转发到 `http://127.0.0.1:3782`。停止容器服务或 Tailscale 守护进程时，前台 Serve 会话结束，映射随之撤回。浏览器会把页面识别为 HTTP，设备间的传输由 Tailscale 加密。查看入口日志时运行 `journalctl -u deeptutor-serve.service`。

如果以前用 `--bg` 手动创建过这个入口，首次部署前运行一次 `sudo tailscale serve --http=3782 --set-path=/ off`，释放旧映射占用的端口。之后由 systemd 管理该入口。

## 上传原始 PDF 和 PPTX

在 DeepTutor 的文档解析设置中选择 **MinerU** 和**本地模式**，把本地命令路径设为 `/usr/local/bin/mineru`，并开启**允许本地模型下载**。这个开关让 DeepTutor 把模型准备交给主机。直接在知识库上传 PDF 或 PPTX。PDF 使用 MinerU Basic，可在 RX 7650 GRE 上通过 Vulkan 加速。PPTX 使用 Flash。

容器通过 `/run/deeptutor-mineru/parse.sock` 把文件交给主机。主机一次解析一份文件，返回 Markdown、页码、图片和图题。知识库能否检索图片取决于独立的 Embedding 与图片描述配置。查看主机解析日志时运行 `journalctl -u deeptutor-mineru.service`。

MinerU 完成请求后开始重新计时，连续空闲 5 分钟便退出。下一次请求由 systemd 的套接字重新启动服务。解析超时或失败时，主机日志会记录异常堆栈。

目标目录已存在时，客户端会在上传前报错。解压结果时，客户端按实际读出的字节累计，超过 512 MiB 立即终止并清理临时目录。

重新安装主机时，先为 `user` 创建仅本人可读写的 `/var/lib/deeptutor-mineru`，再用 Nix 提供的 Python 3.12 和 uv 创建 `/var/lib/deeptutor-mineru/runtime/.venv`。用 `readlink -f` 得到 Python 的 `/nix/store` 路径，传给 `uv venv --python`。主机服务无法访问用户家目录里的符号链接。用 [锁定的 Python 依赖](../../modules/apps/deeptutor-mineru/requirements.txt) 安装环境。模型保存在 `/var/lib/deeptutor-mineru/state`，缺少模型时从公开模型仓库下载。

回退时先恢复原来的 DeepTutor 容器配置，再在文档解析设置清空本地命令路径并把下载开关恢复到接入前的值。保留 Docker 卷 `deeptutor-data`。

## 使用本机 Embedding

台式机开机启动 Vulkan 版 Ollama。Ollama 监听 `127.0.0.1:11434`。DeepTutor 通过专用 Docker 网桥调用它。

容器启动时，入网服务会检查容器是否已获得预期地址，并短暂重试尚未就绪的入网操作。Ollama 启用 Flash Attention，每次最多保留一个模型。模型空闲 60 秒后卸载，把显存让给本地 27B 聊天模型。

在 DeepTutor 的 Embedding 设置中选择 **Ollama**，模型填 `qwen3-embedding:0.6b`，完整地址填 `http://172.29.253.1:11434/api/embed`，维度填 `1024`，API Key 留空。先运行连接测试，再应用设置。已有知识库切换模型需要重建向量索引。

模型保存在 `/var/lib/ollama/models`。重新安装时需要恢复模型目录，或运行 `ollama pull qwen3-embedding:0.6b`。查看服务日志时运行 `journalctl -u ollama.service -u deeptutor-ollama-network.service -u deeptutor-ollama-proxy.service`。

## 配置位置

- [DeepTutor 的 NixOS 模块](../../modules/apps/deeptutor.nixos.nix)
- [本机 Embedding 的 NixOS 模块](../../modules/apps/deeptutor-ollama.nixos.nix)
- [台式机系统入口](../../hosts/desktop-1/configuration.nix)
- [DeepTutor 官方 Docker 文档](https://docs.deeptutor.info/get-started/docker/)
- [返回功能目录](_MOC_.md)
