#!/usr/bin/env python3
"""轻量级 Niri 桌面控制 MCP Server（纯 Python 标准库，直连 Niri JSON IPC）。"""

from __future__ import annotations

import argparse
import json
import os
import socket
import stat
import sys
from pathlib import Path
from typing import Any

SERVER_NAME = "niri-mcp"
SERVER_VERSION = "0.1.0"
SUPPORTED_PROTOCOLS = (
	"2025-11-25",
	"2025-06-18",
	"2025-03-26",
	"2024-11-05",
)
DEFAULT_PROTOCOL = "2025-03-26"
SOCKET_TIMEOUT_SEC = 5.0

SIZE_ALIASES = {
	"half": "50%",
	"third": "33.333%",
	"two_thirds": "66.667%",
	"two-thirds": "66.667%",
	"full": "100%",
}

ORGANIZE_ACTIONS = (
	"set_column_width",
	"switch_preset_column_width",
	"switch_preset_column_width_back",
	"maximize_column",
	"maximize_window_to_edges",
	"center_column",
	"center_window",
	"toggle_floating",
	"move_to_floating",
	"move_to_tiling",
	"consume_or_expel_left",
	"consume_or_expel_right",
	"consume_into_column",
	"expel_from_column",
	"move_column_left",
	"move_column_right",
	"move_column_to_first",
	"move_column_to_last",
	"move_column_to_index",
	"swap_window_left",
	"swap_window_right",
	"toggle_column_tabbed",
	"set_column_display",
	"fullscreen_window",
	"toggle_windowed_fullscreen",
	"focus_window",
	"close_window",
)

TILING_ONLY_ACTIONS = {
	"set_column_width",
	"switch_preset_column_width",
	"switch_preset_column_width_back",
	"maximize_column",
	"center_column",
	"consume_or_expel_left",
	"consume_or_expel_right",
	"consume_into_column",
	"expel_from_column",
	"move_column_left",
	"move_column_right",
	"move_column_to_first",
	"move_column_to_last",
	"move_column_to_index",
	"swap_window_left",
	"swap_window_right",
	"toggle_column_tabbed",
	"set_column_display",
}

WORKSPACE_ACTIONS = (
	"focus",
	"rename",
	"unset_name",
	"move_to_monitor",
	"move_to_index",
)


class NiriError(RuntimeError):
	"""Niri IPC 或参数校验错误。"""


def runtime_dir() -> Path:
	value = os.environ.get("XDG_RUNTIME_DIR")
	if value:
		return Path(value)
	return Path(f"/run/user/{os.getuid()}")


def is_unix_socket(path: Path) -> bool:
	try:
		return stat.S_ISSOCK(path.stat().st_mode)
	except OSError:
		return False


def discover_sockets(explicit: str | None = None) -> list[Path]:
	if explicit:
		return [Path(explicit)]

	candidates: list[Path] = []
	seen: set[str] = set()

	def add(path: Path) -> None:
		key = str(path)
		if key in seen:
			return
		if is_unix_socket(path):
			seen.add(key)
			candidates.append(path)

	env_sock = os.environ.get("NIRI_SOCKET")
	if env_sock:
		add(Path(env_sock))

	rdir = runtime_dir()
	if rdir.is_dir():
		matched: list[tuple[int, Path]] = []
		for entry in rdir.glob("niri.*.sock"):
			try:
				st = entry.stat()
			except OSError:
				continue
			if stat.S_ISSOCK(st.st_mode):
				matched.append((st.st_mtime_ns, entry))
		matched.sort(key=lambda item: item[0], reverse=True)
		for _, entry in matched:
			add(entry)

	return candidates


class NiriClient:
	def __init__(self, explicit_socket: str | None = None) -> None:
		self.explicit_socket = explicit_socket
		self.socket_path: Path | None = Path(explicit_socket) if explicit_socket else None

	def _send_once(self, path: Path, payload: Any) -> Any:
		encoded = (json.dumps(payload, ensure_ascii=False) + "\n").encode("utf-8")
		with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
			sock.settimeout(SOCKET_TIMEOUT_SEC)
			sock.connect(str(path))
			sock.sendall(encoded)
			sock.shutdown(socket.SHUT_WR)
			chunks: list[bytes] = []
			while True:
				chunk = sock.recv(65536)
				if not chunk:
					break
				chunks.append(chunk)
		raw = b"".join(chunks).decode("utf-8")
		if not raw.strip():
			raise NiriError(f"Niri IPC 返回空响应（socket: {path}）")
		try:
			response = json.loads(raw)
		except json.JSONDecodeError as exc:
			raise NiriError(f"Niri IPC 返回了无效 JSON：{raw[:200]}") from exc
		if isinstance(response, dict) and "Err" in response:
			raise NiriError(f"Niri IPC 错误：{response['Err']}")
		if not isinstance(response, dict) or "Ok" not in response:
			raise NiriError(f"Niri IPC 响应格式异常：{raw[:200]}")
		return response["Ok"]

	def request(self, payload: Any) -> Any:
		tried: set[str] = set()
		last_connect_err: OSError | None = None

		ordered: list[Path] = []
		if self.socket_path is not None and is_unix_socket(self.socket_path):
			ordered.append(self.socket_path)
		for path in discover_sockets(self.explicit_socket):
			if str(path) not in {str(p) for p in ordered}:
				ordered.append(path)

		if not ordered:
			raise NiriError(
				f"未找到可用的 Niri socket（已检查 NIRI_SOCKET 与 {runtime_dir()}/niri.*.sock）。"
			)

		for path in ordered:
			key = str(path)
			if key in tried:
				continue
			tried.add(key)
			try:
				result = self._send_once(path, payload)
			except OSError as exc:
				last_connect_err = exc
				continue
			self.socket_path = path
			return result

		raise NiriError(
			f"连接 Niri socket 失败（尝试了 {', '.join(str(p) for p in ordered)}）：{last_connect_err}"
		)

	def action(self, action_payload: dict[str, Any]) -> Any:
		return self.request({"Action": action_payload})

	def fetch_raw_state(self) -> dict[str, Any]:
		outputs = self.request("Outputs")["Outputs"]
		workspaces = self.request("Workspaces")["Workspaces"]
		windows = self.request("Windows")["Windows"]
		focused_output = self.request("FocusedOutput")["FocusedOutput"]
		focused_window = self.request("FocusedWindow")["FocusedWindow"]
		overview = self.request("OverviewState")["OverviewState"]
		version = self.request("Version")["Version"]
		return {
			"outputs": outputs,
			"workspaces": workspaces,
			"windows": windows,
			"focused_output": focused_output,
			"focused_window": focused_window,
			"overview_open": bool(overview.get("is_open")) if isinstance(overview, dict) else False,
			"version": version,
		}


def _require_int(value: Any, field: str, minimum: int | None = None) -> int:
	if isinstance(value, bool) or not isinstance(value, int):
		raise NiriError(f"参数 {field} 必须是整数。")
	if minimum is not None and value < minimum:
		raise NiriError(f"参数 {field} 必须 >= {minimum}。")
	return value


def _require_nonempty_str(value: Any, field: str) -> str:
	if not isinstance(value, str) or not value.strip():
		raise NiriError(f"参数 {field} 必须是非空字符串。")
	return value.strip()


def _parse_bool(value: Any, default: bool, field: str) -> bool:
	if value is None:
		return default
	if not isinstance(value, bool):
		raise NiriError(f"参数 {field} 必须是布尔值。")
	return value


def parse_size_change(value: Any) -> dict[str, Any]:
	if not isinstance(value, (str, int, float)) or isinstance(value, bool):
		raise NiriError("width 必须是字符串或数字，例如 '50%'、'66.667%'、'100%'、'+10%' 或 '960'。")
	raw = str(value).strip().lower()
	if not raw:
		raise NiriError("width 不能为空。")
	raw = SIZE_ALIASES.get(raw, raw)

	is_relative = raw.startswith(("+", "-"))
	if raw.endswith("%"):
		num_str = raw[:-1].strip()
		try:
			num = float(num_str)
		except ValueError as exc:
			raise NiriError(f"无效的宽度百分比：{value!r}") from exc
		if is_relative:
			return {"AdjustProportion": num}
		if num <= 0:
			raise NiriError(f"宽度百分比必须大于 0：{value!r}")
		return {"SetProportion": num}

	try:
		num_int = int(raw)
	except ValueError as exc:
		raise NiriError(f"无效的宽度值：{value!r}（支持如 '50%'、'66%'、'100%'、'+10%'、'960'、'+100'）。") from exc
	if is_relative:
		return {"AdjustFixed": num_int}
	if num_int <= 0:
		raise NiriError(f"固定像素宽度必须大于 0：{value!r}")
	return {"SetFixed": num_int}


def build_desktop_state(client: NiriClient, raw: dict[str, Any], include_modes: bool = False) -> dict[str, Any]:
	focused_output_name = (raw.get("focused_output") or {}).get("name")
	focused_window_id = (raw.get("focused_window") or {}).get("id")

	ws_by_id: dict[int, dict[str, Any]] = {ws["id"]: ws for ws in raw["workspaces"]}
	win_counts: dict[int, int] = {}
	for win in raw["windows"]:
		ws_id = win.get("workspace_id")
		if ws_id is not None:
			win_counts[ws_id] = win_counts.get(ws_id, 0) + 1

	outputs_out: list[dict[str, Any]] = []
	for name, info in raw["outputs"].items():
		modes = info.get("modes") or []
		cur_idx = info.get("current_mode")
		cur_mode = None
		if isinstance(cur_idx, int) and 0 <= cur_idx < len(modes):
			m = modes[cur_idx]
			cur_mode = {
				"width": m.get("width"),
				"height": m.get("height"),
				"refresh_hz": round(m["refresh_rate"] / 1000.0, 3) if isinstance(m.get("refresh_rate"), (int, float)) else None,
			}
		item: dict[str, Any] = {
			"name": name,
			"make": info.get("make"),
			"model": info.get("model"),
			"is_focused": name == focused_output_name,
			"logical": info.get("logical"),
			"current_mode": cur_mode,
			"vrr_supported": info.get("vrr_supported"),
			"vrr_enabled": info.get("vrr_enabled"),
		}
		if include_modes:
			item["modes"] = modes
		outputs_out.append(item)

	outputs_out.sort(
		key=lambda o: (
			(o.get("logical") or {}).get("x", 0),
			(o.get("logical") or {}).get("y", 0),
			o["name"],
		)
	)

	workspaces_out: list[dict[str, Any]] = []
	for ws in raw["workspaces"]:
		workspaces_out.append(
			{
				"id": ws["id"],
				"idx": ws["idx"],
				"name": ws.get("name"),
				"output": ws.get("output"),
				"is_active": bool(ws.get("is_active")),
				"is_focused": bool(ws.get("is_focused")),
				"is_urgent": bool(ws.get("is_urgent")),
				"active_window_id": ws.get("active_window_id"),
				"window_count": win_counts.get(ws["id"], 0),
			}
		)
	workspaces_out.sort(key=lambda w: (w.get("output") or "", w.get("idx", 0)))

	windows_out: list[dict[str, Any]] = []
	for win in raw["windows"]:
		ws = ws_by_id.get(win.get("workspace_id"))
		layout = win.get("layout") or {}
		pos = layout.get("pos_in_scrolling_layout")
		col = pos[0] if isinstance(pos, list) and len(pos) >= 2 else None
		row = pos[1] if isinstance(pos, list) and len(pos) >= 2 else None
		windows_out.append(
			{
				"id": win["id"],
				"app_id": win.get("app_id"),
				"title": win.get("title"),
				"pid": win.get("pid"),
				"workspace_id": win.get("workspace_id"),
				"workspace_idx": ws.get("idx") if ws else None,
				"workspace_name": ws.get("name") if ws else None,
				"output": ws.get("output") if ws else None,
				"is_focused": bool(win.get("is_focused")),
				"is_floating": bool(win.get("is_floating")),
				"is_urgent": bool(win.get("is_urgent")),
				"column": col,
				"row": row,
				"pos_in_scrolling_layout": pos,
				"tile_size": layout.get("tile_size"),
				"window_size": layout.get("window_size"),
			}
		)
	windows_out.sort(
		key=lambda w: (
			w.get("output") or "",
			w.get("workspace_idx") if w.get("workspace_idx") is not None else 9999,
			w.get("column") if w.get("column") is not None else 9999,
			w.get("row") if w.get("row") is not None else 9999,
			w["id"],
		)
	)

	return {
		"niri_version": raw.get("version"),
		"socket_path": str(client.socket_path) if client.socket_path else None,
		"overview_open": raw.get("overview_open", False),
		"focused_output": focused_output_name,
		"focused_window_id": focused_window_id,
		"outputs": outputs_out,
		"workspaces": workspaces_out,
		"windows": windows_out,
	}


def window_summary(raw: dict[str, Any], window_id: int) -> dict[str, Any] | None:
	ws_by_id = {ws["id"]: ws for ws in raw["workspaces"]}
	for win in raw["windows"]:
		if win["id"] == window_id:
			ws = ws_by_id.get(win.get("workspace_id"))
			layout = win.get("layout") or {}
			pos = layout.get("pos_in_scrolling_layout")
			return {
				"id": win["id"],
				"app_id": win.get("app_id"),
				"title": win.get("title"),
				"workspace_id": win.get("workspace_id"),
				"workspace_idx": ws.get("idx") if ws else None,
				"workspace_name": ws.get("name") if ws else None,
				"output": ws.get("output") if ws else None,
				"is_focused": bool(win.get("is_focused")),
				"is_floating": bool(win.get("is_floating")),
				"column": pos[0] if isinstance(pos, list) and len(pos) >= 2 else None,
				"row": pos[1] if isinstance(pos, list) and len(pos) >= 2 else None,
				"tile_size": layout.get("tile_size"),
			}
	return None


def resolve_window(raw: dict[str, Any], window_id: Any = None) -> dict[str, Any]:
	if window_id is None:
		focused = raw.get("focused_window")
		if not focused:
			raise NiriError("当前没有聚焦窗口，请显式传入 window_id。")
		return focused
	wid = _require_int(window_id, "window_id", minimum=1)
	for win in raw["windows"]:
		if win["id"] == wid:
			return win
	raise NiriError(f"找不到窗口 window_id={wid}。")


def resolve_output(raw: dict[str, Any], output: Any) -> str:
	name = _require_nonempty_str(output, "output")
	if name not in raw["outputs"]:
		available = ", ".join(sorted(raw["outputs"].keys()))
		raise NiriError(f"找不到显示器 {name!r}；当前可用显示器：{available}。")
	return name


def resolve_workspace(
	raw: dict[str, Any],
	*,
	workspace: Any = None,
	workspace_id: Any = None,
	output: Any = None,
	default_output: str | None = None,
	allow_create: bool = False,
) -> tuple[dict[str, Any] | None, dict[str, Any], str | None]:
	"""返回 (现有工作区对象或None, niri WorkspaceReferenceArg, 需要先聚焦的显示器名或None)。"""
	target_output: str | None = None
	if output is not None:
		target_output = resolve_output(raw, output)

	if workspace_id is not None:
		ws_id = _require_int(workspace_id, "workspace_id", minimum=1)
		for ws in raw["workspaces"]:
			if ws["id"] == ws_id:
				return ws, {"Id": ws_id}, None
		raise NiriError(f"找不到工作区 workspace_id={ws_id}。")

	if workspace is None:
		raise NiriError("请指定 workspace（index 或名称）或 workspace_id。")

	if isinstance(workspace, bool):
		raise NiriError("workspace 必须是整数 index 或字符串名称。")

	if isinstance(workspace, str):
		ws_name = workspace.strip()
		if not ws_name:
			raise NiriError("workspace 不能为空。")
		name_matches = [ws for ws in raw["workspaces"] if ws.get("name") == ws_name]
		if target_output is not None:
			scoped = [ws for ws in name_matches if ws.get("output") == target_output]
			if scoped:
				name_matches = scoped
		if name_matches:
			if len(name_matches) > 1 and default_output:
				scoped = [ws for ws in name_matches if ws.get("output") == default_output]
				if len(scoped) == 1:
					ws = scoped[0]
					return ws, {"Id": ws["id"]}, None
			if len(name_matches) > 1:
				hints = ", ".join(f"{w.get('output')}:id={w['id']}" for w in name_matches)
				raise NiriError(f"存在多个同名工作区 {ws_name!r}（{hints}），请指定 output 或 workspace_id。")
			ws = name_matches[0]
			return ws, {"Id": ws["id"]}, None
		if ws_name.isdecimal():
			workspace = int(ws_name)
		else:
			if allow_create:
				return None, {"Name": ws_name}, target_output
			raise NiriError(f"找不到名称为 {ws_name!r} 的工作区。")

	if isinstance(workspace, int):
		if workspace < 1:
			raise NiriError("工作区 index 必须 >= 1。")
		idx_matches = [ws for ws in raw["workspaces"] if ws.get("idx") == workspace]
		if target_output is not None:
			for ws in idx_matches:
				if ws.get("output") == target_output:
					return ws, {"Id": ws["id"]}, None
			if allow_create:
				return None, {"Index": workspace}, target_output
			raise NiriError(f"显示器 {target_output} 上不存在 index={workspace} 的工作区。")
		if len(idx_matches) == 1:
			ws = idx_matches[0]
			return ws, {"Id": ws["id"]}, None
		if len(idx_matches) > 1:
			if default_output:
				for ws in idx_matches:
					if ws.get("output") == default_output:
						return ws, {"Id": ws["id"]}, None
			hints = ", ".join(f"{w.get('output')}:idx={w['idx']}:id={w['id']}" for w in idx_matches)
			raise NiriError(
				f"多个显示器都存在 index={workspace} 的工作区（{hints}），请指定 output 或 workspace_id。"
			)
		if allow_create:
			return None, {"Index": workspace}, default_output
		raise NiriError(f"找不到 index={workspace} 的工作区。")

	raise NiriError("workspace 必须是整数 index 或字符串名称。")


def capture_focus(raw: dict[str, Any]) -> dict[str, Any]:
	focused_win = raw.get("focused_window")
	focused_ws = next((ws for ws in raw["workspaces"] if ws.get("is_focused")), None)
	focused_out = raw.get("focused_output")
	return {
		"window_id": focused_win.get("id") if focused_win else None,
		"workspace_id": focused_ws.get("id") if focused_ws else None,
		"output": focused_out.get("name") if focused_out else None,
	}


def restore_focus_state(
	client: NiriClient,
	snapshot: dict[str, Any],
	*,
	exclude_window_id: int | None = None,
) -> dict[str, Any]:
	raw = client.fetch_raw_state()
	win_id = snapshot.get("window_id")
	if win_id is not None and win_id != exclude_window_id:
		if any(w["id"] == win_id for w in raw["windows"]):
			cur_win = (raw.get("focused_window") or {}).get("id")
			if cur_win != win_id:
				client.action({"FocusWindow": {"id": win_id}})
			return {"window_id": win_id}
	ws_id = snapshot.get("workspace_id")
	if ws_id is not None and any(ws["id"] == ws_id for ws in raw["workspaces"]):
		cur_ws = next((ws["id"] for ws in raw["workspaces"] if ws.get("is_focused")), None)
		if cur_ws != ws_id:
			client.action({"FocusWorkspace": {"reference": {"Id": ws_id}}})
		return {"workspace_id": ws_id}
	out_name = snapshot.get("output")
	if out_name is not None and out_name in raw["outputs"]:
		cur_out = (raw.get("focused_output") or {}).get("name")
		if cur_out != out_name:
			client.action({"FocusMonitor": {"output": out_name}})
		return {"output": out_name}
	return {}


class NiriMcpTools:
	def __init__(self, client: NiriClient) -> None:
		self.client = client

	def get_desktop_state(self, args: dict[str, Any]) -> dict[str, Any]:
		include_modes = _parse_bool(args.get("include_modes"), False, "include_modes")
		raw = self.client.fetch_raw_state()
		return build_desktop_state(self.client, raw, include_modes=include_modes)

	def move_window_to_workspace(
		self,
		args: dict[str, Any],
		*,
		override_restore: bool | None = None,
	) -> dict[str, Any]:
		raw = self.client.fetch_raw_state()
		snapshot = capture_focus(raw)
		win = resolve_window(raw, args.get("window_id"))
		wid = win["id"]
		focus = _parse_bool(args.get("focus"), False, "focus")
		restore = (
			_parse_bool(args.get("restore_focus"), not focus, "restore_focus")
			if override_restore is None
			else override_restore
		)

		ws_by_id = {ws["id"]: ws for ws in raw["workspaces"]}
		win_ws = ws_by_id.get(win.get("workspace_id"))
		win_output = win_ws.get("output") if win_ws else None

		_target_ws, ref, focus_output = resolve_workspace(
			raw,
			workspace=args.get("workspace"),
			workspace_id=args.get("workspace_id"),
			output=args.get("output"),
			default_output=win_output or snapshot.get("output"),
			allow_create=True,
		)

		if "Name" in ref:
			raise NiriError(
				f"未找到名称为 {ref['Name']!r} 的现有工作区（niri 仅支持移动到已命名的工作区，或先用 manage_workspace 重命名）。"
			)

		if focus_output is not None:
			cur_out = (raw.get("focused_output") or {}).get("name")
			if cur_out != focus_output:
				self.client.action({"FocusMonitor": {"output": focus_output}})

		self.client.action(
			{
				"MoveWindowToWorkspace": {
					"window_id": wid,
					"reference": ref,
					"focus": focus,
				}
			}
		)

		if focus:
			after_focus = self.client.fetch_raw_state()
			if (after_focus.get("focused_window") or {}).get("id") != wid:
				self.client.action({"FocusWindow": {"id": wid}})
		elif restore:
			restore_focus_state(self.client, snapshot, exclude_window_id=wid)

		after = self.client.fetch_raw_state()
		return {
			"ok": True,
			"window_id": wid,
			"focus": focus,
			"target_reference": ref,
			"target_output": focus_output or (_target_ws.get("output") if _target_ws else win_output),
			"window": window_summary(after, wid),
		}

	def move_window_to_monitor(
		self,
		args: dict[str, Any],
		*,
		override_restore: bool | None = None,
	) -> dict[str, Any]:
		raw = self.client.fetch_raw_state()
		snapshot = capture_focus(raw)
		win = resolve_window(raw, args.get("window_id"))
		wid = win["id"]
		output = resolve_output(raw, args.get("output"))
		focus = _parse_bool(args.get("focus"), False, "focus")
		restore = (
			_parse_bool(args.get("restore_focus"), not focus, "restore_focus")
			if override_restore is None
			else override_restore
		)
		target_workspace = args.get("workspace")

		self.client.action({"MoveWindowToMonitor": {"id": wid, "output": output}})

		if target_workspace is not None:
			self.move_window_to_workspace(
				{
					"window_id": wid,
					"workspace": target_workspace,
					"output": output,
					"focus": focus,
				},
				override_restore=False,
			)
		elif focus:
			self.client.action({"FocusWindow": {"id": wid}})

		if not focus and restore:
			restore_focus_state(self.client, snapshot, exclude_window_id=wid)

		after = self.client.fetch_raw_state()
		return {
			"ok": True,
			"window_id": wid,
			"output": output,
			"focus": focus,
			"window": window_summary(after, wid),
		}

	def organize_layout(
		self,
		args: dict[str, Any],
		*,
		override_restore: bool | None = None,
	) -> dict[str, Any]:
		action = _require_nonempty_str(args.get("action"), "action")
		if action not in ORGANIZE_ACTIONS:
			raise NiriError(f"不支持的 action={action!r}；可选：{', '.join(ORGANIZE_ACTIONS)}。")

		raw = self.client.fetch_raw_state()
		snapshot = capture_focus(raw)
		win = resolve_window(raw, args.get("window_id"))
		wid = win["id"]
		was_focused = snapshot.get("window_id") == wid
		restore = (
			_parse_bool(args.get("restore_focus"), action != "focus_window", "restore_focus")
			if override_restore is None
			else override_restore
		)

		if action in TILING_ONLY_ACTIONS and win.get("is_floating"):
			raise NiriError(
				f"窗口 window_id={wid} 当前为浮动窗口，无法执行列/平铺操作 {action!r}；请先执行 move_to_tiling。"
			)

		# 原生支持 window id 的动作直接发送，无需抢占焦点。
		native_id_map: dict[str, dict[str, Any]] = {
			"toggle_floating": {"ToggleWindowFloating": {"id": wid}},
			"move_to_floating": {"MoveWindowToFloating": {"id": wid}},
			"move_to_tiling": {"MoveWindowToTiling": {"id": wid}},
			"consume_or_expel_left": {"ConsumeOrExpelWindowLeft": {"id": wid}},
			"consume_or_expel_right": {"ConsumeOrExpelWindowRight": {"id": wid}},
			"fullscreen_window": {"FullscreenWindow": {"id": wid}},
			"toggle_windowed_fullscreen": {"ToggleWindowedFullscreen": {"id": wid}},
			"focus_window": {"FocusWindow": {"id": wid}},
			"close_window": {"CloseWindow": {"id": wid}},
		}

		if action in native_id_map:
			self.client.action(native_id_map[action])
			if restore and action not in ("focus_window", "close_window") and not was_focused:
				restore_focus_state(self.client, snapshot)
			elif restore and action == "close_window" and was_focused:
				pass
			elif restore and action == "close_window" and not was_focused:
				restore_focus_state(self.client, snapshot, exclude_window_id=wid)
		else:
			if action == "set_column_width":
				change = parse_size_change(args.get("width"))
				ipc_action: dict[str, Any] = {"SetColumnWidth": {"change": change}}
			elif action == "switch_preset_column_width":
				ipc_action = {"SwitchPresetColumnWidth": {}}
			elif action == "switch_preset_column_width_back":
				ipc_action = {"SwitchPresetColumnWidthBack": {}}
			elif action == "maximize_column":
				ipc_action = {"MaximizeColumn": {}}
			elif action == "maximize_window_to_edges":
				ipc_action = {"MaximizeWindowToEdges": {}}
			elif action == "center_column":
				ipc_action = {"CenterColumn": {}}
			elif action == "center_window":
				ipc_action = {"CenterWindow": {}}
			elif action == "consume_into_column":
				ipc_action = {"ConsumeWindowIntoColumn": {}}
			elif action == "expel_from_column":
				ipc_action = {"ExpelWindowFromColumn": {}}
			elif action == "move_column_left":
				ipc_action = {"MoveColumnLeft": {}}
			elif action == "move_column_right":
				ipc_action = {"MoveColumnRight": {}}
			elif action == "move_column_to_first":
				ipc_action = {"MoveColumnToFirst": {}}
			elif action == "move_column_to_last":
				ipc_action = {"MoveColumnToLast": {}}
			elif action == "move_column_to_index":
				idx = _require_int(args.get("index"), "index", minimum=1)
				ipc_action = {"MoveColumnToIndex": {"index": idx}}
			elif action == "swap_window_left":
				ipc_action = {"SwapWindowLeft": {}}
			elif action == "swap_window_right":
				ipc_action = {"SwapWindowRight": {}}
			elif action == "toggle_column_tabbed":
				ipc_action = {"ToggleColumnTabbedDisplay": {}}
			elif action == "set_column_display":
				display = _require_nonempty_str(args.get("display"), "display").lower()
				if display not in ("normal", "tabbed"):
					raise NiriError("display 必须是 'normal' 或 'tabbed'。")
				ipc_action = {"SetColumnDisplay": {"display": display.capitalize()}}
			else:
				raise NiriError(f"未实现的 action={action!r}。")

			if not was_focused:
				self.client.action({"FocusWindow": {"id": wid}})
			try:
				self.client.action(ipc_action)
			finally:
				if restore and not was_focused:
					restore_focus_state(self.client, snapshot)

		if action == "close_window":
			return {
				"ok": True,
				"action": action,
				"window_id": wid,
				"close_requested": True,
			}

		after = self.client.fetch_raw_state()
		return {
			"ok": True,
			"action": action,
			"window_id": wid,
			"window": window_summary(after, wid),
		}

	def manage_workspace(
		self,
		args: dict[str, Any],
		*,
		override_restore: bool | None = None,
	) -> dict[str, Any]:
		action = _require_nonempty_str(args.get("action"), "action")
		if action not in WORKSPACE_ACTIONS:
			raise NiriError(f"不支持的 action={action!r}；可选：{', '.join(WORKSPACE_ACTIONS)}。")

		raw = self.client.fetch_raw_state()
		snapshot = capture_focus(raw)
		restore = (
			_parse_bool(args.get("restore_focus"), action != "focus", "restore_focus")
			if override_restore is None
			else override_restore
		)

		has_target = args.get("workspace") is not None or args.get("workspace_id") is not None

		if action == "focus":
			ws, ref, focus_output = resolve_workspace(
				raw,
				workspace=args.get("workspace"),
				workspace_id=args.get("workspace_id"),
				output=args.get("output"),
				default_output=snapshot.get("output"),
				allow_create=True,
			)
			if "Name" in ref:
				raise NiriError(f"未找到名称为 {ref['Name']!r} 的工作区。")
			if focus_output is not None:
				cur_out = (raw.get("focused_output") or {}).get("name")
				if cur_out != focus_output:
					self.client.action({"FocusMonitor": {"output": focus_output}})
			self.client.action({"FocusWorkspace": {"reference": ref}})
			after = self.client.fetch_raw_state()
			focused_ws = next((w for w in after["workspaces"] if w.get("is_focused")), None)
			return {"ok": True, "action": action, "focused_workspace": focused_ws}

		if action in ("rename", "unset_name"):
			if has_target:
				ws, ref, _ = resolve_workspace(
					raw,
					workspace=args.get("workspace"),
					workspace_id=args.get("workspace_id"),
					output=args.get("output"),
					default_output=snapshot.get("output"),
					allow_create=False,
				)
			else:
				ws = next((w for w in raw["workspaces"] if w.get("is_focused")), None)
				if ws is None:
					raise NiriError("当前没有聚焦工作区，请指定 workspace 或 workspace_id。")
				ref = {"Id": ws["id"]}

			if action == "rename":
				new_name = _require_nonempty_str(args.get("name"), "name")
				self.client.action({"SetWorkspaceName": {"name": new_name, "workspace": ref}})
			else:
				self.client.action({"UnsetWorkspaceName": {"reference": ref}})

			after = self.client.fetch_raw_state()
			target_id = ws["id"] if ws else None
			updated = next((w for w in after["workspaces"] if w["id"] == target_id), None)
			return {"ok": True, "action": action, "workspace": updated}

		if action == "move_to_monitor":
			target_out_raw = args.get("target_output")
			if target_out_raw is None:
				raise NiriError("move_to_monitor 需要显式传入 target_output（目标显示器名）。")
			target_out = resolve_output(raw, target_out_raw)
			if has_target:
				ws, ref, _ = resolve_workspace(
					raw,
					workspace=args.get("workspace"),
					workspace_id=args.get("workspace_id"),
					output=args.get("output"),
					default_output=snapshot.get("output"),
					allow_create=False,
				)
			else:
				ws = next((w for w in raw["workspaces"] if w.get("is_focused")), None)
				if ws is None:
					raise NiriError("当前没有聚焦工作区，请指定 workspace 或 workspace_id。")
				ref = {"Id": ws["id"]}
			self.client.action({"MoveWorkspaceToMonitor": {"output": target_out, "reference": ref}})
			if restore:
				restore_focus_state(self.client, snapshot)
			after = self.client.fetch_raw_state()
			updated = next((w for w in after["workspaces"] if w["id"] == ws["id"]), None)
			return {"ok": True, "action": action, "target_output": target_out, "workspace": updated}

		# move_to_index
		idx = _require_int(args.get("index"), "index", minimum=1)
		if has_target:
			ws, ref, _ = resolve_workspace(
				raw,
				workspace=args.get("workspace"),
				workspace_id=args.get("workspace_id"),
				output=args.get("output"),
				default_output=snapshot.get("output"),
				allow_create=False,
			)
		else:
			ws = next((w for w in raw["workspaces"] if w.get("is_focused")), None)
			if ws is None:
				raise NiriError("当前没有聚焦工作区，请指定 workspace 或 workspace_id。")
			ref = {"Id": ws["id"]}

		need_focus = snapshot.get("workspace_id") != ws["id"]
		if need_focus:
			self.client.action({"FocusWorkspace": {"reference": ref}})
		try:
			self.client.action({"MoveWorkspaceToIndex": {"index": idx, "reference": ref}})
		finally:
			if restore and need_focus:
				restore_focus_state(self.client, snapshot)
		after = self.client.fetch_raw_state()
		updated = next((w for w in after["workspaces"] if w["id"] == ws["id"]), None)
		return {"ok": True, "action": action, "index": idx, "workspace": updated}

	def batch_arrange(self, args: dict[str, Any]) -> dict[str, Any]:
		ops = args.get("operations")
		if not isinstance(ops, list) or not ops:
			raise NiriError("operations 必须是非空数组。")

		stop_on_error = _parse_bool(args.get("stop_on_error"), False, "stop_on_error")
		restore_focus = _parse_bool(args.get("restore_focus"), True, "restore_focus")
		final_window_id = args.get("final_window_id")
		final_workspace = args.get("final_workspace")
		final_workspace_id = args.get("final_workspace_id")
		final_output = args.get("final_output")

		raw_before = self.client.fetch_raw_state()
		snapshot = capture_focus(raw_before)
		closed_ids: set[int] = set()

		results: list[dict[str, Any]] = []
		succeeded = 0
		failed = 0

		for idx, item in enumerate(ops):
			if not isinstance(item, dict):
				failed += 1
				results.append({"index": idx, "op": None, "ok": False, "error": "每条操作必须是对象。"})
				if stop_on_error:
					break
				continue

			op = item.get("op")
			try:
				if op == "move_window_to_workspace":
					res = self.move_window_to_workspace(item, override_restore=False)
				elif op == "move_window_to_monitor":
					res = self.move_window_to_monitor(item, override_restore=False)
				elif op == "organize_layout":
					res = self.organize_layout(item, override_restore=False)
					if item.get("action") == "close_window" and res.get("window_id") is not None:
						closed_ids.add(res["window_id"])
				elif op == "manage_workspace":
					res = self.manage_workspace(item, override_restore=False)
				else:
					raise NiriError(
						f"不支持的 op={op!r}；可选：move_window_to_workspace、move_window_to_monitor、organize_layout、manage_workspace。"
					)
				succeeded += 1
				results.append({"index": idx, "op": op, "ok": True, "detail": res})
			except NiriError as exc:
				failed += 1
				results.append({"index": idx, "op": op, "ok": False, "error": str(exc)})
				if stop_on_error:
					break

		focus_final: dict[str, Any] = {}
		focus_warning: str | None = None
		try:
			if final_window_id is not None:
				raw_now = self.client.fetch_raw_state()
				win = resolve_window(raw_now, final_window_id)
				self.client.action({"FocusWindow": {"id": win["id"]}})
				focus_final = {"window_id": win["id"]}
			elif final_workspace is not None or final_workspace_id is not None:
				self.manage_workspace(
					{
						"action": "focus",
						"workspace": final_workspace,
						"workspace_id": final_workspace_id,
						"output": final_output,
					},
					override_restore=False,
				)
				raw_now = self.client.fetch_raw_state()
				fws = next((w for w in raw_now["workspaces"] if w.get("is_focused")), None)
				focus_final = {"workspace_id": fws["id"], "output": fws.get("output")} if fws else {}
			elif restore_focus:
				exclude = snapshot["window_id"] if snapshot.get("window_id") in closed_ids else None
				focus_final = restore_focus_state(self.client, snapshot, exclude_window_id=exclude)
		except NiriError as exc:
			focus_warning = str(exc)

		raw_after = self.client.fetch_raw_state()
		payload: dict[str, Any] = {
			"total": len(ops),
			"executed": len(results),
			"succeeded": succeeded,
			"failed": failed,
			"results": results,
			"focus_after": focus_final,
			"state": build_desktop_state(self.client, raw_after),
		}
		if focus_warning:
			payload["focus_warning"] = focus_warning
		return payload


TOOLS: list[dict[str, Any]] = [
	{
		"name": "get_desktop_state",
		"description": (
			"一次性返回当前 Niri 桌面的所有显示器（outputs）、工作区（workspaces）与窗口（windows，"
			"含 id、app_id、title、workspace_id、workspace_idx、workspace_name、output、is_focused、"
			"is_floating、column、row、tile_size），避免多轮查询。"
		),
		"inputSchema": {
			"type": "object",
			"properties": {
				"include_modes": {
					"type": "boolean",
					"description": "是否包含显示器完整分辨率模式列表（默认 false，输出更精简）。",
				}
			},
			"additionalProperties": False,
		},
	},
	{
		"name": "move_window_to_workspace",
		"description": (
			"将指定 window_id（缺省为当前聚焦窗口）移动到目标工作区（支持按 index、名称或 workspace_id）。"
			"多显示器下按 index 移动时可传 output 消歧；默认不抢占焦点（focus=false）。"
		),
		"inputSchema": {
			"type": "object",
			"properties": {
				"window_id": {"type": "integer", "minimum": 1, "description": "目标窗口 ID；缺省使用当前聚焦窗口。"},
				"workspace": {
					"oneOf": [{"type": "integer", "minimum": 1}, {"type": "string", "minLength": 1}],
					"description": "目标工作区序号（>=1）或已命名工作区名称。",
				},
				"workspace_id": {"type": "integer", "minimum": 1, "description": "目标工作区唯一 ID（跨显示器无歧义）。"},
				"output": {"type": "string", "description": "目标显示器名（如 DP-1 / HDMI-A-1），用于按 index 消歧。"},
				"focus": {"type": "boolean", "description": "移动后是否将焦点跟随到目标窗口（默认 false）。"},
				"restore_focus": {"type": "boolean", "description": "focus=false 时是否恢复操作前焦点（默认 true）。"},
			},
			"additionalProperties": False,
		},
	},
	{
		"name": "move_window_to_monitor",
		"description": (
			"将指定 window_id（缺省为当前聚焦窗口）移动到指定显示器（如 DP-1 / HDMI-A-1），"
			"可选同时指定该显示器上的目标工作区。"
		),
		"inputSchema": {
			"type": "object",
			"required": ["output"],
			"properties": {
				"window_id": {"type": "integer", "minimum": 1, "description": "目标窗口 ID；缺省使用当前聚焦窗口。"},
				"output": {"type": "string", "minLength": 1, "description": "目标显示器名（如 DP-1 / HDMI-A-1）。"},
				"workspace": {
					"oneOf": [{"type": "integer", "minimum": 1}, {"type": "string", "minLength": 1}],
					"description": "可选：移动到目标显示器后进一步放入的工作区 index 或名称。",
				},
				"focus": {"type": "boolean", "description": "移动后是否跟随聚焦到该窗口（默认 false）。"},
				"restore_focus": {"type": "boolean", "description": "focus=false 时是否恢复操作前焦点（默认 true）。"},
			},
			"additionalProperties": False,
		},
	},
	{
		"name": "organize_layout",
		"description": (
			"调整窗口布局：支持设置列宽（width 如 '50%' / '66.667%' / '100%' / '+10%' / '960' / 'half' / 'two_thirds' / 'full'）、"
			"切换浮动/平铺、合并/拆出列（consume_or_expel_left/right、consume_into_column、expel_from_column）、"
			"移动列顺序、切换标签页显示、全屏、聚焦或关闭指定窗口。"
		),
		"inputSchema": {
			"type": "object",
			"required": ["action"],
			"properties": {
				"action": {
					"type": "string",
					"enum": list(ORGANIZE_ACTIONS),
					"description": "布局操作类型。",
				},
				"window_id": {"type": "integer", "minimum": 1, "description": "目标窗口 ID；缺省使用当前聚焦窗口。"},
				"width": {
					"type": "string",
					"description": "set_column_width 使用，如 '50%'、'66.667%'、'100%'、'+10%'、'-10%'、'960'、'half'、'third'、'two_thirds'、'full'。",
				},
				"index": {
					"type": "integer",
					"minimum": 1,
					"description": "move_column_to_index 使用，目标列序号（从 1 开始）。",
				},
				"display": {
					"type": "string",
					"enum": ["normal", "tabbed"],
					"description": "set_column_display 使用，列显示模式。",
				},
				"restore_focus": {
					"type": "boolean",
					"description": "对需临时聚焦的动作，执行后是否恢复原焦点（默认 true；focus_window 默认不恢复）。",
				},
			},
			"additionalProperties": False,
		},
	},
	{
		"name": "manage_workspace",
		"description": "管理工作区：切换焦点（focus）、重命名（rename）、清除名称（unset_name）、跨显示器移动（move_to_monitor）或调整序号（move_to_index）。",
		"inputSchema": {
			"type": "object",
			"required": ["action"],
			"properties": {
				"action": {
					"type": "string",
					"enum": list(WORKSPACE_ACTIONS),
					"description": "工作区操作类型。",
				},
				"workspace": {
					"oneOf": [{"type": "integer", "minimum": 1}, {"type": "string", "minLength": 1}],
					"description": "目标工作区序号（>=1）或名称；rename/unset_name/move_* 缺省使用当前聚焦工作区。",
				},
				"workspace_id": {"type": "integer", "minimum": 1, "description": "目标工作区唯一 ID。"},
				"output": {"type": "string", "description": "用于按 index 定位工作区的显示器名。"},
				"target_output": {"type": "string", "description": "move_to_monitor 使用的目标显示器名。"},
				"name": {"type": "string", "description": "rename 使用的新名称。"},
				"index": {"type": "integer", "minimum": 1, "description": "move_to_index 使用的新序号（>=1）。"},
				"restore_focus": {"type": "boolean", "description": "非 focus 操作执行后是否恢复原焦点（默认 true）。"},
			},
			"additionalProperties": False,
		},
	},
	{
		"name": "batch_arrange",
		"description": (
			"按顺序批量执行一组桌面整理操作（避免多轮往返），结束后可选恢复原焦点或停在指定工作区/窗口，"
			"并返回执行摘要与整理后的完整桌面状态。"
		),
		"inputSchema": {
			"type": "object",
			"required": ["operations"],
			"properties": {
				"operations": {
					"type": "array",
					"minItems": 1,
					"description": "按顺序执行的操作列表；每项含 op 字段（move_window_to_workspace / move_window_to_monitor / organize_layout / manage_workspace）及对应参数。",
					"items": {
						"type": "object",
						"required": ["op"],
						"properties": {
							"op": {
								"type": "string",
								"enum": [
									"move_window_to_workspace",
									"move_window_to_monitor",
									"organize_layout",
									"manage_workspace",
								],
							},
							"action": {"type": "string"},
							"window_id": {"type": "integer", "minimum": 1},
							"workspace": {
								"oneOf": [{"type": "integer", "minimum": 1}, {"type": "string", "minLength": 1}],
							},
							"workspace_id": {"type": "integer", "minimum": 1},
							"output": {"type": "string"},
							"target_output": {"type": "string"},
							"name": {"type": "string"},
							"width": {"type": "string"},
							"index": {"type": "integer", "minimum": 1},
							"display": {"type": "string", "enum": ["normal", "tabbed"]},
							"focus": {"type": "boolean"},
						},
					},
				},
				"stop_on_error": {"type": "boolean", "description": "某步失败时是否立即中止后续步骤（默认 false）。"},
				"restore_focus": {"type": "boolean", "description": "批处理结束时若未指定 final_window_id / final_workspace，是否恢复开始前焦点（默认 true）。"},
				"final_window_id": {"type": "integer", "minimum": 1, "description": "批处理结束后停留在指定窗口。"},
				"final_workspace": {
					"oneOf": [{"type": "integer", "minimum": 1}, {"type": "string", "minLength": 1}],
					"description": "批处理结束后停留在指定工作区（index 或名称）。",
				},
				"final_workspace_id": {"type": "integer", "minimum": 1, "description": "批处理结束后停留在指定 workspace_id。"},
				"final_output": {"type": "string", "description": "final_workspace 为 index 时用于消歧的显示器名。"},
			},
			"additionalProperties": False,
		},
	},
]


def send_json(message: dict[str, Any]) -> None:
	raw = (json.dumps(message, ensure_ascii=False) + "\n").encode("utf-8")
	sys.stdout.buffer.write(raw)
	sys.stdout.buffer.flush()


def jsonrpc_result(msg_id: Any, result: Any) -> dict[str, Any]:
	return {"jsonrpc": "2.0", "id": msg_id, "result": result}


def jsonrpc_error(msg_id: Any, code: int, message: str) -> dict[str, Any]:
	return {"jsonrpc": "2.0", "id": msg_id, "error": {"code": code, "message": message}}


def dispatch_tool(tools: NiriMcpTools, name: str, arguments: dict[str, Any]) -> tuple[dict[str, Any], bool]:
	handlers = {
		"get_desktop_state": tools.get_desktop_state,
		"move_window_to_workspace": tools.move_window_to_workspace,
		"move_window_to_monitor": tools.move_window_to_monitor,
		"organize_layout": tools.organize_layout,
		"manage_workspace": tools.manage_workspace,
		"batch_arrange": tools.batch_arrange,
	}
	handler = handlers.get(name)
	if handler is None:
		return {"error": f"未知工具：{name}"}, True
	try:
		return handler(arguments), False
	except NiriError as exc:
		return {"error": str(exc)}, True
	except Exception as exc:
		return {"error": f"执行失败（{type(exc).__name__}）：{exc}"}, True


def handle_message(tools: NiriMcpTools, message: Any) -> dict[str, Any] | None:
	if not isinstance(message, dict) or message.get("jsonrpc") != "2.0":
		return jsonrpc_error(None, -32600, "Invalid Request")

	method = message.get("method")
	has_id = "id" in message
	msg_id = message.get("id")
	params = message.get("params") or {}

	if not isinstance(method, str):
		return jsonrpc_error(msg_id if has_id else None, -32600, "Invalid Request")

	# 通知消息无需响应。
	if not has_id:
		return None

	if method == "initialize":
		client_proto = params.get("protocolVersion") if isinstance(params, dict) else None
		proto = client_proto if client_proto in SUPPORTED_PROTOCOLS else DEFAULT_PROTOCOL
		return jsonrpc_result(
			msg_id,
			{
				"protocolVersion": proto,
				"capabilities": {"tools": {"listChanged": False}},
				"serverInfo": {"name": SERVER_NAME, "version": SERVER_VERSION},
				"instructions": (
					"Niri 桌面控制服务：先用 get_desktop_state 一次获取全部显示器、工作区和窗口，"
					"多步整理优先用 batch_arrange 以减少往返并自动恢复焦点。"
				),
			},
		)

	if method == "ping":
		return jsonrpc_result(msg_id, {})

	if method == "tools/list":
		return jsonrpc_result(msg_id, {"tools": TOOLS})

	if method == "tools/call":
		if not isinstance(params, dict):
			return jsonrpc_error(msg_id, -32602, "Invalid params")
		name = params.get("name")
		arguments = params.get("arguments")
		if not isinstance(name, str):
			return jsonrpc_error(msg_id, -32602, "Tool name must be a string")
		if arguments is None:
			arguments = {}
		if not isinstance(arguments, dict):
			return jsonrpc_error(msg_id, -32602, "Tool arguments must be an object")
		payload, is_error = dispatch_tool(tools, name, arguments)
		return jsonrpc_result(
			msg_id,
			{
				"content": [{"type": "text", "text": json.dumps(payload, ensure_ascii=False, indent=2)}],
				"isError": is_error,
			},
		)

	return jsonrpc_error(msg_id, -32601, f"Method not found: {method}")


def serve_stdio(explicit_socket: str | None = None) -> int:
	tools = NiriMcpTools(NiriClient(explicit_socket=explicit_socket))
	for raw_line in sys.stdin.buffer:
		line = raw_line.decode("utf-8", errors="replace").strip()
		if not line:
			continue
		try:
			message = json.loads(line)
		except json.JSONDecodeError as exc:
			send_json(jsonrpc_error(None, -32700, f"Parse error: {exc}"))
			continue
		response = handle_message(tools, message)
		if response is not None:
			send_json(response)
	return 0


def main() -> int:
	parser = argparse.ArgumentParser(description="轻量级 Niri 桌面控制 MCP Server（stdio）")
	parser.add_argument("--socket", default=None, help="显式指定 Niri IPC socket 路径（缺省自动发现）")
	args = parser.parse_args()
	return serve_stdio(explicit_socket=args.socket)


if __name__ == "__main__":
	sys.exit(main())
