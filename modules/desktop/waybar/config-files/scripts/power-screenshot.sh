# ====== Niri 截图菜单，仅保留当前桌面的截图与 Satty 编辑 ======
if [[ "$WAYBAR_MENU_BACKEND" == noctalia ]]; then
	menu=(noctalia dmenu --prompt "截图 > ")
else
	menu=(fuzzel --dmenu --prompt "截图 > ")
fi
choice=$(printf '%s\n' \
	"区域截图" "全屏截图" "窗口截图" \
	"区域截图并编辑" "全屏截图并编辑" "窗口截图并编辑" \
	| "${menu[@]}") || exit 0

case "$choice" in
	区域截图|区域截图并编辑) action=screenshot ;;
	全屏截图|全屏截图并编辑) action=screenshot-screen ;;
	窗口截图|窗口截图并编辑) action=screenshot-window ;;
	*) exit 0 ;;
esac

if [[ "$choice" != *并编辑 ]]; then
	# 普通截图遵循 Niri 的保存路径设置，同时进入剪贴板。
	exec niri msg action "$action"
fi

capture_dir=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/waybar-shot.XXXXXX")
trap 'rm -rf -- "$capture_dir"' EXIT
capture="$capture_dir/capture.png"
niri msg action "$action" --path "$capture"

# 区域选择是异步操作，取消后不生成文件；等待最多一分钟。
for ((i=0; i<1200; i++)); do
	if [[ -s "$capture" ]]; then
		output_dir="$HOME/Pictures/Screenshots/Edited"
		mkdir -p -- "$output_dir"
		output="$output_dir/Screenshot_$(date +'%Y-%m-%d_%H-%M-%S_%N').png"
		satty --filename "$capture" --output-filename "$output"
		if [[ -s "$output" ]]; then
			wl-copy --type image/png < "$output"
			notify-send "截图" "已保存编辑后的截图，并复制到剪贴板"
		fi
		exit 0
	fi
	sleep 0.05
done
