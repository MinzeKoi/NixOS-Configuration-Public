import json
import os
import random
import subprocess
import sys
import tomllib
from pathlib import Path


STATE_FILE = Path(os.environ["NOCTALIA_WALLPAPER_STATE"])
LIBRARY = Path(os.environ["NOCTALIA_WALLPAPER_LIBRARY"])
MAIN_OUTPUT = os.environ["NOCTALIA_WALLPAPER_MAIN_OUTPUT"]
FALLBACK = LIBRARY / "nix-wallpaper-nineish-dark-gray.png"
IMAGE_SUFFIXES = {".bmp", ".gif", ".jpeg", ".jpg", ".png", ".webp"}


def wallpaper_state():
	try:
		with STATE_FILE.open("rb") as state:
			return tomllib.load(state).get("wallpaper", {})
	except FileNotFoundError:
		return {}


def selection(state):
	default = Path(state.get("default", {}).get("path", FALLBACK)).expanduser()
	if not default.is_file():
		default = FALLBACK
	paths = {"All": default}
	for output, entry in state.get("monitors", {}).items():
		path = Path(entry.get("path", "")).expanduser()
		if path.is_file():
			paths[output] = path
	return paths


def ipc(*arguments):
	subprocess.run(["noctalia", "msg", *arguments], check=True)


def main(command):
	state = wallpaper_state()
	paths = selection(state)
	if command == "list":
		print(json.dumps([
			{"monitor": output, "wallpaper": str(path)}
			for output, path in paths.items()
		]))
	elif command == "palette":
		primary = str(paths.get(MAIN_OUTPUT, paths["All"]))
		# 只调整取色来源，保留每块屏幕的已选图片。
		if state.get("last", {}).get("path") != primary:
			ipc("config-set", "wallpaper.last.path", json.dumps(primary, ensure_ascii=False))
	elif command == "random":
		images = [
			path for path in LIBRARY.iterdir()
			if path.is_file() and path.suffix.lower() in IMAGE_SUFFIXES
		]
		current = paths["All"].resolve()
		other_images = [path for path in images if path.resolve() != current]
		if images:
			ipc("wallpaper-set", str(random.choice(other_images or images)))
	else:
		raise SystemExit(f"未知的壁纸命令：{command}")


if __name__ == "__main__":
	main(sys.argv[1])
