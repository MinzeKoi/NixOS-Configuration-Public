# ====== 参数初始化（默认值由 Nix 模块 runtimeEnv 注入） ======
host_attr="$REBUILD_HOST_ATTR"
flake_path="$REBUILD_FLAKE_PATH"
remote_host="$REBUILD_REMOTE_HOST"
ssh_timeout="$REBUILD_SSH_TIMEOUT"
default_mode="${REBUILD_DEFAULT_MODE:-local}"
auto_tailscale="${REBUILD_AUTO_TAILSCALE:-false}"

mode=""
run_update=false
fallback_local=false
action=""
has_flake_arg=false
has_elevate_arg=false
passthrough_args=()

# ====== 帮助信息 ======
usage() {
	cat <<EOF
用法:
  rebuild [模式] [脚本选项] [动作] [nixos-rebuild 额外参数...]

模式（省略时进入交互选择）:
  -l, --local                 本机构建
  -r, --remote                远程构建（使用默认远程主机）
      --remote=<user@host>    远程构建并指定本次目标主机

脚本选项:
  -u, --update                构建前先执行 scripts/update-inputs.sh 更新常规 flake 输入
                              （保留冻结的 Surface 内核输入 nixpkgs-kernel）
  -H, --host <name>           覆盖 flake 输出名（当前默认: ${host_attr}）
  -F, --flake <path>          覆盖 flake 仓库路径（当前默认: ${flake_path}）
      --remote-host <target>  覆盖本次远程构建主机（当前默认: ${remote_host:-未配置}）
      --timeout <sec>         SSH 在线探测超时秒数（当前默认: ${ssh_timeout}）
      --fallback-local        远程主机不可用时自动回退到本机构建
  -h, --help                  显示此帮助

动作（可选，默认 switch）:
  switch | boot | test | build | dry-build | dry-run | dry-activate | home | ...

示例:
  rebuild                             # 交互选择本机或远程构建并 switch
  rebuild home                        # 交互选择本机或远程构建并切换 Home Manager
  rebuild boot --diff                 # 交互选择构建方式并执行 boot --diff
  rebuild --local test                # 跳过交互，本机构建并 test
  rebuild --remote                    # 跳过交互，远程构建后本机 switch
  rebuild --remote home               # 跳过交互，远程构建 Home Manager 后本机激活
  rebuild --remote --update boot      # 更新常规输入后远程构建并 boot
  rebuild --remote --update-input nixpkgs --diff
EOF
}

is_rebuild_action() {
	case "$1" in
		switch|boot|test|build|edit|repl|dry-build|dry-run|dry-activate|build-image|build-vm|build-vm-with-bootloader|list-generations|home)
			return 0
			;;
		*)
			return 1
			;;
	esac
}

needs_sudo_action() {
	case "$1" in
		switch|boot|test|dry-activate)
			return 0
			;;
		*)
			return 1
			;;
	esac
}

# ====== 解析命令行参数并分离透传参数 ======
# 识别 nixos-rebuild 需要消费额外参数值的选项，避免将其参数误判为动作名。
expect_extra_values=0
after_double_dash=false

while (( $# > 0 )); do
	arg="$1"
	shift

	if [[ "$after_double_dash" == true ]]; then
		passthrough_args+=("$arg")
		continue
	fi

	if (( expect_extra_values > 0 )); then
		passthrough_args+=("$arg")
		expect_extra_values=$((expect_extra_values - 1))
		continue
	fi

	case "$arg" in
		-h|--help)
			usage
			exit 0
			;;
		-l|--local)
			mode="local"
			;;
		-r|--remote)
			mode="remote"
			;;
		--remote=*)
			mode="remote"
			remote_host="${arg#--remote=}"
			;;
		--remote-host)
			if (( $# == 0 )); then
				printf '错误：--remote-host 需要指定目标主机（例如 user@100.x.y.z）。\n' >&2
				exit 2
			fi
			remote_host="$1"
			shift
			;;
		--remote-host=*)
			remote_host="${arg#--remote-host=}"
			;;
		-u|--update)
			run_update=true
			;;
		-H|--host)
			if (( $# == 0 )); then
				printf '错误：%s 需要指定配置名（如 desktop-1 / laptop-1 / surface-1）。\n' "$arg" >&2
				exit 2
			fi
			host_attr="$1"
			shift
			;;
		--host=*)
			host_attr="${arg#--host=}"
			;;
		--timeout)
			if (( $# == 0 )); then
				printf '错误：--timeout 需要指定正整数秒数。\n' >&2
				exit 2
			fi
			ssh_timeout="$1"
			shift
			;;
		--timeout=*)
			ssh_timeout="${arg#--timeout=}"
			;;
		--fallback-local)
			fallback_local=true
			;;
		-F|--flake)
			if (( $# == 0 )); then
				printf '错误：%s 需要指定 flake 路径。\n' "$arg" >&2
				exit 2
			fi
			if [[ "$1" == *"#"* ]]; then
				has_flake_arg=true
				passthrough_args+=("$arg" "$1")
			else
				flake_path="$1"
			fi
			shift
			;;
		--flake=*)
			val="${arg#--flake=}"
			if [[ "$val" == *"#"* ]]; then
				has_flake_arg=true
				passthrough_args+=("$arg")
			else
				flake_path="$val"
			fi
			;;
		--)
			after_double_dash=true
			;;
		--sudo|--ask-sudo-password|-S|--ask-elevate-password|--use-remote-sudo|--elevate=*)
			has_elevate_arg=true
			passthrough_args+=("$arg")
			;;
		--elevate)
			has_elevate_arg=true
			passthrough_args+=("$arg")
			expect_extra_values=1
			;;
		--option|--override-input)
			passthrough_args+=("$arg")
			expect_extra_values=2
			;;
		--max-jobs|-j|--cores|--log-format|--builders|--include|-I|--update-input|--file|-f|--attr|-A|--profile-name|-p|--specialisation|-c|--store-path|--build-host|--target-host|--image-variant)
			passthrough_args+=("$arg")
			expect_extra_values=1
			;;
		*)
			if [[ -z "$action" ]] && is_rebuild_action "$arg"; then
				action="$arg"
			else
				passthrough_args+=("$arg")
			fi
			;;
	esac
done

if [[ -z "$action" ]]; then
	action="switch"
fi

if ! [[ "$ssh_timeout" =~ ^[1-9][0-9]*$ ]]; then
	printf '错误：--timeout 必须为正整数秒数，当前为：%s\n' "$ssh_timeout" >&2
	exit 2
fi

# ====== 交互选择构建方式 ======
if [[ -z "$mode" ]]; then
	if [[ ! -t 0 ]]; then
		printf '错误：当前为非交互环境，请显式指定 --local 或 --remote。\n' >&2
		exit 2
	fi

	printf '\n'
	printf '当前设备配置: %s  |  动作: %s\n' "$host_attr" "$action"
	printf 'Flake 路径  : %s\n' "$flake_path"
	printf '\n'
	printf '请选择构建方式:\n'
	if [[ "$action" == "home" ]]; then
		printf '  [1] 本机构建 (Home Manager switch)\n'
	else
		printf '  [1] 本机构建 (nixos-rebuild %s)\n' "$action"
	fi
	if [[ -n "$remote_host" ]]; then
		printf '  [2] 远程构建 (%s 编译后传回本机执行 %s)\n' "$remote_host" "$action"
	else
		printf '  [2] 远程构建 (未预设默认节点，选择后手动输入 user@host)\n'
	fi
	printf '\n'

	default_choice="1"
	if [[ "$default_mode" == "remote" && -n "$remote_host" ]]; then
		default_choice="2"
	fi

	while true; do
		read -r -p "请输入选项 [1/2] (默认 ${default_choice}): " choice
		case "${choice:-$default_choice}" in
			1)
				mode="local"
				break
				;;
			2)
				mode="remote"
				break
				;;
			*)
				printf '无效输入，请输入 1 或 2。\n'
				;;
		esac
	done
fi

# ====== 远程模式按需拉起 Tailscale 与在线/NixOS 环境探测 ======
ensure_tailscale_connected() {
	if [[ "$auto_tailscale" != "true" ]]; then
		return 0
	fi
	if command -v tailscale >/dev/null 2>&1 && timeout 2s tailscale status >/dev/null 2>&1; then
		return 0
	fi
	if command -v tailscale-control >/dev/null 2>&1; then
		printf '检测到 Tailscale 未连接，正在按需拉起连接...\n'
		tailscale-control connect || true
	fi
}

probe_remote_host() {
	local target="$1"
	local err_file out="" rc=0 err_msg="" hard_timeout

	hard_timeout=$((ssh_timeout + 3))
	err_file=$(mktemp)

	printf '正在检测远程构建主机 %s（SSH 超时 %ss）...\n' "$target" "$ssh_timeout"

	# 使用 BatchMode=yes 与外层 timeout 防止在未配置免密或半开连接下卡住。
	# 同时验证 /etc/NIXOS 与 nix 命令，防止双系统对端当前处于 Windows 环境。
	if out=$(timeout "${hard_timeout}s" ssh \
		-o BatchMode=yes \
		-o "ConnectTimeout=${ssh_timeout}" \
		-o ConnectionAttempts=1 \
		-o StrictHostKeyChecking=accept-new \
		"$target" \
		'test -f /etc/NIXOS && command -v nix >/dev/null 2>&1 && printf "NIXOS_OK\n"' \
		2>"$err_file"); then
		rc=0
	else
		rc=$?
	fi

	err_msg=$(tr '\r\n' ' ' < "$err_file" | sed 's/[[:space:]]\+/ /g; s/^ //; s/ $//')
	rm -f -- "$err_file"

	if [[ "$rc" -eq 0 && "$out" == *"NIXOS_OK"* ]]; then
		printf '远程主机 %s 在线且当前处于 NixOS 环境。\n' "$target"
		return 0
	fi

	printf '\n' >&2
	if [[ "$rc" -eq 0 ]]; then
		printf '警告：已通过 SSH 连上 %s，但对端未检测到 NixOS 或 nix 命令（可能正运行 Windows）。\n' "$target" >&2
	elif [[ "$rc" -eq 124 ]]; then
		printf '警告：探测远程构建主机 %s 超时（超过 %ss 未完成响应）。\n' "$target" "$hard_timeout" >&2
	elif [[ "$err_msg" == *"Permission denied"* ]]; then
		printf '警告：远程主机 %s 在线，但 SSH 公钥免密认证失败。\n' "$target" >&2
		printf '提示：请先执行 ssh-copy-id %s 配置免密登录。\n' "$target" >&2
	elif [[ "$err_msg" == *"Host key verification failed"* ]]; then
		printf '警告：远程主机 %s 的 SSH 主机指纹校验失败，请检查 ~/.ssh/known_hosts。\n' "$target" >&2
	else
		printf '警告：无法在 %ss 内连接到远程构建主机 %s（可能关机、休眠、未连接 Tailscale 或当前不在 NixOS）。\n' "$ssh_timeout" "$target" >&2
	fi
	if [[ -n "$err_msg" ]]; then
		printf 'SSH 详情：%s\n' "$err_msg" >&2
	fi
	return 1
}

if [[ "$mode" == "remote" ]]; then
	if [[ -z "$remote_host" ]]; then
		if [[ -t 0 ]]; then
			read -r -p "请输入远程构建主机（格式 user@host，如 user@100.x.y.z）: " remote_host
		fi
		if [[ -z "$remote_host" ]]; then
			printf '错误：未指定远程构建主机，请使用 --remote=<user@host> 或 --remote-host <user@host>。\n' >&2
			exit 2
		fi
	fi

	if (( EUID == 0 )); then
		printf '警告：当前正以 root 身份运行 rebuild，SSH 将使用 /root/.ssh 而非普通用户的密钥。\n' >&2
		printf '建议直接以普通用户运行 rebuild（本脚本会在切换阶段自动调用 --sudo）。\n' >&2
	fi

	ensure_tailscale_connected

	if ! probe_remote_host "$remote_host"; then
		if [[ "$fallback_local" == true ]]; then
			printf '已启用 --fallback-local，自动回退到本机构建。\n\n'
			mode="local"
		elif [[ -t 0 ]]; then
			read -r -p "是否回退到本机构建？[y/N]: " fallback_choice
			case "$fallback_choice" in
				y|Y|yes|YES)
					printf '已切换为本机构建。\n\n'
					mode="local"
					;;
				*)
					printf '已取消构建。\n'
					exit 1
					;;
			esac
		else
			printf '提示：可改用 rebuild --local，或附加 --fallback-local 自动回退本机构建。\n' >&2
			exit 1
		fi
	fi
fi

# ====== 可选：构建前更新常规 flake 输入 ======
if [[ "$run_update" == true ]]; then
	update_script="${flake_path}/scripts/update-inputs.sh"
	if [[ -x "$update_script" ]]; then
		printf '正在运行 %s 更新常规 flake 输入...\n' "$update_script"
		"$update_script"
	else
		printf '错误：未找到可执行更新脚本 %s。\n' "$update_script" >&2
		exit 1
	fi
fi

# ====== Home Manager 构建与切换 ======
if [[ "$action" == "home" ]]; then
	target_attr="${flake_path}#homeConfigurations.${host_attr}.activationPackage"
	if [[ "$mode" == "remote" ]]; then
		ssh_opts=(
			-o "ConnectTimeout=${ssh_timeout}"
			-o ServerAliveInterval=15
			-o ServerAliveCountMax=3
			-o StrictHostKeyChecking=accept-new
		)
		remote_ssh_opts="-o ConnectTimeout=${ssh_timeout} -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o StrictHostKeyChecking=accept-new"
		if [[ -n "${NIX_SSHOPTS:-}" ]]; then
			export NIX_SSHOPTS="${NIX_SSHOPTS} ${remote_ssh_opts}"
		else
			export NIX_SSHOPTS="${remote_ssh_opts}"
		fi

		printf '正在求值 Home Manager 派生：%s\n' "$target_attr"
		drv_path=$(nix path-info --derivation "$target_attr")
		printf '正在将派生上传到远程构建主机 %s...\n' "$remote_host"
		nix copy --derivation --to "ssh-ng://${remote_host}" "$drv_path"
		printf '正在远程主机 %s 构建 Home Manager（已有产物直接复用）...\n' "$remote_host"
		out_path=$(ssh "${ssh_opts[@]}" "$remote_host" 'IFS= read -r drv && nix-store --realize "$drv"' <<< "$drv_path" | tail -n 1)
		printf '正在从 %s 拉取构建产物（公共依赖直连镜像缓存）...\n' "$remote_host"
		nix copy -s --no-check-sigs --from "ssh-ng://${remote_host}" "$out_path"
		printf '正在本机激活 Home Manager：%s\n\n' "$out_path"
		exec "${out_path}/activate"
	else
		if command -v nh >/dev/null 2>&1; then
			cmd=(nh home switch -c "$host_attr" "$flake_path")
			if (( ${#passthrough_args[@]} > 0 )); then
				cmd+=("${passthrough_args[@]}")
			fi
			printf '即将执行：'
			printf '%q ' "${cmd[@]}"
			printf '\n\n'
			exec "${cmd[@]}"
		fi
		build_cmd=(nix build --no-link --print-out-paths)
		if (( ${#passthrough_args[@]} > 0 )); then
			build_cmd+=("${passthrough_args[@]}")
		fi
		build_cmd+=("$target_attr")
		printf '正在本机构建并激活 Home Manager：%s\n\n' "$target_attr"
		out_path=$("${build_cmd[@]}" | tail -n 1)
		exec "${out_path}/activate"
	fi
fi

# ====== 组装并执行 nixos-rebuild ======
cmd=(nixos-rebuild "$action")

if [[ "$has_flake_arg" == false ]]; then
	cmd+=(--flake "${flake_path}#${host_attr}")
fi

if [[ "$mode" == "remote" ]]; then
	remote_ssh_opts="-o ConnectTimeout=${ssh_timeout} -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o StrictHostKeyChecking=accept-new"
	if [[ -n "${NIX_SSHOPTS:-}" ]]; then
		export NIX_SSHOPTS="${NIX_SSHOPTS} ${remote_ssh_opts}"
	else
		export NIX_SSHOPTS="${remote_ssh_opts}"
	fi
	cmd+=(
		--build-host "$remote_host"
		--use-substitutes
		--option builders-use-substitutes true
	)
fi

if (( EUID != 0 )) && [[ "$has_elevate_arg" == false ]] && needs_sudo_action "$action"; then
	cmd+=(--sudo)
fi

if (( ${#passthrough_args[@]} > 0 )); then
	cmd+=("${passthrough_args[@]}")
fi

printf '即将执行：'
printf '%q ' "${cmd[@]}"
printf '\n\n'

exec "${cmd[@]}"
