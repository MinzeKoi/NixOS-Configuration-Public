# ====== 聚焦窗口标题：按应用与站点清理，悬停保留完整原文 ======
import html
import json
import os
import re
import socket
import sys


def clean_title(title, app_id):
	# 终端标题会随命令变化，按应用标识统一显示。
	if app_id.lower() == 'alacritty':
		return '终端'
	# SPlayer 去掉应用后缀及最右侧的歌手段，只显示歌名。
	splayer_match = re.fullmatch(r'(.*) \| SPlayer', title)
	if splayer_match is not None:
		return splayer_match[1].rsplit(' - ', 1)[0]
	# VS Code 去掉应用后缀和最右侧的工作区段，保留文件名中的下划线与标签。
	code_match = re.fullmatch(r'(.*) - Visual Studio Code', title)
	if code_match is not None:
		return code_match[1].rsplit(' - ', 1)[0]
	# Obsidian 只保留笔记名，库名与应用版本不占用标题空间。
	obsidian_match = re.fullmatch(r'(.*) - Obsidian(?: \d+(?:\.\d+)*)?', title)
	if obsidian_match is not None:
		return obsidian_match[1].rsplit(' - ', 1)[0]
	# WPS 仅显示文档名，移除常见文档扩展名，保留名称中的其他句点。
	wps_match = re.fullmatch(r'(.*) - WPS Office', title)
	if wps_match is not None:
		return re.sub(r'\.(?:docx?|xlsx?|pptx?|wps|wpt|et|ett|dps|dpt|pdf|odt|ods|odp|rtf|csv|txt)$', '', wps_match[1], flags=re.IGNORECASE)
	# Chrome 仅去掉应用后缀，保留网页标题本身。
	chrome_match = re.fullmatch(r'(.*) - Google Chrome', title)
	if chrome_match is not None:
		return chrome_match[1]
	# 浏览器后缀兼容短横线与长横线；其余应用的标题保持原样。
	match = re.fullmatch(r'(.*) [-—] Mozilla Firefox', title)
	if match is None:
		return title
	page_title = match[1]
	if re.fullmatch(r'哔哩哔哩 .*?-bilibili', page_title):
		return '哔哩哔哩 (゜-゜)つロ 干杯'
	# 无网站名的页面仅按已确认的分类后缀识别，不清理其他网站的下划线。
	if not re.search(r'_(?:哔哩哔哩.*|游戏热门视频|APEX英雄_游戏集锦)$', page_title):
		return page_title
	video_title = page_title.split('_', 1)[0]
	# 反复删除以兼容多个标签和嵌套标签，保留圆括号中的正文。
	while True:
		cleaned = re.sub(r'【[^【】]*】|\[[^\[\]]*\]|［[^［］]*］', '', video_title)
		if cleaned == video_title:
			break
		video_title = cleaned
	return ' '.join(video_title.split()) or '哔哩哔哩'


def emit(window):
	escape = (lambda text: text) if "--plain" in sys.argv[1:] else html.escape
	title = (window or {}).get('title') or ''
	app_id = (window or {}).get('app_id') or ''
	print(json.dumps({
		'text': escape(clean_title(title, app_id)),
		'tooltip': escape(title),
		'class': 'focused' if window else 'empty',
	}, ensure_ascii=False), flush=True)


def main():
	windows = {}
	focused_id = None
	previous = None
	# 事件流连接时会发送完整窗口列表，无需轮询或另行查询初始状态。
	with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
		connection.connect(os.environ['NIRI_SOCKET'])
		connection.sendall(b'"EventStream"\n')
		with connection.makefile('r', encoding='utf-8') as events:
			for line in events:
				event = json.loads(line)
				if 'WindowsChanged' in event:
					windows = {window['id']: window for window in event['WindowsChanged']['windows']}
					focused_id = next((window['id'] for window in windows.values() if window.get('is_focused')), None)
				elif 'WindowOpenedOrChanged' in event:
					window = event['WindowOpenedOrChanged']['window']
					windows[window['id']] = window
					if window.get('is_focused'):
						focused_id = window['id']
				elif 'WindowFocusChanged' in event:
					focused_id = event['WindowFocusChanged']['id']
				elif 'WindowClosed' in event:
					windows.pop(event['WindowClosed']['id'], None)
				else:
					continue
				window = windows.get(focused_id)
				current = (focused_id, (window or {}).get('title'), (window or {}).get('app_id'))
				if current != previous:
					emit(window)
					previous = current


if __name__ == '__main__':
	try:
		main()
	except (OSError, KeyError, ValueError):
		print('窗口标题事件流已断开，等待 Waybar 重新连接。', file=sys.stderr)
	finally:
		emit(None)
