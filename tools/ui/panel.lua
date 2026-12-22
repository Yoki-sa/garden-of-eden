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
local building = { threads = setmetatable({}, { __mode = "k" }), titles = setmetatable({}, { __mode = "k" }), numbers = {}, resets = {}, folded = {}, main = setmetatable({}, { __mode = "k" }) }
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
-- a setting that can go back to what it was before anything was saved: how to read its default is the project's business.
-- Gives back what to call with every new value: it shows the arrow behind the name while the value isn't the default
function building.reset(key, put, name)
	local d = nil
	if key ~= nil and view.defaults and not building.index then d = view.defaults[key] end
	if d == nil then return function() end end
	building.resets[#building.resets + 1] = { value = d, put = put }
	return function(v)
		local same = v == d or type(v) == "number" and type(d) == "number" and math.abs(v - d) < 1e-6
		if name then name.mark(not same, function() put(d) end) end
	end
end
-- a section: a line, its name and its number, then its rows. A click on its name folds it up, and it stays that way
local function Card(parent, titleText, order)
	building.breathe()
	local all = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = parent },
		{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local head = new("TextButton", { Size = UDim2.new(1, 0, 0, Z.high), BackgroundTransparency = 1, LayoutOrder = 1, Parent = all })
	local line = thin(new("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = C.ink, BackgroundTransparency = Z.rest, Parent = head }), "line")
	local name = text({ Text = titleText, TextSize = Z.small, FontFace = F(SEMI), TextColor3 = C.g2, Position = UDim2.fromOffset(0, Z.pad), Size = UDim2.new(1, -60, 0, 15), Parent = head })
	local number = text({ Text = "", TextSize = Z.small, FontFace = F(SEMI), TextColor3 = C.g1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, Z.pad), Size = UDim2.fromOffset(24, 15), TextXAlignment = Enum.TextXAlignment.Right, Parent = head })
	local mark = icon("minus", Z.sign, C.g2, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 0, Z.pad + 7.5), ImageTransparency = 1, Parent = head })
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = all },
		{ new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local at = (building.page or "") .. "|" .. titleText
	local over = false
	local function paint()
		local shut = building.folded[at]
		card.Visible = not shut
		mark.Image = IMG[shut and "icon_chevron_down" or "icon_minus"]
		css(name, 0.2, { TextColor3 = over and C.ink or C.g2 })
		css(line, 0.2, { BackgroundTransparency = over and Z.over or Z.rest })
		css(mark, 0.2, { ImageTransparency = (over or shut) and 0 or 1 })
	end
	local function fold(v) building.folded[at] = v or nil; paint() end
	head.MouseEnter:Connect(function() over = true; paint() end)
	head.MouseLeave:Connect(function() over = false; paint() end)
	head.Activated:Connect(function() if openMenu then openMenu.close() end fold(not building.folded[at]) end)
	if building.folded[at] then paint() end
	building.numbers[#building.numbers + 1] = { col = parent, order = order or 0, label = number, card = card, head = head, line = line, title = titleText, open = function() fold(false) end }
	building.titles[card] = titleText
	building.note(card, titleText)
	return card
end
local function Row(card, height, order, class)
	return new(class or "Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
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
-- Returns the frame the control goes in (as tall as a one-line row, so the control stays beside the name), the name, the
-- description and the row
local function NamedRow(card, order, _, label, desc, right, class)
	building.note(card, label, desc)
	local r = Row(card, 0, order, class)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local name = Name(r, label, Z.pad, right)
	local d = text({ Text = desc, TextSize = Z.note, LineHeight = 1.21, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, -right, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	new("UIPadding", { PaddingBottom = UDim.new(0, Z.pad), Parent = d })
	fitText(d)
	return new("Frame", { Size = UDim2.new(1, 0, 0, Z.row), BackgroundTransparency = 1, ZIndex = 2, Parent = r }), name, d, r
end
-- a labelled toggle row: a click anywhere on it switches it; `key` registers it so a loop can switch it off
local function ToggleRow(card, order, first, label, desc, value, onChange, key)
	local r, name, _, whole = NamedRow(card, order, first, label, desc, 62, "TextButton")
	local told = function() end
	local function change(v, ...)
		elog("toggle", label, v and "ON" or "off")
		if GF.markDirty then GF.markDirty() end
		told(v)
		return onChange(v, ...)
	end
	local tg = Toggle(r, value, change)
	whole.MouseEnter:Connect(function() tg.hover(true) end)
	whole.MouseLeave:Connect(function() tg.hover(false) end)
	whole.MouseButton1Down:Connect(function() tg.down(true) end)
	whole.MouseButton1Up:Connect(function() tg.down(false) end)
	whole.Activated:Connect(tg.flip)
	if key then
		TOGGLES[key] = tg
		told = building.reset(key, function(v) if type(v) == "boolean" and tg.on ~= v then tg.set(v) change(v) end end, name)
		local set = tg.set                                 -- a loop that switches it off changes it too
		function tg.set(v) set(v) told(v) end
		told(value)
	end
	return tg
end
local function StateToggle(card, order, first, label, desc, key, setter)
	return ToggleRow(card, order, first, label, desc, S[key], setter or function(v) S[key] = v end, key)
end
-- a choice: two to four short ones lie side by side, more or longer ones go in a menu (every field is equally wide: `_` was a width)
local function DropRow(card, order, first, label, options, current, onPick, _, key)
	building.note(card, label)
	local letters = 0
	for _, o in ipairs(options) do letters += ulen(tostring(o)) end
	local at = table.find(options, current)
	local told = function() end
	local function change(k)
		if GF.markDirty then GF.markDirty() end
		told(options[k])
		onPick(options[k])
	end
	local box, name
	if #options >= 2 and #options <= 4 and letters <= 34 then
		local r = Row(card, Z.pad + 18 + 9 + Z.high + Z.pad, order)
		name = Name(r, label, Z.pad, 0)
		box = Segment(new("Frame", { Position = UDim2.fromOffset(0, Z.pad + 27), Size = UDim2.new(1, 0, 0, Z.high), BackgroundTransparency = 1, Parent = r }), options, at, change)
	else
		local r = Row(card, Z.row, order)
		name = Name(r, label, (Z.row - 18) / 2, Z.field + 16)
		box = Dropdown(r, options, at, change, panelMaid)
	end
	told = building.reset(key, function(v)
		local k = table.find(options, v)
		if k and k ~= box.idx then if box.choose then box.choose(k) else box.set(k) change(k) end end
	end, name)
	if at then told(current) end
	return box
end
local function SliderRow(card, order, _, def, value, onChange, key)
	building.note(card, def[1])
	local pending                                  -- log where a drag ends, not every step of it
	local told = function() end
	local s = Slider(Row(card, Z.row, order), def, value, function(v, ...)
		if not pending then
			pending = true
			task.delay(1, function() pending = nil; elog("slider", def[1], "=", def.__last) end)
		end
		def.__last = v
		if GF.markDirty then GF.markDirty() end
		told(v)
		return onChange(v, ...)
	end, panelMaid)
	told = building.reset(key, function(v) if type(v) == "number" then s.set(v) end end, s.name)
	told(value)
	return s
end
-- A section has at most one white button, the first one in its first row. What throws something away or asks twice isn't it
local function ButtonRow(card, order, defs)
	for _, d in ipairs(defs) do building.note(card, d[1]) end
	local r = Row(card, Z.row, order)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, Z.gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	local n, main = #defs, nil
	if not building.main[card] then
		building.main[card] = true
		for i, d in ipairs(defs) do if d[3] and not d[5] then main = i break end end
		local d = defs[1]
		if not main and not d[5] and not table.find({ "trash-2", "undo-2", "rotate-ccw", "log-out" }, d[2]) then main = 1 end
	end
	for i, d in ipairs(defs) do
		Button(r, { d[1], d[2], i == main, d[4], d[5] }, i == main and 0 or i, UDim2.new(1 / n, -Z.gap * (n - 1) / n, 0, Z.high))
	end
	return r
end
-- text over the whole width: a note, or a block that keeps itself up to date
function building.words(card, order, txt, color)
	local t = text({ Text = txt, RichText = color ~= nil, TextSize = Z.note, LineHeight = 1.3, TextColor3 = color or C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, Z.pad), PaddingBottom = UDim.new(0, Z.pad), Parent = t })
	fitText(t)
	return t
end
local function SubLabel(card, order, txt) building.words(card, order, txt) end
-- a field to type in. Its x empties it; `lead` is an icon in front of the text
function building.box(parent, props, lead)
	local shell = Field(parent)
	local f = shell.frame
	local left = lead and Z.icon + 10 or 0
	local ic = lead and icon(lead, Z.icon, C.g2, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Parent = f })
	props.Position, props.Size, props.FontFace, props.Parent = UDim2.fromOffset(left, 0), UDim2.new(1, -left - 22, 1, 0), F(SEMI), f
	props.PlaceholderColor3, props.TextTruncate, props.ClipsDescendants = C.g1, Enum.TextTruncate.AtEnd, true
	if props.ClearTextOnFocus == nil then props.ClearTextOnFocus = false end
	local box = new("TextBox", props)
	local x = sign(f, "x", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Visible = false, ZIndex = 3 })
	local function look() x.Visible = box.Text ~= "" and (shell.over or shell.on) end
	x.Activated:Connect(function() box.Text = ""; box:CaptureFocus() end)
	f.MouseEnter:Connect(look); f.MouseLeave:Connect(look)
	box:GetPropertyChangedSignal("Text"):Connect(look)
	box.Focused:Connect(function() shell.paint(true); look(); if ic then css(ic, 0.2, { ImageColor3 = C.ink }) end end)
	box.FocusLost:Connect(function() shell.paint(false); look(); if ic then css(ic, 0.2, { ImageColor3 = C.g2 }) end end)
	-- something's wrong with what was typed: the box shakes
	return box, function()
		task.spawn(function()
			for _, d in ipairs({ -4, 4, -4, 4, 0 }) do css(f, 0.08, { Position = UDim2.new(1, d, 0.5, 0) }); task.wait(0.08) end
		end)
	end, f
end
-- keybind row: click, then press a key (Escape cancels)
local function KeyRow(card, order, first, label, desc, get, set)
	local shell = Field((NamedRow(card, order, first, label, desc, Z.field + 16)), "TextButton")
	local b = shell.frame
	local t = text({ Text = get().Name, FontFace = F(SEMI), Size = UDim2.new(1, -24, 1, 0), Parent = b })
	local ic = icon("keyboard", Z.icon, C.g2, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Parent = b })
	local conn
	local function paint(on) shell.paint(on); css(t, 0.2, { TextColor3 = on and C.g2 or C.ink }); css(ic, 0.2, { ImageColor3 = on and C.ink or C.g2 }) end
	local function stop()
		if conn then conn:Disconnect(); conn = nil end
		task.defer(function() KEYCAP.active = false end)   -- the press that sets the key mustn't also trigger it
	end
	b.MouseButton1Click:Connect(function()
		if conn then return end
		KEYCAP.active = true
		t.Text = "Press a key"; paint(true)
		conn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			stop()
			if i.KeyCode ~= Enum.KeyCode.Escape then
				set(i.KeyCode)
				if GF.markDirty then GF.markDirty() end
			end
			if b.Parent then t.Text = get().Name; paint(false) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end
-- check = { is it right?, what to say if it isn't }: also gives back a function that says whether it's right
local function InputRow(card, order, first, label, desc, value, placeholder, onDone, check)
	local r, _, d = NamedRow(card, order, first, label, desc, Z.field + 16)
	local box, shake = building.box(r, { Text = value or "", PlaceholderText = placeholder or "" })
	local function right()
		local ok = check == nil or check[1](box.Text)
		d.Text = ok and desc or check[2]
		css(d, 0.2, { TextColor3 = ok and C.g2 or C.ink })
		if not ok then shake() end
		return ok
	end
	box.FocusLost:Connect(function()
		if box.Text ~= "" and not right() then return end
		if GF.markDirty then GF.markDirty() end
		onDone(box.Text)
	end)
	return box, right
end
local function TextBlock(card, order, every, read)
	local ok0, first = pcall(read)
	local t = building.words(card, order, ok0 and tostring(first) or "-", C.g3)
	onClock(every, function() local v = read() if v ~= t.Text then t.Text = v end end, panelMaid)
end
local function StatusRow(card, order, _, label, every, read)
	building.note(card, label)
	local r = Row(card, 0, order)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local nameW = math.min(ulen(label) * 8 + 20, 240)
	text({ Text = label, FontFace = F(SEMI), TextColor3 = C.g2, Size = UDim2.fromOffset(nameW, Z.line), Parent = r })
	local value = text({ Text = "", FontFace = F(SEMI), LineHeight = 1.21, Position = UDim2.fromOffset(nameW, 0), Size = UDim2.new(1, -nameW, 0, Z.line), AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	new("UIPadding", { PaddingTop = UDim.new(0, Z.pad), PaddingBottom = UDim.new(0, Z.pad), Parent = value })
	onClock(every, function()
		local ok, v = pcall(read)
		local now = ok and tostring(v or "-") or "-"
		if now ~= value.Text then value.Text = now end
	end, panelMaid)
end
-- a list to pick from, in a panel of its own, seven rows high; and one row of it: a number, a name and something on the right
function building.list(card, order)
	local wrap = Row(card, 7 * Z.high + 10 + 2 * Z.pad, order)
	local panel_ = new("Frame", { Position = UDim2.fromOffset(0, Z.pad), Size = UDim2.new(1, 0, 1, -2 * Z.pad), BackgroundColor3 = C.card, Parent = wrap })
	sheet(panel_)
	local box = new("ScrollingFrame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1, ScrollBarThickness = Z.bar, ScrollBarImageColor3 = C.g1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel_ }, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local none = text({ Text = "", FontFace = F(SEMI), TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, Z.high), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 0, Visible = false, Parent = box })
	return box, none
end
function building.item(box, onClick)
	local r = { btn = new("TextButton", { Size = UDim2.new(1, -8, 0, Z.high), BackgroundColor3 = C.ink, BackgroundTransparency = 1, Parent = box }) }
	corner(r.btn, Z.ri)
	r.n = text({ TextSize = Z.note, FontFace = F(SEMI), Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 20, 1, 0), Parent = r.btn })
	r.name = text({ FontFace = F(SEMI), Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -128, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r.btn })
	r.have = text({ TextSize = Z.note, TextColor3 = C.g2, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 72, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = r.btn })
	local over = false
	function r.paint()
		css(r.btn, 0.15, { BackgroundTransparency = over and Z.fill or 1 })
		css(r.name, 0.15, { TextColor3 = (over or r.on) and C.ink or C.g2 })
	end
	r.btn.MouseEnter:Connect(function() over = true; r.paint() end)
	r.btn.MouseLeave:Connect(function() over = false; r.paint() end)
	r.btn.Activated:Connect(onClick)
	return r
end

