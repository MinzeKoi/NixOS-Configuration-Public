local colors = {
	ready = "primary",
	stopped = "on_surface_variant",
	pending = "tertiary",
	failed = "error",
	unknown = "on_surface_variant",
}

local services = {}
local busy = {}
local reading = false
local showDetails = false
local ticks = 0
local render
local refresh

local function launch(args, callback)
	local argv = { command }
	for _, value in ipairs(args) do table.insert(argv, value) end
	return noctalia.runAsync(argv, callback)
end

local function act(id, action)
	busy[id] = action
	render()
	local function done(result)
		busy[id] = nil
		if not result or result.exitCode ~= 0 then
			noctalia.notify("后台服务", "操作未完成，请刷新状态后重试")
		end
		refresh()
	end
	if not launch({ id, action }, done) then done(nil) end
end

local function button(text, onClick, enabled, tooltip)
	return ui.button({ text = text, controlSize = "sm", enabled = enabled ~= false, onClick = onClick, tooltip = tooltip })
end

local function row(entry, shortcut, extra)
	local id = entry.id
	local data = services[id] or { state = "unknown", label = "正在读取" }
	local label = data.label
	local state = data.state
	if busy[id] then
		label = if busy[id] == "start" then "正在启动" else "正在停止"
		state = "pending"
	end
	local items = {
		ui.column({ flexGrow = 1, gap = 3 }, {
			ui.label({ text = entry.title, fontWeight = "semibold" }),
			ui.label({ text = "●  " .. label, color = colors[state] }),
		}),
	}
	if entry.toggle then
		local action = data.action or (if state == "stopped" then "start" else nil)
		table.insert(items, button(if action == "stop" then "停止" else "启动",
			function() if action then act(id, action) end end, action ~= nil and not busy[id], shortcut))
	end
	if extra then table.insert(items, extra) end
	return ui.row({ key = id, align = "center", gap = 8, padding = 10,
		fill = "surface_container_high", radius = 10 }, items)
end

local function openLocal(action)
	if not launch({ action }, function(result)
		if result.exitCode ~= 0 then noctalia.notify("后台服务", "无法打开，请重试") end
	end) then noctalia.notify("后台服务", "无法打开，请重试") end
end

render = function()
	local rows = { ui.label({ text = "后台服务", fontSize = 17, fontWeight = "bold" }) }
	local extras = {
		mihomo = button("打开 MetaCube", function() openLocal("open-mihomo") end,
			services.mihomo ~= nil and services.mihomo.state == "ready" and not busy.mihomo),
		deeptutor = button("打开网页", function() openLocal("open") end,
			services.deeptutor ~= nil and services.deeptutor.state == "ready" and not busy.deeptutor),
		qwen = button("打开网页", function() openLocal("open-qwen") end,
			services.qwen ~= nil and services.qwen.state == "ready"),
		weixin = button("日志", function() openLocal("logs") end),
		tailscale = button(if showDetails then "收起详情" else "查看详情", function()
			showDetails = not showDetails
			render()
		end),
		mishare = button("发送文件", function() openLocal("send") end),
	}
	local keyIndex = 0
	for _, entry in ipairs(entries) do
		if entry.toggle then keyIndex += 1 end
		local shortcut = if numberedShortcuts and entry.toggle then "Mod+Alt+F" .. keyIndex else nil
		table.insert(rows, row(entry, shortcut, extras[entry.id]))
		if entry.id == "tailscale" and showDetails then
			local details = services.tailscale and services.tailscale.details or {}
			table.insert(rows, ui.label({ key = "tailscale-details",
				text = if #details > 0 then table.concat(details, "\n") else "暂无设备地址",
				color = "on_surface_variant", maxLines = 3 }))
		end
	end
	panel.render(ui.column({ gap = 8 }, rows))
end

refresh = function()
	if reading then return end
	reading = true
	if not launch({ "status" }, function(result)
		reading = false
		local data = if result.exitCode == 0 then noctalia.json.decode(result.stdout) else nil
		if type(data) == "table" then
			services = data
		else
			services = {}
			for _, entry in ipairs(entries) do
				services[entry.id] = { state = "unknown", label = "状态不可读" }
			end
		end
		render()
	end) then reading = false end
end

function onOpen()
	showDetails = false
	ticks = 0
	render()
	refresh()
end

function update()
	ticks += 1
	if ticks % 3 == 0 then refresh() end
end

panel.setWantsSecondTicks(true)
