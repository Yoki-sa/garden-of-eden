------------------------------------------------------------------------------------------------ panel
-- (the same in every project: tools/ui/panel.lua)
local panel = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 4, Parent = win })
local panelMaid = Maid()
root:add(function() panelMaid:clean() end)

-- what every setting is before the saved ones are read (that happens right after this), for "Reset to defaults."
view.defaults = {}
for _, from in ipairs({ S or {}, GF.state or {} }) do
	for k, v in pairs(from) do if type(v) == "boolean" or type(v) == "number" or type(v) == "string" then view.defaults[k] = v end end
end
-- a tab being built: if it has taken 6 ms of this frame, the rest waits for the next; a tab left meanwhile stops building
local building = { threads = setmetatable({}, { __mode = "k" }), titles = setmetatable({}, { __mode = "k" }), numbers = {}, resets = {} }
-- the settings search's list: while it's being made, every row's name is noted with its card and tab
function building.note(card, label, desc)
	local ix = building.index
	if ix and type(label) == "string" and label ~= "" then
		ix[#ix + 1] = { tab = building.tab, card = building.titles[card] or "", label = label, desc = type(desc) == "string" and desc or "" }
	end
end
function building.breathe()
	local b = building.threads[coroutine.running()]
	if b and os.clock() - b.at > 0.006 then
		task.wait()
		if not b.content.Parent then error("left the tab", 0) end
		b.at = os.clock()
	end
end
-- a setting that can go back to what it was before anything was saved: how to read its default is the project's business
function building.reset(key, put)
	local d = view.defaults and key ~= nil and view.defaults[key]
	if d ~= nil and not building.index then building.resets[#building.resets + 1] = { value = d, put = put } end
end
-- a section: a hairline, its name and its number, then its rows
local function Card(parent, titleText, order)
	building.breathe()
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 35), BackgroundTransparency = 1, LayoutOrder = -1, Parent = card })
	new("Frame", { Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, Parent = head })
	text({ Text = titleText, TextSize = 12, FontFace = F(SEMI), TextColor3 = C.g2, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, -40, 0, 15), Parent = head })
	building.numbers[#building.numbers + 1] = { col = parent, order = order or 0, label = text({ Text = "", TextSize = 12, FontFace = F(SEMI), TextColor3 = C.g1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 14), Size = UDim2.fromOffset(36, 15), TextXAlignment = Enum.TextXAlignment.Right, Parent = head }) }
	building.titles[card] = titleText
	building.note(card, titleText)
	return card
end
local function Row(card, height, order)
	return new("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
end
-- Under full size the height Roblox works out for wrapped text is a fraction of a pixel short, and the last line goes missing:
-- once it's laid out, it gets two pixels more.
local function fitText(t)
	local function fit()
		if not t.Parent then return end
		t.Size = UDim2.new(t.Size.X.Scale, t.Size.X.Offset, 0, 0)
		task.wait()
		task.wait()
		if t.Parent then t.Size = UDim2.new(t.Size.X.Scale, t.Size.X.Offset, 0, math.ceil(t.AbsoluteSize.Y / uiScale.Scale) + 2) end
	end
	task.spawn(fit)
	t:GetPropertyChangedSignal("Text"):Connect(fit)
end
-- a row with a name, a description that wraps instead of being cut off, and a control on the right.
-- Returns the frame the control goes in: as tall as a one-line row, so the control stays beside the name.
local function NamedRow(card, order, _, label, desc, right)
	building.note(card, label, desc)
	local r = Row(card, 0, order)
	r.AutomaticSize = Enum.AutomaticSize.Y
	text({ Text = label, FontFace = F(SEMI), Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, -right, 0, 18), Parent = r })
	local d = text({ Text = desc, TextSize = 13, LineHeight = 1.21, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, -right, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	new("UIPadding", { PaddingBottom = UDim.new(0, 13), Parent = d })
	fitText(d)
	return new("Frame", { Size = UDim2.new(1, 0, 0, 65), BackgroundTransparency = 1, Parent = r })
end
-- a labelled toggle row; `key` registers it so a loop can switch it off
local function ToggleRow(card, order, first, label, desc, value, onChange, key)
	local r = NamedRow(card, order, first, label, desc, 62)
	local function change(v, ...)
		elog("toggle", label, v and "ON" or "off")
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end
	local tg = Toggle(r, value, change)
	if key then
		TOGGLES[key] = tg
		building.reset(key, function(v) if type(v) == "boolean" and tg.on ~= v then tg.set(v) change(v) end end)
	end
	return tg
end
local function StateToggle(card, order, first, label, desc, key, setter)
	return ToggleRow(card, order, first, label, desc, S[key], setter or function(v) S[key] = v end, key)
end
-- a choice: two to four short ones lie side by side, more or longer ones go in a menu
local function DropRow(card, order, first, label, options, current, onPick, width, key)
	building.note(card, label)
	local letters = 0
	for _, o in ipairs(options) do letters += ulen(tostring(o)) end
	local at = table.find(options, current)
	local function change(k)
		if GF.markDirty then GF.markDirty() end
		onPick(options[k])
	end
	local box
	if #options >= 2 and #options <= 4 and letters <= 34 then
		local r = Row(card, 98, order, first)
		text({ Text = label, FontFace = F(SEMI), Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 18), Parent = r })
		box = Segment(new("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = r }), options, at, change)
	else
		width = math.max(width or 210, 200)
		local r = Row(card, 65, order, first)
		text({ Text = label, FontFace = F(SEMI), Size = UDim2.new(1, -(width + 16), 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		box = Dropdown(r, options, at, change, panelMaid, width)
	end
	building.reset(key, function(v)
		local k = table.find(options, v)
		if k and k ~= box.idx then if box.choose then box.choose(k) else box.set(k) change(k) end end
	end)
	return box
end
local function SliderRow(card, order, _, def, value, onChange, key)
	building.note(card, def[1])
	local pending                                  -- log where a drag ends, not every step of it
	local s = Slider(Row(card, 78, order), def, value, function(v, ...)
		if not pending then
			pending = true
			task.delay(1, function() pending = nil; elog("slider", def[1], "=", def.__last) end)
		end
		def.__last = v
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end, panelMaid)
	building.reset(key, function(v) if type(v) == "number" then s.set(v) end end)
	return s
end
local function ButtonRow(card, order, defs)
	for _, d in ipairs(defs) do building.note(card, d[1]) end
	local r = Row(card, 65, order)
	new("UIPadding", { PaddingTop = UDim.new(0, 16), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 11), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	local n = #defs
	for i, d in ipairs(defs) do Button(r, d, i, UDim2.new(1 / n, -11 * (n - 1) / n, 0, 46)) end
	return r
end
local function SubLabel(card, order, txt)
	local t = text({ Text = txt, TextSize = 13, LineHeight = 1.3, TextColor3 = C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8), Parent = t })
	fitText(t)
end
-- an underlined box to type in; the line runs in white from the left while you're in it
function building.box(parent, width, props)
	local wrap = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(width, 38), BackgroundTransparency = 1, Parent = parent })
	local under = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, Parent = wrap })
	local lit = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, hair()), BackgroundColor3 = C.ink, ZIndex = 2, Parent = wrap })
	props.Size, props.FontFace, props.Parent = UDim2.fromScale(1, 1), F(SEMI), wrap
	props.PlaceholderColor3, props.TextTruncate, props.ClipsDescendants = C.g1, Enum.TextTruncate.AtEnd, true
	if props.ClearTextOnFocus == nil then props.ClearTextOnFocus = false end
	local box = new("TextBox", props)
	wrap.MouseEnter:Connect(function() css(under, 0.2, { BackgroundTransparency = 0.55 }) end)
	wrap.MouseLeave:Connect(function() css(under, 0.2, { BackgroundTransparency = 0.78 }) end)
	box.Focused:Connect(function() css(lit, 0.45, { Size = UDim2.new(1, 0, 0, hair()) }, curve.ease) end)
	box.FocusLost:Connect(function() css(lit, 0.45, { Size = UDim2.new(0, 0, 0, hair()) }, curve.ease) end)
	-- something's wrong with what was typed: the box shakes
	return box, function()
		task.spawn(function()
			for _, x in ipairs({ -4, 4, -4, 4, 0 }) do css(wrap, 0.08, { Position = UDim2.new(1, x, 0.5, 0) }); task.wait(0.08) end
		end)
	end
end
-- keybind row: click, then press a key (Escape cancels)
local function KeyRow(card, order, first, label, desc, get, set)
	local r = NamedRow(card, order, first, label, desc, 150)
	local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(130, 38),
		BackgroundColor3 = C.ink, BackgroundTransparency = 1, Text = get().Name, TextXAlignment = Enum.TextXAlignment.Center, FontFace = F(SEMI), Parent = r })
	corner(b, 99)
	local bs = rim(b, 1, 0.62)
	local conn
	local function paint(on) css(b, 0.2, { BackgroundTransparency = on and 0 or 1, TextColor3 = on and C.night or C.ink }); css(bs, 0.2, { Transparency = on and 0 or 0.62 }) end
	local function stop()
		if conn then conn:Disconnect(); conn = nil end
		task.defer(function() KEYCAP.active = false end)   -- the press that sets the key mustn't also trigger it
	end
	b.MouseEnter:Connect(function() if not conn then css(bs, 0.2, { Transparency = 0 }) end end)
	b.MouseLeave:Connect(function() if not conn then css(bs, 0.2, { Transparency = 0.62 }) end end)
	b.MouseButton1Click:Connect(function()
		if conn then return end
		KEYCAP.active = true
		b.Text = "Press a key"; paint(true)
		conn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			stop()
			if i.KeyCode ~= Enum.KeyCode.Escape then
				set(i.KeyCode)
				if GF.markDirty then GF.markDirty() end
			end
			if b.Parent then b.Text = get().Name; paint(false) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end
local function InputRow(card, order, first, label, desc, value, placeholder, onDone)
	local r = NamedRow(card, order, first, label, desc, 180)
	local box = building.box(r, 160, { Text = value or "", PlaceholderText = placeholder or "" })
	box.FocusLost:Connect(function()
		if GF.markDirty then GF.markDirty() end
		onDone(box.Text)
	end)
	return box
end
-- a block of text that grows with what's in it
local function TextBlock(card, order, every, read)
	local ok0, first = pcall(read)
	local t = text({ Text = ok0 and tostring(first) or "-", RichText = true, TextSize = 13, LineHeight = 1.3, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = t })
	fitText(t)
	onClock(every, function() local v = read() if v ~= t.Text then t.Text = v end end, panelMaid)
end
local function StatusRow(card, order, _, label, every, read)
	building.note(card, label)
	local r = Row(card, 0, order)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local nameW = math.min(ulen(label) * 8 + 20, 240)
	text({ Text = label, FontFace = F(SEMI), TextColor3 = C.g2, Size = UDim2.fromOffset(nameW, 43), Parent = r })
	local value = text({ Text = "", FontFace = F(SEMI), LineHeight = 1.21, Position = UDim2.fromOffset(nameW, 0), Size = UDim2.new(1, -nameW, 0, 43), AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = value })
	onClock(every, function()
		local ok, v = pcall(read)
		local now = ok and tostring(v or "-") or "-"
		if now ~= value.Text then value.Text = now end
	end, panelMaid)
end

