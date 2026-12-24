-- 命令与快照共用文本、提示、颜色和显隐规则。
local colors = {
	active = "primary",
	dark = "primary",
	inactive = "on_surface_variant",
	sleeping = "on_surface_variant",
	unavailable = "on_surface_variant",
	warning = "tertiary",
	critical = "error",
	failed = "error",
	error = "error",
}

local function renderData(data)
	if type(data) ~= "table" then
		barWidget.setVisible(false)
		return
	end
	local text = data.text or ""
	local tooltip = data.tooltip
	if source.window then
		local firstExtra = utf8.offset(text, (source.titleLength or 25) + 1)
		if firstExtra then text = string.sub(text, 1, firstExtra - 1) .. "…" end
		tooltip = (if tooltip and tooltip ~= "" then tooltip .. "\n" else "")
			.. "左键：搜索窗口\n右键：控制中心\n中键：复制标题"
		if text == "" then text = "搜索窗口" end
	end
	barWidget.setText(text)
	barWidget.setTooltip(tooltip)
	barWidget.setColor(colors[data.class] or "on_surface")
	barWidget.setVisible(text ~= "")
end

local function render(line)
	renderData(noctalia.json.decode(line))
end

local pending = false
local refreshPending = false

function update()
	if source.stream or pending then return end
	pending = true
	if source.snapshotFile then
		if not noctalia.readFileAsync(source.snapshotFile, function(contents, err)
			pending = false
			local all = if contents and not err then noctalia.json.decode(contents) else nil
			renderData(if type(all) == "table" then all[source.metric] else nil)
		end) then
			-- 队列暂满时保留上次显示，下个周期重试。
			pending = false
		end
		return
	end
	if not noctalia.runAsync(source.command, function(result)
		pending = false
		render(if result.exitCode == 0 then result.stdout else "")
		if refreshPending then
			refreshPending = false
			update()
		end
	end) then
		pending = false
		barWidget.setVisible(false)
	end
end

if source.clickCommands then
	local function runClick(button)
		local command = source.clickCommands[button]
		if not command then return end
		noctalia.runAsync(command, function()
			if pending then refreshPending = true else update() end
		end)
	end

	function onClick() runClick("left") end
	function onRightClick() runClick("right") end
	function onMiddleClick() runClick("middle") end
end

barWidget.setVisible(false)
if source.stream then
	noctalia.runStream(source.command, render)
else
	noctalia.setUpdateInterval(source.interval or 2000)
	update()
end
