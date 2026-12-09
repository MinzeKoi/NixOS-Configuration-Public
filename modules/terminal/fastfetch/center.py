"""将开机 fastfetch 的彩色文本作为一个整体居中，窗口缩放后重新排版。"""

import os
import select
import signal
import subprocess
import sys
import termios
import tty

import pyte
from wcwidth import wcswidth


# ====== 捕获并排版欢迎内容 ======
COLORS = {
	"black": 0, "red": 1, "green": 2, "brown": 3,
	"blue": 4, "magenta": 5, "cyan": 6, "white": 7,
	"brightblack": 8, "brightred": 9, "brightgreen": 10,
	"brightbrown": 11, "brightblue": 12, "brightmagenta": 13,
	"brightcyan": 14, "brightwhite": 15,
}


def style(cell):
	codes = ["0"]
	for attr, code in (("bold", "1"), ("italics", "3"), ("underscore", "4"),
			("blink", "5"), ("reverse", "7"), ("strikethrough", "9")):
		if getattr(cell, attr, False):
			codes.append(code)
	for color, prefix in ((cell.fg, "38"), (cell.bg, "48")):
		if color in COLORS:
			codes.append(f"{prefix};5;{COLORS[color]}")
		elif len(color) == 6 and color != "default":
			codes.append(prefix + ";2;" + ";".join(str(int(color[i:i + 2], 16)) for i in (0, 2, 4)))
	return "\033[" + ";".join(codes) + "m"


def capture(command):
	# fastfetch 会回移光标把信息放到 Logo 右侧，不能简单按换行或字符数测量。
	output = subprocess.check_output([
		*command, "--pipe", "false", "--hide-cursor", "false",
		"--disable-linewrap", "false",
	], text=True)
	screen = pyte.Screen(240, 64)
	stream = pyte.Stream(screen)
	stream.feed(output.replace("\n", "\r\n"))
	occupied = [(y, x) for y, row in screen.buffer.items()
		for x, cell in row.items() if cell.data.strip()]
	if not occupied:
		return []
	top = min(y for y, _ in occupied)
	bottom = max(y for y, _ in occupied)
	left = min(x for _, x in occupied)
	right = max(x + max(1, wcswidth(screen.buffer[y][x].data)) for y, x in occupied)
	rows = [[screen.buffer[y][x] for x in range(left, right)] for y in range(top, bottom + 1)]
	del stream, screen
	return rows


def render(rows, columns, lines):
	top = max(0, (lines - len(rows)) // 2)
	left = max(0, (columns - max(map(len, rows), default=0)) // 2)
	parts = ["\033[0m\033[2J\033[H"]
	for y, row in enumerate(rows[:lines]):
		parts.append(f"\033[{top + y + 1};{left + 1}H")
		previous = None
		for x, cell in enumerate(row[:columns]):
			# 宽字符的后半格由终端绘制；过窄时保留完整字符并裁去超出部分。
			if not cell.data or x + max(1, wcswidth(cell.data)) > columns - left:
				continue
			current = style(cell)
			if current != previous:
				parts.append(current)
				previous = current
			parts.append(cell.data)
	parts.append("\033[0m")
	return "".join(parts)


# ====== 按键、信号与终端恢复 ======
def main():
	rows = capture(sys.argv[1:])
	input_fd = sys.stdin.fileno()
	original_mode = termios.tcgetattr(input_fd)
	signal_read, signal_write = os.pipe2(os.O_NONBLOCK | os.O_CLOEXEC)
	# 让缩放和退出信号唤醒 select，避免信号恰好在重绘与等待之间到达。
	previous_wakeup = signal.set_wakeup_fd(signal_write)
	exit_signals = (signal.SIGTERM, signal.SIGINT)
	for signum in (*exit_signals, signal.SIGWINCH):
		signal.signal(signum, lambda *_: None)
	try:
		tty.setcbreak(input_fd)
		sys.stdout.write("\033[?1049h\033[?25l\033[?7l")
		redraw = True
		while True:
			if redraw:
				size = os.get_terminal_size(sys.stdout.fileno())
				sys.stdout.write(render(rows, size.columns, size.lines))
				sys.stdout.flush()
			ready, _, _ = select.select([input_fd, signal_read], [], [])
			redraw = signal_read in ready
			if redraw:
				received = os.read(signal_read, 4096)
				for signum in exit_signals:
					if signum in received:
						raise SystemExit(128 + signum)
			if input_fd in ready:
				key = os.read(input_fd, 1)
				if key in (b"", b"q", b"\x1b", b"\r", b"\n"):
					return
				if key == b" ":
					break
	finally:
		try:
			termios.tcsetattr(input_fd, termios.TCSADRAIN, original_mode)
			sys.stdout.write("\033[0m\033[?7h\033[?1049l\033[?25h")
			sys.stdout.flush()
		finally:
			signal.set_wakeup_fd(previous_wakeup)
			os.close(signal_write)
			os.close(signal_read)
	os.execvp("fish", ["fish"])


if __name__ == "__main__":
	main()
