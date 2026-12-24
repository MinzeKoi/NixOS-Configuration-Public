#!/usr/bin/env python3
"""仓库架构约定与红线守卫检查脚本。

同时被本地 Git Hooks（pre-commit / pre-push）、`flake` checks 与 GitHub Actions 复用。
所有报错均输出“规则名 + 文件位置 + 修复指引”，便于人工与 AI 模型直接定位修复。
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

EXPECTED_STATE_VERSION = "25.11"
HOST_NAMES = ("desktop-1", "laptop-1", "surface-1")
PAUSED_MODULES_ALLOWLIST = {
	"modules/apps/deeptutor.nixos.nix",
	"modules/apps/deeptutor-ollama.nixos.nix",
	"modules/apps/qwen-roleplay.nixos.nix",
}
NO_FOLLOWS_INPUTS = ("codex-desktop-linux", "llm-agents")
REQUIRED_EXCLUDED_UPDATE_INPUTS = ("nixpkgs-kernel", "wallpaper")


class PolicyChecker:
	def __init__(self, root: Path, check_staged: bool = False) -> None:
		self.root = root.resolve()
		self.check_staged = check_staged
		self.errors: list[str] = []

	def fail(self, rule: str, location: str, message: str, hint: str) -> None:
		self.errors.append(
			f"[{rule}] {location}\n  原因：{message}\n  修复：{hint}"
		)

	def read(self, rel: str) -> str:
		return (self.root / rel).read_text(encoding="utf-8")

	def check_flake_invariants(self) -> None:
		flake_nix = self.read("flake.nix")
		flake_lock = json.loads(self.read("flake.lock"))
		nodes = flake_lock.get("nodes", {})
		root_inputs = nodes.get("root", {}).get("inputs", {})

		# 1. 禁止 codex-desktop-linux / llm-agents follows 主 nixpkgs
		for name in NO_FOLLOWS_INPUTS:
			if re.search(rf"{re.escape(name)}\.inputs\.nixpkgs\.follows", flake_nix):
				self.fail(
					"flake-no-follows",
					"flake.nix",
					f"{name} 禁止 follows 主 nixpkgs（会导致上游二进制缓存失效并触发本地大编译）",
					f"移除 {name}.inputs.nixpkgs.follows 声明并还原 flake.lock",
				)
			block_match = re.search(
				rf"{re.escape(name)}\s*=\s*\{{([^}}]*)\}}", flake_nix, re.DOTALL
			)
			if block_match and re.search(r"inputs\.nixpkgs\.follows", block_match.group(1)):
				self.fail(
					"flake-no-follows",
					"flake.nix",
					f"{name} 禁止 follows 主 nixpkgs（会导致上游二进制缓存失效并触发本地大编译）",
					f"移除 {name} 块中的 inputs.nixpkgs.follows 声明",
				)

			node_key = root_inputs.get(name)
			root_nixpkgs_node = root_inputs.get("nixpkgs")
			if isinstance(node_key, str):
				node_inputs = nodes.get(node_key, {}).get("inputs", {})
				node_nixpkgs = node_inputs.get("nixpkgs")
				if node_nixpkgs == ["nixpkgs"] or (
					isinstance(node_nixpkgs, str) and node_nixpkgs == root_nixpkgs_node
				):
					self.fail(
						"flake-lock-no-follows",
						"flake.lock",
						f"{name} 在 flake.lock 中绑定了主 nixpkgs（follows）",
						f"撤销对 {name} 的 follows 并用 nix flake update {name} 重新锁定上游输入",
					)

		# 2. nixpkgs-kernel 必须在 flake.nix 与 flake.lock 中保持冻结且一致
		kernel_match = re.search(
			r'nixpkgs-kernel\.url\s*=\s*"github:NixOS/nixpkgs/([0-9a-f]{40})"',
			flake_nix,
		)
		if not kernel_match:
			self.fail(
				"kernel-pin",
				"flake.nix",
				"nixpkgs-kernel.url 必须锁定为具体的 40 位 commit hash（防止 Surface 4h45m 重编内核）",
				'保持 nixpkgs-kernel.url = "github:NixOS/nixpkgs/<40位rev>" 格式',
			)
		else:
			pinned_rev = kernel_match.group(1)
			kernel_node = nodes.get(root_inputs.get("nixpkgs-kernel", ""), {})
			locked_rev = kernel_node.get("locked", {}).get("rev")
			if locked_rev != pinned_rev:
				self.fail(
					"kernel-pin-mismatch",
					"flake.lock",
					f"nixpkgs-kernel 在 flake.lock 的 rev ({locked_rev}) 与 flake.nix ({pinned_rev}) 不一致",
					"请还原 flake.lock 中的 nixpkgs-kernel 节点，或在确认要升级内核时同步更新两处",
				)

		# 3. update-inputs.sh 必须排除冻结与私有输入
		update_script = self.read("scripts/update-inputs.sh")
		for excluded in REQUIRED_EXCLUDED_UPDATE_INPUTS:
			if not re.search(rf"\b{re.escape(excluded)}\b", update_script):
				self.fail(
					"update-inputs-exclude",
					"scripts/update-inputs.sh",
					f"常规更新脚本缺少对 {excluded} 的排除项",
					f"在 scripts/update-inputs.sh 的 excluded_inputs 中保留 {excluded}",
				)

	def check_state_versions(self) -> None:
		host_files = sorted(
			list((self.root / "hosts").glob("*/configuration.nix"))
			+ list((self.root / "hosts").glob("*/home.nix"))
		)
		for path in host_files:
			rel = path.relative_to(self.root).as_posix()
			text = path.read_text(encoding="utf-8")
			matches = re.findall(r'stateVersion\s*=\s*"([^"]+)"', text)
			if not matches:
				self.fail(
					"state-version-missing",
					rel,
					"缺少 stateVersion 声明",
					f'显式设置 stateVersion = "{EXPECTED_STATE_VERSION}";',
				)
			elif any(v != EXPECTED_STATE_VERSION for v in matches):
				self.fail(
					"state-version-changed",
					rel,
					f"检测到非法 stateVersion：{matches}（约定锁定为 {EXPECTED_STATE_VERSION}）",
					f'将 stateVersion 改回 "{EXPECTED_STATE_VERSION}"',
				)

	def check_host_module_isolation(self) -> None:
		for path in sorted((self.root / "hosts").glob("*/configuration.nix")):
			rel = path.relative_to(self.root).as_posix()
			for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
				code = line.split("#", 1)[0]
				if re.search(r"\.home\.nix\b", code):
					self.fail(
						"mixed-module-layer",
						f"{rel}:{lineno}",
						"NixOS 系统入口禁止导入 *.home.nix 用户模块",
						"请将该导入移至对应的 hosts/<设备>/home.nix",
					)

		for path in sorted((self.root / "hosts").glob("*/home.nix")):
			rel = path.relative_to(self.root).as_posix()
			for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
				code = line.split("#", 1)[0]
				if re.search(r"\.nixos\.nix\b", code):
					self.fail(
						"mixed-module-layer",
						f"{rel}:{lineno}",
						"Home Manager 用户入口禁止导入 *.nixos.nix 系统模块",
						"请将该导入移至对应的 hosts/<设备>/configuration.nix",
					)

	def check_module_decoupling(self) -> None:
		host_pattern = re.compile(r"\b(" + "|".join(HOST_NAMES) + r")\b")
		for path in sorted((self.root / "modules").rglob("*.nix")):
			rel = path.relative_to(self.root).as_posix()
			for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
				stripped = line.split("#", 1)[0]
				if re.search(r'\bdescription\s*=', stripped):
					continue
				if host_pattern.search(stripped):
					self.fail(
						"module-host-coupling",
						f"{rel}:{lineno}",
						f"模块代码逻辑中出现硬编码设备名：{stripped.strip()}",
						"模块内部不得判断或硬编码设备名，请改用 lib.mkOption 由 hosts/<设备>/ 传参",
					)

	def check_critical_device_rules(self) -> None:
		# Surface 空闲抑制器默认必须关闭
		surface_home = self.read("hosts/surface-1/home.nix")
		if not re.search(r"defaultIdleInhibit\s*=\s*false\s*;", surface_home):
			self.fail(
				"surface-idle-inhibit",
				"hosts/surface-1/home.nix",
				"Surface 必须显式保持 defaultIdleInhibit = false（否则会阻断 swayidle 休眠省电）",
				"在 hosts/surface-1/home.nix 中保持 desktop.noctalia.defaultIdleInhibit = false;",
			)

		# rebuild.nixos.nix 禁止将 pkgs.sudo 加入 runtimeInputs
		rebuild_nix = self.read("modules/core/rebuild/rebuild.nixos.nix")
		ri_match = re.search(r"runtimeInputs\s*=\s*[^;]*\[([^\]]*)\]", rebuild_nix, re.DOTALL)
		if ri_match and re.search(r"\bsudo\b", ri_match.group(1)):
			self.fail(
				"rebuild-no-pkgs-sudo",
				"modules/core/rebuild/rebuild.nixos.nix",
				"rebuild 的 runtimeInputs 禁止包含 sudo（会遮蔽 /run/wrappers/bin/sudo 导致失去 setuid 权限）",
				"从 runtimeInputs 中移除 sudo",
			)

	def check_orphan_modules(self) -> None:
		nix_files = [
			p
			for p in self.root.rglob("*.nix")
			if ".git" not in p.parts
		]
		contents = {p: p.read_text(encoding="utf-8") for p in nix_files}
		for path in sorted((self.root / "modules").rglob("*.nix")):
			rel = path.relative_to(self.root).as_posix()
			if rel in PAUSED_MODULES_ALLOWLIST:
				continue
			name = path.name
			referenced = any(
				other != path and name in text
				for other, text in contents.items()
			)
			if not referenced:
				self.fail(
					"orphan-nix-module",
					rel,
					"该 .nix 文件未在任何主机、flake 或其他模块中被引用",
					"确认是否忘记导入；若已废弃请直接删除文件并同步清理文档引用",
				)

	def check_docs_and_links(self) -> None:
		features_dir = self.root / "docs" / "features"
		moc_path = features_dir / "_MOC_.md"
		moc_text = moc_path.read_text(encoding="utf-8")

		doc_files = sorted(
			p.name for p in features_dir.glob("*.md") if p.name != "_MOC_.md"
		)
		for name in doc_files:
			if f"({name})" not in moc_text:
				self.fail(
					"moc-missing-doc",
					"docs/features/_MOC_.md",
					f"功能文档 docs/features/{name} 未登记在 _MOC_.md 中",
					f"在 docs/features/_MOC_.md 补充 [{name}] 对应条目，或删除无用文档",
				)

		moc_links = sorted(set(re.findall(r"\(([a-zA-Z0-9._-]+\.md)\)", moc_text)))
		for link in moc_links:
			if not (features_dir / link).exists():
				self.fail(
					"moc-broken-link",
					"docs/features/_MOC_.md",
					f"_MOC_.md 中引用了不存在的文档：{link}",
					f"移除失效条目或补齐 docs/features/{link}",
				)

		# 校验 README / AGENTS / docs/features 中的相对路径链接
		md_files = [self.root / "README.md", self.root / "AGENTS.md"] + sorted(
			features_dir.glob("*.md")
		)
		link_re = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)\)")
		for md_path in md_files:
			if not md_path.exists():
				continue
			rel = md_path.relative_to(self.root).as_posix()
			in_fence = False
			for lineno, line in enumerate(md_path.read_text(encoding="utf-8").splitlines(), 1):
				if line.strip().startswith("```"):
					in_fence = not in_fence
					continue
				if in_fence:
					continue
				for match in link_re.finditer(line):
					target = match.group(1)
					if target.startswith(("http://", "https://", "mailto:", "#")):
						continue
					target_path = target.split("#", 1)[0]
					if not target_path:
						continue
					resolved = (md_path.parent / target_path).resolve()
					if not resolved.exists():
						self.fail(
							"broken-markdown-link",
							f"{rel}:{lineno}",
							f"Markdown 链接指向不存在的路径：{target}",
							"更新为正确路径或移除过时引用",
						)

	def check_staged_git_guards(self) -> None:
		def git(*args: str) -> str:
			return subprocess.check_output(
				["git", "-C", str(self.root), *args],
				text=True,
			)

		staged = [
			line
			for line in git("diff", "--cached", "--name-only").splitlines()
			if line.strip()
		]
		tracked = set(git("ls-files").splitlines())

		# 1. 禁止暂存临时/缓存/构建产物目录
		forbidden_prefixes = (".agent-work/", ".ruff_cache/")
		for f in staged:
			if f.startswith(forbidden_prefixes) or f == "result" or f.startswith("result-"):
				self.fail(
					"forbidden-artifact",
					f,
					"禁止将临时工作目录、缓存或 nix build 产物提交进仓库",
					f"执行 git reset HEAD -- {f} 取消暂存并在任务结束后清理",
				)

		# 2. 保护 hardware-configuration.nix
		if os.environ.get("ALLOW_HW_EDIT") != "1":
			for f in staged:
				if f.endswith("/hardware-configuration.nix"):
					self.fail(
						"hardware-config-protected",
						f,
						"禁止手动修改自动生成的 hardware-configuration.nix",
						"撤销对该文件的修改；若确为真机重生成硬件配置，请带 ALLOW_HW_EDIT=1 提交",
					)

		# 3. 保护 flake.lock 的 nixpkgs-kernel 节点不被意外更新
		if "flake.lock" in staged and os.environ.get("ALLOW_KERNEL_BUMP") != "1":
			try:
				head_lock = json.loads(git("show", "HEAD:flake.lock"))
				staged_lock = json.loads(git("show", ":flake.lock"))
				head_rev = (
					head_lock.get("nodes", {})
					.get(head_lock.get("nodes", {}).get("root", {}).get("inputs", {}).get("nixpkgs-kernel", ""), {})
					.get("locked", {})
					.get("rev")
				)
				staged_rev = (
					staged_lock.get("nodes", {})
					.get(staged_lock.get("nodes", {}).get("root", {}).get("inputs", {}).get("nixpkgs-kernel", ""), {})
					.get("locked", {})
					.get("rev")
				)
				if head_rev and staged_rev and head_rev != staged_rev:
					self.fail(
						"kernel-lock-protected",
						"flake.lock",
						f"检测到 nixpkgs-kernel 锁定版本变化 ({head_rev[:10]} -> {staged_rev[:10]})，将触发 Surface ~4h45m 内核重编译",
						"如非计划解冻升级 Surface 内核请立即回退；如确需升级请带 ALLOW_KERNEL_BUMP=1 提交",
					)
			except (subprocess.CalledProcessError, json.JSONDecodeError):
				pass

		# 4. 检查暂存的 .nix 文件引用的相对路径是否都已加入 Git 索引（防 flake 找不到未跟踪文件）
		rel_path_re = re.compile(r"(?<![A-Za-z0-9_./-])(\.\.?/[A-Za-z0-9_./+-]+)")
		for f in staged:
			if not f.endswith(".nix"):
				continue
			full = self.root / f
			if not full.exists():
				continue
			for lineno, line in enumerate(full.read_text(encoding="utf-8").splitlines(), 1):
				code = line.split("#", 1)[0]
				for m in rel_path_re.finditer(code):
					ref = m.group(1).rstrip(".;,)}]")
					resolved = (full.parent / ref).resolve()
					try:
						rel_target = resolved.relative_to(self.root).as_posix()
					except ValueError:
						continue
					if resolved.is_file() and rel_target not in tracked and rel_target not in staged:
						self.fail(
							"untracked-nix-ref",
							f"{f}:{lineno}",
							f"引用的文件 {rel_target} 尚未加入 Git 索引（Nix flake 无法读取未跟踪文件）",
							f"执行 git add {rel_target} 将其纳入暂存区",
						)

	def run(self) -> int:
		self.check_flake_invariants()
		self.check_state_versions()
		self.check_host_module_isolation()
		self.check_module_decoupling()
		self.check_critical_device_rules()
		self.check_orphan_modules()
		self.check_docs_and_links()
		if self.check_staged:
			self.check_staged_git_guards()

		if self.errors:
			print(f"仓库规范检查失败（共 {len(self.errors)} 项）：\n", file=sys.stderr)
			for idx, err in enumerate(self.errors, 1):
				print(f"{idx}. {err}\n", file=sys.stderr)
			return 1
		print("仓库规范与红线策略检查通过。")
		return 0


def main() -> int:
	parser = argparse.ArgumentParser(description="检查 NixOS-Configuration 仓库约定与红线规则")
	parser.add_argument("--root", default=".", help="仓库根目录")
	parser.add_argument("--staged", action="store_true", help="启用 Git 暂存区保护检查（供 pre-commit 使用）")
	args = parser.parse_args()
	return PolicyChecker(Path(args.root), check_staged=args.staged).run()


if __name__ == "__main__":
	sys.exit(main())
