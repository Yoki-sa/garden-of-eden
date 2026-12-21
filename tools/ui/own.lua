-- What only one project needs of the shared window; port.py puts each piece in its place.

--[[ adam controls ]]
local function trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end
local function usub(s, n)
	local e = utf8.offset(s, n + 1)
	return e and string.sub(s, 1, e - 1) or s
end
-- text field: underlined, the name floats up out of the way, says what's wrong and how long it is
local function Field(parent, def, value, onChange, maid, order)
	local self = { v = value }
	local maxLen, validate, msgText = def[5], def[6], def[7]
	local wrap = new("Frame", { Size = UDim2.new(0.5, -13, 0, 80), LayoutOrder = order, BackgroundTransparency = 1, Parent = parent })
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = wrap })
	local under = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, Parent = box })
	local lit = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, hair()), BackgroundColor3 = C.ink, ZIndex = 2, Parent = box })
	local ic = icon(def[2], 16, C.g2, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Parent = box })
	local icScale = new("UIScale", { Parent = ic })
	local input = new("TextBox", { Text = value, PlaceholderText = "", PlaceholderColor3 = C.g1, FontFace = F(SEMI), ClearTextOnFocus = false,
		Position = UDim2.fromOffset(26, 18), Size = UDim2.new(1, -26 - 34, 1, -18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	local label = text({ Text = def[1], FontFace = F(SEMI), TextColor3 = C.g2, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(26, 28), Size = UDim2.new(1, -60, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	local clrBox = new("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1, Parent = box })                    -- lets the clear button rotate inside the scrolling page
	local clr = new("ImageButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.ink, BackgroundTransparency = 1, Rotation = -90, Visible = false, Parent = clrBox })
	corner(clr, 99)
	local clrScale = new("UIScale", { Scale = 0.5, Parent = clr })
	local clrIcon = icon("x", 14, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1, Parent = clr })
	local msg = new("Frame", { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = wrap })
	local alert = icon("circle-alert", 13, C.ink, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Visible = false, Parent = msg })
	local mtxt = text({ Text = "", TextSize = 11, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(17, 0), Size = UDim2.new(1, -70, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = msg })
	local cnt = text({ Text = "", TextSize = 11, FontFace = F(Enum.FontWeight.Medium), TextColor3 = C.g1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 60, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = msg })

	local focused, over, bad, filledShown = false, false, false, nil
	local function isValid() local v = trim(self.v); return v == "" or validate == nil or validate(v) end
	local function paint()
		local filled = self.v ~= ""
		local up = focused or filled
		css(label, 0.28, { Position = UDim2.fromOffset(26, up and 14 or 28), TextSize = up and 11 or 15 }, curve.ease)
		css(under, 0.2, { BackgroundTransparency = bad and 0 or over and 0.55 or 0.78 })
		css(lit, 0.45, { Size = UDim2.new(focused and 1 or 0, 0, 0, hair()) }, curve.ease)
		css(ic, 0.2, { ImageColor3 = focused and C.ink or C.g2 }); css(icScale, 0.35, { Scale = focused and 1.12 or 1 }, curve.spring)
		input.PlaceholderText = focused and def[4] or ""
		if filled ~= filledShown then
			filledShown = filled
			if filled then clr.Visible = true end
			css(clrScale, 0.35, { Scale = filled and 1 or 0.5 }, curve.spring); css(clr, 0.35, { Rotation = filled and 0 or -90 }, curve.spring)
			css(clrIcon, 0.2, { ImageTransparency = filled and 0 or 1 })
			if not filled then task.delay(0.3, function() if self.v == "" then clr.Visible = false end end) end
		end
		local n = ulen(self.v)
		cnt.Text = n .. "/" .. maxLen
		cnt.TextColor3 = bad and C.ink or (n >= maxLen * 0.85) and C.g2 or C.g1
		alert.Visible = bad; mtxt.Text = bad and msgText or ""
	end
	local function shake()
		task.spawn(function()
			for _, x in ipairs({ -4, 4, -4, 4, 0 }) do css(box, 0.08, { Position = UDim2.fromOffset(x, 0) }); task.wait(0.08) end
		end)
	end
	local function judge()
		local ok = isValid()
		if not ok and not bad then shake() end
		bad = not ok; paint()
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local t = input.Text
		if ulen(t) > maxLen then t = usub(t, maxLen); input.Text = t; return end
		self.v = t; onChange(t)
		if bad then bad = not isValid() end
		paint()
	end)
	input.Focused:Connect(function() focused = true; paint() end)
	input.FocusLost:Connect(function() focused = false; judge() end)
	box.MouseEnter:Connect(function() over = true; paint() end)
	box.MouseLeave:Connect(function() over = false; paint() end)
	clr.MouseEnter:Connect(function() css(clr, 0.2, { BackgroundTransparency = 0.9 }); css(clrIcon, 0.2, { ImageColor3 = C.ink }) end)
	clr.MouseLeave:Connect(function() css(clr, 0.2, { BackgroundTransparency = 1 }); css(clrIcon, 0.2, { ImageColor3 = C.g2 }) end)
	clr.MouseButton1Click:Connect(function() input.Text = ""; bad = false; input:CaptureFocus() end)
	function self.valid() judge(); return not bad and trim(self.v) ~= "" end
	paint()
	return self
end

-- rarity chips: toggle any number of options on/off; `set` is edited in place
local function Chips(card, order, options, set)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 1), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	for i, o in ipairs(options) do
		local on = set[o] == true
		local chip = new("TextButton", { Text = o, TextSize = 13, FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 34), LayoutOrder = i, BackgroundColor3 = C.ink, BackgroundTransparency = on and 0 or 1, TextColor3 = on and C.night or C.g2, Parent = r })
		new("UIPadding", { PaddingLeft = UDim.new(0, 15), PaddingRight = UDim.new(0, 15), Parent = chip })
		corner(chip, 99)
		local cs = stroke(chip, C.ink, 1, on and 0 or 0.78)
		chip.MouseEnter:Connect(function() if not set[o] then css(chip, 0.25, { TextColor3 = C.ink }) end end)
		chip.MouseLeave:Connect(function() if not set[o] then css(chip, 0.25, { TextColor3 = C.g2 }) end end)
		chip.MouseButton1Click:Connect(function()
			set[o] = (not set[o]) or nil
			local now = set[o] == true
			css(chip, 0.3, { BackgroundTransparency = now and 0 or 1, TextColor3 = now and C.night or C.g2 }, curve.ease)
			css(cs, 0.3, { Transparency = now and 0 or 0.78 })
		end)
	end
	return r
end

--[[ end ]]

--[[ adam before panel ]]
local GF, elog = {}, function() end                      -- what the shared page kit asks for; Adam keeps no settings file and no log
local KEYCAP = { active = false }
--[[ end ]]

--[[ adam swap ]]
	local tuneLbl = text({ Text = FARM.tuneStatus, TextSize = 12, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = sp })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10), Parent = tuneLbl })
--[[ for ]]
	TextBlock(sp, 4, 0.5, function() return FARM.tuneStatus end)
--[[ end ]]

--[[ adam swap ]]
	local function statRow(label, order, first)
		local r = Row(st, 40, order, first)
		text({ Text = label, TextColor3 = C.g3, Size = UDim2.new(1, -120, 1, 0), Parent = r })
		return text({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 120, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	end
	local zones = statRow("Zones", 1, true)
	local rate = statRow("Remote calls / sec", 2)
	local pingLbl = statRow("Ping", 3)
	zones.Text = #CITIES == 1 and CITIES[1] or (#CITIES .. " cities")
	rate.Text = "0"
	local last, lastT = FARM.fired, os.clock()
	panelMaid:add(RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastT >= 0.5 then
			rate.Text = tostring(math.floor((FARM.fired - last) / (now - lastT)))
			last, lastT = FARM.fired, now
			pingLbl.Text = math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms"
			tuneLbl.Text = FARM.tuneStatus
		end
	end))
--[[ for ]]
	StatusRow(st, 1, true, "Zones", 5, function() return #CITIES == 1 and CITIES[1] or (#CITIES .. " cities") end)
	local last, lastT = FARM.fired, os.clock()
	StatusRow(st, 2, false, "Remote calls / sec", 0.5, function()
		local now = os.clock()
		local rate = math.floor((FARM.fired - last) / math.max(now - lastT, 0.01))
		last, lastT = FARM.fired, now
		return rate
	end)
	StatusRow(st, 3, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)
--[[ end ]]

--[[ adam swap ]]
	local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, LayoutOrder = 1, Parent = mv })
	new("UIPadding", { PaddingTop = UDim.new(0, 3), Parent = fr })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fr })
--[[ for ]]
	local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 85), BackgroundTransparency = 1, LayoutOrder = 1, Parent = mv })
	new("UIPadding", { PaddingTop = UDim.new(0, 5), Parent = fr })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 26), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fr })
--[[ end ]]

--[[ babel swap ]]
	local box = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 252), BackgroundColor3 = C.field, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.g1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = w })
	corner(box, 9) stroke(box, C.line2)
--[[ for ]]
	local box = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 290), BackgroundColor3 = C.card, BackgroundTransparency = 0.3, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = C.g1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = w })
	corner(box, 16) stroke(box, C.ink, 1, 0.78)
--[[ end ]]

--[[ babel swap ]]
				r.btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.ink, BackgroundTransparency = 1, Text = "", Parent = box })
				corner(r.btn, 7)
				r.n = text({ TextSize = 12, FontFace = F(Enum.FontWeight.SemiBold), TextColor3 = C.ink, Size = UDim2.new(0, 24, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r.btn })
				r.name = text({ Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -104, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r.btn })
				r.have = text({ TextSize = 12, TextColor3 = C.g2, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 68, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = r.btn })
--[[ for ]]
				r.btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.ink, BackgroundTransparency = 1, Text = "", Parent = box })
				corner(r.btn, 11)
				r.n = text({ TextSize = 13, FontFace = F(SEMI), TextColor3 = C.ink, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 24, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, Parent = r.btn })
				r.name = text({ FontFace = F(SEMI), Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -124, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r.btn })
				r.have = text({ TextSize = 13, TextColor3 = C.g2, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 72, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = r.btn })
--[[ end ]]

--[[ wrath rows ]]
-- a row to paste a secret address into: only its end is shown
local function SecretRow(card, order, first, label, desc, key, good)
	local r = NamedRow(card, order, first, label, desc, 230)
	local box, shake = building.box(r, 210, { ClearTextOnFocus = true, Text = "", PlaceholderText = "paste it here" })
	local function show()
		local v = GS[key]
		box.Text = v == "" and "" or "saved, ends in " .. string.sub(v, -6)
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
