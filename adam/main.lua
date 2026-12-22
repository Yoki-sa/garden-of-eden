-- Garden of Eden / Adam
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "adam/assets/painting.jpg",
	painting_dim = "adam/assets/painting-dim.jpg",
	vignette = "shared/assets/ui/vignette.png",
	vignette_dim = "shared/assets/ui/vignette-dim.png",
	grain = "shared/assets/ui/grain.png",
}
for _, name in ipairs({
	"activity",
	"at-sign",
	"check",
	"chevron-down",
	"circle-alert",
	"circle-check",
	"gamepad-2",
	"gauge",
	"headphones",
	"house",
	"keyboard",
	"loader-circle",
	"log-out",
	"mail",
	"message-square",
	"minus",
	"monitor",
	"play",
	"rotate-ccw",
	"save",
	"scan",
	"search",
	"server",
	"shield",
	"sliders-horizontal",
	"square",
	"tag",
	"trash-2",
	"undo-2",
	"user",
	"user-round",
	"volume-2",
	"wifi",
	"x",
}) do
	ASSETS["icon_" .. (string.gsub(name, "-", "_"))] = "shared/assets/icons/" .. name .. ".png"
end

local function main()

local CONFIG = {
	ToggleKey = Enum.KeyCode.RightShift,
	CustomFonts = true,          -- false: use Roblox's built-in fonts instead of downloading Inter / Pinyon Script
}


local ref               = cloneref or function(x) return x end
local TweenService      = ref(game:GetService("TweenService"))
local UIS               = ref(game:GetService("UserInputService"))
local RunService        = ref(game:GetService("RunService"))
local HttpService       = ref(game:GetService("HttpService"))
local CoreGui           = ref(game:GetService("CoreGui"))
local ReplicatedStorage = ref(game:GetService("ReplicatedStorage"))
local Players           = ref(game:GetService("Players"))
local TeleportService   = ref(game:GetService("TeleportService"))
local LocalPlayer       = Players.LocalPlayer

local GAME_TITLE = "Legends Of Speed"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Adam] your executor is missing " .. name, 0) end
	return fn
end
need(getcustomasset, "getcustomasset"); need(writefile, "writefile")

local function ensureDir(path)
	if not (isfolder and makefolder) then return end
	local acc = ""
	for part in string.gmatch(path, "[^/]+") do
		acc = (acc == "" and part) or (acc .. "/" .. part)
		if not isfolder(acc) then makefolder(acc) end
	end
end
ensureDir(FONTS)
local function exists(path) return isfile and isfile(path) end

local httpRequest = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
local function httpGet(url)
	if httpRequest then
		local ok, res = pcall(httpRequest, { Url = url, Method = "GET" })
		if ok and res and res.Body and (res.StatusCode == nil or res.StatusCode == 200) then return res.Body end
	end
	return game:HttpGet(url)
end

-- images: downloaded from the repo once (in parallel), then cached under CACHE
do
	local missing = {}
	for _, path in pairs(ASSETS) do
		if not exists(CACHE .. "/" .. path) then missing[#missing + 1] = path end
	end
	local left = #missing
	for _, path in ipairs(missing) do
		task.spawn(function()
			local ok, body = pcall(httpGet, REPO .. path)
			if ok and type(body) == "string" and (string.sub(body, 2, 4) == "PNG" or string.sub(body, 1, 2) == "\255\216") then
				ensureDir((string.match(CACHE .. "/" .. path, "^(.*)/[^/]+$")))
				writefile(CACHE .. "/" .. path, body)
			else
				warn("[Adam] couldn't download " .. path)
			end
			left -= 1
		end)
	end
	local since = os.clock()
	while left > 0 and os.clock() - since < 30 do task.wait() end
	for key, path in pairs(ASSETS) do
		IMG[key] = exists(CACHE .. "/" .. path) and getcustomasset(CACHE .. "/" .. path) or ""
	end
end

-- fonts: Eden's own cuts of Inter and Pinyon Script (both SIL Open Font License), with the design's letter-spacing built in
local function loadFamily(family, faces)
	local list = {}
	for _, f in ipairs(faces) do
		local path = FONTS .. "/" .. f[1]
		if not exists(path) then
			local body = httpGet(REPO .. "shared/assets/fonts/" .. f[1])
			if #body < 20000 then error("no font") end
			writefile(path, body)
		end
		table.insert(list, { name = f[3], weight = f[2], style = "normal", assetId = getcustomasset(path) })
	end
	local json = FONTS .. "/" .. family .. ".json"
	writefile(json, HttpService:JSONEncode({ name = family, faces = list }))
	return getcustomasset(json)
end
local SANS, HEADING, TABS_, PINYON
if CONFIG.CustomFonts then
	pcall(function() SANS = loadFamily("EdenSans", { { "EdenSans-Regular.ttf", 400, "Regular" }, { "EdenSans-Medium.ttf", 500, "Medium" },
		{ "EdenSans-SemiBold.ttf", 600, "SemiBold" }, { "EdenSans-Bold.ttf", 700, "Bold" } }) end)
	pcall(function() HEADING = loadFamily("EdenSansHead", { { "EdenSans-Head.ttf", 400, "Regular" } }) end)
	pcall(function() TABS_ = loadFamily("EdenSansTab", { { "EdenSans-Tab.ttf", 400, "Regular" } }) end)
	pcall(function() PINYON = loadFamily("EdenScript", { { "EdenScript-Regular.ttf", 400, "Regular" } }) end)
end
F = function(weight)
	if SANS then return Font.new(SANS, weight or Enum.FontWeight.Regular) end
	return Font.new("rbxasset://fonts/families/GothamSSm.json", weight or Enum.FontWeight.Regular)
end
HEAD = HEADING and Font.new(HEADING) or F(Enum.FontWeight.Bold)
TABFONT = TABS_ and Font.new(TABS_) or F(Enum.FontWeight.SemiBold)
SCRIPT = PINYON and Font.new(PINYON) or Font.fromEnum(Enum.Font.Fondamento)
end

------------------------------------------------------------------------------------------------ helpers
-- (from here to "engine", the panel block, and everything from "tab switching" on are the same in every project: they're
-- written once in tools/ui/ and put in by tools/ui/port.py)
local C = {                                              -- black, white and the greys between them
	night = Color3.new(0, 0, 0),          card = Color3.fromRGB(14, 14, 14),   track = Color3.fromRGB(41, 41, 41),
	g1 = Color3.fromRGB(87, 87, 87),      g2 = Color3.fromRGB(138, 138, 138),  g3 = Color3.fromRGB(178, 178, 178),
	dim = Color3.fromRGB(226, 226, 226),  ink = Color3.new(1, 1, 1),
}
-- The one style. Everything in the window takes its sizes, corners and lines from here, so nothing drifts apart:
--  * a filled white shape is on, chosen, or a section's main button. White name: you can change it. Grey name: only to read.
--  * what's pressed is a pill, what's filled in lies on a line. Both are `high` high, in a row of `row`.
--  * every line and outline is one pixel of the screen, at `rest`, and at `over` with the mouse on it.
local Z = {
	small = 12, note = 13, text = 15, big = 28,              -- letters: section heads, descriptions, names and values, a page's first words
	row = 65, line = 44, pad = 13, high = 40, field = 200,   -- a row, a row that's only read, its space above and below, a control, a field's width
	gap = 12, icon = 16, sign = 14, bar = 4,                 -- between buttons, icons, small icons to press, scroll bars
	r = 16, ri = 11,                                         -- corners: panels, and what lies in them
	rest = 0.72, over = 0.35, fill = 0.92,                   -- see-through: lines at rest and under the mouse, and what the mouse is on
}
-- what the painting, the tabs, the pages and the lines share. 60% of the screen by default, so the game's own buttons around it
-- stay reachable; the square button makes it big
local view = { zoom = 0.6, mode = "home", fit = function() return 1 end }

local function new(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("GuiButton") then o.AutoButtonColor = false end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.Text = ""; o.FontFace = F(); o.TextSize = Z.text; o.TextColor3 = C.ink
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
-- a line is one design pixel, but never less than one on the screen. thin(object, kind) keeps it that way when the window's size changes
local function hair() return math.max(1, 1 / math.max(view.fit(), 0.05)) end
view.thin = {
	line = function(o, h) o.Size = UDim2.new(o.Size.X.Scale, o.Size.X.Offset, 0, h) end,
	fill = function(o, h) o.Size = UDim2.new(o.Size.X.Scale, o.Size.X.Offset, 0, 2 * h) end,
	edge = function(o, h) o.Thickness = h end,
	-- inside a pill's edge, as CSS borders lie (a UIStroke lies outside of what it's on)
	rim = function(o, h)
		o.Position, o.Size = UDim2.fromOffset(h, h), UDim2.new(1, -2 * h, 1, -2 * h)
		local s = o:FindFirstChildOfClass("UIStroke")
		if s then s.Thickness = h end
	end,
}
local function thin(o, kind)
	o:SetAttribute("thin", kind)
	view.thin[kind](o, hair())
	return o
end
function view.rethin(from)
	local h = hair()
	for _, o in ipairs(from:GetDescendants()) do
		local kind = o:GetAttribute("thin")
		if kind then view.thin[kind](o, h) end
	end
end
local function stroke(p, color, th, tr)
	local s = new("UIStroke", { Color = color, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p })
	return th and s or thin(s, "edge")
end
local function rim(p, tr, z)
	local f = new("Frame", { BackgroundTransparency = 1, ZIndex = z or 1, Parent = p })
	corner(f, 99)
	local s = stroke(f, C.ink, 1, tr)
	thin(f, "rim")
	return s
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

-- low footprint: nothing Adam makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__adam_unload", "__adam_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__adam_unload = unload
	root:add(function() if GENV.__adam_unload == unload then GENV.__adam_unload = nil end end)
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
corner(win, Z.r)

do
	view.fit = function()
		local vp = workspace.CurrentCamera.ViewportSize
		return math.min(vp.X * view.zoom / W, vp.Y * view.zoom / H)
	end
	uiScale.Scale = view.fit()
	root:add(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() uiScale.Scale = view.fit(); view.rethin(gui) end))
	stroke(win, C.track)
end

-- The painting: graded and faded into the night beforehand, once for home and once dark and soft for the pages. It breathes
-- (26 seconds each way), follows the mouse a little, and lies under the vignettes and a trace of grain.
do
	local stage = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.night, ZIndex = 1, Parent = win })
	corner(stage, Z.r)
	local AR = 2.2026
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

-- everything the mouse can be on answers the same way: a bit lighter under it, a bit smaller while it's pressed
local function press(b, scale, over)
	b.MouseEnter:Connect(function() over(true) end)
	b.MouseLeave:Connect(function() over(false); css(scale, 0.15, { Scale = 1 }, curve.spring) end)
	b.MouseButton1Down:Connect(function() css(scale, 0.15, { Scale = 0.96 }, curve.spring) end)
	b.MouseButton1Up:Connect(function() css(scale, 0.15, { Scale = 1 }, curve.spring) end)
end

-- title bar: floats over the painting
local bar = new("Frame", { Size = UDim2.new(1, 0, 0, BAR), BackgroundTransparency = 1, Active = true, ZIndex = 10, Parent = win })
local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = win })
do
	local brand = new("TextButton", { Text = "Adam.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
		Size = UDim2.fromOffset(200, 40), ZIndex = 11, Parent = bar })
	brand.MouseButton1Click:Connect(function() if view.go then view.go("home") end end)
	local function round(name, n)
		local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -35 - (3 - n) * 34, 0, 37), Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 11, Parent = bar })
		corner(b, 99)
		local st = rim(b, Z.rest, 11)
		icon(name, 12, C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 12, Parent = b })
		press(b, new("UIScale", { Parent = b }), function(over)
			css(b, 0.2, { BackgroundTransparency = over and Z.fill or 1 }); css(st, 0.2, { Transparency = over and Z.over or Z.rest })
		end)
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
local openMenu                                           -- the menu that's open, if one is
local function setShown(v)
	shown = v
	if v then
		if view.pill then view.pill:Destroy(); view.pill = nil end
		holder.Visible = true
		local target = view.fit()
		uiScale.Scale = target * 0.96; css(uiScale, 0.3, { Scale = target }, curve.ease)
	else
		css(uiScale, 0.2, { Scale = view.fit() * 0.96 }, curve.ease)
		task.delay(0.2, function() if not shown then holder.Visible = false end end)
	end
end
-- hidden with its button: a pill at the top of the screen says for a while how it comes back, and brings it back
local function pill()
	if view.pill then view.pill:Destroy() end
	local key = view.keyName and view.keyName()
	local b = new("TextButton", { Text = "Adam is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(0, Z.high), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.card, Parent = gui }, { new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }) })
	corner(b, 99)
	local st = stroke(b, C.ink, 1, Z.rest)
	view.pill = b
	b.MouseEnter:Connect(function() css(st, 0.2, { Transparency = Z.over }) end)
	b.MouseLeave:Connect(function() css(st, 0.2, { Transparency = Z.rest }) end)
	b.Activated:Connect(function() setShown(true) end)
	task.delay(6, function()
		if view.pill ~= b then return end
		css(b, 0.4, { BackgroundTransparency = 1, TextTransparency = 1 }); css(st, 0.4, { Transparency = 1 })
		task.wait(0.45)
		if view.pill == b then view.pill = nil; b:Destroy() end
	end)
end
view.min.MouseButton1Click:Connect(function() setShown(false); pill() end)
view.max.MouseButton1Click:Connect(function()
	view.zoom = (view.zoom < 0.9) and 0.96 or 0.6
	if openMenu then openMenu.close() end
	if view.zoom > 0.9 then holder.Position = UDim2.fromScale(0.5, 0.5) end
	css(uiScale, 0.45, { Scale = view.fit() }, curve.ease)
	view.rethin(gui)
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
		local g = new("CanvasGroup", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card,
			GroupTransparency = 1, LayoutOrder = n, ZIndex = 60, Parent = box })
		corner(g, Z.r); stroke(g, C.ink, nil, Z.rest)
		new("UIPadding", { PaddingTop = UDim.new(0, Z.pad), PaddingBottom = UDim.new(0, Z.pad), PaddingLeft = UDim.new(0, 17), PaddingRight = UDim.new(0, 17), Parent = g })
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
		text({ Text = tostring(title), FontFace = F(SEMI), Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, ZIndex = 61, Parent = g })
		text({ Text = tostring(msg), TextSize = Z.note, LineHeight = 1.21, TextColor3 = C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 61, Parent = g })
		css(g, 0.25, { GroupTransparency = 0 }, curve.ease)
		-- it stays while the mouse is on it, and a click puts it away
		local over, gone = false, false
		local function away()
			if gone or not g.Parent then return end
			gone = true
			css(g, 0.3, { GroupTransparency = 1 })
			task.delay(0.32, function() g:Destroy() end)
		end
		g.MouseEnter:Connect(function() over = true end)
		g.MouseLeave:Connect(function() over = false; task.delay(1, function() if not over then away() end end) end)
		g.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then away() end end)
		task.delay(3.4, function() if not over then away() end end)
	end
end

------------------------------------------------------------------------------------------------ controls
-- a panel that lies over the page: menus, search results, messages, lists
local function sheet(p, tr)
	corner(p, Z.r)
	return stroke(p, C.ink, nil, tr or Z.rest)
end
-- a small picture to press, at the end of a field or behind a name
local function sign(parent, name, props)
	props.Image, props.Size, props.ImageColor3, props.Parent = IMG["icon_" .. string.gsub(name, "-", "_")], UDim2.fromOffset(Z.sign, Z.sign), C.g2, parent
	local b = new("ImageButton", props)
	press(b, new("UIScale", { Parent = b }), function(over) css(b, 0.2, { ImageColor3 = over and C.ink or C.g2 }) end)
	return b
end
-- the shell of everything that's filled in (menu, text, key, search): the same size, on a line that's grey at rest, brighter
-- under the mouse, and runs white from the left while you're in it
local function Field(parent, class)
	local self = { over = false, on = false }
	local f = new(class or "Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(Z.field, Z.high), BackgroundTransparency = 1, Parent = parent })
	local rest = thin(new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = C.ink, BackgroundTransparency = Z.rest, Parent = f }), "line")
	local lit = thin(new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(), BackgroundColor3 = C.ink, ZIndex = 2, Parent = f }), "line")
	function self.paint(on)
		if on ~= nil then self.on = on end
		css(rest, 0.2, { BackgroundTransparency = self.over and Z.over or Z.rest })
		css(lit, 0.45, { Size = UDim2.new(self.on and 1 or 0, 0, 0, hair()) }, curve.ease)
	end
	f.MouseEnter:Connect(function() self.over = true; self.paint() end)
	f.MouseLeave:Connect(function() self.over = false; self.paint() end)
	self.frame, self.lit = f, lit
	return self
end
-- a setting's name. Once the setting isn't what it started as, a small arrow behind the name puts it back
local function Name(parent, label, y, right)
	local self = {}
	local line = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -right, 0, 18), BackgroundTransparency = 1, Parent = parent }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local t = text({ Text = label, FontFace = F(SEMI), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = 1, Parent = line })
	new("UISizeConstraint", { MaxSize = Vector2.new(511 - right - 24, 18), Parent = t })
	local back, put
	function self.mark(changed, fn)
		put = fn
		if changed and not back then
			back = sign(line, "undo-2", { LayoutOrder = 2, ZIndex = 3 })
			back.Activated:Connect(function() if put then put() end end)
		end
		if back then back.Visible = changed end
	end
	return self
end

-- pill that floods white, the thumb inverts to black
local function Toggle(parent, on, onChange)
	local self = { on = on }
	local track = new("TextButton", { Size = UDim2.fromOffset(46, 26), BackgroundColor3 = C.ink, BackgroundTransparency = on and 0 or 1,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Parent = parent })
	corner(track, 99)
	local st = rim(track, on and 0 or Z.rest)
	local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = track })
	corner(ring, 99)
	local rs = stroke(ring, C.ink, 0, 1)
	local thumb = new("Frame", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.night or C.ink,
		Position = UDim2.new(0, on and 24 or 4, 0.5, 0), ZIndex = 2, Parent = track })
	corner(thumb, 99)
	local pressed, over = false, false
	local function paint()
		if not track.Parent then return end
		css(thumb, 0.42, { Position = UDim2.new(0, self.on and (pressed and 19 or 24) or 4, 0.5, 0) }, curve.spring)
		css(thumb, 0.2, { Size = UDim2.fromOffset(pressed and 23 or 18, 18) }, curve.spring)
		css(thumb, 0.3, { BackgroundColor3 = self.on and C.night or C.ink })
		css(track, 0.35, { BackgroundTransparency = self.on and 0 or 1 }, curve.ease)
		css(st, 0.35, { Transparency = self.on and 0 or over and Z.over or Z.rest })
	end
	local function pop()
		if not track.Parent then return end
		rs.Thickness, rs.Transparency = 0, 0.6
		css(rs, 0.5, { Thickness = 9, Transparency = 1 }, curve.out)
	end
	-- the row it's in is part of it, and tells it when the mouse is on the row, presses it or lets go
	function self.hover(v) over = v; if not v then pressed = false end paint() end
	function self.down(v) pressed = v; paint() end
	function self.flip() pressed = false; self.on = not self.on; paint(); pop(); onChange(self.on) end
	function self.set(v) if v ~= self.on then self.on = v; paint(); pop() end end
	track.MouseButton1Down:Connect(function() self.down(true) end)
	track.MouseButton1Up:Connect(function() self.down(false) end)
	track.Activated:Connect(self.flip)
	return self
end

-- hairline, white fill, and the value, which can be clicked and typed
-- def = { name, from, to, now, suffix, decimals, onType }; onType: a typed number may lie past the slider's ends
local function Slider(parent, def, value, onChange, maid)
	local self = {}
	local mn, mx, suffix = def[2], def[3], def[5] or ""
	local mult, fmt = 10 ^ (def[6] or 0), "%." .. (def[6] or 0) .. "f"
	local T = 16
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, Z.row), BackgroundTransparency = 1, Parent = parent })
	self.name = Name(row, def[1], 12, 96)
	local shell = Field(row)
	shell.frame.AnchorPoint, shell.frame.Position, shell.frame.Size = Vector2.new(1, 0), UDim2.new(1, 0, 0, 8), UDim2.fromOffset(84, 26)
	shell.frame.ZIndex = 5
	local out = new("TextBox", { Text = "", FontFace = F(SEMI), ClearTextOnFocus = false, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = shell.frame })
	-- a number under a slider only shows its line once the mouse is on it
	local rest = shell.frame:FindFirstChildOfClass("Frame")
	rest.BackgroundTransparency = 1
	function shell.paint(on)
		if on ~= nil then shell.on = on end
		css(rest, 0.2, { BackgroundTransparency = shell.over and Z.over or 1 })
		css(shell.lit, 0.45, { Size = UDim2.new(shell.on and 1 or 0, 0, 0, hair()) }, curve.ease)
	end
	local rng = new("TextButton", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = row })
	local track = thin(new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = C.ink, BackgroundTransparency = Z.rest, Parent = rng }), "line")
	local fill = thin(new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(),
		BackgroundColor3 = C.ink, ZIndex = 2, Parent = rng }), "fill")
	local halo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(T + 8, T + 8), BackgroundColor3 = C.night, BackgroundTransparency = 0.25, ZIndex = 3, Parent = rng })
	corner(halo, 99)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(T, T), BackgroundColor3 = C.ink, ZIndex = 4, Parent = halo })
	corner(knob, 99)
	local kScale = new("UIScale", { Parent = halo })

	local function place(v) return math.clamp((v - mn) / (mx - mn), 0, 1) end
	local pn = new("NumberValue", { Value = place(value) })
	maid:add(pn)
	local function render()
		local v = pn.Value
		fill.Size = UDim2.new(v, T / 2 - T * v, 0, 2 * hair())
		halo.Position = UDim2.new(v, T / 2 - T * v, 0.5, 0)
	end
	pn.Changed:Connect(render); render()
	local current = value
	local function show(v)
		local r = math.floor(v * mult + 0.5) / mult
		if r ~= current then current = r; onChange(r) end
		if not shell.on then out.Text = string.format(fmt, r) .. suffix end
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
		css(kScale, 0.25, { Scale = dragging and 1.25 or (over and 1.12 or 1) }, curve.spring)
		css(track, 0.2, { BackgroundTransparency = (over or dragging) and Z.over + 0.2 or Z.rest })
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
	out.Focused:Connect(function() shell.paint(true); out.Text = string.format(fmt, current) end)
	out.FocusLost:Connect(function()
		shell.paint(false)
		-- "2500", "2,500" or "40%"; what isn't a number leaves things as they were
		local n = tonumber((string.gsub(out.Text, "[^%d%.%-]", "")))
		if n and n == n then
			if def.onType then n = math.clamp(math.floor(n + 0.5), 1, 1e9) else n = math.clamp(math.floor(n * mult + 0.5) / mult, mn, mx) end
		end
		if n and n == n and n ~= current then
			self.set(n)
			if def.onType then def.onType(n) end
		end
		out.Text = string.format(fmt, current) .. suffix
	end)
	return self
end

-- a few short choices side by side: a white pill slides to the one you pick
local function Segment(parent, options, idx, onChange)
	local self = { idx = idx }
	local n = #options
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, Z.high), BackgroundTransparency = 1, Parent = parent })
	corner(box, 99)
	local st = rim(box, Z.rest)
	local function at(k) return UDim2.new((k - 1) / n, 4 - 8 * (k - 1) / n, 0, 4) end
	local pill = new("Frame", { Position = at(idx or 1), Size = UDim2.new(1 / n, -8 / n, 1, -8), BackgroundColor3 = C.ink, Visible = idx ~= nil, Parent = box })
	corner(pill, 99)
	local btns = {}
	local function paint(over)
		for k, b in ipairs(btns) do css(b, 0.2, { TextColor3 = k == self.idx and C.night or k == over and C.ink or C.g2 }) end
	end
	box.MouseEnter:Connect(function() css(st, 0.2, { Transparency = Z.over }) end)
	box.MouseLeave:Connect(function() css(st, 0.2, { Transparency = Z.rest }) end)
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

-- a field that opens a menu, which scrolls when it's long
local function Dropdown(parent, options, idx, onChange, maid)
	local self = { idx = idx }
	local ROW, MAXROWS = Z.high, 8
	local shell = Field(parent, "TextButton")
	local btn = shell.frame
	btn.ClipsDescendants = true
	local empty = #options == 0
	local val = text({ Text = empty and "None found" or (idx and options[idx] or "Choose…"), FontFace = F(SEMI), TextColor3 = idx and C.ink or C.g2,
		Size = UDim2.new(1, -24, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
	local chevBox = new("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(Z.icon, Z.icon),
		BackgroundTransparency = 1, Parent = btn })                    -- lets the chevron rotate inside the scrolling page
	local chev = icon("chevron-down", Z.icon, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = chevBox })
	local menu, items, list, hi, overMenu = nil, {}, nil, idx or 1, false

	local function highlight(k, scroll)
		hi = k
		for j, it in ipairs(items) do
			css(it.row, 0.15, { BackgroundTransparency = (j == k) and Z.fill or 1 })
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
		css(chev, 0.35, { Rotation = 0 }, curve.spring); css(chev, 0.2, { ImageColor3 = C.g2 }); shell.paint(false)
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
		local mw = Z.field
		for _, o in ipairs(options) do mw = math.max(mw, math.min(ulen(o) * 8.2 + 62, 420)) end
		local scrolls = #options > MAXROWS
		local hgt = math.min(#options, MAXROWS) * ROW + 10
		local up = pos.Y + Z.high + 8 + hgt + 16 > H and pos.Y - 8 - hgt - 16 > 0
		local goal = up and pos.Y - 8 or pos.Y + Z.high + 8
		local box = new("Frame", { AnchorPoint = Vector2.new(1, up and 1 or 0), BackgroundTransparency = 1, ZIndex = 55,
			Position = UDim2.fromOffset(pos.X + Z.field, goal + (up and 8 or -8)), Size = UDim2.fromOffset(mw, hgt), Parent = overlay })
		local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.card, GroupTransparency = 1, ZIndex = 55, Parent = box })
		corner(group, Z.r)
		menu = { box = box, group = group, stroke = sheet(box, 1), scale = new("UIScale", { Scale = 0.96, Parent = box }) }
		list = new("ScrollingFrame", { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, #options * ROW), ScrollBarThickness = scrolls and Z.bar or 0, ScrollBarImageColor3 = C.g1,
			ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 55, Parent = group })
		box.MouseEnter:Connect(function() overMenu = true end)
		box.MouseLeave:Connect(function() overMenu = false end)
		for k, o in ipairs(options) do
			local row = new("TextButton", { Position = UDim2.fromOffset(0, (k - 1) * ROW - 4), Size = UDim2.new(1, scrolls and -8 or 0, 0, ROW),
				BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 56, Parent = list })
			corner(row, Z.ri)
			local lab = text({ Text = o, FontFace = F(SEMI), TextColor3 = (k == self.idx) and C.ink or C.g2, Position = UDim2.fromOffset(12, 0),
				Size = UDim2.new(1, -48, 1, 0), TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 57, Parent = row })
			local chk = icon("check", Z.icon, C.ink, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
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
		css(chev, 0.35, { Rotation = 180 }, curve.spring); css(chev, 0.2, { ImageColor3 = C.ink }); shell.paint(true)
		css(menu.stroke, 0.16, { Transparency = Z.rest }); css(group, 0.16, { GroupTransparency = 0 })
		css(menu.scale, 0.28, { Scale = 1 }, curve.menu)
		css(box, 0.28, { Position = UDim2.fromOffset(pos.X + Z.field, goal) }, curve.menu)
	end
	self.close, self.choose = close, choose
	btn.MouseButton1Click:Connect(function() if menu then close() else open() end end)
	maid:add(UIS.InputBegan:Connect(function(i)
		if not menu then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 and not shell.over and not overMenu then close()
		elseif i.KeyCode == Enum.KeyCode.Down then highlight(hi % #options + 1, true)
		elseif i.KeyCode == Enum.KeyCode.Up then highlight((hi - 2) % #options + 1, true)
		elseif i.KeyCode == Enum.KeyCode.Return then choose(hi)
		elseif i.KeyCode == Enum.KeyCode.Escape then close() end
	end))
	maid:add(close)
	return self
end

-- button: runs its action in its own thread and shows working / done / failed
-- def = { label, icon, primary, fn, needsConfirm }. A section has one white button at most, and it's the first one
local function Button(parent, def, order, size)
	local label, iconName, pri, fn, confirm = def[1], def[2], def[3], def[4], def[5]
	local fg = pri and C.night or C.ink
	local b = new("TextButton", { Size = size or UDim2.new(1, 0, 0, Z.high), LayoutOrder = order, BackgroundColor3 = C.ink, BackgroundTransparency = pri and 0 or 1, Parent = parent })
	corner(b, 99)
	local bst = not pri and rim(b, Z.rest)
	local sc = new("UIScale", { Parent = b })
	local rips = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
	corner(rips, 99)
	local clip = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = b })
	local function layer(icName, lbl, y)
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, y), BackgroundTransparency = 1, Parent = clip },
			{ new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
		local ic = icName and icon(icName, Z.icon, fg, { LayoutOrder = 1, Parent = f })
		local t = text({ Text = lbl, FontFace = F(SEMI), TextColor3 = fg, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, Z.high), LayoutOrder = 2, Parent = f })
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
	press(b, sc, function(over)
		if pri then css(b, 0.2, { BackgroundColor3 = over and C.dim or C.ink })
		else css(b, 0.2, { BackgroundTransparency = over and Z.fill or 1 }); css(bst, 0.2, { Transparency = over and Z.over or Z.rest }) end
	end)
	b.MouseButton1Down:Connect(function()
		local s = uiScale.Scale
		local m = (UIS:GetMouseLocation() + gui.AbsolutePosition - b.AbsolutePosition) / s   -- the mouse is measured from the screen's corner, and so is gui
		local z = math.max(b.AbsoluteSize.X, b.AbsoluteSize.Y) / s * 2.2
		local rip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(m.X, m.Y), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = pri and C.night or C.ink, BackgroundTransparency = 0.83, Parent = rips })
		corner(rip, 99)
		css(rip, 0.6, { Size = UDim2.fromOffset(z, z), BackgroundTransparency = 1 }, curve.out)
		task.delay(0.62, function() rip:Destroy() end)
	end)
	b.Activated:Connect(function()
		if st ~= "idle" then return end
		if confirm and not armed then
			armed = true; idleLbl.Text = "Click again"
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

local function trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end

------------------------------------------------------------------------------------------------ engine
local TOGGLES, FARM, CITIES, S, CFG = {}, nil, nil, nil, nil   -- TOGGLES: stateKey -> toggle on the open panel
local E = {}                                                     -- engine functions the panels call
do
local rEvents = ReplicatedStorage:WaitForChild("rEvents")
local function rEvent(name) return rEvents:FindFirstChild(name) end
local function hrp()
	local c = LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local orbEvent = rEvents:WaitForChild("orbEvent")
local rebirthEvent = rEvents:WaitForChild("rebirthEvent")

local ALIVE = true

------------------------------------------------------------------------------------------------ farm engine
local function getWorld()
	if game.PlaceId == 3276265788 then return "Desert" end
	if game.PlaceId == 3232996272 then return "Space" end
	return "City"
end
CITIES = (getWorld() == "Desert") and { "Desert" } or { "City", "Snow City", "Magma City" }
local ORB_NAMES = { "Orange Orb", "Blue Orb", "Yellow Orb", "Ethereal Orb" }
local GEM_NAMES = { "Gem", "Infernal Gem" }

FARM = { fired = 0, tuneStatus = "Not run yet. Press Auto-tune in a city." }   -- fired: remote calls sent, for the readout

-- every orb / gem call, built once
local orbCalls, gemCalls = {}, {}
for _, city in ipairs(CITIES) do
	for _, orb in ipairs(ORB_NAMES) do orbCalls[#orbCalls + 1] = { orb, city } end
	for _, gem in ipairs(GEM_NAMES) do gemCalls[#gemCalls + 1] = { gem, city } end
end
local fire = orbEvent.FireServer

------------------------------------------------------------------------------------------------ hub engine
S = {
	autoRaceWin = false, autoRaceJoin = false, autoHoops = false, hideHoops = true,
	crystalESP = false, playerESP = false, antiRagdoll = false, antiIdle = false,
	spamDupePet = false, spamDupeTrail = false, deletePetSel = false, keepPetSel = false,
	deleteTrailSel = false, keepTrailSel = false, autoEvolvePet = false, autoEvolveTrail = false,
	autoDailyReward = false, autoOrbs = false, autoGems = false, autoRebirth = false,
}

CFG = {
	farmRate = 150, rebirthInterval = 0.25,      -- orb+gem calls per second; seconds between rebirth tries
	selectedCrystal = nil, buyAmount = 1, buyInterval = 0.05,
	selectedPet = nil, selectedTrail = nil, dupeInterval = 0.25,
	petRarities = {}, trailRarities = {},
	espColor = Color3.fromRGB(255, 0, 0),
	raceJoinRadius = 350,
	speed = "", jump = "",
	teleportOrder = { "City", "Snow City", "Magma City", "Legends Highway", "Jungle City",
		"Grass Course (lvl 5)", "Frost Course (lvl 15)", "Parkour Challenge (lvl 35)", "Pirate Course (lvl 50)" },
	teleports = {
		City              = CFrame.new(-520.4733276367188, 4.135346412658691, 239.06204223632812),
		["Snow City"]     = CFrame.new(-804.8424072265625, 4.235345840454102, 2199.63037109375),
		["Magma City"]    = CFrame.new(1867.6026611328125, 4.235354423522949, 4331.1142578125),
		["Legends Highway"] = CFrame.new(3751.796630859375, 71.71527862548828, 5593.2412109375),
		["Jungle City"]   = CFrame.new(1597.24609375, 3.569559335708618, 12879.607421875),
		["Grass Course (lvl 5)"]  = CFrame.new(-1547.62, 20.1, -489.65),
		["Frost Course (lvl 15)"] = CFrame.new(2177.17, 305.17, 1101.43),
		["Parkour Challenge (lvl 35)"] = CFrame.new(2483.69, 20.1, -2058.48),
		["Pirate Course (lvl 50)"] = CFrame.new(-1611.02, 101.77, 5661.02),
	},
	selectedTeleport = "City",
	hoopSpots = {
		CFrame.new(-532.4559326171875, 55.3661003112793, 209.96029663085938),
		CFrame.new(-535.57666015625, 57.61077117919922, -133.741455078125),
		CFrame.new(230.2322540283203, 93.80809783935547, 84.1273193359375),
		CFrame.new(-87.75586700439453, 115.23426055908203, -113.9611587524414),
		CFrame.new(-486.6810302734375, 104.41036224365234, 2505.17041015625),
		CFrame.new(-11096.2958984375, 212.30308532714844, 4465.2470703125),
		CFrame.new(1810.54541015625, 104.22494506835938, 4613.70068359375),
		CFrame.new(-1644.7889404296875, 78.40953826904297, 5338.04150390625),
		CFrame.new(-1747.6690673828125, 166.3074493408203, 5373.328125),
		CFrame.new(-535.57666015625, 57.61077117919922, -133.741455078125),
		CFrame.new(2057.45556640625, 173.78150939941406, 4377.63134765625),
		CFrame.new(-13139.7236328125, 217.60643005371094, 4465.1796875),
		CFrame.new(-13257.9365234375, 234.20530700683594, 4891.4697265625),
		CFrame.new(-12987.556640625, 214.90867614746094, 5222.92529296875),
		CFrame.new(3979.87060546875, 173.75469970703125, 5584.34375),
		CFrame.new(4648.78466796875, 231.541015625, 5614.39013671875),
		CFrame.new(5395.201171875, 306.1264343261719, 5881.7744140625),
		CFrame.new(5686.0751953125, 349.0641174316406, 6496.5888671875),
		CFrame.new(5361.0830078125, 312.0931396484375, 7023.3994140625),
		CFrame.new(4516.20703125, 230.49229431152344, 7179.24169921875),
		CFrame.new(3805.672607421875, 313.88421630859375, 7217.205078125),
		CFrame.new(-15152.623046875, 366.7594299316406, 4142.0498046875),
		CFrame.new(-15381.1162109375, 424.46966552734375, 4475.17041015625),
		CFrame.new(-15171.9453125, 397.78607177734375, 4888.0009765625),
		CFrame.new(1769.5302734375, 92.4613037109375, 12880.7900390625),
		CFrame.new(2489.255126953125, 148.7982635498047, 12380.76953125),
		CFrame.new(2333.1767578125, 174.19638061523438, 13370.1142578125),
		CFrame.new(2488.914794921875, 144.59878540039062, 12381.7412109375),
		CFrame.new(2091.757080078125, 260.5799560546875, 12879.7724609375),
	},
	chestSpots = {
		CFrame.new(-492.78729248046875, 4.135346412658691, 396.2787170410156),
		CFrame.new(-670.9588623046875, 65.08531188964844, -263.6251525878906),
		CFrame.new(-1609.509765625, 22.879961013793945, -493.0561218261719),
		CFrame.new(-492.78729248046875, 4.135346412658691, 396.2787170410156),
		CFrame.new(-592.4029541015625, 73.08528137207031, 2144.636474609375),
		CFrame.new(-1574.2310791015625, 103.31879425048828, 5678.08203125),
		CFrame.new(2087.633544921875, 147.85488891601562, 12880.6357421875),
		CFrame.new(2482.12, 69.16, 3993.63),
	},
	codes = {
		"SPRINT250", "swiftjungle1000", "hyper250", "racer300", "launch200",
		"sparkles300", "legends500", "speedchampion000", "Jungleracer5000",
	},
}

-- turn a state off from inside a loop and flip its toggle on screen
local function stopped(key)
	S[key] = false
	local tg = TOGGLES[key]
	if tg then tg.set(false) end
end

-- one polling thread per state key; never double-spawns
local _threads = {}
local function loop(key, body)
	if _threads[key] then return end
	_threads[key] = true
	task.spawn(function()
		while S[key] and ALIVE do
			local ok, err = pcall(body)
			if not ok then warn("[Adam] " .. key .. ": " .. tostring(err)); task.wait(0.5) end
		end
		_threads[key] = nil
	end)
end

-- farming -------------------------------------------------------------------------------------
-- Orbs and gems share ONE paced sender. It spends a budget of CFG.farmRate calls per second, spread
-- evenly across frames (a token bucket), alternating orbs and gems and cycling through every city.
-- The old version fired ~2,000 calls a second in bursts every frame, which filled the outgoing remote
-- queue so every other feature's remote (crystals, dupes, codes...) waited behind it.
local farmRunning = false
local function farmPump()
	if farmRunning then return end
	farmRunning = true
	task.spawn(function()
		local oi, gi, gemTurn, budget, last = 0, 0, false, 0, os.clock()
		while ALIVE and (S.autoOrbs or S.autoGems) do
			local now = os.clock()
			-- refill; cap so a long hitch can't release a big burst afterwards
			budget = math.min(budget + (now - last) * CFG.farmRate, CFG.farmRate * 0.1 + 1)
			last = now
			while budget >= 1 do
				budget -= 1
				local a
				if S.autoGems and (gemTurn or not S.autoOrbs) then
					gi = gi % #gemCalls + 1; a = gemCalls[gi]
				else
					oi = oi % #orbCalls + 1; a = orbCalls[oi]
				end
				gemTurn = not gemTurn
				pcall(fire, orbEvent, "collectOrb", a[1], a[2])
				FARM.fired += 1
			end
			task.wait()
		end
		farmRunning = false
	end)
end
local function setAutoOrbs(on) S.autoOrbs = on; if on then farmPump() end end
local function setAutoGems(on) S.autoGems = on; if on then farmPump() end end
local function setAutoRebirth(on)
	S.autoRebirth = on
	if not on then return end
	loop("autoRebirth", function()
		rebirthEvent:FireServer("rebirthRequest")
		FARM.fired += 1
		task.wait(CFG.rebirthInterval)
	end)
end

-- auto-tune -------------------------------------------------------------------------------------
-- Finds the fastest USEFUL orb/gem rate for the server you're on. It steps the rate up and, at each
-- step, measures how fast your stats actually grow and what your ping does. Past the point where the
-- server stops crediting extra calls (stat gain flattens) or starts queueing them (ping climbs),
-- more calls only add lag, so it picks the lowest rate that gets ~95% of the best gain.
local function statSnapshot()
	local out = {}
	local function grab(folder, prefix)
		for _, v in ipairs(folder:GetChildren()) do
			if v:IsA("IntValue") or v:IsA("NumberValue") then out[prefix .. v.Name] = v.Value end
		end
	end
	local ls = LocalPlayer:FindFirstChild("leaderstats")
	if ls then grab(ls, "ls.") end
	grab(LocalPlayer, "p.")
	return out
end
local function avgPing(seconds)
	local sum, n, t0 = 0, 0, os.clock()
	repeat sum += LocalPlayer:GetNetworkPing(); n += 1; task.wait(0.1) until os.clock() - t0 >= seconds
	return sum / n
end
local tuning = false
local function autoTune()
	if tuning then notify("Auto-tune", "Already running."); return false end
	tuning = true
	local before = { orbs = S.autoOrbs, gems = S.autoGems, rebirth = S.autoRebirth, rate = CFG.farmRate }
	local function status(t) FARM.tuneStatus = t end
	local ok, chosen, why = pcall(function()
		S.autoRebirth = false                          -- a rebirth mid-test would wipe the stats being measured
		S.autoOrbs, S.autoGems = false, false
		status("Measuring idle ping…")
		task.wait(1)
		local p0 = avgPing(2)
		local pingLimit = p0 * 1.5 + 0.05                -- 50% + 50 ms above idle = the server is queueing calls
		S.autoOrbs, S.autoGems = true, true
		farmPump()
		local results, peak = {}, {}
		local function score(r)                           -- each stat counted relative to its own best rate
			local sc = 0
			for k, g in pairs(r.gains) do sc += g / peak[k] end
			return sc
		end
		for _, rate in ipairs({ 30, 60, 120, 240, 480, 960, 1600 }) do
			if not ALIVE then break end
			CFG.farmRate = rate
			status(("Testing %d/s…"):format(rate))
			task.wait(1.5)                                -- let the last step's queue settle
			local a, t0 = statSnapshot(), os.clock()
			local ping = avgPing(4)
			local b, dt = statSnapshot(), os.clock() - t0
			local gains = {}
			for k, v in pairs(b) do
				local d = v - (a[k] or v)
				if d > 0 then gains[k] = d / dt; peak[k] = math.max(peak[k] or 0, d / dt) end
			end
			results[#results + 1] = { rate = rate, gains = gains, ping = ping }
			if ping > pingLimit then break end
			local n = #results                           -- two steps in a row adding < 5%: it's flat
			if n >= 3 and score(results[n - 1]) < score(results[n - 2]) * 1.05 and score(results[n]) < score(results[n - 1]) * 1.05 then break end
		end
		if next(peak) == nil then return nil, "none of your stats went up while farming" end
		local best = 0
		for _, r in ipairs(results) do if r.ping <= pingLimit then best = math.max(best, score(r)) end end
		for _, r in ipairs(results) do
			if r.ping <= pingLimit and score(r) >= best * 0.95 then return r.rate end
		end
		return results[1].rate
	end)
	-- put the farm back the way it was
	S.autoOrbs, S.autoGems = before.orbs, before.gems
	if before.orbs or before.gems then farmPump() end
	if before.rebirth then setAutoRebirth(true) end
	tuning = false
	if not ok or not chosen then
		CFG.farmRate = before.rate
		local msg = "Couldn't tune: " .. tostring(ok and why or chosen)
		status(msg); notify("Auto-tune", msg)
		return false
	end
	CFG.farmRate = chosen
	if FARM.onRateChanged then FARM.onRateChanged(chosen) end
	status(("Best rate here: %d/s. Re-run after changing city or server."):format(chosen))
	notify("Auto-tune", ("Set the collect rate to %d calls/s."):format(chosen))
end

-- race ------------------------------------------------------------------------------------------
local function startLinePart(map)
	local sl = map:FindFirstChild("startLine")
	if not sl then return nil end
	if sl:IsA("BasePart") then return sl end
	return sl:FindFirstChildWhichIsA("BasePart")
end
task.spawn(function()
	while ALIVE do
		task.wait(0.5)
		if S.autoRaceWin or S.autoRaceJoin then
			local root = hrp()
			local maps = workspace:FindFirstChild("raceMaps")
			if root and maps then
				local near = false
				for _, map in ipairs(maps:GetChildren()) do
					local part = startLinePart(map)
					if part and (root.Position - part.Position).Magnitude <= CFG.raceJoinRadius then near = true; break end
				end
				if S.autoRaceJoin and not near then
					local ev = rEvent("raceEvent")
					if ev then pcall(ev.FireServer, ev, "joinRace") end
				end
				if S.autoRaceWin and near and firetouchinterest then
					for _, map in ipairs(maps:GetChildren()) do
						local finish = map:FindFirstChild("finishPart")
						if finish and finish:IsA("BasePart") then
							pcall(function()
								firetouchinterest(finish, root, 0)
								firetouchinterest(finish, root, 1)
							end)
						end
					end
				end
			end
		end
	end
end)

-- hoops -----------------------------------------------------------------------------------------
local hoopAnchor = {}
local function restoreHoops()
	for h, cf in pairs(hoopAnchor) do
		if h.Parent then h.CanCollide = true; h.CFrame = cf end
	end
	table.clear(hoopAnchor)
end
do
	local a, b = 0, 0
	root:add(RunService.Heartbeat:Connect(function(dt)
		if S.autoHoops then
			a += dt * 22; b += dt * 40
			local hoops, r = workspace:FindFirstChild("Hoops"), hrp()
			if not (hoops and r) then return end
			local base = r.CFrame
			local off = CFrame.new(math.cos(a) * 2.8 + math.sin(b) * 0.05, 0.45 + math.cos(b) * 0.05, math.sin(a) * 2.8 + math.cos(b) * 0.05)
			for _, h in ipairs(hoops:GetChildren()) do
				if h.Name == "Hoop" and h:IsA("BasePart") then
					if not hoopAnchor[h] then hoopAnchor[h] = h.CFrame end
					h.CanCollide = false
					h.CFrame = base * off
				end
			end
		elseif next(hoopAnchor) then
			restoreHoops()           -- once, when the toggle goes off
		end
	end))
end
local function applyHoopVisibility(hidden)
	local hoops = workspace:FindFirstChild("Hoops")
	if not hoops then return end
	for _, h in ipairs(hoops:GetChildren()) do
		if h.Name == "Hoop" and h:IsA("BasePart") then
			h.Transparency = hidden and 1 or 0
			h.CastShadow = not hidden
		end
	end
end
task.spawn(function()
	while ALIVE do
		applyHoopVisibility(S.hideHoops)
		task.wait(0.5)
	end
end)

local _hoopCd, _chestCd = 0, 0
local function tourSpots(spots)
	local r = hrp()
	if not r then return false end
	local back = r.CFrame
	for _, cf in ipairs(spots) do
		r = hrp(); if not r then return false end
		r.CFrame = cf
		task.wait(0.2)
	end
	r = hrp(); if r then r.CFrame = back end
end
local function collectHoops()
	if os.clock() - _hoopCd < 5 then notify("Cooldown", "Wait a few seconds before collecting hoops again."); return false end
	_hoopCd = os.clock()
	return tourSpots(CFG.hoopSpots)
end
local function collectChests()
	if os.clock() - _chestCd < 2 then notify("Cooldown", "Wait a few seconds before collecting chests again."); return false end
	_chestCd = os.clock()
	return tourSpots(CFG.chestSpots)
end

-- crystals --------------------------------------------------------------------------------------
local CRYSTAL_FALLBACK = { "Red Crystal", "Blue Crystal", "Purple Crystal", "Yellow Crystal", "Lightning Crystal",
	"Snow Crystal", "Lava Crystal", "Inferno Crystal", "Electro Legends Crystal", "Jungle Crystal" }
local function crystalFolder() return workspace:FindFirstChild("mapCrystalsFolder") end
local function crystalNames()
	local f, seen, list = crystalFolder(), {}, {}
	if f then
		for _, c in ipairs(f:GetChildren()) do
			if not seen[c.Name] then seen[c.Name] = true; list[#list + 1] = c.Name end
		end
	end
	if #list == 0 then list = table.clone(CRYSTAL_FALLBACK) end
	table.sort(list)
	return list
end
local function crystalBaseName(display) return (display:gsub("%s*%b()", "")) end

local function buyCrystal()
	if not CFG.selectedCrystal then notify("Crystals", "Choose a crystal first."); return false end
	local remote = rEvent("openCrystalRemote")
	if not remote then notify("Crystals", "This place has no crystal remote."); return false end
	local name = crystalBaseName(CFG.selectedCrystal)
	for _ = 1, CFG.buyAmount do
		remote:InvokeServer("openCrystal", name)
		task.wait(CFG.buyInterval)
	end
end

local function crystalPart(inst)
	if inst:IsA("BasePart") then return inst end
	return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
end
local function teleportToCrystal()
	local r, f = hrp(), crystalFolder()
	if not CFG.selectedCrystal then notify("Crystals", "Choose a crystal first."); return false end
	if not (r and f) then return false end
	local name = crystalBaseName(CFG.selectedCrystal)
	for _, c in ipairs(f:GetChildren()) do
		if c.Name == name then
			local part = crystalPart(c)
			if part then r.CFrame = part.CFrame + Vector3.new(0, 10, 0); return true end
		end
	end
	notify("Crystals", "Couldn't find that crystal in this world."); return false
end

local function crystalColor(inst)
	local s = inst.Name:lower()
	if s:find("red") then return Color3.fromRGB(255, 0, 0)
	elseif s:find("blue") then return Color3.fromRGB(0, 170, 255)
	elseif s:find("purple") then return Color3.fromRGB(170, 0, 255)
	elseif s:find("yellow") then return Color3.fromRGB(255, 255, 0)
	elseif s:find("lightning") then return Color3.fromRGB(255, 255, 255)
	elseif s:find("snow") then return Color3.fromRGB(200, 255, 255)
	elseif s:find("lava") or s:find("inferno") then return Color3.fromRGB(255, 85, 0)
	elseif s:find("electro") then return Color3.fromRGB(0, 255, 255)
	elseif s:find("jungle") then return Color3.fromRGB(0, 255, 0) end
	local p = crystalPart(inst)
	return p and p.Color or Color3.new(1, 1, 1)
end
-- highlights and tags live in a CoreGui folder and point at the crystal with Adornee
local espFolder = new("Folder", { Name = "Adam.ESP", Parent = CoreGui })
root:add(espFolder)
local crystalMarks = {}
local function removeCrystalESP(inst)
	local m = crystalMarks[inst]
	if not m then return end
	crystalMarks[inst] = nil
	m.hl:Destroy(); m.bb:Destroy()
end
local function addCrystalESP(inst)
	task.defer(function()
		local part = crystalPart(inst)
		if not part or not S.crystalESP then return end
		removeCrystalESP(inst)
		local color = crystalColor(inst)
		local hl = new("Highlight", { Name = "AdamCrystalHL", FillTransparency = 0.6, OutlineTransparency = 0.2, FillColor = color, OutlineColor = color,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = part, Parent = espFolder })
		local bb = new("BillboardGui", { Name = "AdamCrystalTag", Size = UDim2.new(0, 200, 0, 50), StudsOffset = Vector3.new(0, 5, 0),
			AlwaysOnTop = true, Adornee = part, MaxDistance = math.huge })
		local lbl = new("TextLabel", { Size = UDim2.fromScale(1, 1), TextScaled = true, TextStrokeTransparency = 0, TextColor3 = color,
			FontFace = Font.fromEnum(Enum.Font.SourceSansBold), TextXAlignment = Enum.TextXAlignment.Center, Parent = bb })
		bb.Parent = espFolder
		crystalMarks[inst] = { hl = hl, bb = bb }
		task.spawn(function()
			while bb.Parent and S.crystalESP and ALIVE do
				local r = hrp()
				if r then lbl.Text = inst.Name .. "\n(" .. math.floor((part.Position - r.Position).Magnitude) .. "m)" end
				task.wait(0.2)
			end
		end)
	end)
end
local _crystalConns = {}
local function setCrystalESP(on)
	S.crystalESP = on
	for _, c in pairs(_crystalConns) do c:Disconnect() end
	_crystalConns = {}
	local f = crystalFolder()
	if not f then
		if on then notify("Crystal ESP", "No crystals in this world.") end
		return
	end
	if on then
		for _, c in ipairs(f:GetChildren()) do addCrystalESP(c) end
		_crystalConns.added = f.ChildAdded:Connect(addCrystalESP)
		_crystalConns.removed = f.ChildRemoved:Connect(removeCrystalESP)
	else
		for _, c in ipairs(f:GetChildren()) do removeCrystalESP(c) end
	end
end

-- pets / trails ---------------------------------------------------------------------------------
local RARITY_FALLBACK = { "Basic", "Advanced", "Rare", "Epic", "Unique", "Omega" }
local function rarityNames(folderName)
	local f, list = LocalPlayer:FindFirstChild(folderName), {}
	if f then for _, g in ipairs(f:GetChildren()) do list[#list + 1] = g.Name end end
	if #list == 0 then return RARITY_FALLBACK end
	local rank = {}
	for i, n in ipairs(RARITY_FALLBACK) do rank[n] = i end
	table.sort(list, function(x, y) return (rank[x] or 99) < (rank[y] or 99) end)
	return list
end

local function inventoryFull()
	local pets, cap = LocalPlayer:FindFirstChild("petsFolder"), LocalPlayer:FindFirstChild("maxPetCapacity")
	if not (pets and cap) then return false end
	local n = 0
	for _, slot in ipairs(pets:GetChildren()) do n += #slot:GetChildren() end
	return n >= cap.Value
end

local function dupe(itemName)
	if not itemName then return false, "nothing selected" end
	if inventoryFull() then return false, "inventory full" end
	local shop, remote = ReplicatedStorage:FindFirstChild("cPetShopFolder"), ReplicatedStorage:FindFirstChild("cPetShopRemote")
	local item = shop and shop:FindFirstChild(itemName)
	if item and remote then remote:InvokeServer(item) end
	return true
end
local function dupeOnce(name, noun)
	local ok, why = dupe(name)
	if not ok then
		notify("Duplicate", why == "nothing selected" and ("Choose a " .. noun .. " first.") or "Your inventory is full.")
		return false
	end
end
local function setSpamDupe(key, getName, noun, on)
	S[key] = on
	if not on then return end
	if not getName() then notify("Duplicate", "Choose a " .. noun .. " first."); return stopped(key) end
	if inventoryFull() then notify("Duplicate", "Your inventory is full."); return stopped(key) end
	loop(key, function()
		local ok, why = dupe(getName())
		if not ok then
			notify("Duplicate", why == "inventory full" and "Your inventory is full." or ("Choose a " .. noun .. " first."))
			stopped(key)
			return
		end
		task.wait(CFG.dupeInterval)
	end)
end

-- sell by rarity. keepSelected = sell everything NOT selected. "Default Trail" is never sold.
local function setSellLoop(key, otherKey, folderName, remoteName, verb, set, keepSelected, on)
	S[key] = on
	if not on then return end
	if S[otherKey] then stopped(otherKey) end
	if next(set) == nil then notify("Rarities", "Select at least one rarity first."); return stopped(key) end
	loop(key, function()
		if next(set) == nil then notify("Rarities", "No rarities selected - stopped."); return stopped(key) end
		local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
		if folder and remote then
			for _, group in ipairs(folder:GetChildren()) do
				local selected = set[group.Name] == true
				if selected ~= keepSelected then
					for _, item in ipairs(group:GetChildren()) do
						if item.Name ~= "Default Trail" then remote:FireServer(verb, item) end
					end
				end
			end
		end
		task.wait(0.15)
	end)
end

local function deleteAll(folderName, remoteName, verb)
	local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
	if not (folder and remote) then return false end
	for _, group in ipairs(folder:GetChildren()) do
		for _, item in ipairs(group:GetChildren()) do
			if item.Name ~= "Default Trail" then remote:FireServer(verb, item) end
		end
	end
end

-- evolve: once 5 un-evolved copies of a name exist, evolve it
local function setEvolveLoop(key, folderName, remoteName, verb, on)
	S[key] = on
	if not on then return end
	loop(key, function()
		local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
		if folder and remote then
			for _, group in ipairs(folder:GetChildren()) do
				local counts = {}
				for _, item in ipairs(group:GetChildren()) do
					if not item:FindFirstChild("evolved") then
						local n = (counts[item.Name] or 0) + 1
						counts[item.Name] = n
						if n == 5 then remote:FireServer(verb, item.Name); break end
					end
				end
			end
		end
		task.wait(0.25)
	end)
end

local function getDupeLists()
	local world = getWorld()
	if world == "Space" then
		return {
			pets = {"Blue Pheonix","Green Firecaster","Magical Pegasus","Electro Golem","Voltaic Falcon"},
			trails = {"Red Soul","Blue Soul","Green Soul","Orange Soul","Purple Soul","Pink Soul","Yellow Soul","Blue Lightning","Green Lightning","Purple Lightning","Orange Lightning","Golden Lightning","Red Lightning","Pink Lightning","Rainbow Trail","Third Trail","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","OG Speed","PP Speed","2nd Trail","BG Speed","YB Speed","1st Trail","Rainbow Steps","Rainbow Speed"},
		}
	elseif world == "Desert" then
		return {
			pets = {"Orange Dragon","Purple Angel","Red Dragon","Void Dragon","Ultra Birdie"},
			trails = {"Purple Soul","Red Lightning","Orange Soul","Golden Lightning","Blue Soul","Green Soul","Third Trail","Rainbow Trail","Pink Lightning","Red Soul","Orange Lightning","Purple Lightning","Green Lightning","Blue Lightning","Yellow Soul","Pink Soul","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","PP Speed","BG Speed","YB Speed","2nd Trail","OG Speed","1st Trail","Rainbow Speed","Rainbow Steps"},
		}
	end
	return {
		pets = {"Red Bunny","Red Kitty","Green Vampy","Blue Bunny","Dark Golem","Silver Dog","Pink Butterfly","Purple Pegasus","Yellow Squeak","Yellow Butterfly","Green Golem","Golden Angel","Orange Pegasus","Golden Pheonix","Orange Falcon","Green Firecaster","Blue Firecaster","White Pheonix","Red Pheonix","Red Firecaster","Flaming Hedgehog","Soul Fusion Dog","Hypersonic Pegasus","Dark Soul Birdie","Eternal Nebula Dragon","Shadows Edge Kitty","Ultimate Overdrive Bunny","Maestro Dog","Golden Viking","Speedy Sensei","Swift Samurai"},
		trails = {"Red Trail","Blue Trail","Green Trail","Purple Trail","Orange Trail","Pink Trail","Yellow Trail","Red & Blue","Green & Orange","Purple & Pink","Yellow & Blue","Blue & Green","Orange Snow","Blue Snow","Green Snow","White Snow","Red Snow","Pink Snow","Fifth Trail","Red Sparks","Blue Sparks","Green Sparks","Purple Sparks","Orange Sparks","Pink Sparks","Yellow Sparks","Blue Storm","Green Storm","Purple Storm","Red Storm","Orange Storm","Pink Storm","Blue Coin","Purple Coin","Red Coin","Green Coin","Orange Coin","Fourth Trail","Red Soul","Blue Soul","Green Soul","Orange Soul","Purple Soul","Pink Soul","Yellow Soul","Blue Lightning","Green Lightning","Purple Lightning","Orange Lightning","Golden Lightning","Red Lightning","Pink Lightning","Rainbow Trail","Third Trail","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","OG Speed","PP Speed","BG Speed","YB Speed","2nd Trail","Rainbow Speed","Rainbow Steps","1st Trail"},
	}
end

-- teleport --------------------------------------------------------------------------------------
local function teleport()
	local r, cf = hrp(), CFG.teleports[CFG.selectedTeleport]
	if not (r and cf) then return false end
	r.CFrame = cf
end

-- player ESP ------------------------------------------------------------------------------------
local playerMarks = {}                     -- player -> { char, hl, bb } (in the CoreGui ESP folder)
local function removePlayerESP(plr)
	local m = playerMarks[plr]
	if not m then return end
	playerMarks[plr] = nil
	m.hl:Destroy()
	if m.bb then m.bb:Destroy() end
end
local function addPlayerESP(plr)
	if plr == LocalPlayer or not S.playerESP then return end
	local c = plr.Character
	if not c then return end
	local m = playerMarks[plr]
	if m and m.char == c then return end
	removePlayerESP(plr)                   -- respawned: drop the marks on the old body
	m = { char = c }
	m.hl = new("Highlight", { Name = "AdamESP", FillTransparency = 0.5, OutlineTransparency = 0, FillColor = CFG.espColor,
		Adornee = c, Parent = espFolder })
	local head = c:FindFirstChild("Head")
	if head then
		m.bb = new("BillboardGui", { Name = "AdamNameTag", Size = UDim2.new(0, 100, 0, 25), StudsOffset = Vector3.new(0, 2, 0),
			AlwaysOnTop = true, Adornee = head })
		new("TextLabel", { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0, TextScaled = true,
			Text = plr.Name, TextXAlignment = Enum.TextXAlignment.Center, Parent = m.bb })
		m.bb.Parent = espFolder
	end
	playerMarks[plr] = m
end
local _espConns = {}
local function hookPlayer(p)
	if p == LocalPlayer then return end
	_espConns[p] = p.CharacterAdded:Connect(function()
		task.wait(1)
		addPlayerESP(p)
	end)
	addPlayerESP(p)
end
local function setPlayerESP(on)
	S.playerESP = on
	for _, c in pairs(_espConns) do c:Disconnect() end
	_espConns = {}
	if on then
		for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
		_espConns._added = Players.PlayerAdded:Connect(hookPlayer)
	else
		for _, p in ipairs(Players:GetPlayers()) do removePlayerESP(p) end
	end
end

-- settings --------------------------------------------------------------------------------------
local function setSpeedJump(verb, v)
	local remote = rEvent("changeSpeedJumpRemote")
	if not remote then notify("Movement", "This place has no speed/jump remote."); return false end
	remote:InvokeServer(verb, v)
end
local function redeemCodes()
	local remote = rEvent("codeRemote")
	if not remote then return false end
	for _, code in ipairs(CFG.codes) do pcall(remote.InvokeServer, remote, code) end
end
local function rejoin()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end
local function setAutoDailyReward(on)
	S.autoDailyReward = on
	if not on then return end
	loop("autoDailyReward", function()
		local remote = rEvent("freeGiftClaimRemote")
		if remote then for i = 1, 8 do pcall(remote.InvokeServer, remote, "claimGift", i) end end
		task.wait(2)
	end)
end

local _idleConn
local function setAntiIdle(on)
	S.antiIdle = on
	if _idleConn then _idleConn:Disconnect(); _idleConn = nil end
	if on then
		_idleConn = LocalPlayer.Idled:Connect(function()
			local r = hrp()
			if r then r.CFrame = r.CFrame + Vector3.new(0, 1, 0) end
		end)
	end
end

local function applyAntiRagdoll(c)
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not S.antiRagdoll)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not S.antiRagdoll)
	end
end
local function setAntiRagdoll(on)
	S.antiRagdoll = on
	applyAntiRagdoll(LocalPlayer.Character)
end
root:add(LocalPlayer.CharacterAdded:Connect(function(c)
	task.wait(0.2)
	applyAntiRagdoll(c)
end))

-- closing the window turns everything off and puts the world back
root:add(function()
	ALIVE = false
	for k in pairs(S) do S[k] = false end
	pcall(setCrystalESP, false)
	pcall(setPlayerESP, false)
	pcall(setAntiIdle, false)
	pcall(applyAntiRagdoll, LocalPlayer.Character)
	pcall(restoreHoops)
	pcall(applyHoopVisibility, false)
end)

E.setAutoOrbs = setAutoOrbs
E.setAutoGems = setAutoGems
E.setAutoRebirth = setAutoRebirth
E.autoTune = autoTune
E.collectHoops = collectHoops
E.collectChests = collectChests
E.crystalNames = crystalNames
E.buyCrystal = buyCrystal
E.teleportToCrystal = teleportToCrystal
E.setCrystalESP = setCrystalESP
E.setAutoDailyReward = setAutoDailyReward
E.redeemCodes = redeemCodes
E.setSpamDupe = setSpamDupe
E.setEvolveLoop = setEvolveLoop
E.dupeOnce = dupeOnce
E.deleteAll = deleteAll
E.rarityNames = rarityNames
E.setSellLoop = setSellLoop
E.getDupeLists = getDupeLists
E.teleport = teleport
E.setPlayerESP = setPlayerESP
E.setSpeedJump = setSpeedJump
E.setAntiIdle = setAntiIdle
E.setAntiRagdoll = setAntiRagdoll
E.rejoin = rejoin
end

local GF, elog = {}, function() end                      -- what the shared page kit asks for; Adam keeps no settings file and no log
local KEYCAP = { active = false }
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

------------------------------------------------------------------------------------------------ tab contents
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
local function buildFarm(cols)
	local auto = Card(cols[1], "Auto Farm", 1)
	StateToggle(auto, 1, true, "Auto Orbs", "Orange, blue, yellow and ethereal in every zone", "autoOrbs", E.setAutoOrbs)
	StateToggle(auto, 2, false, "Auto Gems", "Gems and infernal gems in every zone", "autoGems", E.setAutoGems)
	StateToggle(auto, 3, false, "Auto Rebirth", "Rebirth as soon as you can", "autoRebirth", E.setAutoRebirth)

	local sp = Card(cols[1], "Speed", 2)
	local rateSlider = SliderRow(sp, 1, true, { "Collect Calls per Second", 20, 2000, CFG.farmRate, "/s" }, CFG.farmRate,
		function(v) CFG.farmRate = v end)
	FARM.onRateChanged = function(v) rateSlider.set(v) end
	panelMaid:add(function() FARM.onRateChanged = nil end)
	SubLabel(sp, 2, "Shared by orbs and gems. Auto-tune finds the fastest rate this server still counts (about 30 s).")
	ButtonRow(sp, 3, { { "Auto-tune", "gauge", true, E.autoTune } })
	TextBlock(sp, 4, 0.5, function() return FARM.tuneStatus end)

	local st = Card(cols[1], "Status", 3)
	StatusRow(st, 1, true, "Zones", 5, function() return #CITIES == 1 and CITIES[1] or (#CITIES .. " cities") end)
	local last, lastT = FARM.fired, os.clock()
	StatusRow(st, 2, false, "Remote Calls / Sec", 0.5, function()
		local now = os.clock()
		local rate = math.floor((FARM.fired - last) / math.max(now - lastT, 0.01))
		last, lastT = FARM.fired, now
		return rate
	end)
	StatusRow(st, 3, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)

	local race = Card(cols[2], "Races", 1)
	StateToggle(race, 1, true, "Auto Win Races", "Touch every finish line once a race starts", "autoRaceWin")
	StateToggle(race, 2, false, "Auto Join Races", "Join each race as soon as it opens", "autoRaceJoin")

	local hoops = Card(cols[2], "Hoops & Chests", 2)
	StateToggle(hoops, 1, true, "Hoops Follow You", "Every hoop orbits your character", "autoHoops")
	StateToggle(hoops, 2, false, "Hide Hoops", "Make hoops invisible", "hideHoops")
	ButtonRow(hoops, 3, {
		{ "Collect Hoops", "activity", true, E.collectHoops },
		{ "Collect Chests", "save", false, E.collectChests },
	})
end

local function buildShop(cols)
	local cr = Card(cols[1], "Crystals", 1)
	local names = E.crystalNames()
	if CFG.selectedCrystal and not table.find(names, CFG.selectedCrystal) then CFG.selectedCrystal = nil end
	DropRow(cr, 1, true, "Crystal", names, CFG.selectedCrystal, function(v) CFG.selectedCrystal = v end)
	SliderRow(cr, 2, false, { "Open Amount", 1, 100, CFG.buyAmount, "×" }, CFG.buyAmount, function(v) CFG.buyAmount = v end)
	ButtonRow(cr, 3, {
		{ "Open Crystals", "play", true, E.buyCrystal },
		{ "Go to Crystal", "scan", false, E.teleportToCrystal },
	})
	StateToggle(cr, 4, false, "Crystal ESP", "Highlight every crystal with its distance", "crystalESP", E.setCrystalESP)

	local rw = Card(cols[2], "Rewards", 1)
	StateToggle(rw, 1, true, "Auto Daily Rewards", "Claim all 8 free gifts whenever ready", "autoDailyReward", E.setAutoDailyReward)
	ButtonRow(rw, 2, { { "Redeem All Codes", "tag", true, E.redeemCodes } })
	SubLabel(rw, 3, #CFG.codes .. " codes: " .. table.concat(CFG.codes, ", "))
end

local function petColumn(col, noun, list, cfgKey, rarityKey, folderName, sellRemote, sellVerb, evolveRemote, evolveVerb, keys)
	local cap = noun:sub(1, 1):upper() .. noun:sub(2)
	local card = Card(col, cap .. "s", 1)
	DropRow(card, 1, true, cap, list, CFG[cfgKey], function(v) CFG[cfgKey] = v end)
	StateToggle(card, 2, false, "Spam Duplicate", "Keep duplicating until your inventory is full", keys.spam,
		function(v) E.setSpamDupe(keys.spam, function() return CFG[cfgKey] end, noun, v) end)
	StateToggle(card, 3, false, "Auto Evolve", "Evolve whenever you own 5 copies", keys.evolve,
		function(v) E.setEvolveLoop(keys.evolve, folderName, evolveRemote, evolveVerb, v) end)
	ButtonRow(card, 4, {
		{ "Duplicate", "circle-check", true, function() return E.dupeOnce(CFG[cfgKey], noun) end },
		{ "Delete All", "trash-2", false, function() return E.deleteAll(folderName, sellRemote, sellVerb) end, true },
	})

	local rc = Card(col, cap .. " Rarities", 2)
	Chips(rc, 1, E.rarityNames(folderName), CFG[rarityKey])
	StateToggle(rc, 2, false, "Delete Selected", "Sell every " .. noun .. " of the selected rarities", keys.delete,
		function(v) E.setSellLoop(keys.delete, keys.keep, folderName, sellRemote, sellVerb, CFG[rarityKey], false, v) end)
	StateToggle(rc, 3, false, "Keep Only Selected", "Sell every " .. noun .. " that isn't a selected rarity", keys.keep,
		function(v) E.setSellLoop(keys.keep, keys.delete, folderName, sellRemote, sellVerb, CFG[rarityKey], true, v) end)
end

local function buildPets(cols)
	local lists = E.getDupeLists()
	petColumn(cols[1], "pet", lists.pets, "selectedPet", "petRarities", "petsFolder", "sellPetEvent", "sellPet",
		"petEvolveEvent", "evolvePet", { spam = "spamDupePet", evolve = "autoEvolvePet", delete = "deletePetSel", keep = "keepPetSel" })
	petColumn(cols[2], "trail", lists.trails, "selectedTrail", "trailRarities", "trailsFolder", "sellTrailEvent", "sellTrail",
		"evolveTrailEvent", "evolveTrail", { spam = "spamDupeTrail", evolve = "autoEvolveTrail", delete = "deleteTrailSel", keep = "keepTrailSel" })
end

local function buildWorld(cols)
	local tp = Card(cols[1], "Teleport", 1)
	DropRow(tp, 1, true, "Destination", CFG.teleportOrder, CFG.selectedTeleport, function(v) CFG.selectedTeleport = v end, 230)
	ButtonRow(tp, 2, { { "Teleport", "wifi", true, E.teleport } })

	local vis = Card(cols[2], "Visuals", 1)
	StateToggle(vis, 1, true, "Player ESP", "Highlight other players and show their names", "playerESP", E.setPlayerESP)
end

local function buildSettings(cols)
	local mv = Card(cols[1], "Movement", 1)
	local num = { function(v) return string.match(v, "^%s*%d+%.?%d*%s*$") ~= nil end, "Numbers only" }
	local _, speedOk = InputRow(mv, 0, true, "Walk Speed", "How fast you walk", CFG.speed, "500", function(v) CFG.speed = v end, num)
	local _, jumpOk = InputRow(mv, 1, false, "Jump Power", "How high you jump", CFG.jump, "200", function(v) CFG.jump = v end, num)
	ButtonRow(mv, 2, {
		{ "Apply Speed", "check", true, function()
			if not speedOk() then return false end
			return E.setSpeedJump("changeSpeed", tonumber(trim(CFG.speed)))
		end },
		{ "Apply Jump", "check", false, function()
			if not jumpOk() then return false end
			return E.setSpeedJump("changeJump", tonumber(trim(CFG.jump)))
		end },
	})

	local ut = Card(cols[2], "Utility", 1)
	StateToggle(ut, 1, true, "Anti-AFK", "Stop the idle kick", "antiIdle", E.setAntiIdle)
	StateToggle(ut, 2, false, "Anti-ragdoll", "Never get knocked down", "antiRagdoll", E.setAntiRagdoll)
	ButtonRow(ut, 3, { { "Rejoin Server", "rotate-ccw", false, E.rejoin } })
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "gauge", name = "Farm", desc = "Orbs, gems, rebirths, races and hoops.", build = buildFarm },
	{ id = "shop", icon = "tag", name = "Shop", desc = "Crystals, rewards and codes.", build = buildShop },
	{ id = "pets", icon = "user-round", name = "Pets & Trails", desc = "Duplicate, evolve and clean up your inventory.", build = buildPets },
	{ id = "world", icon = "scan", name = "World", desc = "Teleports and player ESP.", build = buildWorld },
	{ id = "settings", icon = "sliders-horizontal", name = "Settings", desc = "Movement and utilities.", build = buildSettings },
}


------------------------------------------------------------------------------------------------ tab switching
-- (from here to the end the same in every project: tools/ui/tail.lua)
local tabs = {}                                          -- id -> { btn, mv, ic, icon, label, scale, w }
local pages = { current = "home", mode = "home" }
-- a value from 0 to 1 along a curve, for what moves several things at once; `fn` also gets the 0 before it starts
local function drive(sec, f, delay, fn, done)
	local v = Instance.new("NumberValue")
	fn(0)
	v.Changed:Connect(function(x) fn(x) end)
	css(v, sec, { Value = 1 }, f, delay)
	task.delay((delay or 0) + sec + 0.05, function() fn(1) v:Destroy() if done then done() end end)
end

-- the page itself: the big name, what it's for, and two columns of sections. While it fades it's in a group; the rest of the
-- time it isn't, because Roblox draws groups blurred on low graphics settings.
do
	local group = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Parent = panel })
	local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(290, 0), Size = UDim2.new(1, -290, 1, 0), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = Z.bar, ScrollBarImageColor3 = C.g1,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = group })
	pages.scroll = scroll
	-- what scrolls up dissolves before it reaches the title bar
	local top = new("Frame", { Position = UDim2.fromOffset(290, 0), Size = UDim2.new(1, -290, 0, 96), BackgroundColor3 = C.night, ZIndex = 3, Parent = panel })
	corner(top, Z.r)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.02), NumberSequenceKeypoint.new(1, 1) }), Parent = top })
	local turn = 0
	function pages.fade(to, sec, delay)
		turn += 1
		local mine = turn
		scroll.Parent = group
		css(group, sec, { GroupTransparency = to }, curve.ease, delay)
		css(top, sec, { BackgroundTransparency = to }, curve.ease, delay)
		if to == 0 then task.delay(sec + (delay or 0) + 0.05, function() if turn == mine then scroll.Parent = panel end end) end
	end
	pages.at = {}                                          -- how far down each page was when it was left
	function pages.build(t)
		panelMaid:clean()
		building.page = t.id
		table.clear(TOGGLES)
		table.clear(building.numbers); table.clear(building.resets)
		scroll.CanvasPosition = Vector2.zero
		local content = panelMaid:add(new("Frame", { Position = UDim2.fromOffset(17, 0), Size = UDim2.fromOffset(1074, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll }))
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
		new("UIPadding", { PaddingTop = UDim.new(0, 103), PaddingBottom = UDim.new(0, 26), Parent = content })
		local h2 = text({ Text = t.name .. ".", TextSize = 116, FontFace = HEAD, Size = UDim2.new(1, 0, 0, 107), LayoutOrder = 1, Parent = content })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.4, C.ink),
			ColorSequenceKeypoint.new(1, C.g3) }), Parent = h2 })
		local lede = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = content })
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = lede })
		new("UIPadding", { PaddingTop = UDim.new(0, 26), PaddingBottom = UDim.new(0, 41), Parent = lede })
		local says = text({ Text = t.desc or "", TextSize = Z.big, LineHeight = 1.02, FontFace = F(BOLD), TextWrapped = true, Size = UDim2.new(0, ulen(t.desc or "") <= 64 and 453 or 700, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = lede })
		fitText(says)
		local reset = new("TextButton", { Text = "Reset to defaults.", TextSize = Z.big, FontFace = F(BOLD), TextColor3 = C.g2, BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 29), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Visible = false, Parent = lede })
		reset.MouseEnter:Connect(function() css(reset, 0.2, { TextColor3 = C.ink }) end)
		reset.MouseLeave:Connect(function() css(reset, 0.2, { TextColor3 = C.g2 }) end)
		local armed = false
		reset.MouseButton1Click:Connect(function()
			if not armed then
				armed = true; reset.Text = "Click again."
				task.delay(2.5, function() if reset.Parent then armed = false; reset.Text = "Reset to defaults." end end)
				return
			end
			armed = false; reset.Text = "Reset to defaults."
			for _, r in ipairs(building.resets) do pcall(r.put, r.value) end
		end)
		local grid = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 3, Parent = content })
		local cols = {}
		for c = 1, 2 do
			cols[c] = new("Frame", { Position = UDim2.fromOffset((c - 1) * 563, 14), Size = UDim2.fromOffset(511, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = grid })
			new("UIListLayout", { Padding = UDim.new(0, 38), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cols[c] })
			new("UIPadding", { PaddingBottom = UDim.new(0, 38), Parent = cols[c] })
			css(cols[c], 0.6, { Position = UDim2.fromOffset((c - 1) * 563, 0) }, curve.ease, 0.07 * (c - 1))
		end
		local me = coroutine.running()
		building.threads[me] = { at = os.clock(), content = content }
		local ok, err = pcall(t.build, cols)
		building.threads[me] = nil
		if not ok and err ~= "left the tab" then elog("tab " .. tostring(t.id) .. " failed to build: " .. tostring(err)) end
		if not content.Parent then return end
		-- the sections' numbers, down the left column and then the right
		local list = table.clone(building.numbers)
		for i, n in ipairs(list) do n.at = i end
		table.sort(list, function(a, b)
			if a.col ~= b.col then return a.col == cols[1] end
			if a.order ~= b.order then return a.order < b.order end
			return a.at < b.at
		end)
		for i, n in ipairs(list) do n.label.Text = string.format("%02d", i) end
		reset.Visible = #building.resets > 0
		-- back to where you were on it, once everything is there to scroll through
		local at = pages.at[t.id]
		if at and not pages.jump then
			task.spawn(function()
				RunService.Heartbeat:Wait()
				if content.Parent then scroll.CanvasPosition = at end
			end)
		end
	end
end

-- the tabs: a row at the bottom right of home, a column on the left of a page
for i, t in ipairs(TABS) do
	if tabs[t.id] then elog("tab listed twice: " .. t.id) continue end
	local btn = new("TextButton", { AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, ZIndex = 6, Parent = win })
	local mv = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6, Parent = btn })
	local ic = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 6, Parent = mv })
	corner(ic, 99)
	local tb = { i = i, id = t.id, btn = btn, mv = mv, ic = ic, alpha = 1, scale = new("UIScale", { Parent = mv }), pop = new("UIScale", { Parent = ic }),
		icon = icon(t.icon, 12, C.ink, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7, Parent = ic }),
		label = text({ Text = t.name, FontFace = TABFONT, TextColor3 = C.g2, AnchorPoint = Vector2.new(0, 0.5), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 7, Parent = mv }) }
	tabs[t.id] = tb
	btn.MouseEnter:Connect(function() tb.over = true pages.paint(tb) end)
	btn.MouseLeave:Connect(function() tb.over = false pages.paint(tb) end)
	btn.MouseButton1Click:Connect(function() pages.go(t.id) end)
end
-- Roblox doesn't say the mouse left when a tab moves out from under it, so a lit one is checked against where the mouse is
onClock(0.25, function()
	for _, tb in pairs(tabs) do
		if tb.over then
			local m = UIS:GetMouseLocation() + gui.AbsolutePosition
			local p, s = tb.btn.AbsolutePosition, tb.btn.AbsoluteSize
			if m.X < p.X - 2 or m.Y < p.Y - 2 or m.X > p.X + s.X + 2 or m.Y > p.Y + s.Y + 2 then tb.over = false pages.paint(tb) end
		end
	end
end, root)
function pages.paint(tb)
	local on = tb.id == pages.current
	css(tb.label, 0.25, { TextColor3 = (on or tb.over) and C.ink or C.g2 })
	css(tb.icon, 0.3, { ImageColor3 = on and C.night or C.ink }, curve.ease)
	css(tb.ic, 0.3, { BackgroundTransparency = on and 1 - tb.alpha or 1 }, curve.ease)
end
function pages.arrange()
	local n, list = 0, {}
	for _, tb in pairs(tabs) do n += 1; list[tb.i] = tb end
	local order = {}
	for i = 1, #TABS do if list[i] then order[#order + 1] = list[i] end end
	local home = pages.mode == "home"
	local em = home and 15 or 24 * math.min(1, 690 / (n * 52.8))
	local function measure()
		local sum = 0
		for _, tb in ipairs(order) do
			tb.w = (1.92 + (tb.wide or #tb.label.Text * 0.54)) * em
			sum += tb.w
		end
		return sum
	end
	local sum = measure()
	local gap = 28
	if home then
		local room = W - 66
		if sum + gap * (n - 1) > room then gap = math.max((room - sum) / (n - 1), 9) end
		if sum + gap * (n - 1) > room then em *= room / (sum + gap * (n - 1)); sum = measure() end
	end
	pages.navW = sum + gap * (n - 1)
	local x, y = W - 33 - pages.navW, H - 26 - 0.75 * em
	local pitch = 2.2 * em
	if not home then x, y = 33, H / 2 - pitch * (n - 1) / 2 end
	for _, tb in ipairs(order) do
		tb.btn.Position, tb.btn.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(tb.w, 1.5 * em)
		tb.ic.Size, tb.icon.Size = UDim2.fromOffset(1.5 * em, 1.5 * em), UDim2.fromOffset(0.8 * em, 0.8 * em)
		tb.label.TextSize, tb.label.Position, tb.label.Size = em, UDim2.new(0, 1.92 * em, 0.5, 0), UDim2.fromOffset(0, 1.5 * em)
		tb.em = em
		if home then x += tb.w + gap else y += pitch end
	end
	if pages.placeCaption then pages.placeCaption() end
end
-- how wide each name is, in letter sizes: asked once, whatever the window's scale is
task.spawn(function()
	local service = game:GetService("TextService")
	for _, tb in pairs(tabs) do
		local ok, v = pcall(function()
			local ask = Instance.new("GetTextBoundsParams")
			ask.Text, ask.Font, ask.Size, ask.Width = tb.label.Text, TABFONT, 100, 1e5
			return service:GetTextBoundsAsync(ask)
		end)
		if ok and v.X > 0 then tb.wide = v.X / 100 end
	end
	pages.arrange()
end)
-- one tab somewhere on its way: how much of it shows, how far off, how big
local function pose(tb, alpha, dx, dy, scale)
	alpha = math.clamp(alpha, 0, 1)
	tb.alpha = alpha
	tb.mv.Position, tb.scale.Scale = UDim2.new(0.5, dx, 0.5, dy), math.max(scale, 0.01)
	tb.icon.ImageTransparency, tb.label.TextTransparency = 1 - alpha, 1 - alpha
	tb.ic.BackgroundTransparency = tb.id == pages.current and 1 - alpha or 1
end

-- bottom left of home: what's playing, which here is the game, and what the script is doing
do
	local cap = new("CanvasGroup", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(900, 50), BackgroundTransparency = 1, ZIndex = 5, Parent = win })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 13), SortOrder = Enum.SortOrder.LayoutOrder, Parent = cap })
	local cover = new("ImageLabel", { Size = UDim2.fromOffset(46, 46), BackgroundColor3 = C.card, BackgroundTransparency = 0, ScaleType = Enum.ScaleType.Crop, LayoutOrder = 1, Parent = cap })
	corner(cover, Z.ri)
	pcall(function() cover.Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150" end)
	local function block(order, k, lines)
		local b = new("Frame", { Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = order, Parent = cap })
		new("UIPadding", { PaddingRight = UDim.new(0, 16), Parent = b })
		new("UISizeConstraint", { MaxSize = Vector2.new(380, 50), Parent = b })
		local out = {}
		for i = 0, lines do
			out[i] = text({ Text = i == 0 and k or "", TextSize = Z.note, FontFace = F(SEMI), TextColor3 = i == 1 and C.ink or C.g2, AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(0, i * 16.5 + (lines == 1 and 8 or 0)),
				Size = UDim2.fromOffset(0, 16), Parent = b })
		end
		return out
	end
	local now = block(2, "Now playing", 2)
	now[1].Text = tostring(GAME_TITLE)
	local more = {}
	if GF.moneyLine then more[1] = { block(3, "Money", 1)[1], GF.moneyLine } end
	if GF.lifeLine then more[2] = { block(4, "Level", 1)[1], GF.lifeLine } end
	-- the same line, small, in the title bar of the pages
	local small = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -140, 0, 37), Size = UDim2.fromOffset(520, 20), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = bar })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = small })
	local dot = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.g1, LayoutOrder = 1, ZIndex = 11, Parent = small })
	corner(dot, 99)
	local line = text({ Text = "", TextSize = Z.note, FontFace = F(SEMI), TextColor3 = C.g2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 2, ZIndex = 11, Parent = small })
	local function short(s, n) return utf8.len(s) and utf8.len(s) > n and string.sub(s, 1, utf8.offset(s, n - 1) - 1) .. "…" or s end
	onClock(1, function()
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Adam is running"
		local d = short(doing, 52)
		if now[2].Text ~= d then now[2].Text = d end
		for _, m in pairs(more) do local v = short(tostring(m[2]() or "-"), 44) if m[1].Text ~= v then m[1].Text = v end end
		if GF.doingLine then
			local l = short(doing, 46) .. (GF.moneyLine and "    " .. short(tostring(GF.moneyLine() or "-"), 26) or "")
			if line.Text ~= l then
				line.Text = l
				css(dot, 0.4, { BackgroundColor3 = true and C.ink or C.g1 })
			end
		end
	end, root)
	local at = 0
	function pages.placeCaption()
		at = (pages.navW or 0) > W - 66 - 560 and -78 or -25
		if pages.mode == "home" then cap.Position = UDim2.new(0, 33, 1, at) end
	end
	function pages.caption(show)
		css(cap, 0.5, { GroupTransparency = show and 0 or 1 }, curve.ease)
		css(cap, 0.6, { Position = UDim2.new(0, 33, 1, at + (show and 0 or 13)) }, curve.ease)
		small.Visible = not show and GF.doingLine ~= nil
	end
	pages.placeCaption()
end

-- Going somewhere. Between pages the page is swapped in place; between home and a page every tab pops out where it is, one
-- after the other, and pops in again at its new home, slightly overshooting.
do
	local busy, queued = false, nil
	local function tabOf(id) for _, t in ipairs(TABS) do if t.id == id then return t end end end
	local function select(id)
		local was = pages.current
		pages.current = id
		for _, tb in pairs(tabs) do pages.paint(tb) end
		if was ~= id then local tb = tabs[id]; tb.pop.Scale = 0.55; css(tb.pop, 0.45, { Scale = 1 }, curve.spring) end
	end
	function pages.go(id)
		if not tabs[id] then return end
		if busy then queued = id return end
		if id == pages.current then return end
		if pages.mode ~= "home" then pages.at[pages.current] = pages.scroll.CanvasPosition end
		if openMenu then openMenu.close() end
		local t, to = tabOf(id), id == "home" and "home" or "page"
		if to == pages.mode then
			select(id)
			pages.fade(1, 0.18)
			task.delay(0.19, function()
				if pages.current ~= id then return end
				pages.fade(0, 0.35)
				pages.build(t)
			end)
			return
		end
		busy = true
		local n = #TABS
		for _, tb in pairs(tabs) do
			local dx, dy = 0, 1.8 * tb.em
			if pages.mode ~= "home" then dx, dy = -1.4 * tb.em, 0 end
			drive(0.23, curve.leave, (tb.i - 1) * 0.048, function(p) pose(tb, 1 - p, dx * p, dy * p, 1 - 0.45 * p) end)
		end
		task.delay(0.23 + (n - 1) * 0.048 + 0.06, function()
			pages.mode, view.mode = to, to
			view.paint(to)
			pages.caption(to == "home")
			if pages.searchBox then pages.searchBox(to ~= "home") end
			select(id)
			pages.arrange()
			for _, tb in pairs(tabs) do
				local dx, dy = 0, 1.6 * tb.em
				if to ~= "home" then dx, dy = -1.6 * tb.em, 0 end
				drive(0.52, curve.arrive, 0.08 + (tb.i - 1) * 0.062, function(p) pose(tb, p, dx * (1 - p), dy * (1 - p), 0.45 + 0.55 * p) end)
			end
			task.delay(0.52 + 0.08 + (n - 1) * 0.062 + 0.06, function()
				busy = false
				if queued then local q = queued queued = nil pages.go(q) end
			end)
			if to == "home" then
				pages.fade(1, 0.4)
				task.delay(0.42, function() if pages.mode == "home" then panel.Visible = false; panelMaid:clean(); table.clear(TOGGLES) end end)
			else
				panel.Visible = true
				pages.fade(0, 0.6, 0.15)
				pages.build(t)
			end
		end)
	end
	view.go = pages.go
	for _, tb in pairs(tabs) do pages.paint(tb) end
	pages.arrange()
end

-- Search: type part of a setting's name in the title bar and pick it; its tab opens and its section lights up. The list is made
-- the first time the box is clicked, by building each tab once out of sight (nothing in them runs, and nothing is kept).
do
	local index
	local function makeIndex()
		local list = {}
		local savedToggles = table.clone(TOGGLES)
		for _, t in ipairs(TABS) do
			if t.build then
				local own, tmp, numbers = panelMaid, Maid(), building.numbers
				panelMaid, building.numbers = tmp, {}
				local cols = { new("Frame", { BackgroundTransparency = 1 }), new("Frame", { BackgroundTransparency = 1 }) }
				building.index, building.tab = list, t
				pcall(t.build, cols)
				building.index, building.tab = nil, nil
				panelMaid, building.numbers = own, numbers
				tmp:clean()
				for _, c in ipairs(cols) do c:Destroy() end
				table.clear(TOGGLES)
				for k, v in pairs(savedToggles) do TOGGLES[k] = v end
				task.wait()
			end
		end
		return list
	end
	local field, _, wrap = building.box(bar, { Text = "", PlaceholderText = "Search settings" }, "search")
	wrap.AnchorPoint, wrap.Position, wrap.Size, wrap.Visible, wrap.ZIndex = Vector2.new(0, 0.5), UDim2.fromOffset(307, 37), UDim2.fromOffset(250, Z.high), false, 11
	pages.searchBox = function(on) wrap.Visible = on end
	local pop = new("Frame", { Position = UDim2.fromOffset(307, 37 + Z.high / 2 + 8), Size = UDim2.fromOffset(420, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.card, Visible = false, ZIndex = 70, Parent = overlay }, {
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }) })
	sheet(pop)
	local rows, found, hi = {}, {}, 1
	local function choose(e)
		pop.Visible = false
		field.Text = ""
		field:ReleaseFocus()
		pages.jump = true                                    -- this once the page opens at what was looked for
		pages.go(e.tab.id)
		task.spawn(function()
			for _ = 1, 40 do
				task.wait(0.1)
				if pages.current == e.tab.id then
					for _, n in ipairs(building.numbers) do
						if n.title == e.card and n.card:IsDescendantOf(pages.scroll) then
							n.open()
							task.wait()
							local y = (n.head.AbsolutePosition.Y - pages.scroll.AbsolutePosition.Y) / math.max(uiScale.Scale, 0.01) + pages.scroll.CanvasPosition.Y - 110
							css(pages.scroll, 0.5, { CanvasPosition = Vector2.new(0, math.max(y, 0)) }, curve.ease)
							n.line.BackgroundTransparency = 0; css(n.line, 1.4, { BackgroundTransparency = Z.rest }, nil, 0.6)
							pages.jump = nil
							return
						end
					end
				end
			end
			pages.jump = nil
		end)
	end
	local function light(k)
		hi = k
		for i, b in ipairs(rows) do if b:IsA("TextButton") then css(b, 0.15, { BackgroundTransparency = i == k and Z.fill or 1 }) end end
	end
	local function show(q)
		for _, r in ipairs(rows) do r:Destroy() end
		table.clear(rows) table.clear(found)
		q = string.lower(q)
		if q == "" or not index then pop.Visible = false return end
		local seen = {}
		for _, e in ipairs(index) do
			local l, c, d = string.lower(e.label), string.lower(e.card), string.lower(e.desc)
			local score = string.sub(l, 1, #q) == q and 4 or string.find(l, q, 1, true) and 3 or string.find(c, q, 1, true) and 2
				or string.find(d, q, 1, true) and 1 or string.find(string.lower(e.tab.name), q, 1, true) and 0.5 or nil
			local key = e.tab.id .. "|" .. e.card .. "|" .. e.label
			if score and not seen[key] then seen[key] = true found[#found + 1] = { e = e, score = score } end
		end
		table.sort(found, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.e.label < b.e.label end)
		for i = 1, math.min(#found, 8) do
			local e = found[i].e
			local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = C.ink, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 71, Parent = pop })
			corner(b, Z.ri)
			text({ Text = e.label, FontFace = F(SEMI), Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -24, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			text({ Text = e.tab.name .. "  \u{203A}  " .. e.card, TextSize = Z.note, TextColor3 = C.g2, Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -24, 0, 16),
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			b.MouseEnter:Connect(function() light(i) end)
			b.MouseButton1Click:Connect(function() choose(e) end)
			rows[#rows + 1] = b
		end
		if #found == 0 then
			rows[1] = text({ Text = "Nothing by that name", FontFace = F(SEMI), TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, Z.high), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 72, Parent = pop })
		end
		light(1)
		pop.Visible = true
	end
	field.Focused:Connect(function()
		if not index then
			index = {}
			field.PlaceholderText = "Getting ready…"
			task.spawn(function()
				local ok, list = pcall(makeIndex)
				index = ok and list or {}
				field.PlaceholderText = "Search settings"
				if field.Text ~= "" then show(field.Text) end
			end)
		elseif field.Text ~= "" then show(field.Text) end
	end)
	field:GetPropertyChangedSignal("Text"):Connect(function() show(field.Text) end)
	field.FocusLost:Connect(function(enter)
		if enter and found[hi] then choose(found[hi].e) return end
		task.delay(0.2, function() if not field:IsFocused() then pop.Visible = false end end)
	end)
	-- the arrow keys walk through what was found, Escape empties the box, and Ctrl+F over the window goes to it
	root:add(UIS.InputBegan:Connect(function(i)
		if field:IsFocused() then
			local n = math.min(#found, 8)
			if i.KeyCode == Enum.KeyCode.Escape then field.Text = ""
			elseif n > 0 and i.KeyCode == Enum.KeyCode.Down then light(hi % n + 1)
			elseif n > 0 and i.KeyCode == Enum.KeyCode.Up then light((hi - 2) % n + 1) end
		elseif i.KeyCode == Enum.KeyCode.F and shown and wrap.Visible and not UIS:GetFocusedTextBox()
			and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
			local m = UIS:GetMouseLocation() + gui.AbsolutePosition
			local p, z = win.AbsolutePosition, win.AbsoluteSize
			if m.X > p.X and m.Y > p.Y and m.X < p.X + z.X and m.Y < p.Y + z.Y then
				task.defer(function() field:CaptureFocus() end)   -- a moment later, so the f isn't typed
			end
		end
	end))
end
view.pages, view.tabs = pages, tabs
view.keyName = function() local ok, name = pcall(function() return CFG.MenuKey.Name end) return ok and name or nil end

end -- main

main()
