pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
	id: root

	property var workspaces: []
	property var windows: new Map()
	property var scrollProgress: new Map()
	property var activeWindows: new Map()
	property bool overviewOpen: false
	property var wallpapers: new Map()

	// ====== 各屏独立开关，开启的屏幕共用一份采样 ======
	readonly property int spectrumBarCount: 48
	readonly property int spectrumPeak: 1000
	property var spectrum: []

	IpcHandler {
		target: "spectrum"

		function toggle(output: string): void {
			for (const panel of panels.instances) {
				if (panel.modelData.name === output) {
					panel.spectrumEnabled = !panel.spectrumEnabled;
					return;
				}
			}
			console.warn("桌面频谱找不到显示输出：" + output);
		}
	}

	Process {
		command: ["cava", "-p", Quickshell.env("DESKTOP_CAVA_CONFIG")]
		running: panels.instances.some(panel => panel.spectrumVisible)
		stdout: SplitParser {
			onRead: line => {
				const bars = line.trim().replace(/;$/, "").split(";").map(Number);
				if (bars.length === root.spectrumBarCount
					&& bars.every(value => value >= 0 && value <= root.spectrumPeak))
					root.spectrum = bars;
			}
		}
		onExited: root.spectrum = []
	}

	// ====== 从 Niri 的布局事件读取各屏幕当前工作区的横滚进度 ======
	function applyEvent(event) {
		if (event.OverviewOpenedOrClosed) {
			overviewOpen = event.OverviewOpenedOrClosed.is_open;
			return;
		}

		if (event.WorkspacesChanged) {
			workspaces = event.WorkspacesChanged.workspaces;
		} else if (event.WorkspaceActivated) {
			const workspace = workspaces.find(ws => ws.id === event.WorkspaceActivated.id);
			if (workspace) {
				for (const ws of workspaces) {
					if (ws.output === workspace.output)
						ws.is_active = ws.id === workspace.id;
				}
			}
		} else if (event.WorkspaceActiveWindowChanged) {
			const change = event.WorkspaceActiveWindowChanged;
			const workspace = workspaces.find(ws => ws.id === change.workspace_id);
			if (workspace)
				workspace.active_window_id = change.active_window_id;
		} else if (event.WindowsChanged) {
			windows = new Map(event.WindowsChanged.windows.map(window => [window.id, window]));
		} else if (event.WindowOpenedOrChanged) {
			const window = event.WindowOpenedOrChanged.window;
			windows.set(window.id, window);
		} else if (event.WindowClosed) {
			windows.delete(event.WindowClosed.id);
		} else if (event.WindowLayoutsChanged) {
			for (const [id, layout] of event.WindowLayoutsChanged.changes) {
				const window = windows.get(id);
				if (window)
					window.layout = layout;
			}
		} else {
			return;
		}
		Qt.callLater(updateLayout);
	}

	function updateLayout() {
		const activeOutputs = new Map(workspaces.filter(ws => ws.is_active && ws.output)
			.map(ws => [ws.id, ws.output]));
		const progress = new Map();
		for (const window of windows.values()) {
			const output = activeOutputs.get(window.workspace_id);
			const value = window.layout?.scrolling_layout_progress;
			if (output && Number.isFinite(value))
				progress.set(output, value);
		}
		scrollProgress = progress;
		activeWindows = new Map(workspaces.filter(ws => activeOutputs.has(ws.id))
			.map(ws => [ws.output, windows.get(ws.active_window_id)]));
	}

	Process {
		id: niriEvents
		command: ["niri", "msg", "--json", "event-stream"]
		running: true
		stdout: SplitParser {
			onRead: line => {
				try {
					root.applyEvent(JSON.parse(line));
				} catch (error) {
					console.warn("无法读取 Niri 布局事件：" + error);
				}
			}
		}
		onExited: {
			root.workspaces = [];
			root.windows = new Map();
			root.scrollProgress = new Map();
			root.activeWindows = new Map();
			root.overviewOpen = false;
			reconnect.restart();
		}
	}

	Timer {
		id: reconnect
		interval: 1000
		onTriggered: niriEvents.running = true
	}

	// ====== 手动选图和定时换图共用同一份状态 ======
	readonly property string selectionCommand: Quickshell.env("WALLPAPER_SELECTION_COMMAND")

	FileView {
		path: Quickshell.env("WALLPAPER_SELECTION_STATE")
			|| (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/waypaper/state.ini"
		watchChanges: true
		printErrors: false
		onFileChanged: readSelection.restart()
	}

	Timer {
		id: readSelection
		interval: 150
		running: true
		onTriggered: {
			if (selection.running)
				restart();
			else
				selection.running = true;
		}
	}

	Process {
		id: selection
		command: root.selectionCommand ? [root.selectionCommand, "list"] : ["waypaper", "--list"]
		stdout: StdioCollector {
			onStreamFinished: {
				// Waypaper 可能先输出枚举显示器失败的提示，最后一行才是 JSON。
				const result = text.trim().split("\n").pop();
				if (!result?.startsWith("[")) {
					console.warn("无法读取壁纸列表");
					return;
				}
				try {
					root.wallpapers = new Map(JSON.parse(result).map(entry => [
						entry.monitor, "file://" + entry.wallpaper.split("/").map(encodeURIComponent).join("/")
					]));
				} catch (error) {
					console.warn("无法解析壁纸列表：" + error);
				}
			}
		}
	}

	// ====== 每块屏幕的背景为横移留出裁切空间，Overview 中居中 ======
	Variants {
		id: panels
		model: Quickshell.screens

		PanelWindow {
			id: panel
			required property ShellScreen modelData
			readonly property url wallpaper: root.wallpapers.get(modelData.name) ?? root.wallpapers.get("All") ?? ""
			property bool spectrumEnabled: false
			readonly property bool covered: {
				if (root.overviewOpen)
					return false;
				const window = root.activeWindows.get(modelData.name);
				const layout = window?.layout;
				const size = layout?.tile_size;
				const pos = layout?.tile_pos_in_workspace_view;
				// 当前 Niri IPC 通过活动平铺窗口的尺寸和位置判断整屏遮挡。
				return !!(layout?.pos_in_scrolling_layout && size && pos
					&& pos[0] <= 1 && pos[1] <= 1
					&& pos[0] + size[0] >= width - 1 && pos[1] + size[1] >= height - 1);
			}
			readonly property bool spectrumVisible: spectrumEnabled && !covered

			screen: modelData
			visible: wallpaper.toString() !== "" || backdrop.front !== null || spectrumEnabled
			color: "transparent"
			anchors { top: true; bottom: true; left: true; right: true }
			exclusionMode: ExclusionMode.Ignore
			mask: Region {}
			WlrLayershell.layer: WlrLayer.Background
			WlrLayershell.namespace: "niri-wallpaper"

			Item {
				id: backdrop
				anchors.fill: parent
				clip: true
				property WallpaperLayer front: null
				property WallpaperLayer incoming: first
				readonly property int decodeHeight: Math.max(1, Math.round(height * Math.max(1, panel.devicePixelRatio || panel.modelData.devicePixelRatio || 1)))

				function loadSelection() {
					const selected = panel.wallpaper.toString();
					if (fade.running)
						return;
					if (!selected || selected === front?.imageSource) {
						incoming.imageSource = "";
						return;
					}
					incoming.imageSource = selected;
				}

				function imageStatusChanged(layer) {
					if (layer !== incoming)
						return;
					if (layer.imageStatus === Image.Error) {
						console.warn("无法加载壁纸：" + layer.imageSource);
						return;
					}
					if (layer.imageStatus !== Image.Ready || fade.running)
						return;
					if (!front) {
						layer.opacity = 1;
						finishTransition();
					} else {
						layer.z = 1;
						fade.start();
					}
				}

				function finishTransition() {
					const previous = front;
					front = incoming;
					incoming = previous ?? second;
					incoming.opacity = 0;
					incoming.imageSource = "";
					incoming.z = 0;
					front.z = 0;
					Qt.callLater(loadSelection);
				}

				Connections {
					target: panel
					function onWallpaperChanged() { Qt.callLater(backdrop.loadSelection); }
				}

				Component.onCompleted: Qt.callLater(loadSelection)

				// 旧图保留在下层，新图就绪后才淡入，避免切换时露出空白。
				NumberAnimation {
					id: fade
					target: backdrop.incoming
					property: "opacity"
					from: 0
					to: 1
					duration: 350
					easing.type: Easing.InOutQuad
					onFinished: backdrop.finishTransition()
				}

				WallpaperLayer { id: first }
				WallpaperLayer { id: second }

				component WallpaperLayer: Loader {
					id: wallpaperLayer
					property string imageSource: ""
					readonly property Image image: item as Image
					readonly property int imageStatus: image?.status ?? Image.Null
					onImageStatusChanged: backdrop.imageStatusChanged(wallpaperLayer)
					active: imageSource !== ""
					opacity: 0
					width: {
						const size = image?.sourceSize;
						const imageWidth = size?.height > 0 ? height * size.width / size.height : 0;
						return Math.max(backdrop.width * 1.30, imageWidth);
					}
					height: backdrop.height
					x: {
						const progress = root.overviewOpen ? 0.5 : (root.scrollProgress.get(panel.modelData.name) ?? 0.5);
						return (backdrop.width - width) * progress;
					}

					Behavior on x {
						NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
					}

					sourceComponent: /\.(gif|webp)$/i.test(imageSource) ? animated : still

					Component {
						id: still
						Image {
							source: wallpaperLayer.imageSource
							sourceSize.height: backdrop.decodeHeight
							fillMode: Image.PreserveAspectCrop
							asynchronous: true
						}
					}

					Component {
						id: animated
						AnimatedImage {
							source: wallpaperLayer.imageSource
							sourceSize.height: backdrop.decodeHeight
							fillMode: Image.PreserveAspectCrop
							paused: panel.covered
							cache: false
						}
					}
				}
			}

			// ====== 频谱固定在屏幕中心，每根柱沿中心线上下对称 ======
			Loader {
				anchors.centerIn: parent
				width: Math.min(parent.width * 0.66, 1000)
				height: parent.height * 0.30
				active: panel.spectrumVisible

				sourceComponent: Item {
					id: spectrumPlot
					readonly property real gap: width / 240
					readonly property real barWidth: (width - (root.spectrumBarCount - 1) * gap)
						/ root.spectrumBarCount

					Repeater {
						model: root.spectrumBarCount

						Rectangle {
							required property int index
							anchors.verticalCenter: parent.verticalCenter
							x: index * (spectrumPlot.barWidth + spectrumPlot.gap)
							width: spectrumPlot.barWidth
							height: (root.spectrum[index] ?? 0) / root.spectrumPeak * parent.height
							visible: height >= 1
							radius: Math.min(width / 2, height / 2)
							color: "#e6ffffff"
							border.color: "#66000000"
						}
					}
				}
			}
		}
	}
}
