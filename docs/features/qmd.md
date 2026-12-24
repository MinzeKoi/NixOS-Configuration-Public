# QMD：本地知识库检索

QMD 为 Obsidian 笔记等本地 Markdown 文件建立索引，结合关键词和语义搜索查找相关内容。三台设备都通过 Home Manager 的 `programs.mcp` 注册同一个 `qmd mcp` 入口，Zed、Codex CLI 和 OpenCode 从该入口读取本机索引。

| 设备 | 定时增量索引 |
| --- | --- |
| 台式机 | 每 30 分钟更新一次 |
| 笔记本 | 每 30 分钟触发一次，仅接通交流电源时更新 |
| Surface | 关闭定时更新，可手动更新和查询 |

启用定时更新的设备会在触发后随机延迟最多 2 分钟，错过的任务不补跑。尚未添加集合时，任务会安静退出。添加集合后，任务依次运行 `qmd update` 和 `qmd embed`。

QMD 来自 [Numtide 的 llm-agents.nix](https://github.com/numtide/llm-agents.nix)。该输入沿用自己的 Nixpkgs 锁定版本，让 Nix 可以复用 `https://cache.numtide.com` 中的上游构建结果。

## 首次初始化

在每台需要检索笔记的设备上运行以下命令。如果笔记目录不同，换成该设备上的实际路径。

```sh
qmd collection add /home/user/Documents/obsidian --name obsidian
qmd context add qmd://obsidian "个人 Obsidian 笔记"
qmd update
qmd embed
```

`qmd collection list` 会列出 `obsidian` 集合。首次运行 `qmd embed` 时，QMD 可能需要下载本地向量模型。

## 配置位置

- [QMD 与 MCP 模块](../../modules/development/qmd.home.nix)
- [Nix 输入与缓存](nix.md)
- [QMD 上游用法](https://github.com/tobi/qmd#quick-start)

[返回功能目录](_MOC_.md)
