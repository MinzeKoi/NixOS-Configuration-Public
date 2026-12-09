#!/usr/bin/env bash
set -euo pipefail

# ====== 仅更新常规输入，保留 Surface 内核输入锁定 ======
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
exec nix flake update \
	nixpkgs home-manager nur nixos-hardware \
	codex-desktop-linux "$@"
