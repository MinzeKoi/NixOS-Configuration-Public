# ====== 状态栏标题：搜索窗口、操作菜单、复制完整标题 ======
import argparse
import json
import os
import subprocess


def run(args, **kwargs):
	return subprocess.run(args, capture_output=True, text=True, timeout=5, **kwargs)


def query(name):
	result = run(['niri', 'msg', '--json', name])
	if result.returncode:
		raise RuntimeError('无法读取窗口信息')
	return json.loads(result.stdout)


def notify(message):
	run(['desktop-notify-replace', 'window-actions', '窗口操作', message])


def choose(rows, prompt):
	# 通过序号映射真实 ID，不把窗口标题或应用名当作命令执行。
	lines = [' '.join(str(row).split()) for row in rows]
	if os.environ['WAYBAR_MENU_BACKEND'] == 'noctalia':
		# Noctalia 返回候选原文，用描述列区分相同标题并拒绝自由输入。
		candidates = [f'{line}\t{index}' for index, line in enumerate(lines, 1)]
		result = subprocess.run(['noctalia', 'dmenu', '--prompt', prompt],
			input='\n'.join(candidates), capture_output=True, text=True)
		selected = result.stdout.rstrip('\n')
		return candidates.index(selected) if result.returncode == 0 and selected in candidates else None
	result = subprocess.run(['fuzzel', '--config', os.environ['WAYBAR_MENU_CONFIG'],
		'--dmenu', '--index', '--prompt', prompt,
		'--lines', '12', '--width', '65'], input='\n'.join(lines), capture_output=True, text=True)
	if result.returncode:
		return None
	try:
		index = int(result.stdout.strip())
	except ValueError:
		return None
	return index if 0 <= index < len(rows) else None


def action(name, *args):
	result = run(['niri', 'msg', 'action', name, *map(str, args)])
	if result.returncode:
		notify('操作未完成，窗口可能已经关闭或移动')


def exists(window_id):
	return any(window['id'] == window_id for window in query('windows'))


def search():
	windows = query('windows')
	workspaces = {workspace['id']: workspace for workspace in query('workspaces')}
	windows.sort(key=lambda window: (window.get('is_focused', False),
		-(window.get('focus_timestamp') or {}).get('secs', 0),
		-(window.get('focus_timestamp') or {}).get('nanos', 0), window['id']))
	rows = []
	for window in windows:
		workspace = workspaces.get(window.get('workspace_id'), {})
		location = f"{workspace.get('output') or '未连接屏幕'} / {workspace.get('name') or workspace.get('idx', '?')}"
		rows.append(f"{window.get('app_id') or '未知应用'}  ·  {window.get('title') or '无标题'}  [{location}]")
	if not rows:
		return
	index = choose(rows, '切换窗口 > ')
	if index is not None and exists(windows[index]['id']):
		action('focus-window', '--id', windows[index]['id'])


def move(window_id):
	# 编号只在所属显示器内唯一，因此移动菜单仅列出窗口所在屏幕的工作区。
	windows = query('windows')
	window = next((item for item in windows if item['id'] == window_id), None)
	workspaces = query('workspaces')
	current = next((item for item in workspaces if window and item['id'] == window.get('workspace_id')), None)
	if current is None:
		return
	targets = sorted((item for item in workspaces if item.get('output') == current.get('output')
		and item['id'] != current['id']), key=lambda item: item['idx'])
	if not targets:
		notify('当前屏幕没有其他工作区')
		return
	index = choose([f"工作区 {item['idx']}  {item.get('name') or ''}" for item in targets], '移动到 > ')
	if index is None or not exists(window_id):
		return
	# 菜单停留期间编号可能改变，按工作区 ID 重新取得当前编号。
	latest = query('workspaces')
	target = next((item for item in latest if item['id'] == targets[index]['id']), None)
	window = next((item for item in query('windows') if item['id'] == window_id), None)
	origin = next((item for item in latest if window and item['id'] == window.get('workspace_id')), None)
	if not target or not origin or target.get('output') != origin.get('output'):
		notify('工作区已改变，请重新选择')
		return
	action('move-window-to-workspace', '--window-id', window_id, target.get('name') or target['idx'])


def move_monitor(window):
	workspaces = {item['id']: item for item in query('workspaces')}
	origin = workspaces.get(window.get('workspace_id'), {}).get('output')
	outputs = sorted(name for name, output in query('outputs').items()
		if output.get('logical') is not None and name != origin)
	if not outputs:
		notify('没有其他已启用的显示器')
		return
	index = 0 if len(outputs) == 1 else choose(outputs, '移动到屏幕 > ')
	if index is not None and exists(window['id']):
		action('move-window-to-monitor', '--id', window['id'], outputs[index])


def menu(window):
	# 在打开启动器前保存窗口 ID，避免焦点改变后误操作其他窗口。
	window_id = window['id']
	rows = ['切换浮动／平铺', '切换最大化', '切换全屏', '移动到工作区…', '移动到其他屏幕…', '关闭窗口']
	index = choose(rows, '窗口操作 > ')
	if index is None or not exists(window_id):
		return
	if index == 3:
		move(window_id)
	elif index == 4:
		move_monitor(window)
	else:
		actions = {0: 'toggle-window-floating', 1: 'maximize-window-to-edges',
			2: 'fullscreen-window', 5: 'close-window'}
		action(actions[index], '--id', window_id)


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument('operation', choices=('search', 'menu', 'copy', 'close', 'move-monitor'))
	args = parser.parse_args()
	if args.operation == 'search':
		search()
		return
	window = next((item for item in query('windows') if item.get('is_focused')), None)
	if window is None:
		return
	if args.operation == 'menu':
		menu(window)
	elif args.operation == 'close':
		action('close-window', '--id', window['id'])
	elif args.operation == 'move-monitor':
		move_monitor(window)
	else:
		title = window.get('title') or window.get('app_id')
		if title and not run(['wl-copy', '--type', 'text/plain;charset=utf-8'], input=title).returncode:
			notify('已复制窗口标题' if window.get('title') else '已复制应用 ID')


if __name__ == '__main__':
	try:
		main()
	except (OSError, ValueError, RuntimeError, subprocess.SubprocessError):
		# 会话退出、启动器取消或窗口关闭时安静结束，不留下后台进程。
		pass
