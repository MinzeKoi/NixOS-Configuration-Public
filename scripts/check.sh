#!/usr/bin/env bash
set -euo pipefail

# ====== 仓库统一质量门禁入口 ======
# 用法：
#   ./scripts/check.sh --staged   # pre-commit：快速静态检查 + 暂存区红线（数秒级）
#   ./scripts/check.sh --push     # pre-push：静态检查 + 按改动增量并行 Nix eval 与 Niri 校验（NIX_CHECK_FULL=1 强制全量）
#   ./scripts/check.sh --all      # 完整验证（全量并行 Nix eval + Niri 校验）
#   ./scripts/check.sh --static   # 仅跑全部静态检查（不触发 Nix 跨机求值）

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

MODE="${1:---all}"
case "$MODE" in
  --staged|--static|--push|--all) ;;
  *)
    echo "用法：$0 [--staged|--static|--push|--all]" >&2
    exit 2
    ;;
esac

# 若工具不在当前 PATH，自动借用 flake devShell 中的固定版本工具链。
REQUIRED_TOOLS=(nixfmt statix deadnix shellcheck ruff gitleaks jq yq fish python3)
missing=()
for tool in "${REQUIRED_TOOLS[@]}"; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if (( ${#missing[@]} > 0 )); then
  if [[ -z "${NIXOS_CONFIG_CHECK_IN_SHELL:-}" ]] && command -v nix >/dev/null 2>&1; then
    exec env NIXOS_CONFIG_CHECK_IN_SHELL=1 \
      nix develop --no-write-lock-file .#default --command \
      bash "$0" "$MODE"
  fi
  echo "缺少静态检查依赖工具：${missing[*]}" >&2
  echo "提示：请安装缺失工具，或在可用 Nix 环境中执行 nix develop .#default。" >&2
  exit 127
fi

step() {
  printf '\n==> %s\n' "$1"
}

run_static_checks() {
  step "1/7 仓库架构约定与红线策略检查"
  if [[ "$MODE" == "--staged" ]]; then
    python3 scripts/policy-check.py --root "$ROOT_DIR" --staged
  else
    python3 scripts/policy-check.py --root "$ROOT_DIR"
  fi

  step "2/7 Nix 格式检查（nixfmt）"
  if ! find . -name '*.nix' \
    -not -path './.git/*' \
    -not -name 'hardware-configuration.nix' \
    -not -path './modules/hardware/surface-kernel/6.19/patches.nix' \
    -not -path './modules/hardware/surface-kernel/linux-package.nix' \
    -print0 | xargs -0 nixfmt --check; then
    echo "修复提示：运行 nix fmt 或 nixfmt <文件> 统一格式化后重新暂存。" >&2
    exit 1
  fi

  step "3/7 Nix 静态分析（statix + deadnix）"
  statix check .
  deadnix --fail \
    --exclude \
      hosts/desktop-1/hardware-configuration.nix \
      hosts/laptop-1/hardware-configuration.nix \
      hosts/surface-1/hardware-configuration.nix \
      modules/hardware/surface-kernel/6.19/patches.nix \
      modules/hardware/surface-kernel/linux-package.nix \
    -- .

  step "4/7 Shell 脚本语法与 ShellCheck"
  mapfile -t sh_files < <(
    {
      find .githooks -maxdepth 1 -type f 2>/dev/null || true
      find scripts hosts modules -name '*.sh'
    } | sort
  )
  for f in "${sh_files[@]}"; do
    bash -n "$f"
  done
  shellcheck -s bash -S warning "${sh_files[@]}"

  step "5/7 Python 静态检查（ruff）"
  ruff check --no-cache --config ruff.toml modules/ hosts/ scripts/

  step "6/7 JSON / YAML / Fish 配置语法校验"
  while IFS= read -r f; do
    if ! jq empty "$f"; then
      echo "JSON 语法校验失败：$f" >&2
      exit 1
    fi
  done < <(find modules hosts scripts -name '*.json' | sort)
  while IFS= read -r f; do
    if ! yq eval '.' "$f" >/dev/null; then
      echo "YAML 语法校验失败：$f" >&2
      exit 1
    fi
  done < <(find modules hosts scripts .github -type f \( -name '*.yaml' -o -name '*.yml' \) 2>/dev/null | sort)
  while IFS= read -r f; do
    if ! fish -n "$f"; then
      echo "Fish 语法校验失败：$f" >&2
      exit 1
    fi
  done < <(find modules hosts scripts -name '*.fish' | sort)

  step "7/7 密钥泄漏扫描（gitleaks）"
  gitleaks detect --no-git --config .gitleaks.toml --source .
}

total_mem_mib() {
  local mem_kb=0
  if [[ -r /proc/meminfo ]]; then
    mem_kb=$(awk '/^MemTotal:/ { print $2; exit }' /proc/meminfo)
  fi
  if [[ "$mem_kb" =~ ^[0-9]+$ ]] && (( mem_kb > 0 )); then
    echo $(( mem_kb / 1024 ))
  else
    echo 0
  fi
}

default_nix_jobs() {
  local mem_mib cpus=4
  mem_mib=$(total_mem_mib)
  # 低内存设备（<= 12 GiB）默认单并发，避免多进程 Nix 求值触发 Swap 抖动导致桌面卡顿。
  if (( mem_mib > 0 && mem_mib <= 12288 )); then
    echo 1
    return
  fi
  if command -v nproc >/dev/null 2>&1; then
    cpus=$(nproc)
  fi
  if (( cpus > 4 )); then
    echo 4
  elif (( cpus < 1 )); then
    echo 1
  else
    echo "$cpus"
  fi
}

default_nix_gc_heap() {
  local mem_mib
  mem_mib=$(total_mem_mib)
  if (( mem_mib > 0 && mem_mib <= 12288 )); then
    echo "256M"
  else
    echo "1G"
  fi
}

run_nix_task_worker() {
  local label="$1"
  local kind="$2"
  local attr="$3"
  local log_file="$4"
  local rc_file="$5"
  local start_ts end_ts elapsed
  local rc=0
  local gc_heap="${NIX_GC_INITIAL_HEAP_SIZE:-$(default_nix_gc_heap)}"
  local -a cmd=()
  start_ts=$(date +%s)

  if command -v nice >/dev/null 2>&1; then
    cmd+=(nice -n 15)
  fi
  if command -v ionice >/dev/null 2>&1 && ionice -c 3 true >/dev/null 2>&1; then
    cmd+=(ionice -c 3)
  fi

  if [[ "$kind" == "eval" ]]; then
    cmd+=(nix eval --raw --no-write-lock-file --option substitute false "$attr")
  else
    cmd+=(nix build --no-link --no-write-lock-file --option substitute false "$attr")
  fi

  GC_INITIAL_HEAP_SIZE="$gc_heap" "${cmd[@]}" >"$log_file" 2>&1 || rc=$?

  end_ts=$(date +%s)
  elapsed=$(( end_ts - start_ts ))
  printf '%s\n' "$rc" >"$rc_file"

  if (( rc == 0 )); then
    printf '  [OK]   %-32s (%ss)\n' "$label" "$elapsed"
  else
    printf '  [FAIL] %-32s (%ss)\n' "$label" "$elapsed" >&2
  fi
  return "$rc"
}

CURRENT_PARALLEL_TMP_DIR=""

cleanup_parallel_tasks() {
  local pids
  pids=$(jobs -p 2>/dev/null || true)
  if [[ -n "$pids" ]]; then
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null || true
    wait 2>/dev/null || true
  fi
  if [[ -n "${CURRENT_PARALLEL_TMP_DIR:-}" && -d "$CURRENT_PARALLEL_TMP_DIR" ]]; then
    rm -rf "$CURRENT_PARALLEL_TMP_DIR"
    CURRENT_PARALLEL_TMP_DIR=""
  fi
}

run_parallel_nix_tasks() {
  local max_jobs
  max_jobs="${NIX_CHECK_JOBS:-$(default_nix_jobs)}"
  local tmp_dir
  tmp_dir=$(mktemp -d)
  CURRENT_PARALLEL_TMP_DIR="$tmp_dir"
  trap 'cleanup_parallel_tasks' EXIT INT TERM

  local -a labels=()
  local -a logs=()
  local -a rc_files=()
  local active=0
  local failed=0
  local idx=0

  local spec label kind attr log_file rc_file
  for spec in "$@"; do
    IFS='|' read -r label kind attr <<<"$spec"
    log_file="$tmp_dir/${idx}.log"
    rc_file="$tmp_dir/${idx}.rc"
    idx=$(( idx + 1 ))

    run_nix_task_worker "$label" "$kind" "$attr" "$log_file" "$rc_file" &
    labels+=("$label")
    logs+=("$log_file")
    rc_files+=("$rc_file")
    active=$(( active + 1 ))

    if (( active >= max_jobs )); then
      wait -n || true
      active=$(( active - 1 ))
    fi
  done

  wait || true

  local i task_rc
  for i in "${!labels[@]}"; do
    task_rc=1
    if [[ -f "${rc_files[$i]}" ]]; then
      task_rc=$(<"${rc_files[$i]}")
    fi
    if (( task_rc != 0 )); then
      failed=1
      printf '\n--- 失败任务日志：%s ---\n' "${labels[$i]}" >&2
      cat "${logs[$i]}" >&2
    fi
  done

  trap - EXIT INT TERM
  rm -rf "$tmp_dir"
  CURRENT_PARALLEL_TMP_DIR=""
  return "$failed"
}

detect_push_changed_files() {
  local base=""
  if base=$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null); then
    :
  elif git rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
    base="origin/main"
  else
    return 1
  fi

  {
    git diff --name-only "$base"
    git ls-files --others --exclude-standard
  } | sort -u
}

run_nix_cross_host_checks() {
  local -a all_hosts=(desktop-1 laptop-1 surface-1)
  local -A need_nixos=()
  local -A need_home=()
  local -A need_niri=()
  local need_minimal=0
  local need_invariants=0
  local need_full=0
  local host=""
  local scope_desc="全量（3 台设备 + minimal-installation + 跨机不变量 + Niri 校验）"

  if [[ "$MODE" == "--all" || "${NIX_CHECK_FULL:-0}" == "1" ]]; then
    need_full=1
  else
    local changed_output=""
    if ! changed_output=$(detect_push_changed_files); then
      need_full=1
      scope_desc="全量（未检测到远端对比基线，保守回退全量）"
    elif [[ -z "$changed_output" ]]; then
      step "跨机 Nix 求值与 Niri 校验（增量模式：无待推送改动，已跳过）"
      return 0
    else
      local -a changed_files=()
      mapfile -t changed_files <<<"$changed_output"
      local f
      for f in "${changed_files[@]}"; do
        [[ -n "$f" ]] || continue
        case "$f" in
          flake.nix|flake.lock|flake/*|modules/*)
            need_full=1
            break
            ;;
          hosts/minimal-installation/*)
            need_minimal=1
            need_invariants=1
            ;;
          hosts/desktop-1/home.nix|hosts/laptop-1/home.nix|hosts/surface-1/home.nix)
            host="${f#hosts/}"
            host="${host%%/*}"
            need_home["$host"]=1
            need_niri["$host"]=1
            need_invariants=1
            ;;
          hosts/desktop-1/*|hosts/laptop-1/*|hosts/surface-1/*)
            host="${f#hosts/}"
            host="${host%%/*}"
            need_nixos["$host"]=1
            need_home["$host"]=1
            need_niri["$host"]=1
            need_invariants=1
            ;;
          *.nix)
            need_full=1
            break
            ;;
          *)
            ;;
        esac
      done
      if (( need_full == 0 )); then
        scope_desc="按改动增量"
      else
        scope_desc="全量（涉及公共模块或 flake 入口）"
      fi
    fi
  fi

  if (( need_full == 1 )); then
    for host in "${all_hosts[@]}"; do
      need_nixos["$host"]=1
      need_home["$host"]=1
      need_niri["$host"]=1
    done
    need_minimal=1
    need_invariants=1
  fi

  local -a tasks=()
  if (( need_invariants == 1 )); then
    tasks+=("eval:invariants|eval|.#checks.x86_64-linux.eval-invariants.drvPath")
  fi
  for host in "${all_hosts[@]}"; do
    if [[ -n "${need_nixos[$host]:-}" ]]; then
      tasks+=("eval:nixos:${host}|eval|.#nixosConfigurations.${host}.config.system.build.toplevel.drvPath")
    fi
    if [[ -n "${need_home[$host]:-}" ]]; then
      tasks+=("eval:home:${host}|eval|.#homeConfigurations.${host}.activationPackage.drvPath")
    fi
    if [[ -n "${need_niri[$host]:-}" ]]; then
      tasks+=("build:niri-validate:${host}|build|.#checks.x86_64-linux.niri-validate-${host}")
    fi
  done
  if (( need_minimal == 1 )); then
    tasks+=("eval:nixos:minimal-installation|eval|.#checks.x86_64-linux.eval-minimal.drvPath")
  fi

  if (( ${#tasks[@]} == 0 )); then
    step "跨机 Nix 求值与 Niri 校验（增量模式：仅涉及非 Nix 文件，已跳过）"
    return 0
  fi

  local jobs gc_heap
  jobs="${NIX_CHECK_JOBS:-$(default_nix_jobs)}"
  gc_heap="${NIX_GC_INITIAL_HEAP_SIZE:-$(default_nix_gc_heap)}"
  step "跨机 Nix 并行求值与 Niri 校验（${scope_desc}，共 ${#tasks[@]} 项，并发 ${jobs}，初始堆 ${gc_heap}）"
  run_parallel_nix_tasks "${tasks[@]}"
}

run_static_checks

if [[ "$MODE" == "--push" || "$MODE" == "--all" ]]; then
  run_nix_cross_host_checks
fi

printf '\n全部检查通过（模式：%s）。\n' "$MODE"
