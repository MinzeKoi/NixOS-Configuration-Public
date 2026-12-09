#!/usr/bin/env bash
set -euo pipefail

# 使用 Niri 原生交互截图；保存路径由 niri 配置控制，同时复制到剪贴板。
exec niri msg action screenshot
