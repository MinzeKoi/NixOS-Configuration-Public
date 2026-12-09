-- 每块屏幕只显示自己的当前工作区，沿用 Waybar 的编号映射。
local roman = { "Ⅰ", "Ⅱ", "Ⅲ", "Ⅳ", "Ⅴ", "Ⅵ", "Ⅶ", "Ⅷ", "Ⅸ", "Ⅹ", "Ⅺ", "Ⅻ" }
local workspaces = {}
local windows = {}
local active = nil
-- 子进程回调没有栏实例的快照，启动时读取所在屏幕。
local output = barWidget.outputName()

local function render()
	barWidget.setVisible(active ~= nil)
	if not active then return end
	barWidget.setText(roman[active.idx] or active.name or tostring(active.idx))
	local current = {}
	for _, window in windows do
		if window.workspace_id == active.id then table.insert(current, window) end
	end
	table.sort(current, function(a, b) return a.id < b.id end)
	local name = if active.name then " · " .. active.name else ""
	local lines = {string.format("%s · 工作区 %d%s · %d 个窗口", output, active.idx, name, #current)}
	for i = 1, math.min(#current, 5) do
		local window = current[i]
		local title = window.title or window.app_id or "无标题"
		local extra = utf8.offset(title, 61)
		if extra then title = string.sub(title, 1, extra - 1) .. "…" end
		table.insert(lines, "• " .. title:gsub("%s+", " "))
	end
	if #current > 5 then table.insert(lines, string.format("另有 %d 个窗口", #current - 5)) end
	table.insert(lines, "左键：切换概览 · 滚轮：切换工作区")
	barWidget.setTooltip(table.concat(lines, "\n"))
end

barWidget.setVisible(false)
noctalia.runStream("niri msg --json event-stream", function(line)
	local event = noctalia.json.decode(line)
	if type(event) ~= "table" then return end
	if event.WorkspacesChanged then
		table.clear(workspaces)
		active = nil
		for _, workspace in event.WorkspacesChanged.workspaces do
			if workspace.output == output then
				workspaces[workspace.id] = workspace
				if workspace.is_active then active = workspace end
			end
		end
	elseif event.WorkspaceActivated then
		local workspace = workspaces[event.WorkspaceActivated.id]
		if not workspace then return end
		active = workspace
	elseif event.WindowsChanged then
		table.clear(windows)
		for _, window in event.WindowsChanged.windows do windows[window.id] = window end
	elseif event.WindowOpenedOrChanged then
		local window = event.WindowOpenedOrChanged.window
		windows[window.id] = window
	elseif event.WindowClosed then
		windows[event.WindowClosed.id] = nil
	else
		return
	end
	render()
end)
