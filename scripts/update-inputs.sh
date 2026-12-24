#!/usr/bin/env bash
set -euo pipefail

# ====== 动态更新除独立锁定项外的全部顶层 flake 输入 ======
# 新增常规输入会自动纳入更新；仅需冻结或单独更新的输入列入 excluded_inputs。
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

excluded_inputs=(
	nixpkgs-kernel
	wallpaper
)

jq_exclude=$(printf '%s\n' "${excluded_inputs[@]}" | jq -R . | jq -s .)
mapfile -t inputs < <(
	jq -r --argjson exclude "$jq_exclude" \
		'.nodes.root.inputs | keys[] | select(. as $k | $exclude | index($k) | not)' \
		flake.lock
)

if (( ${#inputs[@]} == 0 )); then
	echo "未在 flake.lock 中找到可更新的输入。" >&2
	exit 1
fi

printf '更新以下 flake 输入：%s\n' "${inputs[*]}"
exec nix flake update "${inputs[@]}" "$@"
