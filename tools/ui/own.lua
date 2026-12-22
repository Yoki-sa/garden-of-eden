-- What only one project needs of the shared window; port.py puts each piece in its place.

--[[ adam controls ]]
local function trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end

--[[ end ]]

--[[ adam rows ]]
-- pills to switch on and off, any number of them; `set` is edited in place
local function Chips(card, order, options, set)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, Z.pad), PaddingBottom = UDim.new(0, Z.pad), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, Z.gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	for i, o in ipairs(options) do
		local over = false
		local chip = new("TextButton", { Text = o, FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(math.ceil(ulen(o) * 8.2) + 36, Z.high),
			LayoutOrder = i, BackgroundColor3 = C.ink, BackgroundTransparency = set[o] and 0 or 1, TextColor3 = set[o] and C.night or C.g2, Parent = r })
		corner(chip, 99)
		local cs = rim(chip, set[o] and 0 or Z.rest)
		local function paint()
			local on = set[o] == true
			css(chip, 0.3, { BackgroundTransparency = on and 0 or 1, TextColor3 = on and C.night or over and C.ink or C.g2 }, curve.ease)
			css(cs, 0.3, { Transparency = on and 0 or over and Z.over or Z.rest })
		end
		press(chip, new("UIScale", { Parent = chip }), function(v) over = v; paint() end)
		chip.Activated:Connect(function() set[o] = (not set[o]) or nil; paint() end)
	end
	return r
end
--[[ end ]]

--[[ adam before panel ]]
local GF, elog = {}, function() end                      -- what the shared page kit asks for; Adam keeps no settings file and no log
local KEYCAP = { active = false }
--[[ end ]]

--[[ adam swap ]]
	local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 85), BackgroundTransparency = 1, LayoutOrder = 1, Parent = mv })
	new("UIPadding", { PaddingTop = UDim.new(0, 5), Parent = fr })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 26), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fr })
	local num = function(v) return string.match(v, "^%d+%.?%d*$") ~= nil end
	local speedF = Field(fr, { "Walk speed", "gauge", CFG.speed, "e.g. 500", 9, num, "Numbers only" }, CFG.speed, function(v) CFG.speed = v end, panelMaid, 1)
	local jumpF = Field(fr, { "Jump power", "activity", CFG.jump, "e.g. 200", 9, num, "Numbers only" }, CFG.jump, function(v) CFG.jump = v end, panelMaid, 2)
--[[ for ]]
	local num = { function(v) return string.match(v, "^%s*%d+%.?%d*%s*$") ~= nil end, "Numbers only" }
	local _, speedOk = InputRow(mv, 0, true, "Walk Speed", "How fast you walk", CFG.speed, "500", function(v) CFG.speed = v end, num)
	local _, jumpOk = InputRow(mv, 1, false, "Jump Power", "How high you jump", CFG.jump, "200", function(v) CFG.jump = v end, num)
--[[ end ]]

--[[ adam swap ]]
if not speedF.valid() then
--[[ for ]]
if not speedOk() then
--[[ end ]]

--[[ adam swap ]]
if not jumpF.valid() then
--[[ for ]]
if not jumpOk() then
--[[ end ]]

--[[ babel swap ]]
	local box = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 290), BackgroundColor3 = C.card, BackgroundTransparency = 0.3, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.g1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = w })
	corner(box, 16) stroke(box, C.ink, 1, 0.78)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 7), Parent = box })
	local none = text({ Text = "", TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, 34), TextXAlignment = Enum.TextXAlignment.Center, LayoutOrder = 0, Visible = false, Parent = box })
--[[ for ]]
	local box, none = building.list(w, 3)
--[[ end ]]

--[[ babel swap ]]
				r = {}
				r.btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.ink, BackgroundTransparency = 1, Text = "", Parent = box })
				corner(r.btn, 11)
				r.n = text({ TextSize = 13, FontFace = F(SEMI), TextColor3 = C.ink, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 24, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r.btn })
				r.name = text({ FontFace = F(SEMI), Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -124, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r.btn })
				r.have = text({ TextSize = 13, TextColor3 = C.g2, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 72, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = r.btn })
				r.btn.MouseEnter:Connect(function() if not r.on then r.btn.BackgroundTransparency = 0.95 end end)
				r.btn.MouseLeave:Connect(function() r.btn.BackgroundTransparency = r.on and 0.9 or 1 end)
				r.btn.MouseButton1Click:Connect(function() E.toggleWanted(e.id) refresh() end)
--[[ for ]]
				r = building.item(box, function() E.toggleWanted(e.id) refresh() end)
--[[ end ]]

--[[ babel swap ]]
			r.btn.BackgroundTransparency = r.on and 0.9 or 1
			r.n.Text = r.on and tostring(e.at) or ""
			r.name.Text = e.name
			r.name.TextColor3 = r.on and C.ink or C.g3
--[[ for ]]
			r.n.Text = r.on and tostring(e.at) or ""
			r.name.Text = e.name
			r.paint()
--[[ end ]]

--[[ babel swap ]]
"the recipes aren't loaded yet" or "nothing by that name"
--[[ for ]]
"The recipes aren't loaded yet" or "Nothing by that name"
--[[ end ]]

--[[ wrath rows ]]
-- a row to paste a secret address into: only its end is shown
local function SecretRow(card, order, first, label, desc, key, good)
	local r = NamedRow(card, order, first, label, desc, Z.field + 16)
	local box, shake = building.box(r, { ClearTextOnFocus = true, Text = "", PlaceholderText = "Paste it here" })
	local function show()
		local v = GS[key]
		box.Text = v == "" and "" or "Saved, ends in " .. string.sub(v, -6)
	end
	show()
	box.Focused:Connect(function() KEYCAP.active = true end)
	box.FocusLost:Connect(function()
		task.defer(function() KEYCAP.active = false end)
		local v = string.gsub(box.Text, "%s", "")
		if v == "" then show() return end                      -- nothing typed: what was there stays
		if good(v) then
			GS[key] = v
			if GF.markDirty then GF.markDirty() end
			notify(label, "Saved. Press Send a Test to try it.")
		else
			notify(label, "That isn't a Discord webhook address.")
			shake()
		end
		show()
	end)
end
--[[ end ]]
