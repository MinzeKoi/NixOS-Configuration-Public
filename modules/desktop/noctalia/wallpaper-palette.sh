# ====== 读取 Waypaper 选图，找不到有效状态时沿用默认壁纸 ======
read_waypaper() {
	python3 - "$1" <<'PY'
import configparser
import os
from pathlib import Path
import sys


def wallpapers(path, section):
	ini = configparser.ConfigParser(interpolation=None)
	ini.read(path, encoding="utf-8")
	monitors = ini.get(section, "monitors", fallback="All").splitlines()
	images = [Path(image).expanduser() for image in ini.get(section, "wallpaper", fallback="").splitlines()]
	return dict(zip(monitors, images)), images


try:
	defaults, _ = wallpapers(os.environ["WAYPAPER_CONFIG"], "Settings")
	selected, images = wallpapers(os.environ["WAYPAPER_STATE"], "State")
	# 与仓库的 Waypaper 补丁一致，状态里有已删除的图片时退回配置。
	paths = selected if images and all(image.is_file() for image in images) else defaults
	image = paths.get(sys.argv[1], paths.get("All"))
	if image is not None and image.is_file():
		print(image)
except (OSError, UnicodeError, configparser.Error):
	sys.exit("无法读取 Waypaper 壁纸状态")
PY
}

if [[ -z "${NOCTALIA_WALLPAPER_SELECTION:-}" ]]; then
	image=$(read_waypaper "$1")
	[[ -n "$image" ]] || exit 0
fi

# ====== 取主屏壁纸配色，等待登录时的 Noctalia IPC ======
sync_palette() {
	if [[ -n "${NOCTALIA_WALLPAPER_SELECTION:-}" ]]; then
		"$NOCTALIA_WALLPAPER_SELECTION" palette
	else
		local current
		current=$(noctalia msg wallpaper-get) || return 1
		if [[ "$current" != "$image" ]]; then
			noctalia msg wallpaper-set "$image"
		fi
	fi
}

for ((attempt = 0; ; attempt++)); do
	if sync_palette >/dev/null 2>&1; then
		exit 0
	fi
	if ((attempt == 20)); then
		echo "Noctalia 壁纸配色同步超时" >&2
		exit 1
	fi
	sleep 0.5
done
