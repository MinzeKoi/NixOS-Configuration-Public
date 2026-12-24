# 本地模型聊天

台式机 `desktop-1` 上的 llama.cpp 用 CPU 和 AMD Vulkan 共同运行 OmniDimen-e-27B 的 Q4_K_M 版本。SillyTavern 通过本机 `127.0.0.1:8088/v1` 调用模型。llama.cpp 保留 GGUF 自带的聊天模板，使用 Q8 KV 缓存，单次处理一个生成请求。推理服务与 SillyTavern 的初始配置都将上下文上限设为 8192 token，以减少 KV 缓存的显存占用。连续对话会复用相同的前缀。

台式机当前暂停启用本地模型聊天。恢复前先按本文准备 GGUF 权重，再在 `hosts/desktop-1/configuration.nix` 中取消注释 `qwen-roleplay.nixos.nix` 的导入并应用配置。以下用法适用于服务启用后。

## 打开网页

在台式机上，在浏览器打开 `http://127.0.0.1:8876/`。

在手机或其他电脑上连入同一 Tailscale 网络，从「电脑首页」打开模型聊天，也可直接访问台式机的 Tailscale 主机名和端口 `8876`。完整私网地址见 `journalctl -u qwen-roleplay-serve -b`。

Tailscale 进入 `Running` 后才会发布聊天入口。停止 SillyTavern 时，服务会同步撤回 `8876` 的转发；重新启动 SillyTavern 后会重新发布。

SillyTavern 的设置、角色和聊天文件保存在台式机的 `/var/lib/SillyTavern/data`。同一 Tailnet 中获准访问该端口的设备使用同一本地账户，可看到同一份聊天记录。

## 模型设置与思考

SillyTavern 使用 **Chat Completion → Custom（OpenAI-compatible）**。地址为 `http://127.0.0.1:8088/v1`，模型为 `OmniDimen-e-27B`。模型空闲 90 秒时会释放显存。

如果已有聊天补全预设将 **Context Size** 改成了其他值，请在该预设中设回 8192。服务只在首次启动时写入 SillyTavern 的默认设置。

服务默认开启思考。推理和正文共用最大回复长度，建议先留出 2048 token 的回复预算。服务端采样默认值为 `temperature=1.0`、`top_k=20`、`top_p=0.95`。采样可通过聊天补全预设设置，或在 **Additional Parameters → Exclude Body Parameters** 中填入 `[temperature, top_k, top_p]`，交给推理服务。

## 管理服务

llama.cpp 使用较低的 CPU 和磁盘调度优先级。服务以只读方式访问模型目录，写入由 systemd 管理的状态和缓存目录，并通过 `render` 组访问 GPU。

```bash
systemctl status llama-cpp sillytavern qwen-roleplay-serve
sudo systemctl restart llama-cpp
sudo systemctl restart sillytavern
sudo systemctl stop qwen-roleplay-serve
sudo systemctl start qwen-roleplay-serve
journalctl -u llama-cpp -u sillytavern -u qwen-roleplay-serve -b
```

## 恢复模型和聊天

重装时恢复 `/var/lib/SillyTavern/data`。没有旧数据时，在 SillyTavern 新建一个名称为 `Qwen` 的空角色，描述、个性和开场白都留空。服务面板首页使用台式机本地的 `~/.local/share/user-service-home/index.html`。

将模型下载到 `/var/lib/qwen-roleplay-models`，保留原文件名，让系统服务可读。用 `sha256sum` 核对后重启 `llama-cpp.service`，再在 SillyTavern 重新连接。服务从 [NixOS 模块](../../modules/apps/qwen-roleplay.nixos.nix) 读取模型设置，启动前确认权重文件存在。

- [OmniDimen-e-Q4_K_M.gguf](https://huggingface.co/OmniDimen/OmniDimen-e-GGUF/blob/c8abd63590493bb514a1ba026d5c5d62e267de5d/OmniDimen-e-Q4_K_M.gguf) · 16.55 GB

```text
8b86b31b860a00a696bf17f8df9be04fc25c3d1101c36a61b98446ec91b2bbbb  OmniDimen-e-Q4_K_M.gguf
```

[返回功能目录](_MOC_.md)
