------------------------------------------------------------------------------------------------ helpers
-- (from here to "engine", the panel block, and everything from "tab switching" on are the same in every project: they're
-- written once in tools/ui/ and put in by tools/ui/port.py)
local C = {
	night = Color3.new(0, 0, 0),          bar = Color3.new(0, 0, 0),         card = Color3.fromRGB(14, 14, 14),
	line = Color3.fromRGB(56, 56, 56),    line2 = Color3.fromRGB(56, 56, 56), g1 = Color3.fromRGB(87, 87, 87),
	g2 = Color3.fromRGB(138, 138, 138),   g3 = Color3.fromRGB(178, 178, 178), ink = Color3.new(1, 1, 1),
	field = Color3.fromRGB(12, 12, 12),   hover = Color3.fromRGB(20, 20, 20), sel = Color3.fromRGB(30, 30, 30),
	track = Color3.fromRGB(41, 41, 41),   focus = Color3.fromRGB(18, 18, 18), light = Color3.new(1, 1, 1),
}

local function new(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("GuiButton") then o.AutoButtonColor = false end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.Text = ""; o.FontFace = F(); o.TextSize = 15; o.TextColor3 = C.ink
		o.TextXAlignment = Enum.TextXAlignment.Left
		if not o:IsA("TextButton") then o.BackgroundTransparency = 1 end
	end
	if o:IsA("ImageLabel") or o:IsA("ImageButton") then o.BackgroundTransparency = 1; o.ScaleType = Enum.ScaleType.Fit end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else o[k] = v end
	end
	for _, ch in ipairs(children or {}) do ch.Parent = o end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) return new("UICorner", { CornerRadius = (r == 99 and UDim.new(1, 0)) or UDim.new(0, r), Parent = p }) end
local function stroke(p, color, th, tr)
	return new("UIStroke", { Color = color, Thickness = th or 1, Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p })
end
-- an outline that lies inside a pill's edge, as CSS borders do (a UIStroke lies outside of what it's on)
local function rim(p, th, tr, z)
	local f = new("Frame", { Position = UDim2.fromOffset(th, th), Size = UDim2.new(1, -2 * th, 1, -2 * th), BackgroundTransparency = 1, ZIndex = z or 1, Parent = p })
	corner(f, 99)
	return stroke(f, C.ink, th, tr)
end
local SEMI, BOLD = Enum.FontWeight.SemiBold, Enum.FontWeight.Bold
-- Everything that moves goes by the design's own CSS curves. css(object, seconds, { Property = value }, curve, delay): like a CSS
-- transition, it starts from wherever the property is, and a new one takes over from the old.
local css, curve
do
	local function bezier(x1, y1, x2, y2)
		local function at(a, b, t) return (((1 - 3 * b + 3 * a) * t + (3 * b - 6 * a)) * t + 3 * a) * t end
		return function(x)
			if x <= 0 then return 0 elseif x >= 1 then return 1 end
			local lo, hi, t = 0, 1, x
			for _ = 1, 14 do
				local v = at(x1, x2, t)
				if math.abs(v - x) < 0.0005 then break end
				if v < x then lo = t else hi = t end
				t = (lo + hi) / 2
			end
			return at(y1, y2, t)
		end
	end
	curve = { ease = bezier(0.2, 0.8, 0.2, 1), spring = bezier(0.3, 1.5, 0.5, 1), css = bezier(0.25, 0.1, 0.25, 1), out = bezier(0, 0, 0.58, 1),
		inout = bezier(0.42, 0, 0.58, 1), leave = bezier(0.55, 0, 0.8, 0.2), arrive = bezier(0.3, 1.55, 0.5, 1), menu = bezier(0.2, 0.9, 0.25, 1.15),
		swap = bezier(0.3, 1.3, 0.5, 1) }
	local running = {}
	css = function(o, sec, props, f, delay)
		local mine = running[o]
		if not mine then mine = {} running[o] = mine end
		local t0 = os.clock() + (delay or 0)
		for k, v in pairs(props) do mine[k] = { to = v, t0 = t0, sec = math.max(sec, 0.001), f = f or curve.css } end
	end
	curve.frame = function()
		local now = os.clock()
		for o, props in pairs(running) do
			local any = false
			for k, a in pairs(props) do
				any = true
				local x = (now - a.t0) / a.sec
				if x >= 0 then
					if a.from == nil then a.from = o[k] end
					if x >= 1 then
						o[k] = a.to
						if props[k] == a then props[k] = nil end
					else
						local p, from, to = a.f(x), a.from, a.to
						if type(to) == "number" then o[k] = from + (to - from) * p
						elseif typeof(to) == "Color3" then o[k] = from:Lerp(to, math.clamp(p, 0, 1))
						else o[k] = from:Lerp(to, p) end
					end
				end
			end
			if not any then running[o] = nil end
		end
	end
end
local function tween(o, t, props, style, _, delay) return css(o, t, props, style == Enum.EasingStyle.Back and curve.spring or curve.ease, delay) end
local function icon(name, size, color, props)
	local p = props or {}
	p.Image = IMG["icon_" .. string.gsub(name, "-", "_")]
	p.Size = UDim2.fromOffset(size, size); p.ImageColor3 = color or C.ink
	return new("ImageLabel", p)
end
local function text(props)
	local p = props or {}
	if p.FontFace == nil then p.FontFace = F() end
	return new("TextLabel", p)
end
local function Maid()
	local m = { items = {} }
	function m:add(x) table.insert(self.items, x); return x end
	function m:clean()
		for _, x in ipairs(self.items) do
			if typeof(x) == "RBXScriptConnection" then x:Disconnect()
			elseif typeof(x) == "Instance" then x:Destroy()
			elseif type(x) == "function" then pcall(x) end
		end
		self.items = {}
	end
	return m
end
local function ulen(s) return utf8.len(s) or #s end

------------------------------------------------------------------------------------------------ window
-- 1440 x 810, in the design's own pixels: the fonts have a line of exactly one letter size, so a TextSize is a CSS font-size
local W, H, BAR = 1440, 810, 72
local root = Maid()
root:add(RunService.RenderStepped:Connect(curve.frame))

-- low footprint: nothing @NAME@ makes is placed where the game's own scripts can look.
--  * every GUI, highlight, tag, ring and marker goes in CoreGui, which game scripts aren't allowed to read.
--  * containers get random names, so there's no fixed name to search for.
--  * a re-run finds the previous copy through the executor's own globals (getgenv), never game globals,
--    and shuts it down completely (connections, hooks, overrides) instead of only removing its window.
local HUI = CoreGui
local function randomName()
	local t = {}
	for i = 1, 14 do t[i] = string.char(math.random(97, 122)) end
	return table.concat(t)
end
local function hidden(class, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Name = randomName()
	if syn and syn.protect_gui and o:IsA("ScreenGui") then pcall(syn.protect_gui, o) end
	o.Parent = HUI
	return o
end
local GENV = (getgenv and getgenv()) or {}
for _, n in ipairs({ "__@name@_unload", "__@old@_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__@name@_unload = unload
	root:add(function() if GENV.__@name@_unload == unload then GENV.__@name@_unload = nil end end)
end
local gui = new("ScreenGui", { ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
gui.Name = randomName()
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = HUI
root:add(gui)

local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = gui })
local uiScale = new("UIScale", { Parent = holder })
do
	-- the window's shadow reaches past its edges: it must let clicks through to the game's own buttons beneath
	local glow = new("ImageLabel", { Image = IMG.glow, ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.15,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30), Size = UDim2.new(1, 260, 1, 260),
		ScaleType = Enum.ScaleType.Stretch, Parent = holder })
	if not pcall(function() glow.Interactable = false end) then glow.Visible = false end
end
local win = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.night, ClipsDescendants = true, Active = true, Parent = holder })
corner(win, 14); stroke(win, Color3.fromRGB(42, 42, 42))
-- a hairline: one design pixel, but never less than one on the screen
local function hair() return math.max(1, 1 / math.max(uiScale.Scale, 0.05)) end

-- 60% of the screen by default, so the game's own buttons around it stay reachable; the square button makes it big
local view = { zoom = 0.6, mode = "home" }                -- also what the painting, the tabs and the pages share
do
	view.fit = function()
		local vp = workspace.CurrentCamera.ViewportSize
		return math.min(vp.X * view.zoom / W, vp.Y * view.zoom / H)
	end
	uiScale.Scale = view.fit()
	root:add(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() uiScale.Scale = view.fit() end))
end

-- The painting: graded and faded into the night beforehand, once for home and once dark and soft for the pages. It breathes
-- (26 seconds each way), follows the mouse a little, and lies under the vignettes and a trace of grain.
do
	local stage = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.night, ZIndex = 1, Parent = win })
	corner(stage, 14)
	local AR = @AR@
	local aw = math.min(1498, 708 * AR)
	local ah = aw / AR
	local function picture(img, z)
		return new("ImageLabel", { Image = img, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z, Parent = stage })
	end
	local bright, dim = picture(IMG.painting, 1), picture(IMG.painting_dim, 2)
	local function cover(img, tr, z)
		return new("ImageLabel", { Image = img, ImageTransparency = tr, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = stage })
	end
	cover(IMG.vignette, 0, 3)
	local vig2 = cover(IMG.vignette_dim, 1, 4)
	local grain = new("ImageLabel", { Image = IMG.grain, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(160, 160),
		Position = UDim2.fromScale(-0.5, -0.5), Size = UDim2.fromScale(2, 2), ZIndex = 5, Parent = stage })
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, BAR), BackgroundColor3 = C.night, ZIndex = 6, Parent = stage })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.45, 1), Parent = top })
	css(bright, 1.6, { ImageTransparency = 0 }, curve.ease)
	view.paint = function(mode)
		css(bright, 1.1, { ImageTransparency = mode == "home" and 0 or 1 }, curve.ease)
		css(dim, 1.1, { ImageTransparency = mode == "home" and 1 or 0 }, curve.ease)
		css(vig2, 1.1, { ImageTransparency = mode == "home" and 1 or 0 }, curve.ease)
	end
	local mx, my, t0, jump = 0, 0, os.clock(), -1
	local STEPS = { { 0, 0 }, { -0.03, 0.02 }, { 0.02, -0.03 }, { -0.02, -0.01 } }
	root:add(RunService.RenderStepped:Connect(function(dt)
		if not holder.Visible then return end
		local vp, m = workspace.CurrentCamera.ViewportSize, UIS:GetMouseLocation()
		local k = 1 - 0.96 ^ (dt * 60)
		mx += (m.X / math.max(vp.X, 1) - 0.5 - mx) * k
		my += (m.Y / math.max(vp.Y, 1) - 0.5 - my) * k
		local t = (os.clock() - t0) / 26 % 2
		local b = curve.inout(t > 1 and 2 - t or t)
		local s = 1.02 + 0.07 * b
		local x = W / 2 - mx * 18 * s - 0.006 * W * b
		local y = H / 2 + (-0.05 * H - my * 12) * s - 0.004 * H * b
		local pos, size = UDim2.fromOffset(x, y), UDim2.fromOffset(aw * s, ah * s)
		bright.Position, bright.Size, dim.Position, dim.Size = pos, size, pos, size
		local n = math.floor(os.clock() * 4) % 4 + 1
		if n ~= jump then jump = n; grain.Position = UDim2.fromScale(-0.5 + STEPS[n][1], -0.5 + STEPS[n][2]) end
	end))
end

-- title bar: floats over the painting
local bar = new("Frame", { Size = UDim2.new(1, 0, 0, BAR), BackgroundTransparency = 1, Active = true, ZIndex = 10, Parent = win })
local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = win })
do
	local brand = new("TextButton", { Text = "@NAME@.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
		Size = UDim2.fromOffset(200, 40), ZIndex = 11, Parent = bar })
	brand.MouseButton1Click:Connect(function() if view.go then view.go("home") end end)
	local function round(name, n)
		local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -35 - (3 - n) * 34, 0, 37), Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 11, Parent = bar })
		corner(b, 99)
		local st, sc = rim(b, 1.5, 0.7, 11), new("UIScale", { Parent = b })
		local ic = icon(name, 12, C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 12, Parent = b })
		local function look(on, s)
			css(b, 0.25, { BackgroundTransparency = on and 0 or 1 }); css(ic, 0.25, { ImageColor3 = on and C.night or C.ink })
			css(st, 0.25, { Transparency = on and 0 or 0.7 }); css(sc, 0.35, { Scale = s }, curve.spring)
		end
		b.MouseEnter:Connect(function() look(true, 1.08) end)
		b.MouseLeave:Connect(function() look(false, 1) end)
		b.MouseButton1Down:Connect(function() look(true, 0.92) end)
		b.MouseButton1Up:Connect(function() look(true, 1.08) end)
		return b
	end
	view.min, view.max, view.close = round("minus", 1), round("square", 2), round("x", 3)
end

-- drag the window by its title bar; it stays on screen
do
	local dragFrom, startPos
	root:add(bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragFrom, startPos = Vector2.new(i.Position.X, i.Position.Y), holder.Position
		end
	end))
	root:add(UIS.InputChanged:Connect(function(i)
		if not dragFrom then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local vp = workspace.CurrentCamera.ViewportSize
		local d = Vector2.new(i.Position.X, i.Position.Y) - dragFrom
		local halfW, halfH = W * uiScale.Scale / 2, H * uiScale.Scale / 2
		local x = math.clamp(startPos.X.Offset + d.X, -vp.X / 2 + halfW * 0.2, vp.X / 2 - halfW * 0.2)
		local y = math.clamp(startPos.Y.Offset + d.Y, -vp.Y / 2 + halfH * 0.1, vp.Y / 2 - halfH * 0.1)
		holder.Position = UDim2.new(0.5, x, 0.5, y)
	end))
	root:add(UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragFrom = nil end
	end))
end

-- minimise / maximise / close / toggle key
local shown = true
local function setShown(v)
	shown = v
	if v then
		holder.Visible = true
		local target = view.fit()
		uiScale.Scale = target * 0.96; css(uiScale, 0.3, { Scale = target }, curve.ease)
	else
		css(uiScale, 0.2, { Scale = view.fit() * 0.96 }, curve.ease)
		task.delay(0.2, function() if not shown then holder.Visible = false end end)
	end
end
view.min.MouseButton1Click:Connect(function() setShown(false) end)
view.max.MouseButton1Click:Connect(function()
	view.zoom = (view.zoom < 0.9) and 0.96 or 0.6
	if view.zoom > 0.9 then holder.Position = UDim2.fromScale(0.5, 0.5) end
	css(uiScale, 0.45, { Scale = view.fit() }, curve.ease)
end)
view.close.MouseButton1Click:Connect(function()
	css(uiScale, 0.2, { Scale = uiScale.Scale * 0.96 }, curve.ease)
	task.delay(0.18, function() root:clean() end)
end)

-- Every live line in the window runs off this one clock, each at its own rate and spread over frames, and none of them
-- while the window is hidden. A line that fails shows "-" instead of stopping the others.
local onClock
do
	local liveLines = {}
	onClock = function(sec, fn, maid)
		local r = { sec = sec, acc = sec * (0.5 + math.random() * 0.5), fn = fn }
		liveLines[r] = true
		maid:add(function() liveLines[r] = nil end)
		pcall(fn)
		return r
	end
	root:add(RunService.Heartbeat:Connect(function(dt)
		if not shown then return end
		local budget = os.clock() + 0.002                     -- at most 2 ms a frame; the rest wait for the next one
		for r in pairs(liveLines) do
			r.acc += dt
			if r.acc >= r.sec and os.clock() < budget then
				r.acc = 0
				pcall(r.fn)
			end
		end
	end))
end
-- show / hide key: bound with ContextActionService in the engine (CFG.MenuKey), as in the original script

-- toasts (bottom-right of the window)
local notify
do
	local box = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -32, 1, -72), Size = UDim2.fromOffset(330, 500),
		BackgroundTransparency = 1, ZIndex = 60, Parent = overlay }, { new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local n = 0
	notify = function(title, msg)
		if not box.Parent then return end
		n += 1
		local g = new("CanvasGroup", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card, BackgroundTransparency = 0.06,
			GroupTransparency = 1, LayoutOrder = n, ZIndex = 60, Parent = box })
		corner(g, 16); stroke(g, C.ink, 1, 0.78)
		new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), Parent = g })
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
		text({ Text = tostring(title), FontFace = F(SEMI), Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 61, Parent = g })
		text({ Text = tostring(msg), TextSize = 13, LineHeight = 1.21, TextColor3 = C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 61, Parent = g })
		css(g, 0.25, { GroupTransparency = 0 }, curve.ease)
		task.delay(3.4, function()
			if g.Parent then css(g, 0.3, { GroupTransparency = 1 }); task.wait(0.32); g:Destroy() end
		end)
	end
end

------------------------------------------------------------------------------------------------ controls
-- pill that floods white, the thumb inverts to black
local function Toggle(parent, on, onChange)
	local self = { on = on }
	local track = new("TextButton", { Size = UDim2.fromOffset(46, 26), BackgroundColor3 = C.ink, BackgroundTransparency = on and 0 or 1,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Parent = parent })
	corner(track, 99)
	local st = rim(track, 1.5, on and 0 or 0.6)
	local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = track })
	corner(ring, 99)
	local rs = stroke(ring, C.ink, 0, 1)
	local thumb = new("Frame", { Size = UDim2.fromOffset(17, 17), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.night or C.ink,
		Position = UDim2.new(0, on and 24.5 or 4.5, 0.5, 0), ZIndex = 2, Parent = track })
	corner(thumb, 99)
	local pressed, over = false, false
	local function paint()
		if not track.Parent then return end
		css(thumb, 0.42, { Position = UDim2.new(0, self.on and (pressed and 19.5 or 24.5) or 4.5, 0.5, 0) }, curve.spring)
		css(thumb, 0.2, { Size = UDim2.fromOffset(pressed and 22 or 17, 17) }, curve.spring)
		css(thumb, 0.3, { BackgroundColor3 = self.on and C.night or C.ink })
		css(track, 0.35, { BackgroundTransparency = self.on and 0 or 1 }, curve.ease)
		css(st, 0.35, { Transparency = self.on and 0 or over and 0.25 or 0.6 })
	end
	local function pop()
		if not track.Parent then return end
		rs.Thickness, rs.Transparency = 0, 0.6
		css(rs, 0.5, { Thickness = 9, Transparency = 1 }, curve.out)
	end
	track.MouseButton1Down:Connect(function() pressed = true; paint() end)
	track.MouseButton1Up:Connect(function() pressed = false; paint() end)
	track.MouseEnter:Connect(function() over = true; paint() end)
	track.MouseLeave:Connect(function() over, pressed = false, false; paint() end)
	track.Activated:Connect(function()
		pressed = false; self.on = not self.on; paint(); pop(); onChange(self.on)
	end)
	function self.set(v) if v ~= self.on then self.on = v; paint(); pop() end end
	return self
end

-- a typed whole number of 1 or more ("2500", "2,500"), or nil
local function typedNumber(t)
	local n = tonumber((string.gsub(tostring(t), "[,%s]", "")))
	if not n or n ~= n or n < 1 or n > 1e9 then return nil end
	return math.floor(n + 0.5)
end
-- hairline, white fill, the value set large
local function Slider(parent, def, value, onChange, maid)
	local self = {}
	local mn, mx, suffix = def[2], def[3], def[5]
	local mult, fmt = 10 ^ (def[6] or 0), "%." .. (def[6] or 0) .. "f"     -- def[6]: decimal places
	local T = 16
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, Parent = parent })
	text({ Text = def[1], FontFace = F(SEMI), Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, -140, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	-- def.onType: the number can be clicked and any whole number typed, past the slider's ends too
	local out = new(def.onType and "TextBox" or "TextLabel", { Text = string.format(fmt, value) .. suffix, TextSize = 24, FontFace = F(BOLD), AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 14), Size = UDim2.fromOffset(136, 29), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Parent = row })
	if def.onType then
		out.ClearTextOnFocus = false
		local u = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 1), Size = UDim2.new(0, 0, 0, hair()), BackgroundColor3 = C.ink, Parent = out })
		out.Focused:Connect(function() css(u, 0.45, { Size = UDim2.new(1, 0, 0, hair()) }, curve.ease) end)
		out.FocusLost:Connect(function() css(u, 0.45, { Size = UDim2.new(0, 0, 0, hair()) }, curve.ease) end)
	end
	local rng = new("TextButton", { Position = UDim2.fromOffset(0, 43), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = row })
	local thick = math.max(2, hair())
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, thick),
		BackgroundColor3 = C.ink, BackgroundTransparency = 0.84, Parent = rng })
	corner(track, 99)
	local fill = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 0, 0, thick),
		BackgroundColor3 = C.ink, ZIndex = 2, Parent = rng })
	corner(fill, 99)
	local halo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(T + 8, T + 8), BackgroundColor3 = C.night, BackgroundTransparency = 0.25, ZIndex = 3, Parent = rng })
	corner(halo, 99)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(T, T), BackgroundColor3 = C.ink, ZIndex = 4, Parent = halo })
	corner(knob, 99)
	local kScale = new("UIScale", { Parent = halo })
	local bubble = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(0, 21), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 6, Parent = halo })
	corner(bubble, 99)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = bubble })
	local bScale = new("UIScale", { Scale = 0.6, Parent = bubble })
	local bText = text({ Text = "", TextSize = 11, FontFace = F(BOLD), TextColor3 = C.night, TextTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7, Parent = bubble })

	local function place(v) return math.clamp((v - mn) / (mx - mn), 0, 1) end
	local pn = new("NumberValue", { Value = place(value) })
	maid:add(pn)
	local function render()
		local v = pn.Value
		fill.Size = UDim2.new(v, T / 2 - T * v, 0, thick)
		halo.Position = UDim2.new(v, T / 2 - T * v, 0.5, 0)
	end
	pn.Changed:Connect(render); render()
	local current = value
	local function show(v)
		local r = math.floor(v * mult + 0.5) / mult
		if r ~= current then current = r; onChange(r) end
		out.Text = string.format(fmt, r) .. suffix; bText.Text = out.Text
	end
	show(value)
	local function to(v, t)
		css(pn, t and t > 0 and t or 0.001, { Value = place(v) }, curve.ease)
		show(v)
	end
	local dragging, over, last, glideUntil = false, false, value, 0
	local function fromX(x)
		local s = uiScale.Scale
		local a, w = rng.AbsolutePosition.X, rng.AbsoluteSize.X
		local f = math.clamp((x - a - T * s / 2) / (w - T * s), 0, 1)
		last = mn + f * (mx - mn)
		return last
	end
	local function knobState()
		css(kScale, 0.25, { Scale = dragging and 1.3 or (over and 1.12 or 1) }, curve.spring)
		css(bubble, 0.18, { BackgroundTransparency = dragging and 0 or 1 }); css(bText, 0.18, { TextTransparency = dragging and 0 or 1 })
		css(bubble, 0.25, { Position = UDim2.new(0.5, 0, 0, dragging and -6 or 0) }, curve.spring)
		css(bScale, 0.25, { Scale = dragging and 1 / 1.3 or 0.6 }, curve.spring)
	end
	rng.MouseEnter:Connect(function() over = true; knobState() end)
	rng.MouseLeave:Connect(function() over = false; knobState() end)
	rng.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true; knobState()
			glideUntil = os.clock() + 0.16
			to(fromX(i.Position.X), 0.16)
		end
	end)
	maid:add(UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local left = glideUntil - os.clock()
			to(fromX(i.Position.X), left > 0.01 and left or nil)
		end
	end))
	maid:add(UIS.InputEnded:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false; knobState()
			to(math.floor(last * mult + 0.5) / mult, 0.28)
		end
	end))
	function self.set(v) last = v; to(v, 0.28) end
	if def.onType then
		out.FocusLost:Connect(function()
			local n = typedNumber(out.Text)
			if n and n ~= current then
				self.set(n)
				def.onType(n)
			else
				out.Text = string.format(fmt, current) .. suffix      -- not a number, or the same one: put it back
			end
		end)
	end
	return self
end

-- a few short choices side by side: a white pill slides to the one you pick
local function Segment(parent, options, idx, onChange)
	local self = { idx = idx }
	local n = #options
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
	corner(box, 99); rim(box, 1, 0.78)
	local function at(k) return UDim2.new((k - 1) / n, 4 - 8 * (k - 1) / n, 0, 4) end
	local pill = new("Frame", { Position = at(idx or 1), Size = UDim2.new(1 / n, -8 / n, 0, 38), BackgroundColor3 = C.ink, Visible = idx ~= nil, Parent = box })
	corner(pill, 99)
	local btns = {}
	local function paint(over)
		for k, b in ipairs(btns) do css(b, 0.3, { TextColor3 = k == self.idx and C.night or k == over and C.ink or C.g2 }) end
	end
	function self.set(k)
		self.idx = k; pill.Visible = true
		css(pill, 0.42, { Position = at(k) }, curve.spring); paint()
	end
	for k, o in ipairs(options) do
		local b = new("TextButton", { Text = o, FontFace = F(SEMI), TextColor3 = k == idx and C.night or C.g2, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1,
			Position = at(k), Size = pill.Size, ZIndex = 2, TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
		btns[k] = b
		b.MouseEnter:Connect(function() paint(k) end)
		b.MouseLeave:Connect(function() paint() end)
		b.MouseButton1Click:Connect(function() if k ~= self.idx then self.set(k); onChange(k) end end)
	end
	self.close = function() end
	return self
end

-- dropdown: an underlined field and a dark glass menu that scrolls when it's long
local openMenu
local function Dropdown(parent, options, idx, onChange, maid, width)
	local self = { idx = idx }
	width = width or 200
	local ROW, MAXROWS = 38, 8
	local btn = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(width, 38),
		BackgroundTransparency = 1, ClipsDescendants = true, Parent = parent })
	local under = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink,
		BackgroundTransparency = 0.78, Parent = btn })
	local empty = #options == 0
	local val = text({ Text = empty and "None found" or (idx and options[idx] or "Choose…"), FontFace = F(SEMI), TextColor3 = idx and C.ink or C.g2,
		Size = UDim2.new(1, -24, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
	local chevBox = new("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1, Parent = btn })                    -- lets the chevron rotate inside the scrolling page
	local chev = icon("chevron-down", 16, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = chevBox })
	local menu, items, list, hi, overBtn, overMenu = nil, {}, nil, idx or 1, false, false
	local function line() css(under, 0.2, { BackgroundTransparency = (menu or overBtn) and 0 or 0.78 }) end
	btn.MouseEnter:Connect(function() overBtn = true; line() end)
	btn.MouseLeave:Connect(function() overBtn = false; line() end)

	local function highlight(k, scroll)
		hi = k
		for j, it in ipairs(items) do
			css(it.row, 0.15, { BackgroundTransparency = (j == k) and 0.92 or 1 })
			css(it.label, 0.15, { TextColor3 = (j == k or j == self.idx) and C.ink or C.g2 })
		end
		if scroll and list then
			local top, viewH = (k - 1) * ROW, list.AbsoluteWindowSize.Y / uiScale.Scale
			local y = list.CanvasPosition.Y
			if top < y then list.CanvasPosition = Vector2.new(0, top)
			elseif top + ROW > y + viewH then list.CanvasPosition = Vector2.new(0, top + ROW - viewH) end
		end
	end
	local function close()
		if not menu then return end
		local m = menu; menu = nil; items = {}; list = nil
		overMenu = false                                      -- its MouseLeave never comes once it's gone
		if openMenu == self then openMenu = nil end
		css(chev, 0.35, { Rotation = 0 }, curve.spring); css(chev, 0.2, { ImageColor3 = C.g2 }); line()
		css(m.stroke, 0.16, { Transparency = 1 }); css(m.group, 0.16, { GroupTransparency = 1 })
		css(m.scale, 0.24, { Scale = 0.96 }, curve.ease)
		task.delay(0.24, function() m.box:Destroy() end)
	end
	local function choose(k)
		if k ~= self.idx then
			self.idx = k; onChange(k)
			val.Text = options[k]; val.TextColor3 = C.ink; val.Position = UDim2.fromOffset(0, 7); val.TextTransparency = 1
			css(val, 0.3, { Position = UDim2.fromOffset(0, 0), TextTransparency = 0 }, curve.ease)
		end
		close()
	end
	local function open()
		if empty then return end
		if openMenu then openMenu.close() end
		openMenu = self
		local s = uiScale.Scale
		local pos = (btn.AbsolutePosition - overlay.AbsolutePosition) / s
		local mw = width
		for _, o in ipairs(options) do mw = math.max(mw, math.min(ulen(o) * 8.2 + 62, 420)) end
		local scrolls = #options > MAXROWS
		local hgt = math.min(#options, MAXROWS) * ROW + 10
		local up = pos.Y + 38 + 8 + hgt + 16 > H and pos.Y - 8 - hgt - 16 > 0
		local goal = up and pos.Y - 8 or pos.Y + 38 + 8
		local box = new("Frame", { AnchorPoint = Vector2.new(1, up and 1 or 0), BackgroundTransparency = 1, ZIndex = 55,
			Position = UDim2.fromOffset(pos.X + width, goal + (up and 8 or -8)), Size = UDim2.fromOffset(mw, hgt), Parent = overlay })
		corner(box, 16)
		local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.card, GroupTransparency = 1, ZIndex = 55, Parent = box })
		corner(group, 16)
		menu = { box = box, group = group, stroke = stroke(box, C.ink, 1, 1), scale = new("UIScale", { Scale = 0.96, Parent = box }) }
		list = new("ScrollingFrame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, #options * ROW), ScrollBarThickness = scrolls and 4 or 0, ScrollBarImageColor3 = C.g1,
			ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 55, Parent = group })
		box.MouseEnter:Connect(function() overMenu = true end)
		box.MouseLeave:Connect(function() overMenu = false end)
		for k, o in ipairs(options) do
			local row = new("TextButton", { Position = UDim2.fromOffset(0, (k - 1) * ROW - 4), Size = UDim2.new(1, scrolls and -8 or 0, 0, ROW),
				BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 56, Parent = list })
			corner(row, 11)
			local lab = text({ Text = o, FontFace = F(SEMI), TextColor3 = (k == self.idx) and C.ink or C.g2, Position = UDim2.fromOffset(12, 0),
				Size = UDim2.new(1, -48, 1, 0), TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 57, Parent = row })
			local chk = icon("check", 15, C.ink, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
				ImageTransparency = 1, ZIndex = 57, Parent = row })
			local d = math.min(k - 1, 10) * 0.028
			if k == self.idx then
				local cs = new("UIScale", { Scale = 0.5, Parent = chk })
				css(cs, 0.3, { Scale = 1 }, curve.spring); css(chk, 0.2, { ImageTransparency = 0 })
			end
			css(row, 0.3, { Position = UDim2.fromOffset(0, (k - 1) * ROW) }, curve.ease, d)
			css(lab, 0.2, { TextTransparency = 0 }, nil, d)
			row.MouseEnter:Connect(function() highlight(k) end)
			row.MouseButton1Click:Connect(function() choose(k) end)
			items[k] = { row = row, label = lab }
		end
		if self.idx then list.CanvasPosition = Vector2.new(0, math.max(0, (self.idx - 1) * ROW - (hgt - ROW) / 2)) end
		highlight(self.idx or 1)
		css(chev, 0.35, { Rotation = 180 }, curve.spring); css(chev, 0.2, { ImageColor3 = C.ink }); line()
		css(menu.stroke, 0.16, { Transparency = 0.78 }); css(group, 0.16, { GroupTransparency = 0 })
		css(menu.scale, 0.28, { Scale = 1 }, curve.menu)
		css(box, 0.28, { Position = UDim2.fromOffset(pos.X + width, goal) }, curve.menu)
	end
	self.close, self.choose = close, choose
	btn.MouseButton1Click:Connect(function() if menu then close() else open() end end)
	maid:add(UIS.InputBegan:Connect(function(i)
		if not menu then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 and not overBtn and not overMenu then close()
		elseif i.KeyCode == Enum.KeyCode.Down then highlight(hi % #options + 1, true)
		elseif i.KeyCode == Enum.KeyCode.Up then highlight((hi - 2) % #options + 1, true)
		elseif i.KeyCode == Enum.KeyCode.Return then choose(hi)
		elseif i.KeyCode == Enum.KeyCode.Escape then close() end
	end))
	maid:add(close)
	return self
end

-- button: runs its action in its own thread and shows working / done / failed
-- def = { label, icon, primary, fn, needsConfirm }
local function Button(parent, def, order, size)
	local label, iconName, pri, fn, confirm = def[1], def[2], def[3], def[4], def[5]
	local fg = pri and C.night or C.ink
	local b = new("TextButton", { Size = size or UDim2.new(1, 0, 0, 46), LayoutOrder = order, BackgroundColor3 = C.ink, BackgroundTransparency = pri and 0 or 1, Parent = parent })
	corner(b, 99)
	local bst = not pri and rim(b, 1, 0.62)
	local sc = new("UIScale", { Parent = b })
	local rips = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
	corner(rips, 99)
	local clip = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = b })
	local function layer(icName, lbl, y)
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, y), BackgroundTransparency = 1, Parent = clip },
			{ new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7.5), SortOrder = Enum.SortOrder.LayoutOrder }) })
		local ic = icName and icon(icName, 16, fg, { LayoutOrder = 1, Parent = f })
		local t = text({ Text = lbl, FontFace = F(SEMI), TextColor3 = fg, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 46), LayoutOrder = 2, Parent = f })
		return f, t, ic
	end
	local idle, idleLbl = layer(iconName, label, 0)
	local busy = layer(nil, "Working…", 1)
	-- the design's "busy": a turning ring with a gap (its colours turn, not the ring: nothing may rotate where it's clipped)
	local ring = new("Frame", { Size = UDim2.fromOffset(13, 13), BackgroundTransparency = 1, LayoutOrder = 1, Parent = busy })
	corner(ring, 99)
	local gap = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0),
		NumberSequenceKeypoint.new(0.86, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = stroke(ring, fg, 2) })
	local done, doneLbl, doneIc = layer("circle-check", "Done", 1)
	local st, armed = "idle", false
	local function move(f, y) css(f, 0.35, { Position = UDim2.fromScale(0, y) }, curve.swap) end
	b.MouseEnter:Connect(function()
		if pri then css(b, 0.2, { BackgroundColor3 = Color3.fromRGB(233, 233, 233) }) else css(b, 0.2, { BackgroundTransparency = 0.95 }); css(bst, 0.2, { Transparency = 0 }) end
	end)
	b.MouseLeave:Connect(function()
		css(sc, 0.15, { Scale = 1 }, curve.spring)
		if pri then css(b, 0.2, { BackgroundColor3 = C.ink }) else css(b, 0.2, { BackgroundTransparency = 1 }); css(bst, 0.2, { Transparency = 0.62 }) end
	end)
	b.MouseButton1Down:Connect(function()
		css(sc, 0.15, { Scale = 0.96 }, curve.spring)
		local s = uiScale.Scale
		local m = (UIS:GetMouseLocation() - b.AbsolutePosition) / s
		local z = math.max(b.AbsoluteSize.X, b.AbsoluteSize.Y) / s * 2.2
		local rip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(m.X, m.Y), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = pri and C.night or C.ink, BackgroundTransparency = pri and 0.84 or 0.82, Parent = rips })
		corner(rip, 99)
		css(rip, 0.6, { Size = UDim2.fromOffset(z, z), BackgroundTransparency = 1 }, curve.out)
		task.delay(0.62, function() rip:Destroy() end)
	end)
	b.MouseButton1Up:Connect(function() css(sc, 0.15, { Scale = 1 }, curve.spring) end)
	b.Activated:Connect(function()
		if st ~= "idle" then return end
		if confirm and not armed then
			armed = true; idleLbl.Text = "Click again to confirm"
			task.delay(2.5, function() if armed and b.Parent then armed = false; idleLbl.Text = label end end)
			return
		end
		armed = false; idleLbl.Text = label
		st = "busy"; move(idle, -1); move(busy, 0)
		local turning = RunService.RenderStepped:Connect(function() gap.Rotation = os.clock() / 0.7 * 360 % 360 end)
		task.spawn(function()
			local t0 = os.clock()
			local ok, res = pcall(fn)
			if not ok then notify("Error", tostring(res)) end
			local good = ok and res ~= false
			local left = 0.35 - (os.clock() - t0)
			if left > 0 then task.wait(left) end
			turning:Disconnect()
			if not b.Parent then return end
			doneLbl.Text = good and "Done" or "Failed"
			doneIc.Image = IMG[good and "icon_circle_check" or "icon_circle_alert"]
			st = "done"; move(busy, -1); move(done, 0)
			task.wait(1.3)
			if not b.Parent then return end
			st = "idle"; busy.Position = UDim2.fromScale(0, 1); move(done, 1); move(idle, 0)
		end)
	end)
	return b
end

