--!optimize 2
-- Garden of Eden / Babel (ore tycoon, PlaceId 126642046443487)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Babel's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/enos/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/enos/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/enos") then makefolder(CACHE .. "/enos") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Babel started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "babel/assets/painting.jpg",
	painting_dim = "babel/assets/painting-dim.jpg",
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
	CustomFonts = true,          -- false: use Roblox's built-in fonts instead of downloading Inter / Pinyon Script
}
local KEYCAP = { active = false }  -- true while a keybind button is waiting for a key


local ref               = cloneref or function(x) return x end
local TweenService      = ref(game:GetService("TweenService"))
local UIS               = ref(game:GetService("UserInputService"))
local RunService        = ref(game:GetService("RunService"))
local HttpService       = ref(game:GetService("HttpService"))
local CoreGui           = ref(game:GetService("CoreGui"))
local ReplicatedStorage = ref(game:GetService("ReplicatedStorage"))
local Players           = ref(game:GetService("Players"))
local LocalPlayer       = Players.LocalPlayer
-- the game's name for the home screen (from Roblox; a plain fallback if that fails)
local GAME_TITLE = "Ore Tycoon"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = info.Name end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Babel] your executor is missing " .. name, 0) end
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
				elog("couldn't download " .. path)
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

-- low footprint: nothing Babel makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__babel_unload", "__enos_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__babel_unload = unload
	root:add(function() if GENV.__babel_unload == unload then GENV.__babel_unload = nil end end)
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
	local AR = 1.8991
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
	local brand = new("TextButton", { Text = "Babel.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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
	local b = new("TextButton", { Text = "Babel is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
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

------------------------------------------------------------------------------------------------ engine
-- Babel: an ore-factory tycoon (droppers, upgraders, furnaces; Reincarnate / Ascend), built from a dump of it
-- (tools/dumper.lua). What the game does that matters here:
--  * Everything the client asks the server goes by name ("Reincarnate", "LoadBlueprint"...) through one module,
--    ReplicatedStorage.Libraries.Communicator, and carries the next number of a sequence the server checks. That
--    module breaks the sequence when an executor's thread calls it, so Babel never does: E.Net sends the same
--    packets itself (see "requests").
--  * Your data (money, life, ascension, boxes...) is the client Data library's copy (ReplicatedFirst...Data);
--    prices come from the game's own Progression library. Money is a WingPoint: { Mantissa, Exponent }.
--  * Crates are spawned on your side (Crates.lua) and collected by touching them; the game's own touch handler
--    then tells the server.
--  * Christmas lost items carry a "Pick Up" ProximityPrompt (NotebookPrompt) that works within 22 studs.
-- Nothing here changes how ores, items or money work.
local ContextActionService = ref(game:GetService("ContextActionService"))
local Lighting = ref(game:GetService("Lighting"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.F4,   -- the game binds letters itself
	MenuAction = "enos_menu_" .. randomName(), ActionName = "enos_esp_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state

-- keys (ContextActionService) ------------------------------------------------------------------------------
do
	local function bindActionKey(actionName, keyCode, handler)
		ContextActionService:UnbindAction(actionName)
		ContextActionService:BindAction(actionName, handler, false, keyCode)
	end
	local function handleMenuToggle(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then return Enum.ContextActionResult.Pass end
		setShown(not shown)
		return Enum.ContextActionResult.Sink
	end
	local function handleEspToggle(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then return Enum.ContextActionResult.Pass end
		GS.markers = not GS.markers
		if TOGGLES.markers then TOGGLES.markers.set(GS.markers) end
		return Enum.ContextActionResult.Sink
	end
	E.setMenuKey = function(k) CFG.MenuKey = k; bindActionKey(CFG.MenuAction, k, handleMenuToggle) end
	E.setToggleKey = function(k) CFG.ToggleKey = k; bindActionKey(CFG.ActionName, k, handleEspToggle) end
	E.setMenuKey(CFG.MenuKey)
	E.setToggleKey(CFG.ToggleKey)
	root:add(function()
		ContextActionService:UnbindAction(CFG.MenuAction)
		ContextActionService:UnbindAction(CFG.ActionName)
	end)
end

------------------------------------------------------------------------------------------------ the game's libraries, numbers
do
	-- only modules the game has already loaded, so nothing is required that the game didn't
	local function gameModule(get)
		local ok, m = pcall(function() return require(get()) end)
		return ok and type(m) == "table" and m or nil
	end
	local RF = game:GetService("ReplicatedFirst")
	E.Comm = gameModule(function() return ReplicatedStorage.Libraries.Communicator end)
	E.Data = gameModule(function() return RF.Client.Libraries.Data end)
	E.Prog = gameModule(function() return ReplicatedStorage.Libraries.Progression end)
	E.Gift = gameModule(function() return ReplicatedStorage.Libraries.DailyGift end)
	E.Items = gameModule(function() return ReplicatedStorage.Libraries.Items end)
	E.Upgrades = gameModule(function() return ReplicatedStorage.Libraries.Upgrades end)
	E.Recipes = gameModule(function() return ReplicatedStorage.Libraries.Recipes end)
	E.Milestones = gameModule(function() return ReplicatedStorage.Libraries.Milestones end)
	E.Tiers = gameModule(function() return ReplicatedStorage.Libraries.Tiers end)
	E.Boxes = gameModule(function() return ReplicatedStorage.Libraries.Boxes end)
	E.BaseSave = gameModule(function() return ReplicatedStorage.Libraries.BaseSave end)
	E.Currencies = gameModule(function() return ReplicatedStorage.Libraries.Currencies end)
	-- The game's own description of an item effect (what its item menu shows), from InspectLibrary.Tags. Effects the game adds
	-- after this Babel was written are read from these, so new items can be used without a new Babel.
	local Tags
	E.effectLibrary = function()
		if Tags == nil then Tags = gameModule(function() return RF.Client.Libraries.InspectLibrary.Tags end) or false end
		return Tags or nil
	end
	E.describeEffect = function(name, args)
		local T = E.effectLibrary()
		if not T then error("the game's effect descriptions aren't loaded", 0) end
		local f = T[name]
		if type(f) ~= "function" then return nil end
		args = type(args) == "table" and args or { args }
		local n = 0
		for k in pairs(args) do if type(k) == "number" and k > n then n = k end end
		local ok, text = pcall(f, table.unpack(args, 1, n))
		return ok and type(text) == "string" and text or nil
	end
	GF.ready = function()
		local missing = {}
		for _, k in ipairs({ "Comm", "Data", "Prog", "Gift", "Items", "Upgrades", "Recipes", "Milestones", "Tiers", "Boxes" }) do if not E[k] then missing[#missing + 1] = k end end
		return #missing == 0 and "ready" or "missing: " .. table.concat(missing, ", ")
	end

	-- log10 of a WingPoint or a number; -inf for zero or less, nil if it isn't a number at all
	E.lg = function(w)
		if type(w) == "number" then return w > 0 and math.log10(w) or -math.huge end
		if type(w) == "table" and type(w.Mantissa) == "number" and type(w.Exponent) == "number" then
			if w.Mantissa <= 0 then return -math.huge end
			return w.Exponent + math.log10(w.Mantissa)
		end
		return nil
	end
	local SUFFIX = { "K", "M", "B", "T", "QD", "QN", "SX", "SP", "O", "N", "De", "UDe", "DDe", "TDe", "QdDe", "QnDe" }
	E.short = function(w)
		local l = E.lg(w)
		if not l then return "-" end
		if l == -math.huge then return "0" end
		if l < 3 then return tostring(math.floor(10 ^ l + 0.5)) end
		local k = math.floor(l / 3)
		local m = 10 ^ (l - 3 * k)
		if m >= 999.995 then k += 1; m /= 1000 end
		if SUFFIX[k] then return ("%.2f%s"):format(m, SUFFIX[k]) end
		return ("%.2fe%d"):format(10 ^ (l - math.floor(l)), math.floor(l))
	end
	E.duration = function(s)
		if not s or s ~= s or s == math.huge then return "-" end
		if s < 60 then return math.ceil(s) .. " s" end
		if s < 3600 then return ("%d min %d s"):format(s // 60, s % 60) end
		if s < 86400 * 3 then return ("%d h %d min"):format(s // 3600, s % 3600 // 60) end
		if s < 86400 * 730 then return math.floor(s / 86400) .. " days" end
		if s < 86400 * 365 * 1e4 then return math.floor(s / 86400 / 365) .. " years" end
		return "forever at this rate"
	end
	local function get(group, key)
		local ok, v = pcall(function() return E.Data:Get(group, key) end)
		return ok and v or nil
	end
	E.get = get
	-- the same, for keys that may not exist yet (Get refuses those)
	E.getU = function(group, key)
		local ok, v = pcall(function() return E.Data:GetUnsafe(group, key) end)
		return ok and v or nil
	end
	-- a count stored as a number or a WingPoint
	E.count = function(v)
		if type(v) == "number" then return v end
		local l = E.lg(v)
		return l and l > -math.huge and 10 ^ l or 0
	end
	E.owned = function(id) return math.floor(E.count(E.getU("Items", id)) + 0.5) end
	E.wallet = function(currency) return E.getU("Currencies", currency) end
	-- can a currency pay `amount` `times` over?
	E.affords = function(currency, amount, times)
		local have, cost = E.lg(E.wallet(currency)), E.lg(amount)
		if not (have and cost) then return false end
		return cost == -math.huge or have >= cost + math.log10(math.max(times or 1, 1)) - 1e-9
	end
	E.money = function() return get("Currencies", "Money") end
	E.life = function() return tonumber(get("GameStats", "Reincarnation")) or 0 end
	E.ascension = function() return tonumber(get("GameStats", "Ascension")) or 0 end
	E.price = function()
		local ok, v = pcall(E.Prog.CalculateReincarnationPrice, LocalPlayer)
		return ok and v or nil
	end
	E.skips = function()
		local ok, v = pcall(E.Prog.CalculateSkips, LocalPlayer)
		return ok and tonumber(v) or 0
	end
	E.skipCap = function()
		local ok, v = pcall(E.Prog.CalculateSkipCap, LocalPlayer)
		return ok and tonumber(v) or 0
	end
	E.ascendPrice = function()
		local ok, v = pcall(E.Prog.CalculateAscensionPrice, LocalPlayer)
		return ok and tonumber(v) or math.huge
	end
	E.base = function()
		local t = LocalPlayer:FindFirstChild("ActiveTycoon")
		return t and t.Value or nil
	end
	E.root = function()
		local ch = LocalPlayer.Character
		return ch and ch:FindFirstChild("HumanoidRootPart"), ch
	end
end

------------------------------------------------------------------------------------------------ requests, worker, money rate
-- Automatic features run one after the other on one worker thread started now; buttons in the window put a job on
-- its list. Fishing, the placer and held buttons have threads of their own.
do
	local jobs = {}
	-- How requests are sent. The game's Communicator runs a check (badCaller) on whoever calls its functions: it loads
	-- the module again with the game's own require and looks at the calling function's source. From an executor thread
	-- that check fails, and when it fails it skips a number of the request sequence the client shares with the server
	-- and silently kills the call. From then on every request carries a wrong number, the game's own buttons
	-- (Appraise...) included, and the server ignores them or moves you to another server. So Babel never calls the
	-- Communicator's functions. E.Net reads the pieces they use (the two request counters and the two remotes, as
	-- captured values of its functions; nothing is called or changed) and sends the same packet they would: the
	-- channel's SHA-256 id and the counter's next number, then the arguments.
	-- SHA-256: the Communicator names each channel by the hash of its name ("$" .. name for functions)
	local K = { 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
		0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
		0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
		0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
		0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
		0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
		0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
		0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2 }
	E.sha256 = function(msg)
		local h = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }
		local len = #msg
		msg = msg .. "\128" .. string.rep("\0", (55 - len) % 64)
		local bits = len * 8
		local tail = {}
		for i = 8, 1, -1 do tail[i] = string.char(bits % 256); bits = bits // 256 end
		msg ..= table.concat(tail)
		local w = {}
		for chunk = 1, #msg, 64 do
			for i = 0, 15 do
				local a, b, c, d = string.byte(msg, chunk + i * 4, chunk + i * 4 + 3)
				w[i] = ((a * 256 + b) * 256 + c) * 256 + d
			end
			for i = 16, 63 do
				local s0 = bit32.bxor(bit32.rrotate(w[i - 15], 7), bit32.rrotate(w[i - 15], 18), bit32.rshift(w[i - 15], 3))
				local s1 = bit32.bxor(bit32.rrotate(w[i - 2], 17), bit32.rrotate(w[i - 2], 19), bit32.rshift(w[i - 2], 10))
				w[i] = (w[i - 16] + s0 + w[i - 7] + s1) % 4294967296
			end
			local a, b, c, d, e, f, g, hh = h[1], h[2], h[3], h[4], h[5], h[6], h[7], h[8]
			for i = 0, 63 do
				local S1 = bit32.bxor(bit32.rrotate(e, 6), bit32.rrotate(e, 11), bit32.rrotate(e, 25))
				local ch = bit32.bxor(bit32.band(e, f), bit32.band(bit32.bnot(e), g))
				local t1 = (hh + S1 + ch + K[i + 1] + w[i]) % 4294967296
				local S0 = bit32.bxor(bit32.rrotate(a, 2), bit32.rrotate(a, 13), bit32.rrotate(a, 22))
				local maj = bit32.bxor(bit32.band(a, b), bit32.band(a, c), bit32.band(b, c))
				local t2 = (S0 + maj) % 4294967296
				hh, g, f, e, d, c, b, a = g, f, e, (d + t1) % 4294967296, c, b, a, (t1 + t2) % 4294967296
			end
			h[1], h[2], h[3], h[4] = (h[1] + a) % 4294967296, (h[2] + b) % 4294967296, (h[3] + c) % 4294967296, (h[4] + d) % 4294967296
			h[5], h[6], h[7], h[8] = (h[5] + e) % 4294967296, (h[6] + f) % 4294967296, (h[7] + g) % 4294967296, (h[8] + hh) % 4294967296
		end
		local out = {}
		for i = 1, 8 do
			local v = h[i]
			out[i] = string.char(v // 16777216 % 256, v // 65536 % 256, v // 256 % 256, v % 256)
		end
		return table.concat(out)
	end
	E.Net = (function()
		local N = { ok = false, why = "the game's network module wasn't found" }
		local Comm = E.Comm
		if type(Comm) ~= "table" then return N end
		if not (debug and debug.getupvalues) then N.why = "this executor has no debug.getupvalues" return N end
		local function ups(f)
			if type(f) ~= "function" then return {} end
			local ok, t = pcall(debug.getupvalues, f)
			return ok and type(t) == "table" and t or {}
		end
		local function find(list, test)
			for _, v in pairs(list) do if test(v) then return v end end
			return nil
		end
		local Fn = find(ups(rawget(Comm, "listenerFunction")), function(v) return type(v) == "table" and type(rawget(v, "Invoke")) == "function" end)
		local lu = ups(rawget(Comm, "listener"))
		local Ev = find(lu, function(v) return type(v) == "table" and type(rawget(v, "Send")) == "function" end)
		local reg = find(lu, function(v)
			if type(v) ~= "table" or v == Ev then return false end
			for k, x in pairs(v) do return type(k) == "string" and #k == 32 and type(x) == "table" end
			return false
		end)
		if not (Fn and Ev and reg) then N.why = "the network module's parts weren't found" return N end
		local iu, su = ups(Fn.Invoke), ups(Ev.Send)
		local iRng = find(iu, function(v) return typeof(v) == "Random" end)
		local iRemote = find(iu, function(v) return typeof(v) == "Instance" and v:IsA("RemoteFunction") end)
		local sRng = find(su, function(v) return typeof(v) == "Random" end)
		local sRemote = find(su, function(v) return typeof(v) == "Instance" and v:IsA("RemoteEvent") end)
		if not (iRng and iRemote and sRng and sRemote) then N.why = "the request counters weren't found" return N end
		local ids = {}
		local function id(name)
			local v = ids[name]
			if not v then v = E.sha256(name); ids[name] = v end
			return v
		end
		if not reg[id("ReplicateData")] then N.why = "channel names don't match the game's (hash check)" return N end
		local function packet(name, rng)
			local buf = buffer.create(33)
			buffer.writestring(buf, 0, id(name))
			buffer.writeu8(buf, 32, rng:NextInteger(0, 255))
			return buf
		end
		N.invoke = function(name, ...) return iRemote:InvokeServer(packet("$" .. name, iRng), ...) end
		N.send = function(name, ...) sRemote:FireServer(packet(name, sRng), ...) end
		-- does the game have a listener for this channel yet?
		N.has = function(name) return type(reg[id(name)]) == "table" end
		-- add a handler next to the game's own (kept until unlisten; re-add after the game re-makes the channel)
		N.listen = function(name, fn)
			local list = reg[id(name)]
			if type(list) ~= "table" then return false end
			if not table.find(list, fn) then table.insert(list, fn) end
			return true
		end
		N.unlisten = function(name, fn)
			local list = reg[id(name)]
			local i = type(list) == "table" and table.find(list, fn)
			if i then table.remove(list, i) end
		end
		N.ok, N.why = true, "ready"
		return N
	end)()
	if not E.Net.ok then elog("requests off: " .. E.Net.why) end
	E.safeToCall = function()
		if not E.Net.ok then return false, E.Net.why end
		return true
	end
	E.call = function(name, ...)
		return E.Net.invoke(name, ...)
	end
	-- the folder of placed items: your base's, or your plot's in an event world
	E.itemsFolder = function()
		local okW, plot = pcall(function()
			local W = require(game:GetService("ReplicatedFirst").Client.Libraries.Worlds)
			return W.Current() and W.CurrentPlot() or nil
		end)
		if not (okW and plot) then plot = E.base() end
		return plot and plot:FindFirstChild("Items")
	end
	E.baseItemIds = function()
		local folder, out = E.itemsFolder(), {}
		for _, c in ipairs(folder and folder:GetChildren() or {}) do
			local v = c:GetAttribute("Id")
			if v ~= nil then out[#out + 1] = v end
		end
		return out
	end
	-- Automatic requests: a short gap between them and a limit per minute (Misc > Requests). A request the game
	-- refuses waits longer each time (5 s, 10 s ... 5 minutes), counted per request and first argument, so one
	-- refused upgrade doesn't hold up the others. Nothing automatic runs in the first 8 seconds after loading, and a
	-- request the server never answers is given up after 30 s instead of stopping everything behind it.
	-- Button presses (jobs) and the second half of a sequence (E.must) skip the limit and the back-off.
	local startedAt, lastSent, recent, backoff = os.clock(), -10, {}, {}
	GS.reqLimit = 120
	E.manual = false
	-- requests that keep their own pace: fishing is timed by the server, the placer waits for each answer
	local OWN_PACE = { WinterFish = true, PlaceItem = true, SellItem = true }
	E.quiet = function() return os.clock() - startedAt < 8 end
	GF.netText = "-"
	local function keyOf(name, a) return (type(a) == "string" or type(a) == "number") and (name .. ":" .. tostring(a)) or name end
	-- is this request allowed to go now (not waiting out a refusal)?
	E.ready = function(name, a)
		local b = backoff[keyOf(name, a)]
		return not b or os.clock() >= b.at
	end
	E.request = function(name, ...)
		if E.runBlocks and E.runBlocks(name) then return nil end            -- not during a challenge
		local key = keyOf(name, (...))
		-- (and while farming, reincarnating: every second it waits for its turn is lost)
		local paced = not (E.manual or OWN_PACE[name] or name == "Reincarnate" and E.farming ~= nil and E.farming())
		if paced then
			if E.quiet() or not E.ready(name, (...)) then return false, "waiting" end
			while recent[1] and os.clock() - recent[1] > 60 do table.remove(recent, 1) end
			if #recent >= GS.reqLimit then GF.netText = ("paused: %d automatic requests this minute"):format(#recent) return false, "waiting" end
			local gap = 0.15 - (os.clock() - lastSent)
			if gap > 0 then task.wait(gap) end
		end
		local safe, why = E.safeToCall()
		if not safe then GF.netText = "requests off: " .. why return false, why end
		lastSent = os.clock()
		if paced then recent[#recent + 1] = lastSent end
		local args, res = table.pack(...), nil
		task.spawn(function() res = table.pack(pcall(E.call, name, table.unpack(args, 1, args.n))) end)
		while not res and os.clock() - lastSent < 30 do task.wait() end
		local ok, a, b, c = false, "no answer in 30 s", nil, nil
		if res then ok, a, b, c = res[1], res[2], res[3], res[4] end
		if not ok then elog(name .. " failed: " .. tostring(a)) end
		if paced then
			if ok and a then backoff[key] = nil
			else
				local wait = math.min(((backoff[key] and backoff[key].wait) or 2.5) * 2, 300)
				backoff[key] = { wait = wait, at = os.clock() + wait }
			end
			GF.netText = ("%d automatic in the last minute"):format(#recent)
		end
		if E.note then E.note("request", name, args, ok and a ~= nil and a ~= false, a, b) end
		return ok and a, ok and b or a, ok and c or nil
	end
	-- the next step of something already started (load the blueprint just bought...): never held back
	E.must = function(name, ...)
		if E.runBlocks and E.runBlocks(name) then return nil end
		local was = E.manual
		E.manual = true
		local a, b = E.request(name, ...)
		E.manual = was
		return a, b
	end
	GF.queue = function(fn) jobs[#jobs + 1] = fn end

	-- Trips: anything that moves your character goes through here, one at a time, and puts you back afterwards.
	-- A catch in progress is finished first (E.catching); fishing waits while a trip is wanted.
	E.trip = function(why, fn)
		local rootPart, ch = E.root()
		if E.travelling or not rootPart then return false end
		if E.catching then E.tripWanted = os.clock() return false end
		E.travelling, E.tripWanted = why, nil
		local home = rootPart.CFrame
		local ok, err = pcall(fn, rootPart, ch)
		if not ok then elog("trip failed (" .. why .. "): " .. tostring(err)) end
		if rootPart.Parent then pcall(function() ch:PivotTo(home) end) end
		E.travelling = nil
		return ok
	end

	-- money per second, measured over the last 30 seconds
	local samples = {}
	E.sample = function(now)
		local l = E.lg(E.money())
		if not l then return end
		local last = samples[#samples]
		if last and l < last[2] - 0.05 then table.clear(samples) end    -- spent or reincarnated: start over
		samples[#samples + 1] = { now, l }
		while samples[2] and now - samples[2][1] > 30 do table.remove(samples, 1) end
	end
	-- seconds until money reaches price; nil when it isn't growing
	E.eta = function(price)
		local a, b = samples[1], samples[#samples]
		local lp = E.lg(price)
		if not (a and b and lp) or b[1] - a[1] < 5 then return nil end
		if b[2] >= lp then return 0 end
		if b[2] < 290 then
			local rate = (10 ^ b[2] - 10 ^ a[2]) / (b[1] - a[1])
			return rate > 0 and (10 ^ lp - 10 ^ b[2]) / rate or nil
		end
		local rate = (b[2] - a[2]) / (b[1] - a[1])                    -- past 1e290: growth in powers of ten
		return rate > 0 and (lp - b[2]) / rate or nil
	end
	E.rate = function()
		local a, b = samples[1], samples[#samples]
		if not (a and b) or b[1] - a[1] < 5 or b[2] >= 290 then return nil end
		return (10 ^ b[2] - 10 ^ a[2]) / (b[1] - a[1])
	end

	E.ticks = {}                                          -- functions the worker runs twice a second
	local alive, failing = true, {}
	task.spawn(function()
		local lastSample, lastTicks = -10, -10
		while alive do
			if os.clock() - lastSample >= 1 then lastSample = os.clock(); pcall(E.sample, lastSample) end
			while jobs[1] and alive do
				local job = table.remove(jobs, 1)
				E.manual = true
				local ok, err = pcall(job)
				E.manual = false
				if not ok then elog("job failed: " .. tostring(err)) end
			end
			if not E.quiet() and os.clock() - lastTicks >= 0.5 then
				lastTicks = os.clock()
				for i, t in ipairs(E.ticks) do
					if jobs[1] or not alive then break end          -- a button press goes first
					local ok, err = pcall(t, os.clock())
					if not ok and failing[i] ~= tostring(err) then failing[i] = tostring(err); elog("auto failed: " .. tostring(err)) end
				end
			end
			task.wait(0.1)
		end
	end)
	root:add(function() alive = false end)
end

------------------------------------------------------------------------------------------------ farming: reincarnate, rebuild, ascend
do
	GS.autoRein, GS.reinSmart, GS.minSkips = false, true, 0
	GS.loadBp, GS.bpBuy, GS.bpSlot, GS.bpLater, GS.autoAscend = true, true, 1, "", false
	GF.reinText, GF.reinCount, GF.buildText, GF.planText = "-", 0, "-", "-"
	local lastTry = -100
	local lifeStart, lifeSeen, livesWon, farmStart = os.clock(), nil, 0, os.clock()
	-- E.onNewLife: functions told "reincarnated" or "ascended" as soon as either shows, whoever pressed the button
	E.onNewLife = {}
	local ascSeen
	E.lifeCheck = function()
		local life, asc = E.life(), E.ascension()
		if life == lifeSeen and asc == ascSeen then return end
		local first, what = lifeSeen == nil, asc ~= ascSeen and "ascended" or "reincarnated"
		lifeSeen, ascSeen, lifeStart = life, asc, os.clock()
		if first then return end
		for _, f in ipairs(E.onNewLife) do
			local ok, err = pcall(f, what)
			if not ok then elog("new life: " .. tostring(err)) end
		end
	end
	E.canReincarnate = function()
		local price = E.price()
		local lm, lp = E.lg(E.money()), E.lg(price)
		return lm ~= nil and lp ~= nil and lm >= lp, price
	end

	-- When to reincarnate. One reincarnation gives 1 + skips lives, and each extra skip needs 10^9 times more money
	-- (Progression.SkipRequirement). Smart mode compares lives per second: going now gives (1 + s) lives for this
	-- life's time; waiting for the next skip gives (2 + s) for that time plus the wait. It waits only while waiting wins.
	local REBUILD = 8                                     -- seconds a reincarnation and rebuild cost anyway
	E.shouldReincarnate = function(now)
		local can, price = E.canReincarnate()
		if not can then GF.planText = "saving for the next life" return false end
		local s, cap = E.skips(), E.skipCap()
		if E.farming ~= nil and E.farming() then GF.planText = "going" return true end      -- farming: the price is all it's after
		if not GS.reinSmart then
			local want = math.min(GS.minSkips, cap)
			GF.planText = s >= want and "going" or ("waiting for %d skips, %d so far"):format(want, s)
			return s >= want
		end
		if s >= cap then GF.planText = cap > 0 and "going: skip cap reached" or "going" return true end
		local next = E.lg(price) + (E.Prog.SkipRequirement or 9) * (s + 1)
		local eta = E.eta({ Mantissa = 1, Exponent = next }) or nil
		local spent = now - lifeStart + REBUILD
		if not eta then
			-- money isn't measured yet (just spent, or standing still): give it 10 s, then go
			E.noEta = E.noEta or now
			GF.planText = "measuring your income"
			return now - E.noEta > 10
		end
		E.noEta = nil
		local worth = eta < spent / (1 + s)
		GF.planText = worth and ("waiting %s for skip %d"):format(E.duration(eta), s + 1) or ("going: the next skip would take " .. E.duration(eta))
		return not worth
	end

	-- What a saved blueprint still needs: its items against what you own. Returns how many are missing, log10 of what
	-- the money-shop ones cost, and how many of the missing the money shop doesn't sell. nil if it can't be read.
	local function lgAdd(a, b)
		if a < b then a, b = b, a end
		if b == -math.huge or a - b > 15 then return a end
		return a + math.log10(1 + 10 ^ (b - a))
	end
	E.blueprintNeeds = function(slot)
		local ok, need = pcall(function()
			local bp = E.Data:GetGroup("Blueprints")[slot]
			local count = {}
			E.BaseSave.DecodeBlueprint(bp.Items, function(_, id) id = tostring(id); count[id] = (count[id] or 0) + 1 end)
			return count
		end)
		if not ok or type(need) ~= "table" or not next(need) then return nil end
		local map = E.Items.GetItemMap()
		local missing, cost, other = 0, -math.huge, 0
		for id, n in pairs(need) do
			local short = n - E.owned(id)
			if short > 0 then
				missing += short
				local it = map[id]
				local tier = it and E.Tiers and E.Tiers[it.Tier]
				local c = it and it.Cost ~= nil and type(tier) == "table" and tier.Shop == "Money" and E.lg(it.Cost)
				if c then cost = lgAdd(cost, c + math.log10(short)) else other += short end
			end
		end
		return missing, cost, other
	end

	-- Rebuilding. The first blueprint goes down straight away with whatever you can afford, and again once the rest of
	-- it is affordable. Each later one ("2, 3") replaces it as soon as you can pay for everything it's missing.
	local build = nil
	E.building = function() return build ~= nil end
	E.stopBuild = function() build = nil end                -- the builder has put something better down
	local function stages()
		local out, seen = { math.floor(GS.bpSlot) }, { [math.floor(GS.bpSlot)] = true }
		for n in string.gmatch(GS.bpLater, "%d+") do
			n = tonumber(n)
			if n >= 1 and n <= 50 and not seen[n] then seen[n] = true; out[#out + 1] = n end
		end
		return out
	end
	E.startBuild = function() GS.baseIsOurs = false; build = { list = stages(), i = 1, tries = 0, at = 0 } end
	local function load(slot)
		E.baseBusy = true                                     -- the placer stays off the base meanwhile
		local t0 = os.clock()
		while E.placing and os.clock() - t0 < 15 do task.wait(0.05) end
		if GS.bpBuy then E.must("PurchaseBlueprintItems", slot) end
		local r = E.must("LoadBlueprint", slot)
		E.baseBusy = false
		if type(r) ~= "table" then return r and true or false, r and 0 or nil, nil end
		return true, tonumber(r.FailureCount) or 0, tonumber(r.Total)
	end
	E.buildStep = function(now)
		if build and E.challenge and E.challenge() then build = nil end   -- blueprints are off in a challenge
		if not build or now < build.at or LocalPlayer:GetAttribute("World") ~= nil then return end
		local slot = build.list[build.i]
		if not slot then build = nil return end
		local missing, cost, other = E.blueprintNeeds(slot)
		local have = E.lg(E.money()) or -math.huge
		local affordable = missing == nil or not GS.bpBuy or have >= cost
		-- the first blueprint's first try always goes; everything else waits until it can be paid for
		if not (affordable or (build.i == 1 and build.tries == 0)) then
			GF.buildText = ("slot %d: %d missing, saving %s"):format(slot, missing, E.short({ Mantissa = 1, Exponent = cost }))
			build.at = now + 1
			return
		end
		build.tries += 1
		local ok, failed, total = load(slot)
		if ok and (failed == 0 or (missing and other and failed <= other)) then
			GF.buildText = ("slot %d built"):format(slot) .. (failed > 0 and (", %d items you don't own left out"):format(failed) or "")
			build.i, build.tries, build.at = build.i + 1, 0, now + 2
		else
			GF.buildText = ok and ("slot %d: %s of %s placed"):format(slot, total and tostring(total - failed) or "?", tostring(total or "?")) or ("slot %d didn't load (empty slot?)"):format(slot)
			build.at = now + math.min(5 * build.tries, 60)
			if build.tries >= 4 then build.i, build.tries = build.i + 1, 0 end
		end
	end

	local function reincarnate(why)
		lastTry = os.clock()
		E.reinAt = lastTry
		local before = E.life()
		local farming = E.farming ~= nil and E.farming()
		local ok = E.request("Reincarnate")
		if not ok then GF.reinText = "the game said no" return false end
		GF.reinCount += 1
		local t0 = os.clock()
		while E.life() == before and os.clock() - t0 < 5 do task.wait(farming and 0 or 0.1) end
		livesWon += math.max(E.life() - before, 0)
		GF.reinText = ("%s: life %s to %s"):format(why, E.short(before), E.short(E.life()))
		E.noEta = nil
		E.lifeCheck()                                         -- the base builder hears of it, and leads if it's set to
		if E.farming and E.farming() then E.farmPlace() end
		if not (E.builderLeads and E.builderLeads()) and GS.loadBp then task.wait(0.5); E.startBuild(); E.buildStep(os.clock()) end
		return true
	end
	-- one at a time: while farming, the price is also watched from outside the worker
	E.reincarnate = function(why)
		if E.reining then return false end
		E.reining = true
		local ok, res = pcall(reincarnate, why)
		E.reining = false
		if not ok then elog("reincarnating: " .. tostring(res)) return false end
		return res
	end
	table.insert(E.ticks, function(now)
		if not (E.Data and E.Prog and E.base()) then return end
		E.lifeCheck()
		local farming = E.farming ~= nil and E.farming()
		if (GS.autoRein or farming) and not E.baseBusy and not E.reining and now - lastTry > (farming and 2 or 4) and not (E.inRun and E.inRun()) then
			-- reincarnating clears your base: never on its own without a saved layout to rebuild from
			if GS.loadBp and not (GS.buildAuto or GS.buildTune or farming) and E.BaseSave and not E.blueprintNeeds(math.floor(GS.bpSlot)) then
				GF.planText = ("save your base to blueprint slot %d first"):format(math.floor(GS.bpSlot))
			elseif E.shouldReincarnate(now) then E.reincarnate("auto") end
		end
		if GS.loadBp then E.buildStep(now) end
		if GS.autoAscend and not E.baseBusy and now - lastTry > 4 and E.life() >= E.ascendPrice() then
			lastTry = now
			local was = E.ascension()
			local ok = E.request("Ascend")
			local t0 = os.clock()
			while ok and E.ascension() == was and os.clock() - t0 < 5 do task.wait(0.1) end
			E.lifeCheck()
			GF.reinText = ok and ("ascended to " .. E.ascension()) or "ascend refused"
			if ok and GS.loadBp and not (E.builderLeads and E.builderLeads()) then E.startBuild() end
		end
	end)
	GF.reincarnateNow = function() GF.queue(function()
		if not E.canReincarnate() then GF.reinText = "not enough money yet" return end
		E.reincarnate("by hand")
	end) end
	GF.buyBlueprintNow = function() GF.queue(function()
		local got = E.request("PurchaseBlueprintItems", math.floor(GS.bpSlot))
		GF.buildText = got and ("bought what blueprint " .. math.floor(GS.bpSlot) .. " was missing") or "nothing bought (nothing missing, or not enough money)"
	end) end
	GF.withdrawBase = function() GF.queue(function()
		local ids = E.baseItemIds()
		if #ids == 0 then GF.buildText = "nothing on your base to withdraw" return end
		local safe, why = E.safeToCall()
		if not safe then GF.buildText = "requests off: " .. why return end
		build = nil
		E.Net.send("WithdrawItem", ids)
		GF.buildText = ("%d item%s withdrawn to your inventory"):format(#ids, #ids == 1 and "" or "s")
	end) end
	GF.loadBlueprintNow = function() GF.queue(function() E.startBuild(); E.buildStep(os.clock()) end) end
	GF.needLine = function()
		local missing, cost, other = E.blueprintNeeds(math.floor(GS.bpSlot))
		if not missing then return "empty slot" end
		if missing == 0 then return "you own everything" end
		return ("%d missing"):format(missing) .. (cost > -math.huge and ("  ·  " .. E.short({ Mantissa = 1, Exponent = cost })) or "") .. (other > 0 and ("  ·  %d not sold"):format(other) or "")
	end
	GF.lifeLine = function()
		if not E.Data then return "-" end
		return ("Life %s  ·  Ascension %s"):format(E.short(E.life()), E.short(E.ascension()))
	end
	GF.livesLine = function()
		local t = os.clock() - farmStart
		if livesWon == 0 then return "-" end
		return ("%d won  ·  %.1f an hour"):format(livesWon, livesWon / t * 3600)
	end
	GF.moneyLine = function()
		local r = E.rate()
		return "$" .. E.short(E.money()) .. (r and r > 0 and ("  ·  $%s/s"):format(E.short(r)) or "")
	end
	GF.priceLine = function()
		local can, price = E.canReincarnate()
		if not price then return "-" end
		if can then return E.short(price) .. "  ·  ready, " .. E.skips() .. " lives skipped" end
		local eta = E.eta(price)
		return E.short(price) .. "  ·  " .. (eta and ("in " .. E.duration(eta)) or "measuring...")
	end
	GF.ascendLine = function()
		local p = E.ascendPrice()
		return p == math.huge and "-" or ("%s of %s lives"):format(E.short(E.life()), E.short(p))
	end
	GF.skipCapLine = function() return tostring(E.skipCap()) end
end

------------------------------------------------------------------------------------------------ rewards: daily gift, boxes
do
	GS.autoGift, GS.autoBoxes, GS.autoBuyBox, GS.cosmiteKeep = false, false, false, 100
	GF.rewardText = "-"
	local giftTry, boxTry = -100, -100
	E.giftReady = function()
		local ok, day = pcall(function() return E.Gift:GetDay() end)
		return ok and E.get("GameStats", "GiftClaimed") ~= day
	end
	E.claimGift = function()
		giftTry = os.clock()
		local ok = E.request("OpenGift")
		GF.rewardText = ok and "daily gift claimed" or "daily gift refused"
	end
	-- boxes you own: the Data "Boxes" group, box -> how many
	E.boxes = function()
		local ok, g = pcall(function() return E.Data:GetGroup("Boxes") end)
		local out = {}
		if ok and type(g) == "table" then
			for name, n in pairs(g) do
				local c = tonumber(n) or (E.lg(n) and 10 ^ E.lg(n)) or 0
				if c >= 1 then out[#out + 1] = { name = name, count = math.floor(c) } end
			end
		end
		table.sort(out, function(a, b) return tostring(a.name) < tostring(b.name) end)
		return out
	end
	E.openOne = function()
		local b
		for _, x in ipairs(E.boxes()) do if E.manual or E.ready("Unbox", x.name) then b = x; break end end
		if not b then return false end
		boxTry = os.clock()
		local ok = E.request("Unbox", b.name)
		GF.rewardText = ok and ("opened a %s box"):format(tostring(b.name)) or ("couldn't open %s"):format(tostring(b.name))
		return ok
	end
	table.insert(E.ticks, function(now)
		if not (E.Data and E.base()) then return end
		if GS.autoGift and now - giftTry > 60 and E.giftReady() then E.claimGift() end
		if GS.autoBoxes and now - boxTry > 1 then E.openOne() end
	end)
	GF.claimGiftNow = function() GF.queue(function()
		if not E.giftReady() then GF.rewardText = "today's gift is already claimed" return end
		E.claimGift()
	end) end
	GF.openAllNow = function() GF.queue(function()
		local n = 0
		while n < 100 and E.openOne() do n += 1; task.wait(0.4) end
		GF.rewardText = n == 0 and "no boxes to open" or ("opened %d boxes"):format(n)
	end) end
	GF.giftLine = function()
		if not E.Gift then return "-" end
		if E.giftReady() then return "ready" end
		local ok, s = pcall(E.Gift.SecondsUntilNextDay, E.Gift)
		return "claimed  ·  next in " .. (ok and E.duration(tonumber(s)) or "-")
	end
	GF.boxLine = function()
		local n = 0
		for _, b in ipairs(E.boxes()) do n += b.count end
		return n == 0 and "none" or tostring(n)
	end
end

------------------------------------------------------------------------------------------------ crates, markers, lost items
do
	GS.crates, GS.markers, GS.markCrates, GS.markLost, GS.markWisps, GS.autoPickup = false, false, true, true, true, false
	GF.crateCount = 0
	local crateNames = {}
	local function loadNames()
		local f = ReplicatedStorage:FindFirstChild("Crates")
		for _, c in ipairs(f and f:GetDescendants() or {}) do crateNames[c.Name] = true end
	end
	pcall(loadNames)
	E.crates = function()
		local out = {}
		local dump = Workspace:FindFirstChild("Dump")
		for _, c in ipairs(dump and dump:GetChildren() or {}) do
			if c:IsA("BasePart") and crateNames[c.Name] then out[#out + 1] = c end
		end
		return out
	end
	-- a crate is yours as soon as your body touches it: bring it to you (or touch it, if the executor can)
	local tried = setmetatable({}, { __mode = "k" })
	E.collect = function(now)
		local rootPart = E.root()
		if not rootPart then return end
		for _, c in ipairs(E.crates()) do
			if not tried[c] or now - tried[c] > 2 then
				if not tried[c] then GF.crateCount += 1 end
				tried[c] = now
				if firetouchinterest then
					pcall(firetouchinterest, rootPart, c, 0)
					pcall(firetouchinterest, rootPart, c, 1)
				end
				c.CFrame = rootPart.CFrame
				c.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end
	E.lost = function()
		local f = Workspace:FindFirstChild("Lost_Items_Collection")
		return f and f:GetChildren() or {}
	end
	E.wisps = function()
		local f = Workspace:FindFirstChild("NotebookWisps")
		return f and f:GetChildren() or {}
	end
	local function partOf(o)
		if o:IsA("BasePart") then return o end
		return (o:IsA("Model") and o.PrimaryPart) or o:FindFirstChildWhichIsA("BasePart", true)
	end
	E.partOf = partOf
	-- the lost item's own "Pick Up" prompt, pressed for you once you're in reach
	E.pickup = function()
		local rootPart = E.root()
		if not rootPart then return 0 end
		local n = 0
		for _, item in ipairs(E.lost()) do
			for _, p in ipairs(item:GetDescendants()) do
				if p:IsA("ProximityPrompt") and p.Name == "NotebookPrompt" and p.Enabled then
					local at = p.Parent and (p.Parent:IsA("Attachment") and p.Parent.WorldPosition or (p.Parent:IsA("BasePart") and p.Parent.Position))
					if at and (at - rootPart.Position).Magnitude <= p.MaxActivationDistance then
						n += 1
						if fireproximityprompt then pcall(fireproximityprompt, p)
						else pcall(function() p:InputHoldBegin(); p:InputHoldEnd() end) end
					end
				end
			end
		end
		return n
	end

	-- markers: one tag per thing, reused
	local gui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 980 })
	root:add(gui)
	local tags = {}
	local function tag(o)
		local t = tags[o]
		if t then return t end
		local bb = Instance.new("BillboardGui")
		bb.AlwaysOnTop, bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance = true, UDim2.fromOffset(200, 34), Vector3.new(0, 3, 0), 1e5
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency, l.Font, l.TextSize = UDim2.fromScale(1, 1), 1, Enum.Font.GothamMedium, 13
		l.TextStrokeTransparency, l.RichText = 0.35, true
		l.Parent = bb
		bb.Parent = gui
		t = { bb = bb, l = l }
		tags[o] = t
		return t
	end
	local COLOURS = { crate = Color3.fromRGB(255, 205, 60), lost = Color3.fromRGB(255, 90, 90), wisp = Color3.fromRGB(140, 220, 255) }
	E.drawMarks = function()
		local seen = {}
		local rootPart = E.root()
		local function mark(o, kind, name)
			local p = partOf(o)
			if not p then return end
			seen[o] = true
			local t = tag(o)
			t.bb.Adornee = p
			t.bb.Enabled = true
			t.l.TextColor3 = COLOURS[kind]
			local d = rootPart and math.floor((p.Position - rootPart.Position).Magnitude) or 0
			t.l.Text = ("<b>%s</b>  %d"):format(name, d)
		end
		if GS.markers then
			if GS.markCrates then for _, c in ipairs(E.crates()) do mark(c, "crate", c:GetAttribute("LuckyBlock") and "Lucky Block" or "Crate") end end
			if GS.markLost then for _, o in ipairs(E.lost()) do mark(o, "lost", o.Name) end end
			if GS.markWisps then for _, o in ipairs(E.wisps()) do mark(o, "wisp", "Wisp") end end
		end
		for o, t in pairs(tags) do
			if not seen[o] then t.bb:Destroy(); tags[o] = nil end
		end
	end
	-- the nearest lost item, so the button can take you there
	GF.goLost = function() GF.queue(function()
		local rootPart, ch = E.root()
		if not rootPart then return end
		local best, bestD, item
		for _, o in ipairs(E.lost()) do
			local p = partOf(o)
			local d = p and (p.Position - rootPart.Position).Magnitude
			if d and (not bestD or d < bestD) then best, bestD, item = p, d, o end
		end
		GF.lostText = best and ("went to " .. item.Name) or "no lost items in this world"
		if best then ch:PivotTo(CFrame.new(best.Position + Vector3.new(0, 4, 0))) end
	end) end
	GF.lostText = "-"
	GF.lostLine = function() return tostring(#E.lost()) end

	local acc = 0
	root:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		local now = os.clock()
		if GS.crates then pcall(E.collect, now) end
		if GS.autoPickup then pcall(E.pickup) end
		pcall(E.drawMarks)
	end))
end

------------------------------------------------------------------------------------------------ upgrade tree
-- Libraries.Upgrades: id -> { Title, Costs = { { currency, amount } per level }, Dependency = { id, level } }.
-- Your level of each is Data "Upgrades"[id]. The game's own button buys one level with Upgrades(id).
do
	GS.autoUpg, GS.upgMoney, GS.upgRein, GS.upgCosmite, GS.upgOther = false, true, true, false, false
	GF.upgText = "-"
	local function allowed(currency)
		if currency == "Money" then return GS.upgMoney and not (E.inRun and E.inRun()) end      -- a run needs every cent for its base
		if currency == "Reincarnites" then return GS.upgRein end
		if currency == "Cosmite" then return GS.upgCosmite end
		return GS.upgOther
	end
	local function level(id) return math.floor(E.count(E.getU("Upgrades", id))) end
	-- every upgrade with a level left: its next price, and whether you could buy it now
	E.upgrades = function()
		local ok, map = pcall(function() return E.Upgrades.GetMap() end)
		local out = {}
		if not ok or type(map) ~= "table" then return out end
		for id, u in pairs(map) do
			if type(u) == "table" and type(u.Costs) == "table" then
				local lvl = level(id)
				local nextCost = u.Costs[lvl + 1]
				if type(nextCost) == "table" then
					local dep = u.Dependency
					local open = type(dep) ~= "table" or level(dep[1]) >= (tonumber(dep[2]) or 1)
					local cur, amount = nextCost[1], nextCost[2]
					out[#out + 1] = { id = id, title = (tostring(u.Title or id):gsub("\n", " ")), currency = cur, amount = amount, open = open,
						afford = open and E.affords(cur, amount), allowed = allowed(cur), level = lvl, max = #u.Costs }
				end
			end
		end
		table.sort(out, function(a, b) return (E.lg(a.amount) or 0) < (E.lg(b.amount) or 0) end)
		return out
	end
	local lastBuy = -100
	-- Money upgrades only take up to a tenth of your money while you're saving for a reincarnation
	E.buyUpgrade = function()
		for _, u in ipairs(E.upgrades()) do
			local cheap = E.manual or u.currency ~= "Money" or not GS.autoRein or (E.lg(u.amount) or 0) <= (E.lg(E.money()) or 0) - 1
			if u.afford and u.allowed and cheap and (E.manual or E.ready("Upgrades", u.id)) then
				lastBuy = os.clock()
				local ok, why = E.request("Upgrades", u.id)
				if why ~= "waiting" then GF.upgText = (ok and "bought " or "refused: ") .. u.title .. " " .. (u.level + 1) end
				return ok
			end
		end
		return false
	end
	table.insert(E.ticks, function(now)
		if not (GS.autoUpg and E.Upgrades and E.base()) or now - lastBuy < 0.5 then return end
		for _ = 1, 5 do if not E.buyUpgrade() then break end; task.wait(0.1) end
	end)
	GF.buyUpgradesNow = function() GF.queue(function()
		local n = 0
		while n < 60 and E.buyUpgrade() do n += 1; task.wait(0.4) end
		GF.upgText = n == 0 and "nothing you can afford with the currencies allowed" or ("bought %d levels"):format(n)
	end) end
	GF.upgLine = function()
		local can, left = 0, 0
		for _, u in ipairs(E.upgrades()) do
			left += 1
			if u.afford and u.allowed then can += 1 end
		end
		return ("%d affordable  ·  %d left"):format(can, left)
	end
	GF.nextUpgLine = function()
		for _, u in ipairs(E.upgrades()) do
			if u.open and u.allowed and not u.afford then return u.title .. "  ·  " .. E.short(u.amount) .. " " .. tostring(u.currency) end
		end
		return "-"
	end
end

------------------------------------------------------------------------------------------------ shop
-- Items.GetItemMap(): id -> { Name, Tier, Cost (WingPoint) }. Tiers 1-4 are the money shop (droppers, furnaces,
-- upgraders, free machines), 5 the Cosmite shop. BuyItems({ [id] = count }) is what the game's Copy button sends.
do
	GF.SHOP = { "Droppers", "Furnaces", "Upgraders", "Machines", "Cosmite Shop" }
	GS.shopTier, GS.buyQty, GS.buyName = "Droppers", 1, ""
	GF.shopText = "-"
	local function tierOf(name) return table.find(GF.SHOP, name) or 1 end
	local function currencyOf(tier)
		local t = E.Tiers and E.Tiers[tier]
		return type(t) == "table" and t.Shop or "Money"
	end
	E.shopItems = function(tier)
		local ok, map = pcall(function() return E.Items.GetItemMap() end)
		local out = {}
		if not ok or type(map) ~= "table" then return out end
		for id, it in pairs(map) do
			if type(it) == "table" and it.Tier == tier and it.Cost ~= nil and E.lg(it.Cost) then
				out[#out + 1] = { id = tostring(id), name = tostring(it.Name or id), cost = it.Cost }
			end
		end
		table.sort(out, function(a, b) return E.lg(a.cost) < E.lg(b.cost) end)
		return out
	end
	E.best = function(tier, qty)
		local best
		for _, it in ipairs(E.shopItems(tier)) do
			if E.affords(currencyOf(tier), it.cost, qty) then best = it end
		end
		return best
	end
	E.find = function(text)
		text = string.lower((tostring(text):gsub("^%s+", ""):gsub("%s+$", "")))
		if text == "" then return nil end
		local part
		for tier = 1, #GF.SHOP do
			for _, it in ipairs(E.shopItems(tier)) do
				local n = string.lower(it.name)
				if n == text then it.tier = tier; return it end
				if not part and string.find(n, text, 1, true) then it.tier = tier; part = it end
			end
		end
		return part
	end
	E.buy = function(it, qty, tier)
		qty = math.max(math.floor(qty), 1)
		if not E.affords(currencyOf(tier), it.cost, qty) then GF.shopText = "not enough " .. currencyOf(tier) .. " for " .. qty .. " " .. it.name return false end
		local ok = E.request("BuyItems", { [it.id] = qty })
		GF.shopText = (ok and ("bought %d %s") or ("the shop refused %d %s")):format(qty, it.name)
		return ok
	end
	GF.buyBest = function() GF.queue(function()
		local tier = tierOf(GS.shopTier)
		local it = E.best(tier, GS.buyQty)
		if not it then GF.shopText = "nothing in " .. GS.shopTier .. " you can afford " .. math.floor(GS.buyQty) .. " of" return end
		E.buy(it, GS.buyQty, tier)
	end) end
	GF.buyNamed = function() GF.queue(function()
		local it = E.find(GS.buyName)
		if not it then GF.shopText = "no shop item called that" return end
		E.buy(it, GS.buyQty, it.tier)
	end) end
	GF.bestLine = function()
		local tier = tierOf(GS.shopTier)
		local it = E.best(tier, GS.buyQty)
		return it and (it.name .. "  ·  " .. E.short(it.cost)) or "none affordable"
	end
	GF.matchLine = function()
		local it = E.find(GS.buyName)
		if not it then return GS.buyName == "" and "type a name" or "no match" end
		return ("%s  ·  %s  ·  own %d"):format(it.name, E.short(it.cost), E.owned(it.id))
	end
	GF.walletLine = function(currency)
		return function()
			local c = E.Currencies and E.Currencies[currency]
			return (type(c) == "table" and type(c.Prefix) == "string" and c.Prefix or "") .. E.short(E.wallet(currency))
		end
	end
	-- every currency in the game's Currencies library, Money first, so a new one shows up by itself
	GF.currencies = function()
		local list = {}
		for name, c in pairs(E.Currencies or {}) do if type(name) == "string" and type(c) == "table" then list[#list + 1] = name end end
		if #list == 0 then return { "Money", "Cosmite", "Reincarnites", "Rocoin", "Ice Chips", "Candy", "Lucky Clover" } end
		table.sort(list, function(a, b) if (a == "Money") ~= (b == "Money") then return a == "Money" end return a < b end)
		return list
	end
end

------------------------------------------------------------------------------------------------ box shop
-- Boxes.GetBoxMap(): box -> { Cost }; PurchaseBox(box) buys one with Cosmite, like the box menu's button.
do
	GS.boxPick, GS.boxQty = "", 1
	GF.boxShopText = "-"
	GF.BOXES = {}
	pcall(function()
		for name, b in pairs(E.Boxes.GetBoxMap()) do
			if type(b) == "table" and b.Cost then GF.BOXES[#GF.BOXES + 1] = tostring(name) end
		end
		table.sort(GF.BOXES)
	end)
	if GS.boxPick == "" then GS.boxPick = GF.BOXES[1] or "" end
	GF.buyBoxes = function() GF.queue(function()
		if GS.boxPick == "" then GF.boxShopText = "no box picked" return end
		local n = 0
		for _ = 1, math.max(math.floor(GS.boxQty), 1) do
			if not E.request("PurchaseBox", GS.boxPick) then break end
			n += 1
			task.wait(0.3)
		end
		GF.boxShopText = n == 0 and "the shop refused (not enough Cosmite?)" or ("bought %d %s"):format(n, GS.boxPick)
	end) end
	-- keep buying the picked box while more Cosmite than the reserve is left
	local lastBox = -100
	table.insert(E.ticks, function(now)
		if not GS.autoBuyBox or GS.boxPick == "" or now - lastBox < 1 or not E.ready("PurchaseBox", GS.boxPick) then return end
		local ok, b = pcall(function() return E.Boxes.GetBoxMap()[GS.boxPick] end)
		local cost = ok and type(b) == "table" and b.Cost and E.count(b.Cost)
		if not cost or E.count(E.wallet("Cosmite")) - cost < GS.cosmiteKeep then return end
		lastBox = now
		GF.boxShopText = (E.request("PurchaseBox", GS.boxPick) and "bought " or "the shop refused ") .. GS.boxPick
	end)
	GF.boxCostLine = function()
		local ok, b = pcall(function() return E.Boxes.GetBoxMap()[GS.boxPick] end)
		return ok and type(b) == "table" and b.Cost and (E.short(b.Cost) .. " Cosmite") or "-"
	end
end

------------------------------------------------------------------------------------------------ crafting, salvage
-- Libraries.Recipes: item -> { Recipe = { { item, how many } } }. Craft(item, count) is the craft button.
-- SalvageAll() is the game's salvage-everything: one of each and anything placed is kept.
do
	GS.autoCraft, GS.craftNewOnly, GS.craftKeep, GS.salvageArmed, GS.autoSalvage = false, true, true, false, false
	GF.craftText, GF.salvageText = "-", "-"
	-- Crafts you want, in the order you picked them: "id:how many you'll have then, ..." (kept as text, so it's saved with the rest)
	GS.craftWant, GS.craftRare = "", 500
	GF.wantText = "-"
	E.wanted = function()
		local out = {}
		for id, n in string.gmatch(GS.craftWant, "([^:,]+):(%d+)") do out[#out + 1] = { id = id, target = tonumber(n) } end
		return out
	end
	local function setWanted(list)
		local t = {}
		for i, w in ipairs(list) do t[i] = ("%s:%d"):format(w.id, w.target) end
		GS.craftWant = table.concat(t, ",")
		if GF.markDirty then GF.markDirty() end
	end
	E.toggleWanted = function(id)
		local list = E.wanted()
		for i, w in ipairs(list) do if w.id == id then table.remove(list, i) setWanted(list) return false end end
		list[#list + 1] = { id = id, target = E.owned(id) + 1 }        -- one more than there is now
		setWanted(list)
		return true
	end
	local function recipeOf(id)
		local r = E.Recipes and (E.Recipes[id] or E.Recipes[tonumber(id)])
		return type(r) == "table" and type(r.Recipe) == "table" and #r.Recipe > 0 and r.Recipe or nil
	end
	-- What the wanted crafts take, the first one first: what's set aside for them (held), what's missing and for whom (lack), and what can
	-- be crafted towards them in order, the parts before what they go into (todo).
	E.craftPlan = function()
		local plan = { held = {}, lack = {}, todo = {}, goals = {} }
		local stock = {}
		local function get(id, n, goal, path, depth)
			if stock[id] == nil then stock[id] = E.owned(id) end
			if depth > 0 then
				local use = math.min(stock[id], n)
				stock[id] -= use
				plan.held[id] = (plan.held[id] or 0) + use
				n -= use
			end
			if n <= 0 then return true end
			local r = recipeOf(id)
			if not r or path[id] or depth > 8 then
				local l = plan.lack[id]
				if not l then l = { n = 0, goal = goal.id, rank = goal.rank } plan.lack[id] = l end
				l.n += n
				goal.lack[#goal.lack + 1] = { id = id, n = n }
				return false
			end
			path[id] = true
			local whole = true
			for _, need in ipairs(r) do
				if not get(tostring(need[1]), math.max(tonumber(need[2]) or 1, 1) * n, goal, path, depth + 1) then whole = false end
			end
			path[id] = nil
			if whole then plan.todo[#plan.todo + 1] = { id = id, goal = goal.id } end
			return whole
		end
		for i, w in ipairs(E.wanted()) do
			if E.owned(w.id) < w.target then
				local goal = { id = w.id, rank = i, lack = {} }
				plan.goals[#plan.goals + 1] = goal
				get(w.id, 1, goal, {}, 0)
			end
		end
		return plan
	end
	E.craftable = function()
		local out = {}
		local held = E.craftPlan().held                         -- what a wanted craft needs isn't there for the others
		for id, r in pairs(E.Recipes or {}) do
			if type(r) == "table" and type(r.Recipe) == "table" and #r.Recipe > 0 then
				local n = math.huge
				for _, need in ipairs(r.Recipe) do
					local want = tonumber(need[2]) or 1
					n = math.min(n, math.floor((E.owned(tostring(need[1])) - math.max(GS.craftKeep and 1 or 0, held[tostring(need[1])] or 0)) / math.max(want, 1)))
				end
				if n >= 1 and n < math.huge and (not GS.craftNewOnly or E.owned(tostring(id)) == 0) then
					out[#out + 1] = { id = tostring(id), n = n }
				end
			end
		end
		table.sort(out, function(a, b) return a.id < b.id end)
		return out
	end
	local function name(id)
		local ok, map = pcall(function() return E.Items.GetItemMap() end)
		return ok and type(map) == "table" and map[id] and tostring(map[id].Name) or id
	end
	local lastCraft, lastBuy = -100, -100
	-- one step towards the wanted crafts: true when something was done
	local function wantedStep()
		local plan = E.craftPlan()
		local list, done = E.wanted(), nil
		for i = #list, 1, -1 do if E.owned(list[i].id) >= list[i].target then done = list[i].id table.remove(list, i) end end
		if done then setWanted(list) GF.wantText = "got " .. name(done) end
		for _, x in ipairs(plan.todo) do
			local r, now = recipeOf(x.id), true
			for _, need in ipairs(r) do if E.owned(tostring(need[1])) < math.max(tonumber(need[2]) or 1, 1) then now = false end end
			if now and (E.manual or E.ready("Craft", x.id)) then
				lastCraft = os.clock()
				local ok = E.request("Craft", x.id, 1)
				GF.craftText = (ok and "crafted " or "couldn't craft ") .. name(x.id) .. (x.goal ~= x.id and " for " .. name(x.goal) or "")
				return ok and true or false
			end
		end
		-- parts the money shop sells are bought, as long as they cost next to nothing
		if os.clock() - lastBuy > 5 then
			local map = E.Items.GetItemMap()
			for id, l in pairs(plan.lack) do
				local it = map[id] or map[tonumber(id)]
				local tier = it and E.Tiers and E.Tiers[it.Tier]
				if it and it.Cost ~= nil and type(tier) == "table" and tier.Shop == "Money" and E.affords("Money", it.Cost, l.n * 20) and (E.manual or E.ready("BuyItems")) then
					lastBuy = os.clock()
					if E.request("BuyItems", { [id] = l.n }) then GF.craftText = ("bought %d %s for %s"):format(l.n, name(id), name(l.goal)) return true end
				end
			end
		end
		return false
	end
	GF.wantLine = function()
		local goals = E.craftPlan().goals
		if #goals == 0 then return GS.craftWant == "" and "pick something from the list" or GF.wantText end
		local out = {}
		for i = 1, math.min(#goals, 3) do
			local t = {}
			for k = 1, math.min(#goals[i].lack, 4) do t[k] = ("%d %s"):format(goals[i].lack[k].n, name(goals[i].lack[k].id)) end
			if #goals[i].lack > 4 then t[#t + 1] = ("%d more"):format(#goals[i].lack - 4) end
			out[i] = name(goals[i].id) .. ": " .. (#t > 0 and "needs " .. table.concat(t, ", ") or "ready to craft")
		end
		if #goals > 3 then out[#out + 1] = ("and %d more"):format(#goals - 3) end
		return table.concat(out, "\n")
	end
	GF.clearWanted = function() setWanted({}) GF.wantText = "-" end
	-- everything that can be crafted, for the list in the window: { id, name, at = place among the wanted, have, of }
	GF.craftList = function()
		local map, place, out = E.Items.GetItemMap(), {}, {}
		for i, w in ipairs(E.wanted()) do place[w.id] = i end
		for id in pairs(E.Recipes or {}) do
			id = tostring(id)
			local r, it = recipeOf(id), map[id] or map[tonumber(id)]
			if r and it then
				local have, of = 0, 0
				for _, need in ipairs(r) do
					local want = math.max(tonumber(need[2]) or 1, 1)
					have += math.min(E.owned(tostring(need[1])), want)
					of += want
				end
				out[#out + 1] = { id = id, name = tostring(it.Name or id), at = place[id], have = have, of = of, own = E.owned(id) }
			end
		end
		table.sort(out, function(a, b)
			if (a.at or 1e9) ~= (b.at or 1e9) then return (a.at or 1e9) < (b.at or 1e9) end
			local x, y = a.have / math.max(a.of, 1), b.have / math.max(b.of, 1)
			if x ~= y then return x > y end
			return a.name < b.name
		end)
		return out
	end
	E.craftOne = function()
		if wantedStep() then return true end
		local c
		for _, x in ipairs(E.craftable()) do if E.manual or E.ready("Craft", x.id) then c = x; break end end
		if not c then return false end
		lastCraft = os.clock()
		local ok = E.request("Craft", c.id, 1)
		GF.craftText = (ok and "crafted " or "couldn't craft ") .. name(c.id)
		return ok
	end
	table.insert(E.ticks, function(now)
		if GS.autoCraft and E.Recipes and E.base() and now - lastCraft > 1 then E.craftOne() end
	end)
	local lastSalvage = -100
	table.insert(E.ticks, function(now)
		if not GS.autoSalvage or now - lastSalvage < 120 then return end
		if #E.craftPlan().goals > 0 then GF.salvageText = "paused: your wanted crafts may need those spares" return end
		lastSalvage = now
		GF.salvageText = E.request("SalvageAll") and "salvaged your spares" or "nothing to salvage"
	end)
	GF.craftNow = function() GF.queue(function()
		local n = 0
		while n < 50 and E.craftOne() do n += 1; task.wait(0.5) end
		GF.craftText = n == 0 and "nothing to craft" or ("crafted %d"):format(n)
	end) end
	GF.craftLine = function() return tostring(#E.craftable()) end
	GF.salvageAll = function() GF.queue(function()
		if not GS.salvageArmed then GF.salvageText = "switch on Allow Salvage first" return end
		GS.salvageArmed = false
		if TOGGLES.salvageArmed then TOGGLES.salvageArmed.set(false) end
		local ok = E.request("SalvageAll")
		GF.salvageText = ok and "salvaged" or "nothing salvaged"
	end) end
end

------------------------------------------------------------------------------------------------ milestones
-- Libraries.Milestones: id -> { Name, Feats = { { Requirements = { { data group, key, target } } } } }. Your level
-- is Data "Milestones"[id]; the next feat can be claimed once every requirement is met (the Milestones menu's check).
do
	GS.autoMile = false
	GF.mileText = "-"
	local function met(v, target)
		local a, b = E.lg(v), E.lg(target)
		if a and b then return a >= b - 1e-9 end
		return v == target
	end
	E.claimable = function()
		local out = {}
		for id, m in pairs(E.Milestones or {}) do
			if type(m) == "table" and type(m.Feats) == "table" then
				local lvl = math.floor(E.count(E.getU("Milestones", id)))
				local feat = m.Feats[lvl + 1]
				if type(feat) == "table" and type(feat.Requirements) == "table" and #feat.Requirements > 0 then
					local ok = true
					for _, r in ipairs(feat.Requirements) do
						if not met(E.getU(r[1], r[2]), r[3]) then ok = false; break end
					end
					if ok then out[#out + 1] = { id = tostring(id), name = tostring(m.Name or id), level = lvl + 1 } end
				end
			end
		end
		table.sort(out, function(a, b) return a.id < b.id end)
		return out
	end
	local cool, lastTry = {}, -100
	E.claimMilestone = function(now)
		for _, c in ipairs(E.claimable()) do
			if not cool[c.id] or now - cool[c.id] > 60 then
				lastTry = now
				local ok = E.request("ClaimMilestoneStep", c.id)
				if ok then cool[c.id] = nil else cool[c.id] = now end
				GF.mileText = (ok and "claimed " or "refused ") .. c.name .. " " .. c.level
				return ok
			end
		end
		return false
	end
	table.insert(E.ticks, function(now)
		if GS.autoMile and E.Milestones and now - lastTry > 1 then E.claimMilestone(now) end
	end)
	GF.claimMilesNow = function() GF.queue(function()
		local n = 0
		while n < 40 and E.claimMilestone(os.clock()) do n += 1; task.wait(0.5) end
		GF.mileText = n == 0 and "nothing ready" or ("claimed %d"):format(n)
	end) end
	GF.mileLine = function() return tostring(#E.claimable()) end
end

------------------------------------------------------------------------------------------------ Christmas: storm gifts, notebook, portal
do
	GS.stormGifts, GS.autoHandIn, GS.autoLost, GS.autoExtras = false, false, false, false
	GF.eventText = "-"
	E.stormGifts = function()
		local f = Workspace:FindFirstChild("GiftStorm")
		return f and f:GetChildren() or {}
	end
	-- Storm gifts. The server announces each one ("Drop", id, where it lands). Babel first asks for it by id from where
	-- you are, once it has landed; if the server wants you closer, it visits the gifts instead (the game opens one by
	-- itself within 7 studs), all in one trip, then puts you back.
	local remote, firstSeen, visited = nil, setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	GF.stormCount = 0
	local function onStorm(kind, id)
		if kind ~= "Drop" or type(id) ~= "string" or not GS.stormGifts or remote == false then return end
		task.delay(4.5, function()
			if remote == false or not GS.stormGifts then return end
			local ok, r = pcall(E.Net.invoke, "OpenStormGift", id)
			if ok and type(r) == "table" then
				remote = true
				GF.stormCount += 1
				GF.eventText = ("%d storm gifts opened from afar"):format(GF.stormCount)
			elseif ok and r ~= "Gone" and remote == nil then
				remote = false                                    -- too far: visit them
			end
		end)
	end
	root:add(function() pcall(E.Net.unlisten, "GiftStorm", onStorm) end)
	local function landed(now)
		local out = {}
		for _, g in ipairs(E.stormGifts()) do
			firstSeen[g] = firstSeen[g] or now
			if now - firstSeen[g] > 4.2 and not (visited[g] and now - visited[g] < 6) then out[#out + 1] = g end
		end
		return out
	end
	E.stormStep = function(now)
		if E.Net.ok then E.Net.listen("GiftStorm", onStorm) end
		local list = landed(now)
		if remote == true or #list == 0 or (remote == nil and now - firstSeen[list[1]] < 7) then return end
		E.trip("storm gifts", function(_, ch)
			local until_ = os.clock() + 60
			while list[1] and os.clock() < until_ and GS.stormGifts do
				for _, g in ipairs(list) do
					local p = g.Parent and E.partOf(g)
					if p then
						visited[g] = os.clock()
						GF.eventText = "opening storm gifts"
						ch:PivotTo(CFrame.new(p.Position + Vector3.new(0, 2, 0)))
						local t0 = os.clock()
						while g.Parent and os.clock() - t0 < 0.9 do task.wait() end
						if not g.Parent or (p.Parent and p.Transparency >= 1) then GF.stormCount += 1 end
					end
				end
				task.wait(0.3)
				list = landed(os.clock())
			end
			GF.eventText = ("storm gifts done (%d so far), back where you were"):format(GF.stormCount)
		end)
	end

	-- lost presents: visit each one whose Pick Up prompt is on, pick it up, come back
	local lostTry = setmetatable({}, { __mode = "k" })
	E.lostStep = function(now)
		local todo = {}
		for _, item in ipairs(E.lost()) do
			if not (lostTry[item] and now - lostTry[item] < 60) then
				for _, p in ipairs(item:GetDescendants()) do
					if p:IsA("ProximityPrompt") and p.Name == "NotebookPrompt" and p.Enabled then todo[#todo + 1] = { item, p }; break end
				end
			end
		end
		if #todo == 0 then return end
		E.trip("lost presents", function(_, ch)
			for _, t in ipairs(todo) do
				local part = E.partOf(t[1])
				lostTry[t[1]] = os.clock()
				if part then
					ch:PivotTo(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
					task.wait(0.6)
					E.pickup()
					task.wait(0.8)
					GF.lostText = "picked up " .. t[1].Name
				end
			end
		end)
	end

	local lastHandIn, lastLost, lastExtras = -100, -100, -1e4
	table.insert(E.ticks, function(now)
		if GS.stormGifts then E.stormStep(now) end
		if GS.autoLost and now - lastLost > 5 then lastLost = now; E.lostStep(now) end
		if GS.autoHandIn and now - lastHandIn > 15 and bit32.band(tonumber(E.getU("Winter", "NotebookFound")) or 0, bit32.bnot(tonumber(E.getU("Winter", "NotebookGiven")) or 0)) ~= 0 then
			lastHandIn = now
			local r = E.request("NotebookHandIn")
			if type(r) == "table" and tonumber(r.Given) and r.Given ~= 0 then GF.lostText = "handed in found presents" end
		end
		-- one-time rewards: asked for soon after loading, then every half hour (the server checks each)
		if GS.autoExtras and now - lastExtras > 1800 then
			lastExtras = now
			local got = {}
			for _, x in ipairs({ { "RedeemCommunity", "group" }, { "ClaimPlus", "Plus" }, { "ClaimReferral", "referral" }, { "WinterCollectionClaim", "collection trophy" } }) do
				if E.request(x[1]) then got[#got + 1] = x[2] end
			end
			if #got > 0 then GF.claimText = "claimed: " .. table.concat(got, ", ") end
		end
	end)
	GF.claimTrophy = function() GF.queue(function()
		local ok = E.request("WinterCollectionClaim")
		GF.eventText = ok and "collection trophy claimed" or "trophy not ready"
	end) end
	GF.handInNow = function() GF.queue(function()
		local r = E.request("NotebookHandIn")
		GF.lostText = type(r) == "table" and tonumber(r.Given) and r.Given ~= 0 and "handed in" or "nothing to hand in"
	end) end
	GF.portal = function(enter) return function() GF.queue(function()
		local safe, why = E.safeToCall()
		if not safe then GF.eventText = "requests off: " .. why return end
		E.Net.send("WinterPortal", enter and "Enter" or "Leave")      -- what the game's portal buttons send
		GF.eventText = enter and "going to the Christmas world" or "going back"
	end) end end
	GF.stormLine = function() return tostring(#E.stormGifts()) end
end

------------------------------------------------------------------------------------------------ ice fishing
-- How the game fishes (Christmas World, Fishing.lua + Libraries.IceFishing):
--   hold a rod (tag FishingRod) within 24 studs of the ice hole; WinterFish("Cast", spot) -> the bobber's position;
--   the server sends WinterFishing "Bite"; WinterFish("Hook") within 3 s -> { Id, Seed, Start };
--   IceFishing.Schedule(tier fight, Seed) gives every note's time after Start; WinterFishing:Send("Press", t) for
--   each note (t = server time since Start); the server answers "Graded" per note and "Result" at the end.
-- Babel plays it: it presses each note at its real moment, never early and never with a made-up time.
-- The game's tackle shop asks WinterFish("Sell", "All"), ("Upgrade", id) and ("Rod", n) the same way.
do
	local CollectionService = ref(game:GetService("CollectionService"))
	GS.autoFish, GS.fishGo, GS.fishSell, GS.fishUpg, GS.fishRod = false, true, true, false, false
	GF.fishText, GF.fishStats = "-", { casts = 0, caught = 0, crit = 0, basic = 0, miss = 0 }
	local IceFishing
	pcall(function() IceFishing = require(ReplicatedStorage.Libraries.IceFishing) end)
	E.IceFishing = IceFishing

	-- What the server says during a catch comes on the WinterFishing channel. Babel's handler joins the game's own
	-- handlers for it (nothing of the game's is replaced). The channel exists once the game's fishing script has
	-- started, in the fishing area, and the game re-making it drops Babel's handler, so it's re-added before every cast.
	local heard = { bite = false, result = nil, graded = 0 }
	local function onFish(kind, a, b)
		if kind == "Bite" then heard.bite = true
		elseif kind == "Away" then heard.bite = false; if a == true then heard.result = false end
		elseif kind == "Graded" then
			heard.graded += 1
			local s = GF.fishStats
			if b == "Critical" then s.crit += 1 elseif b == "Basic" then s.basic += 1 else s.miss += 1 end
		elseif kind == "Result" and type(a) == "table" then heard.result = a end
	end
	E.fishNet = function() return E.Net.ok and E.Net.has("WinterFishing") end
	local function listen() return E.Net.ok and E.Net.listen("WinterFishing", onFish) end
	root:add(function() pcall(E.Net.unlisten, "WinterFishing", onFish) end)

	local function water()
		local w = Workspace:FindFirstChild("Christmas World")
		w = w and w:FindFirstChild("Ice Fishing")
		w = w and w:FindFirstChild("Water")
		return w and w:IsA("BasePart") and w or nil
	end
	-- The ice hole ("Christmas World" > "Ice Fishing") only exists on your side once you're in the fishing area. The
	-- game gets you there through the Fishing Portal, whose trigger sends WinterPortal "Fish".
	local portalTry = -100
	E.enterFishing = function()
		if os.clock() - portalTry < 20 then return "waiting for the fishing area to load" end
		portalTry = os.clock()
		local xmas = Workspace:FindFirstChild("Christmas World")
		local portal = xmas and xmas:FindFirstChild("Fishing Portal")
		local trig = portal and portal:FindFirstChild("FishingTrigger")
		local _, ch = E.root()
		if trig and trig:IsA("BasePart") and ch then ch:PivotTo(CFrame.new(trig.Position + Vector3.new(0, 3, 0))) end
		local safe, why = E.safeToCall()
		if not safe then return "requests off: " .. why end
		E.Net.send("WinterPortal", "Fish")
		return "going through the fishing portal"
	end
	E.rod = function()
		local ch = LocalPlayer.Character
		for _, t in ipairs(CollectionService:GetTagged(IceFishing and IceFishing.RodTag or "FishingRod")) do
			local p = t.Parent
			if t:IsA("Tool") and p and (p == ch or (p:IsA("Backpack") and p.Parent == LocalPlayer)) then return t end
		end
		return nil
	end
	local function ask(kind, arg) return E.request("WinterFish", kind, arg) end
	-- Auto Fish steps aside: while Santa's sack is full (so the appraisal, yours or Babel's, isn't made in the middle
	-- of a fishing session), and while you're walking around (it only takes you to the hole after 15 s standing still)
	local lastMoved = -100
	root:add(RunService.Heartbeat:Connect(function()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.1 then lastMoved = os.clock() end
	end))
	E.sackFull = function()
		local Wl = E.Winter
		if not (Wl and Wl.Quota) then return false end
		local ok, _, q = pcall(Wl.Quota, tonumber(E.getU("Winter", "Niceness")) or 0)
		return ok and type(q) == "table" and q.Goal > 0 and (tonumber(E.getU("Winter", "Gifts")) or 0) >= q.Goal
	end
	local function send(...) return E.Net.send("WinterFishing", ...) end

	-- Bait (tackle shop > Bait). Rare, Epic, Legendary and Mythic fish can be turned into bait of their tier: 5, 3, 1 and 1
	-- fish for 2x, 5x, 20x and 100x luck on one bite. WinterFish("BaitAll", bait) makes all it can, ("BaitOn", bait) puts
	-- one kind on the hook. Fish only become bait once Ice Chips have nothing left to buy; until then they're sold.
	GS.autoBait, GF.baitMade = true, 0
	local function level(id) return math.floor(E.count(E.getU("Winter", "FishUp" .. id))) end
	local function counts(key) return IceFishing.Counts(E.getU("Winter", key)) end
	local function bestRod()
		local owned = math.max(math.floor(E.count(E.getU("Winter", "FishRods"))), 1)
		for i = #IceFishing.Rods, 1, -1 do if IceFishing.Owns(owned, i) then return i end end
		return 1
	end
	-- how many things are left to buy with Ice Chips (upgrade levels, plus the best rod)
	E.fishLeft = function()
		local n = bestRod() < #IceFishing.Rods and 1 or 0
		for _, u in ipairs(IceFishing.Upgrades) do n += math.max(u.Max - level(u.Id), 0) end
		return n
	end
	-- after a catch: sell, or keep what makes bait and sell the rest
	local refusedAt = {}
	E.fishStock = function()
		if not (GS.autoBait and E.fishLeft() == 0) then
			if GS.fishSell then ask("Sell", "All") end
			return
		end
		local held, baitTier = counts("FishHeld"), {}
		for _, b in ipairs(IceFishing.Baits) do baitTier[b.Tier] = true end
		if GS.fishSell then
			for id in pairs(held) do
				local c = IceFishing.ById[id]
				local keeps = c and baitTier[c.Tier] and not IceFishing.Opens[id]
				if c and not keeps and os.clock() - (refusedAt[id] or -100) > 60 and not ask("Sell", id) then refusedAt[id] = os.clock() end
			end
		end
		for _, b in ipairs(IceFishing.Baits) do
			local can = math.floor(IceFishing.BaitHave(b, held) / b.Need)
			if can >= 1 and ask("BaitAll", b.Id) then GF.baitMade += can end
		end
	end
	-- before a cast: the strongest bait you hold goes on the hook (each bite uses one)
	E.fishBait = function()
		if not GS.autoBait then return end
		local have, best = counts("FishBait"), nil
		for _, b in ipairs(IceFishing.Baits) do
			if (have[b.Id] or 0) > 0 and (not best or b.Luck > best.Luck) then best = b end
		end
		if best and IceFishing.BaitOn(have, E.getU("Winter", "FishBaitOn")) ~= best then ask("BaitOn", best.Id) end
	end
	GF.baitLine = function()
		if not IceFishing then return "-" end
		local have, out = counts("FishBait"), {}
		local on = IceFishing.BaitOn(have, E.getU("Winter", "FishBaitOn"))
		for i = #IceFishing.Baits, 1, -1 do
			local b = IceFishing.Baits[i]
			if (have[b.Id] or 0) > 0 then out[#out + 1] = ("%d %s%s"):format(have[b.Id], b.Tier, on == b and " (on)" or "") end
		end
		return #out > 0 and table.concat(out, ", ") or "none"
	end
	-- every fish you've ever caught (Data Winter.FishCaught: id -> how many), as the tackle shop's Index counts them
	GF.caughtLine = function()
		if not IceFishing then return "-" end
		local c = counts("FishCaught")
		return ("%s  ·  %d of %d kinds"):format(IceFishing.Commas(IceFishing.Total(c)), IceFishing.Unique(c), #IceFishing.Fish)
	end
	GF.caughtList = function()
		if not IceFishing then return "The game's fishing library isn't loaded." end
		local c, list, lines = counts("FishCaught"), table.clone(IceFishing.Fish), {}
		table.sort(list, function(a, b)
			local x, y = IceFishing.Tiers[a.Tier].Order, IceFishing.Tiers[b.Tier].Order
			if x ~= y then return x > y end
			if a.Weight ~= b.Weight then return a.Weight < b.Weight end
			return a.Name < b.Name
		end)
		local tier
		for _, f in ipairs(list) do
			if f.Tier ~= tier then
				tier = f.Tier
				lines[#lines + 1] = (#lines > 0 and "\n" or "") .. ('<font color="#%s"><b>%s</b></font>'):format(IceFishing.Tiers[tier].Color:ToHex(), tier)
			end
			local n = c[f.Id] or 0
			lines[#lines + 1] = ("%s  ·  %s"):format(f.Name, n > 0 and ("<b>%s</b>"):format(IceFishing.Commas(n)) or "not yet")
		end
		return table.concat(lines, "\n")
	end
	GF.baitPlan = function()
		if not IceFishing then return "-" end
		if not GS.autoBait then return "off" end
		local n = E.fishLeft()
		return n > 0 and ("selling: %d upgrades to go"):format(n) or ("making bait (%d made)"):format(GF.baitMade)
	end

	-- one whole catch; returns a word for the status line
	E.fishOnce = function()
		if E.travelling then return "paused: " .. E.travelling end
		if E.tripWanted and os.clock() - E.tripWanted < 5 then return "paused for a trip" end
		if not IceFishing then return "the game's fishing library isn't loaded" end
		if not listen() then return E.Net.ok and "the fishing channel appears once you're in the fishing area" or ("requests off: " .. E.Net.why) end
		local rootPart, ch = E.root()
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if E.sackFull() then return "paused: Santa's sack is full, appraise it first" end
		if not (rootPart and hum) then return "no character" end
		local w, rod = water(), E.rod()
		if not w then
			if not (E.Winter and LocalPlayer:GetAttribute("World") == E.Winter.World) then return "go to the Christmas world first" end
			if not GS.fishGo then return "go through the Fishing Portal (or switch on Go to the Hole)" end
			if os.clock() - lastMoved < 15 then return "paused while you move around" end
			return E.enterFishing()
		end
		if not rod then return "you have no fishing rod (the tackle shop by the hole gives one)" end
		local flat = Vector3.new(rootPart.Position.X - w.Position.X, 0, rootPart.Position.Z - w.Position.Z)
		if flat.Magnitude > IceFishing.Range - 2 then
			if not GS.fishGo then return "stand by the ice hole (or switch on Go to the Hole)" end
			if os.clock() - lastMoved < 15 then return "paused while you move around" end
			local side = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
			local edge = math.min(w.Size.X, w.Size.Z) / 2 + 6
			ch:PivotTo(CFrame.lookAt(w.Position + side * edge + Vector3.new(0, w.Size.Y / 2 + 3, 0), w.Position))
			task.wait(0.5)
		end
		if rod.Parent ~= ch then hum:EquipTool(rod); task.wait(0.4) end
		E.fishBait()
		-- cast at the middle of the hole
		heard.bite, heard.result, heard.graded = false, nil, 0
		local spot = w.CFrame:PointToWorldSpace(IceFishing.Settle(Vector3.zero, w.Size))
		local bobber = ask("Cast", spot)
		if typeof(bobber) ~= "Vector3" then return "the cast was refused" end
		GF.fishStats.casts += 1
		-- wait for a bite (the game waits 4 - 9 s), then hook straight away
		local t0 = os.clock()
		while not heard.bite do
			if not GS.autoFish and not E.fishing then send("Cancel") return "stopped" end
			if os.clock() - t0 > 25 then send("Cancel") return "no bite, cast again" end
			task.wait()
		end
		task.wait(0.12)
		local fight = ask("Hook")
		if type(fight) ~= "table" then return "the hook missed, cast again" end
		local info = IceFishing.ById[fight.Id]
		if not (info and type(fight.Seed) == "number" and type(fight.Start) == "number") then send("Release") return "odd fight, let go" end
		local notes = IceFishing.Schedule(IceFishing.Tiers[info.Tier].Fight, fight.Seed)
		-- press each note when it reaches the mark
		for _, at in ipairs(notes) do
			while Workspace:GetServerTimeNow() - fight.Start < at do
				if heard.result ~= nil then break end
				task.wait()
			end
			if heard.result ~= nil then break end
			send("Press", Workspace:GetServerTimeNow() - fight.Start)
		end
		local t1 = os.clock()
		while heard.result == nil and os.clock() - t1 < 4 do task.wait() end
		local r = heard.result
		if r == nil then send("Release") return "no result, let go" end
		if type(r) == "table" and r.Landed ~= false then GF.fishStats.caught += 1 end
		local name = info.Fish and info.Fish.Name or tostring(fight.Id)
		if E.note then E.note("fish", name, info.Tier, type(r) == "table" and r.Landed ~= false) end
		task.wait(0.3)
		E.fishStock()
		return (type(r) == "table" and r.Landed == false and "it got away: " or "caught ") .. name
	end

	-- the tackle shop: rods and upgrades, paid in Ice Chips
	E.fishShop = function()
		if not IceFishing then return end
		if GS.fishUpg then
			for _, u in ipairs(IceFishing.Upgrades) do
				local cost = IceFishing.Cost(u.Id, level(u.Id))
				if cost and E.affords("Ice Chips", cost) then
					if ask("Upgrade", u.Id) then GF.fishText = "bought " .. u.Name end
					return
				end
			end
		end
		if GS.fishRod then
			-- the best one you can pay for, never one worse than you have
			for i = #IceFishing.Rods, bestRod() + 1, -1 do
				local r = IceFishing.Rods[i]
				if E.affords("Ice Chips", r.Cost) then
					if ask("Rod", i) then GF.fishText = "bought the " .. r.Name end
					return
				end
			end
		end
	end

	local alive = true
	task.spawn(function()
		while alive do
			if GS.autoFish then
				E.catching = not (E.travelling or (E.tripWanted and os.clock() - E.tripWanted < 5)) and water() ~= nil
				local ok, res = pcall(E.fishOnce)
				E.catching = false
				GF.fishText = ok and res or ("fishing error: " .. tostring(res))
				if not ok then elog("fishing failed: " .. tostring(res)) end
				pcall(E.fishShop)
				task.wait(ok and 0.8 or 3)
			else
				task.wait(0.5)
			end
		end
	end)
	root:add(function() alive = false end)
	GF.sellFishNow = function() GF.queue(function()
		local ok = E.request("WinterFish", "Sell", "All")
		GF.fishText = ok and "sold every fish" or "nothing to sell"
	end) end
	GF.fishLine = function()
		local s = GF.fishStats
		return ("%d caught of %d  ·  %d perfect, %d ok, %d missed"):format(s.caught, s.casts, s.crit, s.basic, s.miss)
	end
	GF.rodLine = function()
		if not IceFishing then return "-" end
		local r = IceFishing.Rods[math.floor(E.count(E.getU("Winter", "FishRod")))] or IceFishing.Rods[1]
		return r.Name .. "  ·  " .. E.short(E.wallet("Ice Chips")) .. " Ice Chips"
	end
end

------------------------------------------------------------------------------------------------ choices, reroll, reignition, more claims
-- More of the game's own requests, each with the arguments its own menu sends:
--   ClaimItem(id)          keep one of the cards offered after reincarnating (Data "Choices": id -> ...)
--   RerollItem(id)         spend Reincarnites to turn a held item into a few options (Data "Reroll"), then
--   ClaimRerollItem(id)    keep one, or RerollAgain() for new options; Progression.CalculateRerollCost prices it
--   Reignite(id)           put a reignitable item back into the reincarnation pool for some lives
--   TreeQuestClaim(i)      a Christmas tree ornament (Winter.Tree.Quests); claimed ones are bits of QuestsClaimed
--   WinterPick(id)         keep a gift the workshop appraisal offers (Winter "Offer", "Picks")
--   ClaimMilestone(n)      a gifting milestone, once GameStats.RobuxGifted reaches n
--   RedeemCommunity(), ClaimPlus(), ClaimReferral()   the Rewards menu's group, Plus and referral rewards
-- "Best" is the game's own order (Progression.ProgressionSort: tier, then life needed, then rarity): the last one.
do
	local function gameModule(get)
		local ok, m = pcall(function() return require(get()) end)
		return ok and type(m) == "table" and m or nil
	end
	E.Winter = gameModule(function() return ReplicatedStorage.Libraries.Winter end)
	E.Products = gameModule(function() return ReplicatedStorage.Libraries.Products end)
	local function map()
		local ok, m = pcall(function() return E.Items.GetItemMap() end)
		return ok and type(m) == "table" and m or {}
	end
	E.group = function(name)
		local ok, g = pcall(function() return E.Data:GetGroup(name) end)
		return ok and type(g) == "table" and g or {}
	end
	E.nameOf = function(id)
		local it = map()[id]
		return it and tostring(it.Name or id) or tostring(id)
	end
	-- the ids of a Data group that are real items, best last
	E.itemsIn = function(group)
		local m, out = map(), {}
		for id in pairs(group) do if m[id] then out[#out + 1] = id end end
		pcall(table.sort, out, E.Prog.ProgressionSort)
		return out
	end
	-- an item by its name, whole or part, from `ids` (or every item)
	E.findItem = function(text, ids)
		text = string.lower((tostring(text):gsub("^%s+", ""):gsub("%s+$", "")))
		if text == "" then return nil end
		local m, part = map(), nil
		local function try(id)
			local it = m[id]
			local n = it and string.lower(tostring(it.Name or ""))
			if not n then return nil end
			if n == text then return id end
			if not part and string.find(n, text, 1, true) then part = id end
		end
		if ids then for _, id in ipairs(ids) do local hit = try(id); if hit then return hit end end
		else for id in pairs(m) do local hit = try(id); if hit then return hit end end end
		return part
	end

	-- reincarnation choices
	GS.autoChoice = false
	GF.choiceText = "-"
	local lastChoice = -10
	-- how rare an item is when you reincarnate: 1 in how many. nil if it isn't among what you can get
	local odds, oddsAt = {}, -1e4
	E.oddsOf = function(id)
		if os.clock() - oddsAt > 60 then
			odds, oddsAt = {}, os.clock()
			local ok, pool = pcall(E.Prog.GetItemPool, LocalPlayer, nil, nil, nil, true)
			if ok and type(pool) == "table" and type(pool.ItemRarities) == "table" and pool.Total and pool.Total > 0 then
				for k, w in pairs(pool.ItemRarities) do if w > 0 then odds[tostring(k)] = pool.Total / w end end
			end
		end
		return odds[tostring(id)]
	end
	local function shiny(id)
		local it = map()[id]
		local tier = it and E.Tiers and E.Tiers[it.Tier]
		return it ~= nil and (it.Origin ~= nil or type(tier) == "table" and string.find(tostring(tier.Name), "Shiny") ~= nil)
	end
	-- Which of these to take (`ids`, best last). With Auto Craft on and crafts you want, what they still need comes first; only a
	-- shiny or a really rare one goes before that. Returns it, why, and whether a wanted craft needs it.
	E.bestOf = function(ids)
		local best = ids[#ids]
		if not (best and GS.autoCraft and E.craftPlan and GS.craftWant ~= "") then return best end
		for i = #ids, 1, -1 do if shiny(ids[i]) then return ids[i], "it's shiny" end end
		local rare, how
		for _, id in ipairs(ids) do
			local o = E.oddsOf(id)
			if o and o >= GS.craftRare and (not how or o >= how) then rare, how = id, o end
		end
		if rare then return rare, "1 in " .. E.short(how) end
		local lack, need, rank = E.craftPlan().lack, nil, math.huge
		for _, id in ipairs(ids) do
			local l = lack[tostring(id)]
			if l and l.rank < rank then need, rank = id, l.rank end
		end
		if need then return need, "for " .. E.nameOf(lack[tostring(need)].goal), true end
		return best
	end
	E.claimChoice = function(onlyNeeded)
		local best, why, needed = E.bestOf(E.itemsIn(E.group("Choices")))
		if not best or onlyNeeded and not needed then return false end
		local ok = E.request("ClaimItem", best)
		GF.choiceText = (ok and "kept " or "the game refused ") .. E.nameOf(best) .. (why and "  ·  " .. why or "")
		return ok
	end
	GF.choiceLine = function()
		local ids = E.itemsIn(E.group("Choices"))
		if #ids == 0 then return "none offered" end
		local names = {}
		for i = #ids, 1, -1 do names[#names + 1] = E.nameOf(ids[i]) end
		return table.concat(names, ", ")
	end
	GF.claimChoiceNow = function() GF.queue(function() if not E.claimChoice() then GF.choiceText = "nothing offered right now" end end) end
	-- the rarest things your next reincarnation can give (Progression.GetItemPool, with reignited items)
	GF.oddsLine = function(n)
		return function()
			local ok, pool = pcall(E.Prog.GetItemPool, LocalPlayer, nil, nil, nil, true)
			if not ok or type(pool) ~= "table" or type(pool.ItemRarities) ~= "table" or not pool.Total or pool.Total <= 0 then return "-" end
			local list = {}
			for id, w in pairs(pool.ItemRarities) do if w > 0 then list[#list + 1] = { id, w } end end
			table.sort(list, function(a, b) return a[2] < b[2] end)
			local e = list[n]
			return e and ("%s  ·  1 in %s"):format(E.nameOf(e[1]), E.short(pool.Total / e[2])) or "-"
		end
	end

	-- reroll hunter
	GS.rerollOn, GS.rerollFrom, GS.rerollWant, GS.rerollBudget = false, "", "", 500
	GF.rerollText = "-"
	local spent, tries = 0, 0
	local function stop(why)
		GS.rerollOn = false
		if TOGGLES.rerollOn then TOGGLES.rerollOn.set(false) end
		GF.rerollText = why
	end
	E.rerollStep = function()
		local offered = E.itemsIn(E.group("Reroll"))
		if #offered > 0 then
			local want = GS.rerollWant ~= "" and E.findItem(GS.rerollWant, offered)
			if GS.rerollWant == "" then want = E.bestOf(offered) end
			if want then
				local ok = E.request("ClaimRerollItem", want)
				stop(ok and ("got %s after %d rolls, %d Reincarnites"):format(E.nameOf(want), tries, spent) or "the game refused the claim")
				return
			end
			local src = E.get("RerollSource", "Item")
			local cur, cost = E.Prog.CalculateRerollCost(src)
			if not cost then stop("this item can't be rerolled again") return end
			if spent + cost > GS.rerollBudget then stop(("budget used (%d rolls); the options stay open in the game's Reroll menu"):format(tries)) return end
			if not E.affords(cur, cost) then stop("out of " .. tostring(cur)) return end
			if E.request("RerollAgain") then spent += cost; tries += 1; GF.rerollText = ("roll %d, %d spent"):format(tries, spent) end
			return
		end
		local src = E.findItem(GS.rerollFrom)
		if not src then stop("type the item to reroll") return end
		local cur, cost = E.Prog.CalculateRerollCost(src)
		if not cost then stop(E.nameOf(src) .. " can't be rerolled") return end
		if E.owned(src) < 1 then stop("you don't hold a " .. E.nameOf(src)) return end
		local okGate, gate = pcall(E.Prog.RerollGateMet, LocalPlayer, src)
		if okGate and gate == false then stop("you haven't reached the life this item needs") return end
		if spent + cost > GS.rerollBudget then stop(("budget used (%d rolls)"):format(tries)) return end
		if not E.affords(cur, cost) then stop("out of " .. tostring(cur)) return end
		if E.request("RerollItem", src) then spent += cost; tries += 1; GF.rerollText = ("roll %d, %d spent"):format(tries, spent) end
	end
	GF.rerollStart = function(v)
		GS.rerollOn = v
		if v then spent, tries = 0, 0; GF.rerollText = "starting" end
	end
	GF.rerollCostLine = function()
		local src = E.findItem(GS.rerollFrom)
		if not src then return GS.rerollFrom == "" and "type an item" or "no such item" end
		local ok, cur, cost = pcall(E.Prog.CalculateRerollCost, src)
		if not ok or not cost then return E.nameOf(src) .. "  ·  can't be rerolled" end
		return ("%s  ·  %d %s a roll  ·  hold %d"):format(E.nameOf(src), cost, tostring(cur), E.owned(src))
	end

	-- reignition
	GS.reigName, GS.reigKeep = "", false
	GF.reigText = "-"
	local function reignitable()
		local ok, ids = pcall(E.Prog.GetReignitableItems)
		return ok and type(ids) == "table" and ids or {}
	end
	GF.reigLine = function()
		local id = E.findItem(GS.reigName, reignitable())
		if not id then return GS.reigName == "" and "type a reignitable item" or "not reignitable" end
		local _, cost = E.Prog.CalculateReignitionCost(id, LocalPlayer)
		local okL, lives = pcall(E.Prog.GetReignitedLives, LocalPlayer, id)
		local okO, odds = pcall(E.Prog.CalculateReignitedOdds, LocalPlayer, id)
		return ("%s  ·  %s Reincarnites  ·  %d lives left  ·  1 in %s"):format(E.nameOf(id), tostring(cost), okL and lives or 0, okO and E.short(odds) or "?")
	end
	GF.reignite = function() GF.queue(function()
		local id = E.findItem(GS.reigName, reignitable())
		if not id then GF.reigText = "no reignitable item called that" return end
		local ok = E.request("Reignite", id)
		GF.reigText = ok and ("reignited " .. E.nameOf(id)) or "the game refused (slots, Reincarnites or not unlocked yet)"
	end) end

	-- keep it reignited: again whenever its lives run out
	local lastReig = -100
	table.insert(E.ticks, function(now)
		if not GS.reigKeep or now - lastReig < 10 then return end
		lastReig = now
		local id = E.findItem(GS.reigName, reignitable())
		if not id or not E.ready("Reignite", id) then return end
		local okL, lives = pcall(E.Prog.GetReignitedLives, LocalPlayer, id)
		local okC, cur, cost = pcall(E.Prog.CalculateReignitionCost, id, LocalPlayer)
		if okL and lives <= 0 and okC and E.affords(cur, cost) then
			GF.reigText = (E.request("Reignite", id) and "reignited " or "the game refused ") .. E.nameOf(id)
		end
	end)

	-- Christmas tree ornaments, workshop gifts
	GS.autoTree, GS.autoPick = false, false
	GF.treeText = "-"
	local lastTree = -100
	E.treeStep = function()
		local W = E.Winter
		if not (W and W.Tree and W.Tree.Quests) then return 0 end
		local okOpen, open = pcall(W.TreeOpen, Workspace:GetServerTimeNow())
		if okOpen and not open then GF.treeText = "the tree isn't open" return 0 end
		local unlocked = tonumber(E.getU("Winter", "Quests")) or 0
		local claimed = tonumber(E.getU("Winter", "QuestsClaimed")) or 0
		local got = 0
		local function done(q)
			for _, st in ipairs(q.Steps or {}) do
				if st.Own then
					if not E.getU("Collection", st.Own) and E.owned(st.Own) < 1 then return false end
				else
					local where = W.Tree.Stats and W.Tree.Stats[st.Stat]
					local have = where and tonumber(E.getU(where[1], where[2])) or 0
					if have < (st.Need or 0) then return false end
				end
			end
			return true
		end
		for i = 1, math.min(unlocked, #W.Tree.Quests) do
			if not W.QuestClaimed(claimed, i) and done(W.Tree.Quests[i]) and E.request("TreeQuestClaim", i) == true then
				got += 1
				GF.treeText = "claimed the " .. tostring(W.Tree.Quests[i].Ornament)
			end
		end
		return got
	end
	GF.treeNow = function() GF.queue(function() if E.treeStep() == 0 and GF.treeText == "-" then GF.treeText = "nothing ready" end end) end
	GF.treeLine = function()
		local W = E.Winter
		if not (W and W.Tree) then return "-" end
		local claimed, n = tonumber(E.getU("Winter", "QuestsClaimed")) or 0, 0
		for i = 1, #W.Tree.Quests do if W.QuestClaimed(claimed, i) then n += 1 end end
		return ("%d of %d ornaments"):format(n, #W.Tree.Quests)
	end
	E.pickStep = function()
		local picks = tonumber(E.getU("Winter", "Picks")) or 0
		local offer = tostring(E.getU("Winter", "Offer") or "")
		if picks <= 0 or offer == "" then return false end
		local set = {}
		for _, id in ipairs(string.split(offer, ",")) do set[id] = true end
		local ids = E.itemsIn(set)
		local best = ids[#ids]
		if not best then return false end
		local ok = E.request("WinterPick", best)
		GF.treeText = (ok and "workshop gift: kept " or "workshop gift refused: ") .. E.nameOf(best)
		return ok
	end

	-- gifting milestones, group / Plus / referral rewards
	GS.autoGiftMile = false
	GF.claimText = "-"
	E.giftMileStep = function()
		local list = E.Products and E.Products.Products and E.Products.Products.GiftMilestones
		if type(list) ~= "table" then return 0 end
		local gifted, got = tonumber(E.getU("GameStats", "RobuxGifted")) or 0, 0
		for n in pairs(list) do
			if gifted >= n and not E.getU("GiftClaims", tostring(n)) and E.request("ClaimMilestone", n) then got += 1 end
		end
		if got > 0 then GF.claimText = "claimed " .. got .. " gifting milestone" .. (got == 1 and "" or "s") end
		return got
	end
	GF.claimExtras = function() GF.queue(function()
		local done = {}
		for _, pair in ipairs({ { "RedeemCommunity", "group" }, { "ClaimPlus", "Plus" }, { "ClaimReferral", "referral" } }) do
			local ok, r = pcall(E.call, pair[1])
			if ok and r then done[#done + 1] = pair[2] end
		end
		local g = E.giftMileStep()
		GF.claimText = (#done > 0 and ("claimed: " .. table.concat(done, ", ")) or "nothing to claim") .. (g > 0 and (" + " .. g .. " gifting") or "")
	end) end

	table.insert(E.ticks, function(now)
		-- (a piece a wanted craft needs is kept even without Auto Keep the Best; a shiny or rare one next to it is then left to you)
		if (GS.autoChoice or GS.autoCraft and GS.craftWant ~= "") and now - lastChoice > 3 then lastChoice = now; E.claimChoice(not GS.autoChoice) end
		if GS.rerollOn then E.rerollStep() end
		if GS.autoPick then E.pickStep() end
		if (GS.autoTree or GS.autoGiftMile) and now - lastTree > 60 then
			lastTree = now
			if GS.autoTree then E.treeStep() end
			if GS.autoGiftMile then E.giftMileStep() end
		end
	end)
end

------------------------------------------------------------------------------------------------ your base: placing, gifts, buttons
-- Placing. PlaceItem({ { CFrame, Name = item id }, ... }, nil) puts down any number of items in one request; the server
-- buys shop items you don't own. SellItem({ ids }, nil) sells them. Positions follow the game's own placing grid.
--   * Placed items count towards the Architect milestone (GameStats.ManualPlaced, up to 50,000), which pays boxes,
--     Cosmite and an item you can't get elsewhere. The placer puts down a batch of the cheapest shop item on free
--     squares, sells it and repeats, one answer at a time, and stops at the last step.
--   * Gift items (SpecialTags.Gift) only open while placed: OpenPlacedGift(placed id). Each copy you own opens once.
--   * Button items multiply ores by a charge that builds up while you stand on them and drains when you don't. The
--     client keeps that charge and tells the server (UpdateItemState), so Babel can keep every button charged,
--     at the same speed as standing on it.
do
	GS.placer, GS.placeBatch, GS.openGifts, GS.holdButtons = false, 20, false, false
	GF.placeText, GF.giftItemText, GF.buttonText = "-", "-", "-"
	GF.placedCount = 0
	local RequestItem
	pcall(function() RequestItem = require(game:GetService("ReplicatedFirst").Client.Libraries.RequestItem) end)
	local Gifts
	pcall(function() Gifts = require(ReplicatedStorage.Libraries.Gifts) end)
	local mainWorld = function() return LocalPlayer:GetAttribute("World") == nil end

	-- an item's main part size, from the model the game's own RequestItem fetches (returning false drops the copy)
	local sizes, asked = {}, {}
	E.sizeOf = function(id)
		if not sizes[id] and RequestItem and not (asked[id] and os.clock() - asked[id] < 20) then
			asked[id] = os.clock()
			task.spawn(pcall, RequestItem, id, function(model)
				local p = model and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true))
				if p then sizes[id] = p.Size end
				return false
			end)
		end
		local t0 = os.clock()
		while not sizes[id] and os.clock() - t0 < 5 do task.wait() end
		return sizes[id]
	end
	-- where the game would put it: snapped to the 3-stud grid from the plate's centre, kept on the plate
	E.snap = function(plate, x, z, size)
		local sx = x - (x % 3 - size.X % 6 / 2)
		local sz = z - (z % 3 - size.Z % 6 / 2)
		return math.clamp(sx, -plate.X / 2 + size.X / 2, plate.X / 2 - size.X / 2),
			math.clamp(sz, -plate.Z / 2 + size.Z / 2, plate.Z / 2 - size.Z / 2)
	end
	local function free(cf, size)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character }
		for _, p in ipairs(Workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.2, 0.2, 0.2), params)) do
			if p.CanCollide or p.CanQuery then return false end
		end
		return true
	end
	-- up to `want` free spots for an item of this size on your base
	E.freeSpots = function(size, want)
		local tycoon = E.base()
		local base = tycoon and tycoon:FindFirstChild("Base")
		local out = {}
		if not (base and base:IsA("BasePart")) or base.Size.X < size.X or base.Size.Z < size.Z then return out end
		local top = base.CFrame * CFrame.new(0, base.Size.Y / 2, 0)
		local stepX, stepZ = math.max(math.ceil(size.X / 3 - 1e-3), 1) * 3, math.max(math.ceil(size.Z / 3 - 1e-3), 1) * 3
		local looked, lastX = 0, nil
		for gx = -base.Size.X / 2 + size.X / 2, base.Size.X / 2 - size.X / 2 + 2.9, stepX do
			local x = E.snap(base.Size, gx, 0, size)
			if not lastX or x - lastX >= size.X - 0.01 then
				lastX = x
				local lastZ
				for gz = -base.Size.Z / 2 + size.Z / 2, base.Size.Z / 2 - size.Z / 2 + 2.9, stepZ do
					local _, z = E.snap(base.Size, 0, gz, size)
					if not lastZ or z - lastZ >= size.Z - 0.01 then
						lastZ = z
						local cf = top * CFrame.new(x, size.Y / 2, z)
						if free(cf, size) then out[#out + 1] = cf end
						if #out >= want then return out end
						looked += 1
						if looked % 150 == 0 then task.wait() end
					end
				end
			end
		end
		return out
	end
	-- place one kind of item at each spot; the ids the server gave them
	E.place = function(id, spots)
		local entries = {}
		for i, cf in ipairs(spots) do entries[i] = { CFrame = cf, Name = id } end
		E.placing = true
		local a, b, d = E.request("PlaceItem", entries)
		E.placing = false
		local ids = {}
		if type(d) == "table" then for _, r in pairs(d) do if type(r) == "table" and r.Id ~= nil then ids[#ids + 1] = r.Id end end
		elseif type(a) == "table" then for _, r in pairs(a) do ids[#ids + 1] = type(r) == "table" and r.Id or r end end
		return ids
	end
	local function cheapest()
		local best, bestL
		for id, it in pairs(E.Items.GetItemMap()) do
			local t = type(it) == "table" and E.Tiers[it.Tier]
			local l = type(t) == "table" and t.Shop == "Money" and it.Cost ~= nil and E.lg(it.Cost)
			if l and (not bestL or l < bestL) then best, bestL = tostring(id), l end
		end
		return best
	end

	-- the Architect milestone
	local function placedStat() return math.floor(E.count(E.getU("GameStats", "ManualPlaced"))) end
	E.placeGoal = function()
		local feats = E.Milestones and E.Milestones.Architect and E.Milestones.Architect.Feats
		local last = type(feats) == "table" and feats[#feats]
		return last and tonumber(last.Requirements[1][3]) or 50000
	end
	local spots, spotSize, batchOne, rounds, gainFrom = nil, nil, false, 0, nil
	E.placeRound = function()
		if placedStat() >= E.placeGoal() then
			GS.placer = false
			if TOGGLES.placer then TOGGLES.placer.set(false) end
			return "done: the last Architect step is reached", 1
		end
		if not mainWorld() then return "paused: only on your main base", 2 end
		if E.baseBusy then return "paused while your base is rebuilt", 0.5 end
		local id = cheapest()
		if not id then return "no shop item to place", 5 end
		local size = E.sizeOf(id)
		if not size then return "waiting for the item's model", 2 end
		local want = batchOne and 1 or math.clamp(math.floor(GS.placeBatch), 1, 50)
		if not spots or #spots < want or spotSize ~= size then spots, spotSize = E.freeSpots(size, want), size end
		if #spots == 0 then spots = nil return "no free square on your base", 5 end
		local use = table.move(spots, 1, math.min(want, #spots), 1, {})
		if rounds == 0 then gainFrom = placedStat() end
		local ids = E.place(id, use)
		if #ids == 0 then spots = nil return "the game refused the spots; looking for others", 1.5 end
		if #ids < #use then spots = nil end
		GF.placedCount += #ids
		if not E.request("SellItem", ids) then E.Net.send("WithdrawItem", ids) end
		rounds += 1
		-- if a whole batch only counts as one, go back to single items
		if rounds == 5 and not batchOne and #use > 1 then
			task.wait(1)
			if placedStat() - gainFrom <= 5 then batchOne = true; elog("placer: a batch counts once, placing singly") end
		end
		return nil, 0
	end
	GF.placeLine = function()
		return ("%s of %s"):format(E.short(placedStat()), E.short(E.placeGoal()))
	end

	-- gift items you own and haven't opened yet
	E.giftItems = function()
		local out = {}
		if not Gifts then return out end
		for id in pairs(E.group("Items")) do
			local ok, left = pcall(function()
				if not Gifts.Contents(id) or not Gifts.IsOpen(id, Workspace:GetServerTimeNow()) then return 0 end
				return Gifts.Left(E.owned(id), E.count(E.getU("GiftsOpened", id)))
			end)
			if ok and left >= 1 then out[#out + 1] = { id = id, left = math.floor(left) } end
		end
		return out
	end
	local giftWait = {}
	E.openGiftItem = function()
		for _, g in ipairs(E.giftItems()) do
			if (giftWait[g.id] or 0) < os.clock() then
				local folder, placed, mine = E.itemsFolder(), nil, false
				for _, m in ipairs(folder and folder:GetChildren() or {}) do if m.Name == g.id then placed = m:GetAttribute("Id"); break end end
				if placed == nil then
					if not mainWorld() or E.baseBusy then return false end
					local size = E.sizeOf(g.id)
					local at = size and E.freeSpots(size, 1) or {}
					placed, mine = at[1] and E.place(g.id, at)[1], true
					if placed ~= nil then task.wait(0.3) end
				end
				local r = placed ~= nil and E.request("OpenPlacedGift", placed)
				if mine and placed ~= nil then E.Net.send("WithdrawItem", { placed }) end
				if type(r) == "table" then GF.giftItemText = "opened " .. E.nameOf(g.id) return true end
				giftWait[g.id] = os.clock() + 120
				GF.giftItemText = placed == nil and ("no room to place " .. E.nameOf(g.id)) or ("the game wouldn't open " .. E.nameOf(g.id))
			end
		end
		return false
	end
	GF.openGiftsNow = function() GF.queue(function()
		table.clear(giftWait)
		local n = 0
		while n < 100 and E.openGiftItem() do n += 1; task.wait(0.4) end
		if n > 0 then GF.giftItemText = ("opened %d gift%s"):format(n, n == 1 and "" or "s") elseif #E.giftItems() == 0 then GF.giftItemText = "no unopened gift items" end
	end) end
	GF.giftItemLine = function()
		local n = 0
		for _, g in ipairs(E.giftItems()) do n += g.left end
		return n == 0 and "none" or tostring(n)
	end
	local lastGift = -100
	table.insert(E.ticks, function(now)
		if GS.openGifts and now - lastGift > 2 then lastGift = now; E.openGiftItem() end
	end)

	-- buttons: { most, charge a second, drain a second } in SpecialTags.Button
	local buttons, listed, told = {}, -100, setmetatable({}, { __mode = "k" })
	E.holdStep = function(now)
		if now - listed > 3 then
			listed = now
			table.clear(buttons)
			local map, folder = E.Items.GetItemMap(), E.itemsFolder()
			for _, m in ipairs(folder and folder:GetChildren() or {}) do
				local it = map[m.Name]
				local b = it and type(it.SpecialTags) == "table" and it.SpecialTags.Button
				if type(b) == "table" and tonumber(b[1]) and tonumber(b[2]) then buttons[#buttons + 1] = { m, tonumber(b[1]) - 1, tonumber(b[2]) } end
			end
		end
		local full = 0
		for _, b in ipairs(buttons) do
			local m, most = b[1], b[2]
			local id = m.Parent and m:GetAttribute("Id")
			if id ~= nil and m:GetAttribute("SharedOwner") == nil then
				m:SetAttribute("RemoteHold", os.clock())                 -- the game's own drain skips a held button
				local at = tonumber(m:GetAttribute("State")) or 0
				if at < most then
					at = math.min(most, at + 0.25 * b[3])
					E.Net.send("UpdateItemState", id, at)
					m:SetAttribute("State", at)
					told[m] = now
				else
					full += 1
					if now - (told[m] or 0) > 15 then told[m] = now; E.Net.send("UpdateItemState", id, most) end
				end
			end
		end
		GF.buttonText = #buttons == 0 and "none on your base" or ("%d of %d fully charged"):format(full, #buttons)
	end

	local alive = true
	task.spawn(function()
		while alive do
			if GS.placer and E.Net.ok and not E.quiet() and not (E.challenge and E.challenge()) then
				local ok, text, pause = pcall(E.placeRound)
				E.placing = false
				if not ok then elog("placer: " .. tostring(text)); text, pause = "error: " .. tostring(text), 3 end
				GF.placeText = text or "running"
				task.wait(pause)
			else
				GF.placeText = "off"
				rounds, spots = 0, nil
				task.wait(0.3)
			end
		end
	end)
	task.spawn(function()
		while alive do
			if (GS.holdButtons or GS.runPlay and E.inRun and E.inRun() or E.farming and E.farming()) and E.Net.ok and E.Items and not E.quiet() then
				local ok, err = pcall(E.holdStep, os.clock())
				if not ok then elog("buttons: " .. tostring(err)); task.wait(5) end
			else GF.buttonText = "off" end
			task.wait(0.25)
		end
	end)
	root:add(function() alive = false end)
end

------------------------------------------------------------------------------------------------ Christmas minigames
-- The workshop's minigames (Snowball, Shuffle, Sorting) report a log of play when they end: picks, sorts, hits,
-- each with its time. The server replays that log against the round's seed (Libraries.Minigames schedules) and
-- refuses runs it can't verify, so a made-up log doesn't work. Instead Babel plays: it finds the running game's own
-- object in memory and calls the same functions its controls call, at times a person could. The log the game
-- sends is then a real one.
--   Shuffle   Pick(place) once the pick window opens: the gift ends at Schedule[Round].Ends
--   Sorting   Send(mat) on a walking, non-decoy toy: Louie is mat -1, Robot mat 1 (the keyboard path)
--   Snowball  Throw(screen point) at incoming snowballs first, then flying bits, then snowmen; the game picks
--             the target nearest the point, and its reload time still applies
do
	local function gameModule(get)
		local ok, m = pcall(function() return require(get()) end)
		return ok and type(m) == "table" and m or nil
	end
	local RF = game:GetService("ReplicatedFirst")
	E.Minigame = gameModule(function() return RF.Client.Libraries.Minigame end)
	E.MiniLib = gameModule(function() return ReplicatedStorage.Libraries.Minigames end)
	GS.miniPlay, GS.miniAgain, GS.miniGame = false, false, "Shuffle"
	GF.MINIGAMES = { "Shuffle", "Sorting", "Snowball" }
	GF.miniText = "-"
	GF.miniRuns = 0
	local MAT = { Louie = -1, Robot = 1 }

	-- the running game's object: a table with Rules and a Context naming the game
	local inst, instAt, old = nil, -10, setmetatable({}, { __mode = "k" })
	E.findGame = function()
		if not getgc then return nil end
		local ok, objs = pcall(getgc, true)
		if not ok or type(objs) ~= "table" then return nil end
		for _, t in ipairs(objs) do
			if type(t) == "table" then
				local ctx = rawget(t, "Context")
				if type(ctx) == "table" and rawget(t, "Rules") ~= nil and type(rawget(ctx, "Clock")) == "function"
					and table.find(GF.MINIGAMES, rawget(ctx, "Minigame")) and rawget(t, "Janitor") ~= nil and not old[t] then
					return t
				end
			end
		end
		return nil
	end

	local wait = {}                                         -- per game object: when its next move may come
	local function human(lo, hi) return lo + math.random() * (hi - lo) end
	E.playShuffle = function(g, now)
		if not (g.Running and g:Picking(now)) then return end
		local w = wait[g]
		if not w or w.round ~= g.Round then w = { round = g.Round, at = now + human(0.45, 1.1) }; wait[g] = w end
		if now >= w.at then g:Pick(g.Schedule[g.Round].Ends) end
	end
	E.playSorting = function(g, now)
		if not (g.Running and g:CanGrab(now)) or now - g.LastSort < g.Rules.MinGap then return end
		local w = wait[g]
		if w and now < w.at then return end
		for _, toy in ipairs(g.Live) do
			local walking = toy.State == "Walking" or (toy.State == "Hopping" and toy.After == "Walking")
			if walking and not toy.Decoy and MAT[toy.Kind] then
				g.Hovered = toy
				g:Send(MAT[toy.Kind])
				wait[g] = { at = now + human(0.18, 0.32) }
				return
			end
		end
	end
	-- the next thing to hit: the snowball that lands first, then the bit that arrives first, then the snowman
	-- whose throw comes first. Returns a world position and its radius, as the game's own Throw measures them.
	E.snowTarget = function(g, now)
		local L = E.MiniLib
		local best, rank, soon
		for i = g.Low, #g.Schedule do
			local s, st = g.Schedule[i], g.States[i]
			if now < s.At then break end
			if g:HasThrown(i, now) and not st.BallHitAt then
				local a, b = L.SnowballBallWindow(s)
				if a <= now and now <= b and (not rank or rank > 1 or s.Arrive < soon) then best, rank, soon = g:BallAt(i, now), 1, s.Arrive end
			end
			for k, bit in pairs(st.Bits or {}) do
				if not bit.HitAt and bit.Opens <= now and now <= bit.Arrive and (not rank or rank > 2 or (rank == 2 and bit.Arrive < soon)) then
					best, rank, soon = g:BitAt(i, k, now), 2, bit.Arrive
				end
			end
			if not st.HitAt then
				local a, b = L.SnowballWindow(s)
				if a <= now and now <= b and (not rank or (rank == 3 and s.ThrowAt < soon)) then
					best, rank, soon = (g:Pose(i, now) * CFrame.new(0, g.Height * 0.62, 0)).Position, 3, s.ThrowAt
				end
			end
		end
		return best, rank
	end
	E.playSnowball = function(g, now)
		if not g.Running or now - g.LastThrow < g.Rules.Reload then return end
		local w = wait[g]
		if w and now < w.at then return end
		local pos = E.snowTarget(g, now)
		local point = pos and g:Project(pos, 1)
		if point then
			g:Throw(point, false)
			wait[g] = { at = now + human(0.02, 0.12) }
		end
	end
	local PLAY = { Shuffle = E.playShuffle, Sorting = E.playSorting, Snowball = E.playSnowball }

	local failed, lastPlaying, lastStart, sawGame, sawRun = false, false, -100, false, false
	root:add(RunService.RenderStepped:Connect(function()
		if not GS.miniPlay then inst = nil return end
		local ok, err = pcall(function()
			local playing = E.Minigame and E.Minigame.IsPlaying and E.Minigame.IsPlaying()
			if not playing then
				if lastPlaying and sawGame then GF.miniRuns += 1; GF.miniText = "run finished"
				elseif lastPlaying and GS.miniAgain then
					GS.miniAgain = false
					if TOGGLES.miniAgain then TOGGLES.miniAgain.set(false) end
					GF.miniText = "the game didn't start a run (out of tickets?); Play Again is off"
				end
				inst, lastPlaying, sawGame, sawRun = nil, false, false, false
				return
			end
			lastPlaying = true
			if not inst or not inst.Janitor then
				if os.clock() - instAt < 1 then return end
				instAt = os.clock()
				inst = E.findGame()
				if inst then sawGame = true; GF.miniText = "playing " .. tostring(inst.Context.Minigame) end
				return
			end
			if inst.Running then sawRun = true end
			local f = PLAY[inst.Context.Minigame]
			if f then f(inst, inst.Context.Clock()) end
		end)
		if not ok and not failed then failed = true; elog("minigame error: " .. tostring(err)); notify("Minigames", tostring(err)) end
	end))
	-- Starting a run. The game's own start code has to run on one of the game's threads (its module loading and request
	-- check both refuse an executor's), so Babel presses the game's MinigamePreview event, which the game handles
	-- itself. That event only asks for practice runs, so while Babel is the one starting, the start request
	-- (StartMinigame) is sent with "Ticketed" in its place. Runs you start yourself are left alone.
	local ticketed, patched, why = false, false, nil
	local function upsOf(f)
		local ok, t = pcall(debug.getupvalues, f)
		return ok and type(t) == "table" and t or {}
	end
	local function named(f, n)
		for _, v in pairs(upsOf(f)) do if type(v) == "function" and debug.info(v, "n") == n then return v end end
		return nil
	end
	local function previewEvent()
		local ok, e = pcall(function() return RF.Client.Dependencies.OnLoad.Minigames.MinigamePreview end)
		return ok and typeof(e) == "Instance" and e:IsA("BindableEvent") and e or nil
	end
	local function patch()
		if patched then return true end
		if not E.Net.ok then return false, E.Net.why end
		if not debug.setupvalue then return false, "your executor has no debug.setupvalue" end
		if not (E.Minigame and previewEvent()) then return false, "the game's minigames aren't loaded" end
		local run = named(E.Minigame.Play, "Run")
		local once = run and named(run, "RunOnce")
		if not once then return false, "the game's start code wasn't found" end
		local want = E.sha256("$StartMinigame")
		for i, v in pairs(upsOf(once)) do
			local id = type(v) == "table" and rawget(v, "ID")
			if type(id) == "buffer" and buffer.tostring(id) == want then
				local mine = { Invoke = function(_, name, mode) return E.Net.invoke("StartMinigame", name, ticketed and "Ticketed" or mode) end }
				if not pcall(debug.setupvalue, once, i, mine) or upsOf(once)[i] ~= mine then return false, "the start request couldn't be changed" end
				root:add(function() pcall(debug.setupvalue, once, i, v) end)
				patched = true
				return true
			end
		end
		return false, "the start request wasn't found"
	end
	GF.miniStart = function()
		if not (E.Minigame and E.Minigame.Play) then GF.miniText = "the game's minigame module isn't loaded" return end
		if E.Minigame.IsPlaying() then GF.miniText = "a minigame is already running" return end
		lastStart = os.clock()
		local ok, reason = patch()
		if ok then
			ticketed = true
			previewEvent():Fire(GS.miniGame)
			task.wait(0.2)
			local going = E.Minigame.IsPlaying()
			if not going then ticketed = false end
			GF.miniText = going and ("starting " .. GS.miniGame) or "the game won't start it right now"
			return
		end
		if reason ~= why then why = reason; elog("minigame start: " .. tostring(reason)) end
		GF.miniText = "start the minigame yourself, Babel plays it (" .. tostring(reason) .. ")"
	end
	-- the results card waits for Play again or Leave: press Play again while that's switched on
	local function pressAgain()
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, b in ipairs(pg and pg:GetDescendants() or {}) do
			if b.Name == "Play again" and b:IsA("GuiButton") and b.Visible then
				if firesignal then return (pcall(firesignal, b.Activated)) end
				if getconnections then
					local ok = false
					for _, c in ipairs(getconnections(b.Activated)) do ok = pcall(function() c:Fire() end) or ok end
					return ok
				end
			end
		end
		return false
	end
	local lastPress = -10
	table.insert(E.ticks, function(now)
		if not E.Minigame then return end
		local playing = E.Minigame.IsPlaying()
		if not playing and now - lastStart > 3 then ticketed = false end
		if not (GS.miniPlay and GS.miniAgain) then return end
		if playing then
			if inst and not inst.Running and sawRun and now - lastPress > 3 then
				if pressAgain() then
					lastPress = now
					old[inst], inst, sawRun = true, nil, false
					GF.miniRuns += 1
					GF.miniText = "run finished, playing again"
				end
			end
		elseif now - lastStart > 12 then pcall(GF.miniStart) end
	end)
	GF.miniLine = function()
		if not getgc then return "your executor has no getgc" end
		return ("%s  ·  %d run%s"):format(GF.miniText, GF.miniRuns, GF.miniRuns == 1 and "" or "s")
	end
end

------------------------------------------------------------------------------------------------ Christmas world: appraisal, Cheer shop, North Star, wishes
-- The event world ("Workshop", Libraries.Winter):
--   * Your workshop's gifts fill Santa's sack (Winter "Gifts"). Once Gifts reach the quota's Goal the game offers
--     Appraise (WinterAppraise): it pays Cheer and raises Niceness. Reaching TagGoal upgrade-tagged gifts first
--     makes it Perfect, which scores the most.
--   * The Cheer shop sells Winter.Shop gifts (WinterBuyGift(index)).
--   * The North Star (item 660, once): stand on the Ice Star, look at the North Star from first person within 9
--     degrees for 5 s, and the game's own NorthStar script claims it. Babel only sets up the standing and looking.
--   * Wishes (24 for each Wishing Star found) are all spent in one WinterMakeWishes({ {Kind, Key, Count} }).
do
	GS.autoAppraise, GS.appraisePerfect, GS.appraiseWait = false, true, 10
	GS.autoCheerShop, GS.wishOn, GS.wishFor = false, "Cosmite", ""
	GF.WISH_FOR = { "Cosmite", "Reincarnites", "An Item" }
	GF.worldText = "-"
	local function W(k) return E.getU("Winter", k) end
	local function quota()
		local Wl = E.Winter
		if not (Wl and Wl.Quota) then return nil end
		local ok, _, q = pcall(Wl.Quota, tonumber(W("Niceness")) or 0)
		return ok and type(q) == "table" and q or nil
	end
	local inWorld = function() return E.Winter and LocalPlayer:GetAttribute("World") == E.Winter.World end

	-- appraisal
	local fullSince
	E.appraiseStep = function(now)
		local q = quota()
		local gifts, tags = tonumber(W("Gifts")) or 0, tonumber(W("TagGifts")) or 0
		if not q or q.Goal <= 0 or gifts < q.Goal then fullSince = nil return false end
		fullSince = fullSince or now
		local perfect = tags >= q.TagGoal
		if GS.appraisePerfect and not perfect and now - fullSince < GS.appraiseWait * 60 then
			GF.worldText = ("sack full, waiting for upgrade tags (%d / %d)"):format(tags, q.TagGoal)
			return false
		end
		if not inWorld() then GF.worldText = "sack full: go to the Christmas world to be appraised" return false end
		local ok = E.request("WinterAppraise")
		GF.worldText = ok and (perfect and "appraised (Perfect)" or "appraised") or "the game refused the appraisal"
		if ok then fullSince = nil end
		return ok
	end
	GF.sackLine = function()
		local q = quota()
		if not q then return "-" end
		return ("%d / %d gifts  ·  %d / %d tags  ·  Niceness %s"):format(math.min(tonumber(W("Gifts")) or 0, q.Goal), q.Goal,
			tonumber(W("TagGifts")) or 0, q.TagGoal, tostring(W("Niceness") or 0))
	end
	GF.appraiseNow = function() GF.queue(function()
		local q = quota()
		if not q or (tonumber(W("Gifts")) or 0) < q.Goal then GF.worldText = "the sack isn't full yet" return end
		GF.worldText = E.request("WinterAppraise") and "appraised" or "the game refused the appraisal"
	end) end

	-- Cheer shop: each gift you don't have yet, cheapest first
	E.cheerStep = function()
		local Wl = E.Winter
		if not (Wl and Wl.Shop) then return false end
		local okOpen, open = pcall(Wl.ShopOpen, Workspace:GetServerTimeNow())
		if okOpen and not open then return false end
		local cheer = tonumber(W("Currency")) or 0
		for i, g in ipairs(Wl.Shop) do
			if not E.getU("Collection", g.Item) and E.owned(g.Item) < 1 and cheer >= g.Price then
				local ok = E.request("WinterBuyGift", i)
				GF.worldText = (ok and "bought " or "the shop refused ") .. E.nameOf(g.Item)
				return ok
			end
		end
		return false
	end
	GF.cheerLine = function()
		local Wl = E.Winter
		if not (Wl and Wl.Shop) then return "-" end
		local left = 0
		for _, g in ipairs(Wl.Shop) do if not E.getU("Collection", g.Item) and E.owned(g.Item) < 1 then left += 1 end end
		return ("%s Cheer  ·  %d gift%s left to buy"):format(tostring(W("Currency") or 0), left, left == 1 and "" or "s")
	end

	-- North Star
	local function pieces()
		local q = Workspace:FindFirstChild("Christmas World")
		q = q and q:FindFirstChild("North Star Quest")
		if not q then return nil end
		local ice, star = q:FindFirstChild("Ice Star", true), q:FindFirstChild("North Star", true)
		if ice and ice:IsA("BasePart") and star and star:IsA("BasePart") then return ice, star end
		return nil
	end
	E.hasNorthStar = function() return E.getU("Collection", E.Winter and E.Winter.NorthStar and E.Winter.NorthStar.Item or "660") ~= nil end
	local gazing = false
	GF.northStar = function()
		if gazing then return end
		if E.hasNorthStar() then GF.worldText = "you already have the North Star" return end
		local ice, star = pieces()
		local rootPart, ch = E.root()
		if not ice then GF.worldText = "go to the Christmas world first (the North Star isn't here)" return end
		if not rootPart then GF.worldText = "no character" return end
		gazing = true
		local cam = Workspace.CurrentCamera
		local oldType, oldCF = cam.CameraType, cam.CFrame
		ch:PivotTo(CFrame.new(ice.Position + Vector3.new(0, ice.Size.Y / 2 + 3, 0)))
		local name, t0 = "enos_star_" .. randomName(), os.clock()
		GF.worldText = "looking at the North Star..."
		RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
			local head = ch:FindFirstChild("Head") or rootPart
			if not head.Parent or E.hasNorthStar() or os.clock() - t0 > 12 then
				pcall(function() RunService:UnbindFromRenderStep(name) end)
				cam.CameraType, cam.CFrame = oldType, oldCF
				gazing = false
				GF.worldText = E.hasNorthStar() and "got the North Star" or "no luck: the game didn't accept it (try again at night?)"
				return
			end
			local eye = head.Position + Vector3.new(0, 0.6, 0)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(eye, star.Position)
			cam.Focus = cam.CFrame
		end)
	end

	-- wishes
	E.wishList = function()
		local n = math.floor(tonumber(W("Wishes")) or 0)
		if n <= 0 then return nil, "no wishes to make" end
		if GS.wishOn == "An Item" then
			local id = E.findItem(GS.wishFor)
			if not id then return nil, "type the item to wish for" end
			local m = E.Items.GetItemMap()
			local okW, can = pcall(E.Winter.Wishable, id, m[id], E.Tiers and E.Tiers[m[id].Tier], false)
			if okW and not can then return nil, E.nameOf(id) .. " can't be wished for" end
			return { { "Item", id, n } }, ("%d wish%s for %s"):format(n, n == 1 and "" or "es", E.nameOf(id))
		end
		return { { "Currency", GS.wishOn, n } }, ("%d wish%s for %s"):format(n, n == 1 and "" or "es", GS.wishOn)
	end
	GF.wishLine = function()
		local _, text = E.wishList()
		return text
	end
	GF.makeWishes = function() GF.queue(function()
		local list, text = E.wishList()
		if not list then GF.worldText = text return end
		GF.worldText = E.request("WinterMakeWishes", list) == true and ("made " .. text) or "the game refused those wishes"
	end) end

	table.insert(E.ticks, function(now)
		if GS.autoAppraise then E.appraiseStep(now) end
		if GS.autoCheerShop then E.cheerStep() end
	end)
	root:add(function()
		if gazing then
			local cam = Workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Custom
		end
	end)
end

------------------------------------------------------------------------------------------------ ore limit
-- The most ores your base holds at once is a setting of the game's (Settings > Performance > Ore Limit, 100 to start,
-- 1000 at most), saved with ClientSettings("OreLimit", n); a nil answer means refused. The server runs the ores, so only
-- this setting counts, not the number on screen. Event worlds have a limit of their own that it doesn't touch.
-- Automatic: judged every 15 s on your main base. Full most of that time with frames to spare: raise it by half. Frame
-- rate under your floor while the base is busy: lower it by a quarter, and don't go back up there for 5 minutes.
do
	GS.oreAuto, GS.oreLimit, GS.oreFps = false, 1000, 40
	GF.oreText = "-"
	local R = { Min = 10, Max = 1000, Increase = 5, Base = 100 }
	pcall(function()
		local r = require(ReplicatedStorage.Libraries.Settings).OreLimit
		for k in pairs(R) do R[k] = tonumber(r[k]) or R[k] end
	end)
	GF.ORE = R
	E.oreLimit = function() return tonumber(E.getU("Settings", "OreLimit")) or R.Base end
	E.oreCount = function()
		local base = E.base()
		local ores = base and base:FindFirstChild("Ores")
		return ores and #ores:GetChildren() or nil
	end
	E.setOreLimit = function(n, exact)
		n = exact and math.max(math.floor(n + 0.5), 1) or math.clamp(math.floor(n / R.Increase + 0.5) * R.Increase, R.Min, R.Max)
		if n == E.oreLimit() then return true, n end
		local ok, why = E.request("ClientSettings", "OreLimit", n)
		return ok and true or false, ok and n or why
	end
	GF.setOreNow = function() GF.queue(function()
		GS.oreAuto = false                                    -- your own number: automatic would move it again
		if TOGGLES.oreAuto then TOGGLES.oreAuto.set(false) end
		local want = math.max(math.floor(GS.oreLimit + 0.5), 1)
		GF.oreText = ("asking for %d..."):format(want)
		local ok = E.setOreLimit(want, true)
		-- what counts is what the server saved, so wait for that and show it
		local t0 = os.clock()
		while ok and E.oreLimit() ~= want and os.clock() - t0 < 3 do task.wait(0.1) end
		local got = E.oreLimit()
		if got == want then GF.oreText = ("set to %d"):format(want)
		else GF.oreText = ("the game %s %d, it's %d"):format(ok and "didn't keep" or "refused", want, got) end
	end) end

	local frames, focused = 0, true
	root:add(RunService.RenderStepped:Connect(function() frames += 1 end))
	root:add(UIS.WindowFocused:Connect(function() focused = true end))
	root:add(UIS.WindowFocusReleased:Connect(function() focused = false end))
	local from, startFrames, looks, full, busy, away = nil, 0, 0, 0, 0, false
	local ceiling, ceilingUntil = nil, 0
	E.oreStep = function(now)
		local count = LocalPlayer:GetAttribute("World") == nil and not E.baseBusy and E.oreCount()
		if not count then from = nil GF.oreText = "paused: not on your main base" return end
		if not from then from, startFrames, looks, full, busy, away = now, frames, 0, 0, 0, false end
		local limit = E.oreLimit()
		looks += 1
		if count >= limit * 0.95 then full += 1 end
		if count >= limit * 0.5 then busy += 1 end
		if not focused then away = true end                   -- frame rates in the background don't mean anything
		local took = now - from
		if took < 15 then return end
		local fps = (frames - startFrames) / took
		from = nil
		local floor = GS.fpsCapOn and math.min(GS.oreFps, GS.fpsCap * 0.85) or GS.oreFps
		if ceiling and now > ceilingUntil then ceiling = nil end
		local want, why
		if away then GF.oreText = "waiting: the game window isn't in front" return end
		if fps < floor and busy >= looks * 0.5 and limit > R.Base then
			want, why = math.max(limit * 0.75, R.Base), ("lowered, %d FPS"):format(fps)
			ceiling, ceilingUntil = want, now + 300
		elseif full >= looks * 0.8 and fps >= floor * 1.1 then
			local top = math.min(R.Max, ceiling or R.Max)
			if limit < top then want, why = math.min(limit * 1.5, top), ("raised, your base was full (%d FPS)"):format(fps)
			else GF.oreText = limit >= R.Max and "at the game's maximum" or ("held at %d to keep your frame rate"):format(limit) return end
		else
			GF.oreText = full >= looks * 0.8 and ("full, but only %d FPS: not raising"):format(fps) or "fine: your base isn't filling it"
			return
		end
		local ok, n = E.setOreLimit(want)
		if ok then GF.oreText = ("%d: %s"):format(n, why) elseif n ~= "waiting" then GF.oreText = "the game refused the change" end
	end
	table.insert(E.ticks, function(now)
		if GS.oreAuto then E.oreStep(now) else from = nil end
	end)
	GF.oreLine = function()
		local n = E.oreCount()
		return n and ("%d of %d"):format(n, E.oreLimit()) or "-"
	end
end

------------------------------------------------------------------------------------------------ duplicators, stuck ores
-- The ore limit pauses droppers when it's full; copies made by an item aren't dropped, so they can go past it.
-- Two item effects copy ores (InspectLibrary.Tags): "Duplicate Ore" (its 5th value is how many times) and "Rollback" (a
-- chance on each upgrade). They sit in an item's SpecialTags, sometimes inside another effect such as "Chance".
do
	local NAMES = { ["Duplicate Ore"] = true, Rollback = true }
	local function percent(n) return ("%s%%"):format((("%.1f"):format(n * 100):gsub("%.0$", ""))) end
	local function describe(name, args)
		if name == "Rollback" then
			local c = tonumber(type(args) == "table" and args[1] or args)
			return c and (percent(c) .. " chance on every upgrade") or "a chance on every upgrade"
		end
		local n = tonumber(type(args) == "table" and args[5]) or 1
		return n > 1 and ("%d copies of each ore"):format(n) or "copies each ore"
	end
	-- what copying effect is in here, in words, or nil
	local function look(t, depth)
		for k, v in pairs(t) do
			if NAMES[k] and v ~= false then return describe(k, v) end
		end
		for _, v in pairs(t) do
			if type(v) == "table" then
				if tonumber(v[1]) and NAMES[v[2]] then return percent(v[1]) .. " chance: " .. describe(v[2], v[3]) end    -- { chance, effect, values }
				if NAMES[v[1]] then return describe(v[1], v[2]) end
				if depth < 5 then
					local found = look(v, depth + 1)
					if found then return found end
				end
			end
		end
		return nil
	end
	local known
	E.duplicators = function()
		local okM, map = pcall(function() return E.Items.GetItemMap() end)
		if not okM or type(map) ~= "table" then return {} end
		if not known then
			known = {}
			for id, it in pairs(map) do
				local tags = type(it) == "table" and it.SpecialTags
				local what = type(tags) == "table" and look(tags, 0)
				if what then known[#known + 1] = { id = tostring(id), it = it, what = what } end
			end
		end
		local placed, folder = {}, E.itemsFolder()
		for _, m in ipairs(folder and folder:GetChildren() or {}) do placed[m.Name] = (placed[m.Name] or 0) + 1 end
		local out = {}
		for _, d in ipairs(known) do
			local it, own = d.it, E.owned(d.id)
			local tier = E.Tiers and E.Tiers[it.Tier] or {}
			-- shiny versions and hidden items only once you have one
			if own > 0 or not (it.Origin or tier.Hidden) then
				local e = { id = d.id, name = tostring(it.Name or d.id), what = d.what, own = own, placed = placed[d.id] or 0 }
				local recipe = E.Recipes and (E.Recipes[d.id] or E.Recipes[tonumber(d.id)])
				if tier.Shop and it.Cost ~= nil and E.lg(it.Cost) then
					e.cost, e.can = E.lg(it.Cost), E.affords(tier.Shop, it.Cost)
					e.how = ("%s %s"):format(E.short(it.Cost), tier.Shop) .. (e.can and ", you can afford it" or "")
				elseif type(recipe) == "table" and type(recipe.Recipe) == "table" then
					local need = {}
					for _, n in ipairs(recipe.Recipe) do need[#need + 1] = ("%s %s"):format(tostring(n[2] or 1), E.nameOf(tostring(n[1]))) end
					e.how = "craft: " .. table.concat(need, " + ")
				elseif it.Weight and it.Requirement then
					e.how = ("%s, from life %s"):format(tostring(tier.Name or "reincarnating"), E.short(it.Requirement))
				else e.how = tostring(tier.Name or "not sold") end
				out[#out + 1] = e
			end
		end
		local function rank(e) return e.placed > 0 and 1 or e.own > 0 and 2 or e.can and 3 or e.cost and 4 or 5 end
		table.sort(out, function(a, b)
			local x, y = rank(a), rank(b)
			if x ~= y then return x < y end
			if a.cost and b.cost and a.cost ~= b.cost then return a.cost < b.cost end
			return a.name < b.name
		end)
		return out
	end
	local function safeText(s) return (tostring(s):gsub("[&<>]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" })) end
	GF.dupList = function()
		local list = E.duplicators()
		if #list == 0 then return "None found. The item list may still be loading." end
		local lines = {}
		for i, e in ipairs(list) do
			if i > 25 then lines[#lines + 1] = ("and %d more"):format(#list - 25) break end
			local have = e.placed > 0 and ("%d on your base"):format(e.placed) or e.own > 0 and ("you own %d, none placed"):format(e.own) or "not owned"
			lines[#lines + 1] = ("<b>%s</b>  ·  %s\n%s  ·  %s"):format(safeText(e.name), have, safeText(e.what), safeText(e.how))
		end
		return table.concat(lines, "\n\n")
	end

	-- Stuck ores. An ore that hasn't moved 1.5 studs for a while is taken off the base; the game's own ore loop sees it's
	-- gone, deletes it and tells the server (what its clear-ores button does for all of them). Only while the base is
	-- nearly full, when the space matters, and the longest stuck first, a few at a time, so the line behind can move
	-- again by itself. Gates and ore stoppers hold ores on purpose: a base with one is left alone unless you say so.
	GS.clearStuck, GS.stuckAfter, GS.stuckGates = false, 30, false
	GF.stuckText, GF.stuckCount = "-", 0
	local seen, lastLook, lastClear = setmetatable({}, { __mode = "k" }), -100, -100
	local function holds()
		local map, folder = E.Items.GetItemMap(), E.itemsFolder()
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			local tags = map[m.Name] and map[m.Name].SpecialTags
			if type(tags) == "table" and (tags.Gate or tags["Ore Stopper"]) then return true end
		end
		return false
	end
	E.stuckStep = function(now)
		if now - lastLook < 1 then return end
		if now - lastLook > 6 then table.clear(seen) end       -- was off, or the game froze: start the clocks again
		lastLook = now
		local base = LocalPlayer:GetAttribute("World") == nil and not E.baseBusy and E.base()
		local folder = base and base:FindFirstChild("Ores")
		if not folder then table.clear(seen) GF.stuckText = "paused: not on your main base" return end
		local list, stuck = folder:GetChildren(), {}
		for _, o in ipairs(list) do
			if o:IsA("BasePart") then
				local s, p = seen[o], o.Position
				-- the game reuses ore parts, so a new id on the same part is a new ore
				if not s or s.id ~= o.Name or (p - s.at).Magnitude > 1.5 then seen[o] = { id = o.Name, at = p, since = now }
				elseif now - s.since >= GS.stuckAfter then stuck[#stuck + 1] = o end
			end
		end
		if #stuck == 0 then GF.stuckText = "none stuck" return end
		if not GS.stuckGates and holds() then GF.stuckText = ("%d still, left alone: your base has a gate or ore stopper"):format(#stuck) return end
		if #list < E.oreLimit() * 0.8 then GF.stuckText = ("%d stuck, but there's still room"):format(#stuck) return end
		if now - lastClear < 2 then return end
		lastClear = now
		table.sort(stuck, function(a, b) return seen[a].since < seen[b].since end)
		for i = 1, math.min(3, #stuck) do
			seen[stuck[i]] = nil
			stuck[i].Parent = nil
			GF.stuckCount += 1
		end
		GF.stuckText = ("clearing, %d left"):format(math.max(#stuck - 3, 0))
	end
	table.insert(E.ticks, function(now)
		if GS.clearStuck then E.stuckStep(now) else GF.stuckText = "off" end
	end)
end

------------------------------------------------------------------------------------------------ ore effects
-- What every item effect does to an ore, over time. Rules from InspectLibrary.Tags (what each effect's numbers mean) and
-- ItemValues (how the game itself multiplies them out). An ore is a little record that upgrades touch at real times:
--   gains and losses over time   Empower, Growth, Shadowflame, Skeletal Imbuement, Static Shock, Weaken { x, seconds, wait }
--   gains that end in death      Overload, Poison { x, seconds, wait }, Fire { seconds }, Delay { seconds, what }
--   later payouts                Delayed Multiply, Ramping Multiplier (Until Upgrade), Delayed Fortification
--   boosts to the next upgrades  Stepped Upgrades, Noodle Bites (the one after the last destroys the ore), Smartypants
--   cures                        Cleanse, Effect Immunity, Destruction Immunity (Shield), Hungry Pyre and Freeze (fire),
--                                Blood Consumption, Rougher Times
--   reactions                    to an active effect, an upgrade's tag, how many upgrades or effect tags the ore has had,
--                                and affinities (value whenever an effect is put on, even if immunity blocks it)
-- Chances count as their average; a chance of dying counts as that share of ores lost. Values are log10.
-- Guesses, where the server's rule isn't visible, all on the safe side: the same item's timed effect doesn't stack
-- with itself while it's running, and an effect only applies when the upgrade itself still counts.
E.effects = function(X)
	local F, map, INF = {}, X.map, math.huge
	-- how careful to be: X.safe = the part of its time a deadly effect is trusted to leave an ore (0.7: a 10 s fire has to be
	-- out, or the ore sold, within 7); X.again = items keep doing harm after their limit is used up, though no more good
	local SAFE = X.safe or 1
	local function trust(name) return SAFE < 1 and X.wary and X.wary[name] and math.min(SAFE, X.wary[name]) or SAFE end
	local function lg10(n) n = tonumber(n) return n and n > 0 and math.log10(n) or 0 end
	local function lgAdd(a, b)
		if a < b then a, b = b, a end
		if b == -INF or a - b > 15 then return a end
		return a + math.log10(1 + 10 ^ (b - a))
	end
	F.lgAdd = lgAdd
	local function tab(v) return type(v) == "table" and v or {} end
	local function plain(s) return (string.lower((string.gsub(tostring(s), "_", " ")))) end

	-- only looks, or only matters to other things
	local NOTHING = {} for _, k in ipairs({ "Color", "Material", "Shape", "Sparkling", "Starburst", "Plasma", "Coal", "Value Scanner", "Tag Scanner",
		"Item Grant", "Shiny Odds", "Golden Goose", "Luminium", "Resource", "Mass Force", "Pretty Pink Princess", "Phoenix Flame",
		"Cornered", "Cauldron Brew", "Directional", "Turn", "Ramp", "Gate", "Random Conveyor Speed", "Set Item Directional Velocity",
		"Add Item Directional Velocity", "Initial Velocity", "Ore Filter", "Lap Counter", "Sender", "Receiver", "Static Specials", "Resize", "Prismatic", "Purity Visual", "Tag" }) do NOTHING[k] = true end
	-- can't be planned for, and why
	local NEVER = { ["Axis of Time"] = "sends ores back in time", Condition = "only works during its event",
		["Mysterious Collisions"] = "puts up invisible walls", ["Spider Spires"] = "only works on one ore at a time", ["Ring of Swords"] = "does something different each time",
		["Ore Stopper"] = "holds ores", Vehicle = "not a machine", Gift = "not a machine" }

	-- worked out below; anything the game adds later is left alone until it's understood
	local SETS_KNOWN = { ["Density Change"] = true, Compression = true, Transparency = true }
	local KNOWN = {} for _, k in ipairs({ "Attribute Process Reaction", "Base Multiplier", "Base Upgrade", "Blood Consumption", "Button", "Chance",
		"Cheaty Roulette", "Cleanse", "Dedicated", "Delay", "Delayed Fortification", "Delayed Multiply", "Destroy Chance", "Destruction Immunity",
		"Duplicate Ore", "Effect Affinity", "Effect Applications", "Effect Immunity", "Effect Reaction", "Effect Tag Count Reaction", "Empower", "Fire",
		"Fish Scaling", "Flawless Scaling", "Freeze", "Fright", "Gift", "Gift Scaling", "Glitch", "Growth", "Hungry Pyre", "Item Age Reaction",
		"Knock Scaling", "Multiple Effect Affinities", "Multiple Effect Immunities", "Amalgamate", "Multiple Effect Reactions", "Multiple Tag Reactions", "Multiply",
		"Noodle Bites", "Overflow", "Overload", "Pass Scaling", "Placement Roll", "Poison", "Ramping Multiplier", "Ramping Multiplier Until Upgrade",
		"Random Application", "Random Multiplier", "Robux Scaling", "Rollback", "Rougher Times", "Sacrifice", "Scale", "Shadowflame", "Skeletal Imbuement",
		"Skill Scaling", "Smartypants", "Static Shock", "Stepped Upgrades", "Stuffing Scaling", "Tag Count Reaction", "Tag Death Chance", "Tag Reaction",
		"Tailwind", "Time Reaction", "Density Change", "Density Reaction", "Compression", "Random Base Upgrade", "Collection Reaction", "Transparency", "Rekindled",
		"Life Link", "Marked for Death", "Clear Applications", "Soul Toll", "Anvils", "Unique Fish Scaling", "Vehicle", "Weaken", "Windless Boost", "Wish Scaling" }) do KNOWN[k] = true end

	-- An effect this Babel has no rule for (the game added it later): the game's own description of it (InspectLibrary.Tags,
	-- through X.describe) is read as the nearest rule there is. "x5 value" is Multiply; chances of x or / are their average;
	-- "gains x8 over 7s, then destroyed" is Overload; "a 5% chance ... destroyed" is Destroy Chance; anything that destroys
	-- ores some other way, or sells them for nothing, is left out; the rest doesn't change an ore's value and is ignored.
	-- E.readEffects keeps what was made of each one, for the window. Only ever guesses on the side of leaving things out.
	local READ = E.readEffects or {}
	E.readEffects = READ
	local function knows(name)
		return KNOWN[name] or NOTHING[name] or NEVER[name] or SETS_KNOWN[name] or name == "Multiple Applications" or string.sub(name, 1, 5) == "Candy"
	end
	F.knows = knows
	F.read = function(txt)
		if type(txt) ~= "string" or txt == "" then return "nothing" end      -- the game shows nothing for it: looks, or the ore's path
		local s = string.lower((string.gsub(string.gsub(txt, "<[^>]->", ""), "%s+", " ")))
		s = string.gsub(string.gsub(s, "\u{D7}", "*"), "\u{F7}", "/")         -- the game's times and divide signs
		local function num(p) return tonumber(string.match(s, p)) end
		if string.find(s, "worth $0", 1, true) or string.find(s, "worth nothing", 1, true) then return nil, "sells ores for nothing" end
		if string.find(s, "nothing to your ores", 1, true) or string.find(s, "only works on candy", 1, true) or string.find(s, "only for candy", 1, true) then return "nothing" end
		local secs = num("\u{231B}%s*([%d%.]+)%s*s")
		-- chances: "50% chance of x10", "50% chance of /2"
		local avg, total, chances = 0, 0, 0
		for p, op, x in string.gmatch(s, "([%d%.]+)%% chance of ([%*/])%s*([%d%.]+)") do
			p, x = tonumber(p), tonumber(x)
			if p and x and x > 0 then
				chances += 1
				total += p / 100
				avg += p / 100 * (op == "/" and 1 / x or x)
			end
		end
		local times = {} for x in string.gmatch(s, "%*%s*([%d%.]+)") do times[#times + 1] = tonumber(x) end
		local over = {} for x in string.gmatch(s, "/%s*([%d%.]+)") do over[#over + 1] = tonumber(x) end
		local scales = string.find(s, "for each", 1, true) or string.find(s, "for every", 1, true) or string.find(s, " per ", 1, true)
		local deadly = false
		for _, w in ipairs({ "destroy", "on fire", "enflame", "burn", "explode", "kill", "vanish", "disintegrat" }) do
			if string.find(s, w, 1, true) then deadly = true break end
		end
		local lose = num("lose ([%d%.]+)%%")
		if deadly then
			local p = num("([%d%.]+)%% chance")
			if p and chances == 0 then return "Destroy Chance", { math.clamp(p / 100, 0, 1) } end
			if secs and secs > 0 then
				local m = times[1] or 1
				if lose then m *= math.max(1 - lose / 100, 0.01) end
				return "Overload", { m, secs }
			end
			return nil, "destroys ores in a way Babel can't plan for"
		end
		if chances > 0 then return "Multiply", { math.max(avg + math.max(1 - total, 0), 1e-9) } end
		if scales then return "nothing" end                     -- grows with something Babel can't see: counted as nothing, never as a loss
		if #times == 1 and #over == 0 and times[1] and times[1] > 0 then return "Multiply", { times[1] } end
		if #over == 1 and #times == 0 and over[1] and over[1] > 0 then return "Multiply", { 1 / over[1] } end
		if lose and #times == 0 then return "Multiply", { math.max(1 - lose / 100, 0.01) } end
		-- several figures (a range, a scale): the least of them, so it's never counted as more than it might be
		if #times + #over > 1 then
			local least = math.huge
			for _, x in ipairs(times) do if x > 0 then least = math.min(least, x) end end
			for _, x in ipairs(over) do if x > 0 then least = math.min(least, 1 / x) end end
			if least < math.huge then return "Multiply", { least } end
		end
		if lose then return "Multiply", { math.max(1 - lose / 100, 0.01) } end
		return "nothing"
	end
	-- the effect as Babel will treat it: its own name if known, the nearest rule, false for "changes nothing", or a name that's
	-- left out with the reason (in NEVER). Inside chances and multiple effects, one that can't be planned for counts as a death.
	local settle
	local function inner(name, a)
		local n2, a2 = settle(name, a)
		if n2 and NEVER[n2] and not knows(name) then return "Destroy Chance", { 1 } end
		return n2, a2
	end
	settle = function(name, a)
		if knows(name) then
			if name == "Multiple Applications" then
				local keep = {}
				for _, v in pairs(tab(a)) do
					v = tab(v)
					local n2, a2 = inner(tostring(v[1]), tab(v[2]))
					if n2 then keep[#keep + 1] = { n2, a2 } end
				end
				return name, keep
			elseif name == "Chance" or name == "Random Application" then
				local keep = {}
				for _, c in pairs(tab(a)) do
					c = tab(c)
					local n2, a2
					if c[2] ~= nil then n2, a2 = inner(tostring(c[2]), tab(c[3])) end
					keep[#keep + 1] = { c[1], n2 or "Color", a2 or {} }
				end
				return name, keep
			end
			return name, a
		end
		-- no way to ask the game (offline, or its library isn't loaded): left out, as before
		local ok, txt = pcall(function() if not X.describe then error("no descriptions", 0) end return X.describe(name, a) end)
		if not ok then
			local left = "?" .. name
			NEVER[left] = "has an effect Babel doesn't know: " .. name
			return left, a
		end
		txt = type(txt) == "string" and txt or nil
		local as, args = F.read(txt)
		if READ[name] == nil then READ[name] = { text = txt, as = as, args = as and args or nil, why = not as and args or nil } end
		if as == "nothing" then return false end
		if as then return as, args end
		local left = "?" .. name
		NEVER[left] = (args or "has an effect Babel doesn't know") .. ": " .. name
		return left, a
	end
	-- an item's effects for one of its upgrade zones: { name, values } with shiny bonuses worked in
	local lists = {}
	local function effectsOf(id, zone)
		local key = id .. ":" .. (zone or 0)
		local out = lists[key]
		if out then return out end
		out = {}
		lists[key] = out
		local it, shiny = map[id], X.shiny(id)
		local function add(tags)
			for k, v in pairs(tab(tags)) do
				local args = type(v) == "table" and table.clone(v) or { v }
				local which = shiny ~= 1 and tab(it.ShinyTags)[k] or nil
				for _, i in pairs(type(which) == "table" and which or { which }) do if type(args[i]) == "number" then args[i] *= shiny end end
				local name, use = settle((string.gsub(tostring(k), "<%d+>$", "")), args)
				if name then out[#out + 1] = { name, use } end
			end
		end
		add(it.SpecialTags)
		if zone then add(it["SpecialTags" .. zone]) end
		table.sort(out, function(a, b) return a[1] < b[1] end)
		return out
	end
	F.effectsOf = effectsOf

	-- multipliers that are the same wherever the item stands (as a plain number)
	local function steady(name, a)
		if name == "Multiply" or name == "Windless Boost" then return tonumber(a[1]) or 1 end
		if name == "Random Multiplier" then return ((tonumber(a[1]) or 1) + (tonumber(a[2]) or 1)) / 2 end
		if name == "Time Reaction" or name == "Overflow" then return (1 + (tonumber(a[1]) or 1)) / 2 end
		if name == "Item Age Reaction" then return 1 + ((tonumber(a[1]) or 1) - 1) * math.min(1, (X.age or 1800) / math.max(tonumber(a[2]) or 1, 1)) end
		if name == "Pass Scaling" then return (tonumber(a[2]) or 1) / math.max(tonumber(a[3]) or 1, 1e-9) end
		if name == "Button" then return X.buttons and tonumber(a[1]) or 1 end
		-- every use goes to a random ore on the base: with ores always coming, each gets about as many as it gives
		if name == "Random Base Upgrade" then return tonumber(a[1]) or 1 end
		-- one ore is linked and the others give it a part of their value: not lost for good, but counted as gone
		if name == "Life Link" then return 1 - math.clamp(((tonumber(a[2]) or 0.2) + (tonumber(a[3]) or 0.1)) / 2, 0, 0.9) end
		if name == "Amalgamate" then return 1 end                                                     -- borrows its neighbours' effects: not counted on
		if name == "Anvils" then return (X.age or 1800) >= 60 and tonumber(a[1]) or 1 end            -- at its most after a few dozen ores
		if name == "Collection Reaction" then return math.max((tonumber(a[1]) or 1) * (X.collection or 0), 0.01) end      -- x times the share of the collection you have
		if name == "Rekindled" then return X.phoenix or 1 end                                        -- Reignited items, with a Reignition standing
		if X.scaling then
			local ok, m = pcall(X.scaling, name, a)
			if ok and tonumber(m) and m > 0 then return m end
		end
		return nil
	end
	-- several effects in one: { { name, arguments }, ... }
	local function parts(name, a)
		if name ~= "Multiple Applications" then return { { name, tab(a) } } end
		local out = {}
		for _, v in pairs(tab(a)) do v = tab(v) if v[1] then out[#out + 1] = { v[1], tab(v[2]) } end end
		return out
	end
	local DEADLY = { Fire = true, Overload = true, Poison = true }
	local HARMS = { Fire = true, Overload = true, Poison = true, Weaken = true, Delay = true, ["Noodle Bites"] = true, ["Destroy Chance"] = true, ["Tag Death Chance"] = true,
		Sacrifice = true, ["Cheaty Roulette"] = true }
	local CURES = { Cleanse = true, ["Effect Immunity"] = true, ["Multiple Effect Immunities"] = true, ["Destruction Immunity"] = true, ["Hungry Pyre"] = true,
		["Blood Consumption"] = true, Freeze = true, ["Rougher Times"] = true, ["Clear Applications"] = true }

	-- what kind of item this is for the planner:
	--   bonus = log10 of its steady extras, order = its place in the line matters, harm / cure = what it does, never = why not
	local kinds, about = {}, {}
	local SETS = { ["Density Change"] = "Density Reaction", Compression = "Density Reaction", Transparency = "Skeletal Imbuement" }
	local function around(name)                                  -- is there one to be had?
		if about[name] == nil then
			about[name] = false
			for id, it in pairs(map) do
				if type(it.SpecialTags) == "table" and it.SpecialTags[name] ~= nil and not it.World and (X.owned(id) > 0 or it.Cost ~= nil and X.shop(it)) then about[name] = true break end
			end
		end
		return about[name]
	end
	F.kind = function(id)
		local k = kinds[id]
		if k then return k end
		k = { bonus = 0, at = {} }
		kinds[id] = k
		local function look(list, zone)
			local function more(x) if zone then k.at[zone] = (k.at[zone] or 0) + x else k.bonus += x end end
			for _, e in ipairs(list) do
				local name, a = e[1], e[2]
				if NEVER[name] then k.never = NEVER[name]
				elseif string.sub(name, 1, 5) == "Candy" then k.never = "only for Halloween candy"
				elseif NOTHING[name] or SETS[name] and not around(SETS[name]) then -- no difference
				elseif not KNOWN[name] then k.never = "has an effect Babel doesn't know: " .. name
				elseif name == "Scale" then k.scale = (k.scale or 1) * (tonumber(a[1]) or 1)
				elseif name == "Duplicate Ore" then k.copies = (k.copies or 0) + (tonumber(a[5]) or 1)
				else
					local m = steady(name, a)
					if m then more(math.log10(m))
					elseif name == "Chance" or name == "Random Application" then
						local avg, easy, total = 0, true, 0
						for _, c in pairs(a) do
							c = tab(c)
							local p = name == "Chance" and (tonumber(c[1]) or 0) or 1
							total += p
							local x = c[2] == "Multiply" and tonumber(tab(c[3])[1]) or nil
							if x then avg += p * x else
								easy = false
								for _, y in ipairs(parts(c[2], c[3])) do if HARMS[y[1]] then k.harm = true end end
							end
						end
						if easy and total > 0 then k.easy = k.easy or {}; k.easy[name] = true; more(math.log10(name == "Chance" and math.max(avg + math.max(1 - total, 0), 1e-9) or avg / total)) else k.order = true end
					else
						k.order = true
						if HARMS[name] then k.harm = true end
						if name == "Placement Roll" then
							for _, r in pairs(a) do for _, v in pairs(tab(tab(r)[2])) do if HARMS[tab(v)[1]] then k.harm = true end end end
						end
						if CURES[name] then k.cure = true end
					end
				end
			end
		end
		look(effectsOf(id))
		for z = 1, 8 do if map[id]["SpecialTags" .. z] then
			local own, all = {}, {}                                   -- only what this zone has beyond the item's own
			for _, x in ipairs(effectsOf(id)) do all[x[1]] = true end
			for _, x in ipairs(effectsOf(id, z)) do if not all[x[1]] then own[#own + 1] = x end end
			look(own, z)
		end end
		return k
	end

	-- every effect it can put on an ore, however deep it's tucked away
	F.gives = function(id)
		local out = {}
		local function deep(a, depth)
			for _, v in pairs(tab(a)) do
				if type(v) == "string" then out[v] = true elseif type(v) == "table" and depth < 6 then deep(v, depth + 1) end
			end
		end
		for z = 0, 8 do if z == 0 or map[id]["SpecialTags" .. z] then
			for _, x in ipairs(effectsOf(id, z > 0 and z or nil)) do
				local name, a = x[1], x[2]
				if name == "Delay" then out[tostring(a[2])] = true
				elseif name == "Chance" or name == "Random Application" or name == "Placement Roll" then deep(a, 0)
				elseif name == "Effect Applications" then for _, c in pairs(a) do c = tab(c) if c[2] then out[tostring(c[2])] = true end end
				else out[name] = true end
			end
		end end
		return out
	end
	F.wants = function(id)
		local out = {}
		for z = 0, 8 do if z == 0 or map[id]["SpecialTags" .. z] then
			for _, x in ipairs(effectsOf(id, z > 0 and z or nil)) do
				local name, a = x[1], x[2]
				if name == "Density Reaction" then out["Density Change"], out.Compression = true, true
				elseif name == "Skeletal Imbuement" then out.Transparency = true
				elseif name == "Effect Reaction" or name == "Effect Affinity" then out[tostring(a[2])] = true
				elseif name == "Multiple Effect Reactions" or name == "Multiple Effect Affinities" then for _, r in pairs(a) do r = tab(r) if r[2] then out[tostring(r[2])] = true end end
				elseif name == "Effect Applications" then for _, r in pairs(a) do r = tab(r) if r[1] then out[tostring(r[1])] = true end end
				elseif name == "Blood Consumption" then for _, h in ipairs({ "Fire", "Poison", "Weaken", "Overload" }) do out[h] = true end
				elseif name == "Hungry Pyre" then out.Fire = true end
			end
		end end
		return out
	end

	-- the plain upgrade in each zone: { tag, limit, v = log10, times, cash, low, high }
	local rulesOf = {}
	F.rules = function(id)
		local r = rulesOf[id]
		if r then return r end
		r = {}
		rulesOf[id] = r
		local it, shiny = map[id], X.shiny(id)
		if it.Type ~= "Upgrader" then return r end
		local function part(key, n) local v = n ~= 1 and it[key .. n] or nil if v == nil then v = it[key] end return v end
		local bonus = F.kind(id).bonus
		for n = 1, math.max(tonumber(it.UpgraderCount) or 1, 8) do
			if n <= (tonumber(it.UpgraderCount) or 1) or it["Value" .. n] ~= nil or it["Tag" .. n] ~= nil or it["Limit" .. n] ~= nil then
				local v = X.lg(part("Value", n))
				if v then
					local cash = part("IsCashLimit", n)
					local q = { tag = tostring(part("Tag", n) or id), times = part("Operator", n) ~= 2, cash = cash and true or false }
					q.v = (q.times and math.abs(v) < 1e-9 and 0 or v + math.log10(shiny)) + (q.times and bonus + (F.kind(id).at[n] or 0) or 0)
					if cash then
						-- works only between a lowest and a highest ore value
						q.high = lgAdd((X.lg(part("Limit", n)) or -INF) + math.log10(shiny), X.cashAdd)
						q.low = type(cash) == "table" and X.lg(cash) or -INF
						if q.low > -INF and X.cashLow > -INF then q.low = q.low <= X.cashLow and -INF or q.low + math.log10(math.max(1 - 10 ^ (X.cashLow - q.low), 1e-9)) end
					else q.limit = tonumber(part("Limit", n)) or 1 end
					r[n] = q
				end
			end
		end
		return r
	end

	F.new = function(v)
		return { v = v or 0, t = 0, n = 0, used = {}, got = {}, fx = {}, tags = 0, immune = {}, like = {}, shield = 0, boosts = {}, late = {}, ramp = {}, live = 0, dup = 0, roll = 0, rolls = 0,
			size = 1, dense = 1, clear = 0, notes = {} }
	end
	-- something tries to destroy the ore, for sure or with chance p
	local function strike(o, why, by, p)
		p = p or 1
		if o.shield >= p then
			o.shield -= p
			o.notes[#o.notes + 1] = { by, why, "a shield" }
			return
		end
		if o.shrug and o.shrug.n > 0 then
			o.shrug.n -= p
			p *= 1 - o.shrug.p
		end
		if p >= 0.999 then o.dead, o.deadBy = why, by
		else o.live += math.log10(1 - p) end
	end
	local function active(o, name) for _, e in pairs(o.fx) do if e.name == name then return e end end return nil end
	local function remove(o, name, how)
		for k, e in pairs(o.fx) do if e.name == name and not (e.sure and o.t < e.sure) then
			o.fx[k] = nil
			if e.kill then o.notes[#o.notes + 1] = { e.by, name, how } end
		end end
	end
	-- what keeps an ore from a destruction that's put on it like any other effect (Delay, Destroy)
	local put
	local function settle(o, e, t)                              -- the part of a timed effect that has happened by t
		if e.m == 0 then return end
		local part = e.dur > 0 and math.clamp((t - e.from) / e.dur, 0, 1) or (t >= e.from and 1 or 0)
		if part > e.done then o.v += e.m * (part - e.done); e.done = part end
	end
	local function advance(o, t)
		if next(o.fx) == nil and o.late[1] == nil then o.t = t return end      -- nothing going on
		while not o.dead do
			local at, key, late = t, nil, nil
			for k, e in pairs(o.fx) do if e.ends <= at then at, key, late = e.ends, k, nil end end
			for i, l in ipairs(o.late) do if l.at <= at then at, key, late = l.at, nil, i end end
			for _, e in pairs(o.fx) do settle(o, e, at) end
			o.t = at
			if late then
				local l = table.remove(o.late, late)
				if l.m then o.v += l.m else put(o, l.what, l.by, l.args, l.sure, l.p) end
			elseif key then
				local e = o.fx[key]
				o.fx[key] = nil
				if e.kill then strike(o, e.name, e.by, e.p) end
			else break end
		end
	end
	F.advance = advance

	local TIMED = { Empower = 1, Growth = 1, Weaken = 1, Overload = 1, Poison = 1, Shadowflame = 1, ["Skeletal Imbuement"] = 1, ["Static Shock"] = 1 }
	local function share(p, m) return p >= 0.999 and lg10(m) or lg10(1 - p + p * (tonumber(m) or 1)) end
	-- an effect is put on the ore (p: on that share of the ores)
	put = function(o, name, by, a, sure, p)
		a, p = tab(a), p or 1
		for _, l in ipairs(o.like) do if l.name == name and l.n > 0 and l.ends >= o.t then o.v += share(p, 10 ^ l.m); l.n -= p end end
		local im = o.immune[name]
		if im and im.n > 0 and im.ends >= (sure or o.t) then
			im.n -= p
			if DEADLY[name] or name == "Destroy" then o.notes[#o.notes + 1] = { by, name, "immunity" } end
			return
		end
		if name == "Multiply" then o.v += share(p, a[1]) return end
		if name == "Destroy" then strike(o, "Destroy", by, p) return end
		if name == "Fire" then
			local pyre = o.pyre
			if pyre and pyre.n > 0 and pyre.ends >= (sure or o.t) then
				o.v += share(p, 10 ^ pyre.m)
				pyre.n -= p
				o.notes[#o.notes + 1] = { by, name, "Hungry Pyre" }
				return
			end
			if active(o, "Growth") then strike(o, "Fire", by, p) return end
			do
				local on = active(o, "Fire")
				if on then                                               -- burning already; more of them now, if it was only some
					if on.p then on.p = on.p + p - on.p * p if on.p >= 0.999 then on.p = nil end end
					return
				end
			end
			local dur = tonumber(a[1]) or 5
			o.tags += math.floor(dur / 2)
			o.fx.Fire = { name = "Fire", by = by, m = 0, done = 1, from = o.t, dur = dur, ends = o.t + dur * trust("Fire"), kill = true, sure = sure, p = p < 0.999 and p or nil }
			return
		end
		if TIMED[name] then
			local key = name .. ":" .. tostring(by)
			if o.fx[key] then return end
			local m, dur, wait = tonumber(a[1]) or 1, tonumber(a[2]) or 0, tonumber(a[3]) or 0
			if name == "Shadowflame" then local ok, x = pcall(X.scaling, name, a) m = ok and tonumber(x) or 1
			elseif name == "Skeletal Imbuement" then
				-- the more see-through the ore, the more it gains: { solid, at the half way mark, seconds, half way mark, all the way }
				local half = tonumber(a[4]) or 0.5
				local mid, top = tonumber(a[2]) or m, tonumber(a[5]) or tonumber(a[2]) or m
				m = o.clear <= half and m + (mid - m) * o.clear / math.max(half, 1e-9) or mid + (top - mid) * (o.clear - half) / math.max(1 - half, 1e-9)
				dur, wait = tonumber(a[3]) or 0, 0
			elseif name == "Static Shock" then m, dur, wait = (tonumber(a[2]) or 1) ^ ((tonumber(a[3]) or 1) / 2), (tonumber(a[1]) or 1) * (tonumber(a[3]) or 1), 0 end
			o.tags += dur
			local kill = name == "Overload" or name == "Poison"
			if o.barren and m > 1 then m = 1 end
			o.fx[key] = { name = name, by = by, p = p < 0.999 and p or nil, m = share(p, m), done = 0, from = o.t + wait, dur = dur, ends = o.t + (wait + dur) * (kill and trust(name) or 1), kill = kill, sure = sure }
		end
	end

	local function had(o, tag, times)
		local n = 0
		local want = plain(tag)
		for t, c in pairs(o.got) do if plain(t) == want then n += c end end
		return n >= (tonumber(times) or 1)
	end
	local function climb(count, a)                              -- { most, at, start, above }
		local start, above = tonumber(a[3]) or 1, tonumber(a[4]) or 0
		local span = math.max((tonumber(a[2]) or 1) - above, 1e-9)
		return start + ((tonumber(a[1]) or 1) - start) * math.clamp((count - above) / span, 0, 1)
	end
	local apply
	-- affinities answer to any effect put on the ore, the friendly ones too
	local function answer(o, name)
		for _, l in ipairs(o.like) do if l.name == name and l.n > 0 and l.ends >= o.t then o.v += l.m; l.n -= 1 end end
	end
	-- One of several things happens. What it's worth counts as the average; what does harm is put on that share of the ores, so that a
	-- cure, an immunity or a quick sale saves them just like any others.
	local function outcomes(o, id, list, chance, only)
		local total = 0
		for _, c in pairs(list) do total += chance and (tonumber(tab(c)[1]) or 0) or 1 end
		if total <= 0 then return end
		local avg, harm = chance and math.max(1 - total, 0) or 0, nil
		for _, c in pairs(list) do
			c = tab(c)
			local p = chance and (tonumber(c[1]) or 0) or 1 / total
			local m = 1
			for _, x in ipairs(parts(c[2], c[3])) do
				local name, a = x[1], x[2]
				if name == "Multiply" or name == "Empower" or name == "Growth" then m *= tonumber(a[1]) or 1
				elseif name == "Random Multiplier" then m *= ((tonumber(a[1]) or 1) + (tonumber(a[2]) or 1)) / 2
				elseif HARMS[name] or name == "Destroy" or p > 0.999 then harm = harm or {}; harm[#harm + 1] = { name, a, p } end
			end
			avg += p * m
		end
		if avg > 0 and not only then o.v += math.log10(avg) end
		for _, h in ipairs(harm or {}) do
			if o.dead then return end
			if TIMED[h[1]] or h[1] == "Fire" or h[1] == "Destroy" then put(o, h[1], id, h[2], nil, h[3])
			elseif h[1] == "Destroy Chance" then strike(o, h[1], id, h[3] * math.clamp(tonumber(h[2][1]) or 0, 0, 1))
			elseif h[3] > 0.999 and not only then apply(o, id, h[1], h[2]) end
		end
	end
	-- something that was still to come (a Destroy with a fuse) is taken back
	local function unlate(o, name, how)
		for i = #o.late, 1, -1 do
			local l = o.late[i]
			if l.what == name then
				table.remove(o.late, i)
				o.notes[#o.notes + 1] = { l.by, name, how }
			end
		end
	end
	local function immunity(o, name, dur, n)
		local im = o.immune[name]
		o.immune[name] = { n = tonumber(n) or INF, ends = o.t + (tonumber(dur) or INF) * trust(name) }
		if im and im.n == INF and im.ends == INF then o.immune[name] = im end
		if active(o, name) then remove(o, name, "immunity"); o.immune[name].n -= 1 end
	end
	local HARMFUL = { "Poison", "Fire", "Weaken", "Overload" }

	-- one effect of one item, the moment it upgrades an ore (or sells it)
	apply = function(o, id, name, a)
		if NOTHING[name] or NEVER[name] then return end
		if name == "Tag Reaction" then if had(o, a[2], a[3]) then o.v += lg10(a[1]) end
		elseif name == "Multiple Tag Reactions" then for _, r in pairs(a) do r = tab(r) if r[2] and had(o, r[2], r[3]) then o.v += lg10(r[1]) end end
		elseif name == "Effect Reaction" then local e = active(o, a[2]) if e then o.v += share(e.p or 1, a[1]) end
		elseif name == "Multiple Effect Reactions" then for _, r in pairs(a) do r = tab(r) local e = r[2] and active(o, r[2]) if e then o.v += share(e.p or 1, r[1]) end end
		elseif name == "Tag Count Reaction" then o.v += lg10(climb(o.n, a))
		elseif name == "Effect Tag Count Reaction" then o.v += lg10(climb(o.tags, a))
		elseif name == "Attribute Process Reaction" then o.owed = o.owed or {}; o.owed[id] = a      -- paid when it's sold
		elseif name == "Soul Toll" then o.toll = o.toll or {}; o.toll[id] = lg10(a[1])              -- so is this, once enough ores have died
		elseif name == "Blood Consumption" then
			local any = false
			for _, h in ipairs(HARMFUL) do if active(o, h) then remove(o, h, "Blood Consumption"); any = true end end
			if any then o.v += lg10(a[1]) end
		elseif name == "Cleanse" then for _, h in pairs(a) do remove(o, h, "a cleanse") end
		elseif name == "Clear Applications" then for _, h in pairs(a) do remove(o, h, "a cleanse") unlate(o, h, "a cleanse") end
		elseif name == "Density Change" then o.dense *= tonumber(a[1]) or 1
		elseif name == "Compression" then                           -- smaller, but as heavy as before
			local k = math.max(tonumber(a[1]) or 1, 0.05)
			o.dense /= k ^ 3
			o.size *= k
		elseif name == "Density Reaction" then
			-- up to { x at density y }. A fresh ore has 0.5728 (measured: it gives 1.229 of { 3, 5 } to every kind of ore)
			o.v += lg10(1 + ((tonumber(a[1]) or 1) - 1) * math.min(0.5728 * o.dense / math.max(tonumber(a[2]) or 1, 1e-9), 1))
		elseif name == "Transparency" then o.clear = math.clamp(tonumber(a[1]) or 0, 0, 1)
		elseif name == "Tailwind" then
			if not (o.wind and o.wind.ends > o.t) then o.winded = true end
			o.wind = { ends = o.t + (tonumber(a[3]) or 0), part = math.clamp(tonumber(a[1]) or 1, 0.01, 1) }
		elseif name == "Effect Immunity" then immunity(o, a[1], a[2], a[3])
		elseif name == "Multiple Effect Immunities" then for _, r in pairs(a) do r = tab(r) if r[1] then immunity(o, r[1], r.duration, r.stacks) end end
		elseif name == "Effect Affinity" then
			o.like[#o.like + 1] = { name = a[2], m = lg10(a[1]), ends = o.t + (tonumber(a[3]) or INF), n = tonumber(a[4]) or INF }
		elseif name == "Multiple Effect Affinities" then
			for _, r in pairs(a) do r = tab(r) if r[2] then o.like[#o.like + 1] = { name = r[2], m = lg10(r[1]), ends = o.t + (tonumber(r[3]) or INF), n = tonumber(r[4]) or INF } end end
		elseif name == "Destruction Immunity" then o.shield += tonumber(a[1]) or 1
		elseif name == "Rougher Times" then if not o.shrug then o.shrug = { p = math.clamp(tonumber(a[1]) or 0, 0, 1), n = tonumber(a[2]) or INF } end
		elseif name == "Freeze" then answer(o, "Freeze")
			local burning = o.fx.Fire
			o.fx.Fire = nil
			immunity(o, "Fire", a[1], a[2])
			o.fx.Fire = burning
			local long = tonumber(a[1]) or 5
			o.fx.Freeze = { name = "Freeze", by = id, m = 0, done = 1, from = o.t, dur = long, ends = o.t + long }      -- some items react to it
		elseif name == "Hungry Pyre" then
			o.pyre = { m = lg10(a[1]), n = tonumber(a[2]) or 1, ends = o.t + (tonumber(a[3]) or INF) * SAFE }
			if active(o, "Fire") then remove(o, "Fire", "Hungry Pyre"); o.v += o.pyre.m; o.pyre.n -= 1 end
		elseif name == "Delayed Multiply" then o.late[#o.late + 1] = { at = o.t + (tonumber(a[2]) or 10), m = lg10(a[1]), by = id }
		elseif name == "Delay" then
			local wait = tonumber(a[1]) or 0
			if wait <= 0 then put(o, a[2], id, { a[3] }) else o.late[#o.late + 1] = { at = o.t + wait * ((a[2] == "Destroy" or HARMS[a[2]]) and trust(a[2]) or 1), what = a[2], args = { a[3] }, by = id, sure = SAFE < 1 and HARMS[a[2]] and o.t + wait or nil } end
		elseif name == "Ramping Multiplier" then
			local from = o.ramp.every
			if from then o.v += lg10(1 + ((tonumber(a[1]) or 1) - 1) * math.clamp((o.t - from) / math.max(tonumber(a[2]) or 1, 1e-9), 0, 1)) end
			o.ramp.every = o.t
		elseif name == "Ramping Multiplier Until Upgrade" then o.ramp.next = { from = o.t, m = tonumber(a[1]) or 1, dur = math.max(tonumber(a[2]) or 1, 1e-9) }
		elseif name == "Stepped Upgrades" then
			local list = {}
			for i = 0, (tonumber(a[3]) or 1) - 1 do list[#list + 1] = lg10((tonumber(a[1]) or 1) + (tonumber(a[2]) or 0) * i) end
			o.boosts[#o.boosts + 1] = { list = list, i = 0, only = a[4] and true or false }
		elseif name == "Noodle Bites" then
			local list = {}
			for _, m in ipairs(type(a[1]) == "table" and a[1] or a) do list[#list + 1] = o.barren and 0 or lg10(m) end
			o.boosts[#o.boosts + 1] = { list = list, i = 0, kills = true, by = id }
		elseif name == "Delayed Fortification" then
			local list, n = {}, tonumber(a[3]) or 1
			for i = 1, n do list[i] = lg10(a[2]) + (i == n and lg10(a[1]) or 0) end
			o.boosts[#o.boosts + 1] = { list = list, i = 0 }
		elseif name == "Smartypants" then
			local list = {}
			for i = 1, tonumber(a[2]) or 0 do list[i] = lg10(1 + (tonumber(a[1]) or 0) * (X.smart or 0)) end
			o.boosts[#o.boosts + 1] = { list = list, i = 0, only = true }
		elseif name == "Sacrifice" then
			-- some die, the rest gain: worth it on average, as long as they aren't sold first
			local live = tonumber(a[3]) or 0.5
			strike(o, "Sacrifice", id, 1 - live)
			o.late[#o.late + 1] = { at = o.t + (tonumber(a[2]) or 1), m = lg10(a[1]), by = id }
		elseif name == "Destroy Chance" then strike(o, "Destroy Chance", id, math.clamp(tonumber(a[1]) or 0, 0, 1))
		elseif name == "Tag Death Chance" then strike(o, name, id, math.clamp(climb(o.n, { a[1], a[2], a[3] or 0, a[4] }), 0, 1))
		elseif name == "Cheaty Roulette" then
			local p = math.clamp(tonumber(a[2]) or 0, 0, 1)
			if not (o.immune.Weaken and o.immune.Weaken.n > 0) then o.v += lg10(1 - p + p * (tonumber(a[1]) or 1)) end
		elseif name == "Fright" then o.v += lg10(1 + math.clamp(tonumber(a[1]) or 0, 0, 1) * ((tonumber(a[3]) or 1) - 1))
		elseif name == "Effect Applications" then for _, r in pairs(a) do r = tab(r) local e = r[1] and active(o, r[1]) if e then if r[2] == "Destroy" then put(o, "Destroy", id, nil, nil, e.p) else apply(o, id, r[2], tab(r[3])) end end end
		elseif name == "Base Multiplier" then
			o.once = o.once or {}
			if not o.once[id] then o.once[id] = true; o.v += lg10(a[1]) end
		elseif name == "Rollback" then o.roll = math.max(o.roll, tonumber(a[1]) or 0)
		elseif name == "Base Upgrade" then if a[3] == nil then o.v += lg10(a[1]) end
		elseif name == "Duplicate Ore" then o.dup += math.log10(1 + (tonumber(a[5]) or 1))
		elseif name == "Scale" then o.size *= tonumber(a[1]) or 1
		elseif name == "Chance" then outcomes(o, id, a, true)
		elseif name == "Random Application" then outcomes(o, id, a, false)
		elseif name == "Placement Roll" then
			local avg, n = 0, 0
			for _, r in pairs(a) do
				local m = 1
				for _, v in pairs(tab(tab(r)[2])) do v = tab(v) if v[1] == "Multiply" or v[1] == "Empower" then m *= tonumber(tab(v[2])[1]) or 1 end end
				avg += m
				n += 1
			end
			if n > 0 and avg > 0 and not o.barren then o.v += math.log10(avg / n) end
			for _, r in pairs(a) do for _, v in pairs(tab(tab(r)[2])) do
				v = tab(v)
				if not o.dead and (DEADLY[v[1]] or v[1] == "Destroy") then put(o, v[1], id, v[2], nil, 1 / math.max(n, 1)) end
			end end
		elseif TIMED[name] or name == "Fire" or name == "Destroy" then put(o, name, id, a) end
	end

	F.mark = function(o, id, name, a) apply(o, id, name, a) end
	-- an ore as it is now, to go back to
	F.copy = function(o)
		local function deep(t)
			local c = table.clone(t)
			for k, v in pairs(c) do if type(v) == "table" and k ~= "list" and k ~= "args" then c[k] = deep(v) end end
			return c
		end
		return deep(o)
	end
	-- F.aura = { at = seconds after it drops, m = log10 }: a boost the whole base gets from somewhere else (Luminium Pillars)
	F.born = function(o, id)
		local A = F.aura
		if A then o.late[#o.late + 1] = { at = o.t + A.at, m = A.m, by = A.by } end
		for _, e in ipairs(effectsOf(id)) do
			if not steady(e[1], e[2]) and e[1] ~= "Duplicate Ore" and e[1] ~= "Base Upgrade" then apply(o, id, e[1], e[2]) end
			if o.dead then return end
		end
	end
	-- an item whose limit is used up (or whose cash limit is passed): no more good, but maybe more harm
	local STILL = { Fire = true, Overload = true, Poison = true, Weaken = true, Delay = true, ["Noodle Bites"] = true, ["Destroy Chance"] = true }
	local function linger(o, id, zone)
		if not X.again or not F.kind(id).harm then return end
		o.barren = true
		for _, e in ipairs(effectsOf(id, zone)) do
			local name, a = e[1], e[2]
			if STILL[name] and not (name == "Delay" and a[2] ~= "Destroy" and not HARMS[a[2]]) then apply(o, id, name, a)
			elseif name == "Chance" or name == "Random Application" then outcomes(o, id, a, name == "Chance", true)
			elseif name == "Placement Roll" then apply(o, id, name, a) end
			if o.dead then break end
		end
		o.barren = nil
	end
	-- what a zone does, worked out once: its rule and the effects that depend on the moment
	local ready = {}
	local function compiled(id, zone)
		local z = ready[id]
		if not z then z = {} ready[id] = z end
		local c = z[zone]
		if c then return c end
		local rules = F.rules(id)
		local easy = F.kind(id).easy
		c = { rule = rules[zone] or rules[1] or false, harm = F.kind(id).harm }
		for _, e in ipairs(effectsOf(id, zone)) do
			if e[1] == "Windless Boost" then c.calm = lg10(e[2][1]) elseif e[1] == "Tailwind" then c.gust = true end
		end
		for _, e in ipairs(effectsOf(id, zone)) do
			if not steady(e[1], e[2]) and not (easy and easy[e[1]]) and not NOTHING[e[1]] and not NEVER[e[1]] then c[#c + 1] = e end
		end
		z[zone] = c
		return c
	end
	-- an ore passes an upgrade zone at time t. True when the upgrade counted.
	F.touch = function(o, id, zone, t)
		if t > o.t then advance(o, t) end
		if o.dead then return false end
		local z = ready[id]
		local c = z and z[zone] or compiled(id, zone)
		local r = c.rule
		if not r then return false end
		if r.cash then if o.v >= r.high or o.v < r.low then if c.harm then linger(o, id, zone) end return false end
		else
			local u = o.used[r.tag] or 0
			if u >= r.limit then if c.harm then linger(o, id, zone) end return false end
			o.used[r.tag] = u + 1
		end
		local next = o.ramp.next
		if next then
			o.v += lg10(1 + (next.m - 1) * math.clamp((o.t - next.from) / next.dur, 0, 1))
			o.ramp.next = nil
		end
		o.v = r.times and o.v + r.v or lgAdd(o.v, r.v)
		if o.winded and r.times then
			if c.calm then o.v -= c.calm end
			if o.wind.ends > o.t and r.v - (c.calm or 0) > 0.176 and not c.gust then o.v += math.log10(o.wind.part) end
		end
		for i = #o.boosts, 1, -1 do
			local b = o.boosts[i]
			if not b.only or (r.times and r.v > 0) then
				b.i += 1
				if b.i <= #b.list then o.v += b.list[b.i] end
				if b.i > #b.list then
					table.remove(o.boosts, i)
					if b.kills then strike(o, "Noodle Bites", b.by) end
				elseif b.i == #b.list and not b.kills then table.remove(o.boosts, i) end
			end
		end
		if o.dead then return true end
		o.n += 1
		o.got[r.tag] = (o.got[r.tag] or 0) + 1
		if o.roll > 0 then o.rolls += o.roll end
		for i = 1, #c do
			local e = c[i]
			apply(o, id, e[1], e[2])
			if o.dead then return true end
		end
		return true
	end
	-- an ore reaches a furnace at time t: log10 of what it sells for, copies and losses included; nil if it's dead
	F.sell = function(o, id, t)
		advance(o, t)
		if o.dead then return nil end
		for _, e in pairs(o.fx) do if e.kill then o.notes[#o.notes + 1] = { e.by, e.name, "being sold in time" } end end
		for _, l in ipairs(o.late) do if not l.m then o.notes[#o.notes + 1] = { l.by, l.what, "being sold in time" } end end
		local b = o.boosts
		for _, x in ipairs(b) do if x.kills then o.notes[#o.notes + 1] = { x.by, "Noodle Bites", "being sold in time" } end end
		local extra = 0
		if id then
			extra = (X.lg(map[id].Value) or 0) + math.log10(X.shiny(id)) + X.furnaceBuff + F.kind(id).bonus
			for _, e in ipairs(effectsOf(id)) do if not steady(e[1], e[2]) then apply(o, id, e[1], e[2]) end end
			if o.dead then return nil end
			local lost = 1 - 10 ^ o.live
			for _, e in ipairs(effectsOf(id)) do
				-- marked ores that would have been destroyed are sold here instead, for a multiple
				if e[1] == "Marked for Death" and lost > 0.001 and lost < 0.99 then extra += lg10(1 + math.min(tonumber(e[2][2]) or 0, 1) * lost * (tonumber(e[2][1]) or 1) / (1 - lost)) end
			end
		end
		for _, a in pairs(o.owed or {}) do                            -- for every protection that's left over
			local im = a[2] == "Destroy Immunity" and o.immune.Destroy or nil
			local stacks = a[2] == "Shield" and o.shield or im and im.ends >= o.t and im.n or 0
			extra += lg10(1 + ((tonumber(a[1]) or 1) - 1) * math.clamp(stacks / math.max(tonumber(a[3]) or 1, 1e-9), 0, 1))
		end
		if o.toll and o.live < -0.002 then for _, m in pairs(o.toll) do extra += m end end      -- only a base that loses some ores fills it
		return o.v + o.live + o.dup + math.log10(1 + o.rolls) + extra
	end
	-- the most an item could add on its own, for trying the promising ones first
	F.hope = function(id, laps)
		local s = 0
		for _, r in pairs(F.rules(id)) do if r.times then s += math.max(r.v, 0) * (r.cash and 5 or math.min(r.limit, laps)) else s += 0.01 end end
		for _, e in ipairs(effectsOf(id)) do
			local m = tonumber(e[2][1])
			if e[1] == "Multiple Tag Reactions" or e[1] == "Multiple Effect Reactions" then for _, r in pairs(e[2]) do s += math.max(lg10(tab(r)[1]), 0) end
			elseif m and m > 1 and m < 1e6 and not HARMS[e[1]] and not CURES[e[1]] then s += math.log10(m)
			elseif m and m > 1 and m < 1e6 and (e[1] == "Overload" or e[1] == "Blood Consumption" or e[1] == "Hungry Pyre") then s += math.log10(m) end
		end
		return s
	end
	return F
end

------------------------------------------------------------------------------------------------ base planner
-- Designs a base. Everything it knows about where ores go comes from the game's own ore simulator
-- (ReplicatedStorage.Libraries.OreSim: Lanes = every item's belts, upgrade zones, drop points and furnace mouths;
-- Layout = those on a base; Bake = one ore's path through it), and what happens to their value from E.effects. A design
-- is only offered once every dropper's ore has been followed through it, effects and all, to the furnace.
--   * An upgrader works on an ore until its Tag has been used Limit times on that ore, whichever item carries the tag.
--     So one copy in a loop does the work of Limit copies in a row, and a second item with the same tag adds nothing.
--   * Cash-limit upgraders (IsCashLimit, e.g. the Incubator) work any number of times between two ore values. They come
--     first, in a loop of their own that a value filter ends; multipliers come after and take the ore past it.
--   * The multiplier loop ends at a lap counter: state N lets an ore by N times and sends it out on pass N + 1.
--   * Droppers pause while the base is full, so ores per second = the lower of what the droppers make and
--     ore limit / seconds an ore spends on the base. A slow upgrader has to earn the time it costs.
--   * Upgraders with effects go wherever in the line the engine says they pay most: before what boosts them, after what
--     they react to, with a cure if they'd kill the ore.
--   It maximises   min(droppers, limit / time) x value   over: which items, their order, how many laps, which droppers;
--   then, among layouts that earn the same, takes the smallest.
-- X: what it works with (E.builderInput). Values are log10 throughout, so size is no problem.
E.planner = function(X)
	local P, map = { left = {} }, X.map
	local Layout, Bake = X.Layout, X.Bake
	local Lanes = table.clone(X.Lanes)
	Lanes[-1] = { 3, 1, 0, 0, 0, 1, 1, 1, 0, 0, -1, 0, 1, 0, -1, 0, 0, 0, 0, 0 }              -- test drop point
	Lanes[-2] = { 4, 0, 0, 0, 0, 6, 0.9, 6, 1, 0, 0, 0, 1, 0, 0, 0, -1, 0, 0, 0 }              -- test furnace
	local INF = math.huge
	-- a decoration that makes every Reignited item stronger while it stands (Phoenix Flame): down it goes when there's one to help
	local embers
	do
		local best, helps = 1, false
		for id, it in pairs(map) do
			local t = type(it.SpecialTags) == "table" and it.SpecialTags or {}
			if X.owned(id) > 0 then
				if t.Rekindled ~= nil then helps = true end
				local m = type(t["Phoenix Flame"]) == "table" and tonumber(t["Phoenix Flame"][1])
				if m then
					if type(it.ShinyTags) == "table" and it.ShinyTags["Phoenix Flame"] then m *= X.shiny(id) end
					if m > best and it.Size then best, embers = m, id end
				end
			end
		end
		if helps and embers then X.phoenix = best else embers = nil end
		if embers and not Lanes[tonumber(embers)] then Lanes[tonumber(embers)] = {} end
	end
	local careful = X.again or (X.safe or 1) < 1
	local FX = E.effects(careful and setmetatable({ safe = 1, again = false }, { __index = X }) or X)
	local lgAdd = FX.lgAdd
	P.effects = FX
	-- How exactly the server times its effects isn't known, and an effect that comes later than thought can slip past its cure
	-- just like one that comes sooner. So with harmful items about, an ore has to live through each way of reading the rules.
	local readings = { FX }
	if careful then
		readings[2] = E.effects(X)
		readings[3] = E.effects(setmetatable({ safe = 1, again = true }, { __index = X }))
		if (X.safe or 1) < 0.95 then readings[4] = E.effects(setmetatable({ safe = (1 + X.safe) / 2, again = true }, { __index = X })) end
	end
	local function harmful(id) local k = FX.kind(id) return k.harm end
	local function tags(id) local t = map[id] and map[id].SpecialTags return type(t) == "table" and t or {} end
	local function tagged(id, name) for _, e in ipairs(FX.effectsOf(id)) do if e[1] == name then return true end end return false end
	-- X.goal = { need = log10 of the money wanted, extra = seconds a round costs anyway, skips = how many more of them may be waited
	-- for, step = log10 of how much dearer each is }. With a goal, what counts isn't income but rounds won per second: the time
	-- the first ore takes to get through, plus the time to earn the rest.
	local KEEN = X.keen or 8                                      -- a race is measured in log10 of seconds: small numbers, taken this much more seriously
	local function aim(income, t)
		local G = X.goal
		if not G or income == -INF then return income end
		local best = -INF
		for k = 0, G.skips or 0 do
			-- nothing to wait for: the overhead is the same whatever is built, so only the seconds that differ are looked at
			local s = math.log10(1 + k) - math.log10(((G.skips or 0) > 0 and (G.extra or 8) or 0) + t + 10 ^ math.min(G.need + (G.step or 9) * k - income, 300))
			if s > best then best = s end
		end
		return best * KEEN
	end
	-- The same ore by ore. Money comes in whole ores: once one is worth the price, making it worth more doesn't bring the price
	-- any closer, it only comes later. arr = { t = seconds under way, v = log10 of one ore, r = ores a second }; an ore starts half a
	-- turn after the base stands. flow: the share of its ores a dropper gets rid of once the base is full; until then all drop at full speed.
	local function race(arr, need, flow, full)
		for _, a in ipairs(arr) do a.at = a.t + 0.5 / a.r end
		table.sort(arr, function(a, b) return a.at < b.at end)
		local have, speed, last = 0, 0, 0                            -- in shares of the price
		local T = INF
		for _, a in ipairs(arr) do
			if speed > 0 and have + speed * (a.at - last) >= 1 then break end
			have += speed * (a.at - last)
			last = a.at
			local w = 10 ^ math.clamp(a.v - need, -300, 300)
			have += w
			if have >= 1 then
				-- (a little in hand is worth a little: the sums aren't perfect)
				return last + 0.1 * math.min(1 / w, 1) / a.r
			end
			speed += w * a.r
		end
		T = speed > 0 and last + (1 - have) / speed or INF
		if flow < 1 and T > full then                              -- the ore limit bites: from then on only as many drop as are sold
			T = full + (T - full) / flow
		end
		return T
	end
	local function raceOf(arr, flow, full)
		local G, best, eta = X.goal, -INF, INF
		for k = 0, G.skips or 0 do
			local T = race(arr, G.need + (G.step or 9) * k, flow, full)
			local s = math.log10(1 + k) - math.log10(((G.skips or 0) > 0 and (G.extra or 8) or 0) + T)
			if k == 0 then eta = T end
			if s > best then best = s end
		end
		return best * KEEN, eta
	end
	P.aim = aim
	local function cells(n) return math.max(math.floor(n / 3 + 0.5), 1) * 3 end
	local function parity(n) return n % 6 / 2 end                        -- where an item this wide may be centred, mod 3
	local function snapTo(v, n) local p = parity(n) return p + 3 * math.floor((v - p) / 3 + 0.5) end
	local function never(id)
		if map[id].World ~= nil then return "event world only" end
		if X.bans and X.bans[id] then return X.bans[id] end            -- learned on your real base
		local k = FX.kind(id)
		if k.never then return k.never end
		if k.scale and k.scale > 1.6 then return "makes ores too big" end
		return nil
	end

	-- following an ore -------------------------------------------------------------------------------------------
	local function build(list)
		local out = {}
		for i, p in ipairs(list) do
			local it = map[p.id]
			local state = p.state
			if state == nil and it and tags(p.id).Directional ~= nil then state = true end
			out[i] = { Id = i, Item = tonumber(p.id), X = p.x, Z = p.z, R = p.r, State = state, Y = p.y or it.Size.Y / 2, Info = p.info or it }
		end
		return Layout.Build(out, Lanes, { Seed = 1, HalfX = X.plateX / 2, HalfZ = X.plateZ / 2, SpeedScale = X.speed, CashgradeSpeed = X.cashSpeed })
	end
	local steps = 0
	-- one ore from drop point `d` of item `who`: { sold = item, t = seconds, ore, hits = { item -> n }, x, z }
	local function follow(lay, list, who, d, size, v, n, patience, FX)
		FX = FX or readings[1]
		local st = Bake.Start(lay, n or 1, who, d, 0, size, 1)
		if not st then return { why = "no drop point" } end
		-- the server counts the first pass as one (seen on real ores; the game's own copy of the rule starts at nought)
		for i, it in pairs(lay.Items) do local t = it.Info and it.Info.SpecialTags if type(t) == "table" and t["Lap Counter"] and st.Laps[it.Id or i] == nil then st.Laps[it.Id or i] = 0 end end
		local ore = FX.new(v)
		local res = { hits = {}, parts = {}, ore = ore }
		if v and map[list[who].id] then                           -- what the dropper itself puts on its ores
			FX.born(ore, list[who].id)
			if ore.dead then res.why, res.by = "ores are destroyed (" .. ore.dead .. ")", list[who].id return res end
		end
		-- a value filter asks whether this ore goes out: the nearest filter is the one it's on
		local log, marks, asked, sends = {}, {}, 0, 0
		local skips = not lay.Winds
		for _, g in pairs(lay.Groups) do if #g > 1 then skips = false end end       -- senders that pick a receiver at random
		local function weigh(on, t)
			local num, mode = string.match(tostring(on and on.State), "^(.-)~(%d)$")
			local at = num and X.lg(X.read(num))
			if not at then return false end
			FX.advance(ore, math.max(t, ore.t))
			if mode == "2" then return ore.v <= at end
			return ore.v >= at
		end
		local function decide()
			local on, near
			for _, it in pairs(lay.Items) do
				if it.Info.SpecialTags and it.Info.SpecialTags["Ore Filter"] then
					local dist = math.abs(it.X - st.X) + math.abs(it.Z - st.Z)
					if not near or dist < near then on, near = it, dist end
				end
			end
			local out = weigh(on, st.T)
			asked += 1
			log[#log + 1] = { st.T, nil, nil, on, out }
			return out
		end
		-- the ore has just come out of a receiver: if it did so before in just the same way, the laps in between repeat
		local function replay()
			local key = ("%.3f %.3f %.3f %.3f"):format(st.X, st.Z, st.VX, st.VZ)
			local m = marks[key]
			if not m then marks[key] = { t = st.T, n = #log, laps = table.clone(st.Laps), asked = asked } return end
			local times, lapped = math.huge, false
			for id, c in pairs(st.Laps) do
				local was, state = m.laps[id] or -1, tonumber(lay.Items[id].State) or 1
				if c ~= was then
					if c ~= was + 1 or state >= 1024 then return end
					lapped = true
					times = math.min(times, state - c - 1)
				end
			end
			local filtered = asked > m.asked
			if not lapped and not filtered then return end
			if filtered then times = math.min(times, 500) end
			local period, from, to, done = st.T - m.t, m.n + 1, #log, 0
			if period <= 0 then return end
			while done < times and st.T + period * (done + 1) <= (patience or 900) do
				local before = filtered and v and FX.copy(ore) or nil
				local shift, leaves = period * (done + 1), false
				for i = from, to do
					local e = log[i]
					if e[2] then
						res.hits[e[2]] = (res.hits[e[2]] or 0) + 1
						if v and map[list[e[2]].id] then
							FX.touch(ore, list[e[2]].id, e[3], e[1] + shift)
							if ore.dead then return true end
						end
					elseif weigh(e[4], e[1] + shift) ~= e[5] then leaves = true break end
				end
				if leaves then ore = before or ore; res.ore = ore break end        -- this lap ends differently: drive it
				done += 1
			end
			if done == 0 then return end
			for id, c in pairs(st.Laps) do if c ~= (m.laps[id] or -1) then st.Laps[id] = c + done end end
			for k, t in pairs(st.Rearm) do if type(t) == "number" then st.Rearm[k] = t + period * done end end
			st.T += period * done
			table.clear(marks)
		end
		for _ = 1, 6000 do
			steps += 1
			if steps % 400 == 0 then X.breathe() end
			local seg, ev = Bake.Next(lay, st, true, decide)
			for _, e in ipairs(ev or {}) do
				if e.Kind == Bake.EVENT_UPGRADE then
					res.hits[e.Item] = (res.hits[e.Item] or 0) + 1
					res.parts[e.Part] = true
					log[#log + 1] = { e.T, e.Item, e.Part }
					local id = list[e.Item].id
					if map[id] and v then
						FX.touch(ore, id, e.Part, e.T)
						if ore.dead then
							res.why, res.by, res.x, res.z = "ores are destroyed (" .. ore.dead .. ")", ore.deadBy, st.X, st.Z
							return res
						end
					end
				elseif e.Kind == Bake.EVENT_PROCESS then
					res.sold, res.t, res.endX = e.Item, e.T, st.X
					return res
				else
					res.why, res.x, res.z = "ores fall off", st.X, st.Z
					return res
				end
			end
			if v and st.T > ore.t then
				FX.advance(ore, st.T)
				if ore.dead then
					res.why, res.by, res.x, res.z = "ores are destroyed (" .. ore.dead .. ")", ore.deadBy, st.X, st.Z
					return res
				end
			end
			if skips and (st.Sends or 0) > sends then
				sends = st.Sends
				if replay() then
					res.why, res.by, res.x, res.z = "ores are destroyed (" .. ore.dead .. ")", ore.deadBy, st.X, st.Z
					return res
				end
			end
			if not seg or st.Stuck then res.why, res.x, res.z = "ores get stuck", st.X, st.Z return res end
			if st.T > (patience or 900) then break end
		end
		res.why, res.x, res.z = "ores never get out", st.X, st.Z
		return res
	end
	local function dropsOf(id)
		local lanes, out = Lanes[tonumber(id) or 0] or {}, {}
		for i = 1, #lanes, 20 do if lanes[i] == 3 then out[#out + 1] = lanes[i + 1] end end
		return out
	end

	-- What a base that's already standing earns, in the same sums: { id, x, z, r, state } per item.
	local function known(list)
		local out = {}
		for _, e in ipairs(list) do if map[e.id] and map[e.id].Size and Lanes[tonumber(e.id) or 0] then out[#out + 1] = e end end
		return out
	end
	-- every drop of one dropper: { rate, v, t } each; nil for a lost one
	local function dropperRun(L, list, i, out)
		local e = list[i]
		local it = map[e.id]
		local delay, v = tonumber(it.Delay), X.lg(it.Value)
		if not (it.Type == "Dropper" and delay and delay > 0 and v) then return end
		for _, d in ipairs(dropsOf(e.id)) do
			local r = follow(L, list, i, d, X.oreSize(e.id), v + math.log10(X.shiny(e.id)), i * 7 + d, 600)
			local f = r.sold and list[r.sold].id
			local worth = f and map[f].Type == "Processor" and FX.sell(r.ore, f, r.t)
			local risky = false
			if worth and #readings > 1 then for _, x in ipairs(list) do if harmful(x.id) then risky = true break end end end
			if risky then
				for k = 2, #readings do
					local r2 = follow(L, list, i, d, X.oreSize(e.id), v + math.log10(X.shiny(e.id)), i * 7 + d, 600, readings[k])
					local w2 = r2.sold and readings[k].sell(r2.ore, list[r2.sold].id, r2.t)
					if not w2 then worth, r = nil, r2 break end
				end
			end
			out[#out + 1] = { i = i, side = FX.aura and FX.aura.part and FX.aura.part[i] or nil, rate = 1 / delay, v = worth or nil, t = r.t, why = not worth and (r.why or r.ore.dead and "ores are destroyed (" .. r.ore.dead .. ")" or "ores end up in the wrong place") or nil, by = r.by or r.ore.deadBy }
		end
	end
	local function tally(recs)
		local total, time, rate, lost, why, by, side = -INF, 0, 0, 0, nil, nil, false
		for _, r in ipairs(recs) do
			if r.v then
				if r.side then side = true else
					rate += r.rate
					time += r.t * r.rate
				end
				total = lgAdd(total, r.v + math.log10(r.rate))
			else lost += 1; why = why or r.why; by = by or r.by end
		end
		if rate == 0 and side and total > -INF then rate, time = 1e-9, 1e-9 end
		if rate == 0 then return { income = -INF, lost = lost, drops = #recs, why = why, by = by } end
		time /= rate
		local flow = math.min(1, X.limit / (rate * time))
		return { income = total + math.log10(flow), time = time, rate = rate * flow, ores = math.min(rate * time, X.limit), lost = lost, drops = #recs, why = why, by = by }
	end
	-- Base-wide boosts: an item that upgrades every ore on the base whenever a marked ore is sold in it (Luminium Pillars).
	-- Every ore gets it once, at the latest when the next marked ore is sold.
	local function boostOf(id)
		for _, e in ipairs(FX.effectsOf(id)) do if e[1] == "Base Upgrade" then return e[2] end end
		return nil
	end
	local function markOf(id, mark)                             -- how strongly a dropper's ores carry a mark; nil when they don't
		for _, e in ipairs(FX.effectsOf(id)) do if e[1] == mark then return tonumber(e[2][1]) or 1 end end
		return nil
	end
	local function auraOf(l, L)
		local at
		for i, e in ipairs(l) do if map[e.id].Type == "Processor" and boostOf(e.id) then at = at or {}; at[i] = boostOf(e.id) end end
		if not at then return nil end
		local m, rate, part, by = -INF, 0, {}, nil
		for i, e in ipairs(l) do if map[e.id].Type == "Dropper" then
			local strong
			for _, b in pairs(at) do strong = strong or b[3] == nil and 1 or markOf(e.id, tostring(b[3])) end
			if strong then for _, d in ipairs(dropsOf(e.id)) do
				local r = follow(L, l, i, d, X.oreSize(e.id), nil, 1, 120)
				local b = r.sold and at[r.sold]
				if b and (b[3] == nil or markOf(e.id, tostring(b[3]))) then
					m = math.max(m, math.log10((tonumber(b[1]) or 1) * (b[3] and markOf(e.id, tostring(b[3])) or 1)))
					rate += 1 / math.max(tonumber(map[e.id].Delay) or 1, 0.05)
					part[i], part[r.sold], by = b[3] ~= nil, b[3] ~= nil, l[r.sold].id
				end
			end end
		end end
		return rate > 0 and { at = 1 / rate, m = m, by = by, part = part } or nil
	end
	local function setAura(a) for _, x in ipairs(readings) do x.aura = a end end
	P.judge = function(list)
		local l, recs = known(list), {}
		local L = build(l)
		local was = FX.aura
		setAura(auraOf(l, L))
		for i in ipairs(l) do dropperRun(L, l, i, recs) end
		setAura(was)
		return tally(recs), recs
	end
	-- what a base earns, from a few of each kind of dropper on it instead of all of them
	P.glance = function(l)
		local L, groups, recs = build(l), {}, {}
		local was = FX.aura
		setAura(auraOf(l, L))
		for i, e in ipairs(l) do if map[e.id].Type == "Dropper" then
			local k = e.id .. ":" .. e.r
			groups[k] = groups[k] or {}
			table.insert(groups[k], i)
		end end
		for _, g in pairs(groups) do
			local n, got = #g, {}
			local pick = n <= 3 and g or { g[1], g[n // 2 + 1], g[n] }
			for k, i in ipairs(pick) do got[k] = {} dropperRun(L, l, i, got[k]) end
			-- the rest are like the ones looked at
			for k = 1, n do for _, r in ipairs(got[(k - 1) % #pick + 1]) do recs[#recs + 1] = r end end
		end
		setAura(was)
		return tally(recs)
	end
	-- one ore of the dropper with this uid, as the sums have it: { v, events = { { seconds, item, counted, value after } }, sold, t }
	P.story = function(list, uid)
		local l, i = known(list), nil
		for k, e in ipairs(l) do if tostring(e.uid) == tostring(uid) then i = k end end
		if not i then return nil end
		local e = l[i]
		local d, v = dropsOf(e.id)[1], X.lg(map[e.id].Value)
		if not d or not v then return nil end
		v += math.log10(X.shiny(e.id))
		local out, touch = { v = v, events = {} }, FX.touch
		FX.touch = function(o, id, zone, t)
			local r = touch(o, id, zone, t)
			out.events[#out.events + 1] = { math.floor(t * 100 + 0.5) / 100, id, r and 1 or 0, math.floor(o.v * 1e4 + 0.5) / 1e4 }
			return r
		end
		local L = build(l)
		local was = FX.aura
		setAura(auraOf(l, L))
		local ok, r = pcall(follow, L, l, i, d, X.oreSize(e.id), v, i * 7 + d, 900)
		setAura(was)
		FX.touch = touch
		if not ok or not r.ore then return nil end
		out.last, out.t, out.sold, out.why = r.ore.v, r.t, r.sold and l[r.sold].id or nil, r.why
		if r.sold then out.pay = FX.sell(FX.copy(r.ore), l[r.sold].id, r.t) end            -- with the furnace's share, the way the game sends it
		return out
	end
	-- what there is to build with ----------------------------------------------------------------------------------
	local function buyable(id)
		local it = map[id]
		return it.Cost ~= nil and X.shop(it) and not it.World and X.lg(it.Cost) or nil
	end
	local function available(id)                                -- how many you have or could buy with a third of the budget
		local own, c = X.owned(id), buyable(id)
		if c == -INF then own += 200 elseif c and X.budget > -INF then own += math.min(math.floor(10 ^ math.min(X.budget - math.log10(X.onOne or 3) - c, 3)), 200) end
		return own
	end
	local function dims(id, r)
		local s = map[id].Size
		if r % 2 == 1 then return cells(s.Z), cells(s.X) end
		return cells(s.X), cells(s.Z)
	end
	-- sell plates (furnaces, senders) of an item: { x, z, w, d } from its middle, and the same turned r times
	local function platesOf(id)
		local l, out = Lanes[tonumber(id) or 0] or {}, {}
		for i = 1, #l, 20 do if l[i] == 4 then
			local w, d = 0, 0
			for k = 0, 2 do w += math.abs(l[i + 8 + 3 * k]) * l[i + 5 + k]; d += math.abs(l[i + 10 + 3 * k]) * l[i + 5 + k] end
			out[#out + 1] = { l[i + 2], l[i + 4], w, d }
		end end
		return out
	end
	local function turnBox(b, r)
		local x, z, w, d = b[1], b[2], b[3], b[4]
		for _ = 1, r do x, z, w, d = z, -x, d, w end
		return x, z, w, d
	end

	-- Small changes to a base that's standing: the one that brings in most over the next `horizon` seconds after paying for
	-- itself. Swaps droppers, upgraders and the furnace for better ones, adds droppers in free spots, turns plain belts into
	-- upgraders, sets laps and filter values. Each is followed through the simulator; nothing may lose more ores than before.
	-- list: { id, x, z, r, state }. Returns { list, income, gain, cost, what, key } or nil, and what the base earns now.
	P.tune = function(list, o)
		-- decorations and the like stay where they are, and nothing goes on top of them
		local rest = {}
		for _, e in ipairs(list) do if not (map[e.id] and map[e.id].Size and Lanes[tonumber(e.id) or 0]) then
			rest[#rest + 1] = e
			local s = map[e.id] and map[e.id].Size
			if s then e.w, e.d = dims(e.id, e.r) else e.w, e.d = 3, 3 end
		end end
		list = known(list)
		local rng, tries = o.random or Random.new(1), o.tries or 160
		local aura = auraOf(list, build(list))
		setAura(aura)
		local now, recs = P.judge(list)
		if #list == 0 then return nil, now end
		local placed = {}
		for _, e in ipairs(list) do
			placed[e.id] = (placed[e.id] or 0) + 1
			e.w, e.d = dims(e.id, e.r)
		end
		local function price(id)                                     -- log10 of what one more costs; nil when there isn't one
			if (placed[id] or 0) < X.owned(id) then return -INF end
			local c = buyable(id)
			return c and c <= X.budget and c or nil
		end
		local function clear(w, d, x, z, skip, skip2)
			if math.abs(x) + w / 2 > X.plateX / 2 + 0.01 or math.abs(z) + d / 2 > X.plateZ / 2 + 0.01 then return false end
			if math.abs(x - snapTo(x, w)) > 0.01 or math.abs(z - snapTo(z, d)) > 0.01 then return false end
			for i, e in ipairs(list) do
				if i ~= skip and i ~= skip2 and math.abs(e.x - x) < (e.w + w) / 2 - 0.01 and math.abs(e.z - z) < (e.d + d) / 2 - 0.01 then return false end
			end
			for _, e in ipairs(rest) do if math.abs(e.x - x) < (e.w + w) / 2 - 0.01 and math.abs(e.z - z) < (e.d + d) / 2 - 0.01 then return false end end
			return true
		end
		local function special(id)
			local t = tags(id)
			return t.Sender or t.Receiver or t["Ore Filter"] or t["Lap Counter"]
		end
		-- a few droppers stand in for all of them while looking; the winner is checked with every one
		local probeAt, used = {}, 0
		do
			local kinds = {}
			for i, e in ipairs(list) do if map[e.id].Type == "Dropper" then
				kinds[e.id] = (kinds[e.id] or 0) + 1
				if kinds[e.id] <= 2 and #probeAt < 8 then probeAt[#probeAt + 1] = i end
			end end
		end
		local sampleNow
		do
			local l = {}
			local L = build(list)
			for _, i in ipairs(probeAt) do dropperRun(L, list, i, l) end
			sampleNow = tally(l)
		end
		-- one ore from the best-paid dropper says no to most ideas
		local lead, leadIs
		for _, r in ipairs(recs) do if r.v and (not lead or r.v > lead.v) then lead = r end end
		local capped = now.ores and now.ores >= X.limit * 0.999
		if lead then leadIs = list[lead.i] end
		local function rates(r) return r.v - (capped and math.log10(math.max(r.t, 1e-3)) or 0) end
		local tried = o.tried or {}                                  -- ideas that did nothing for this very base before
		local best
		local function worth(after, cost)                             -- log10 of the profit by the horizon; -inf when it doesn't pay
			if after <= now.income + 1e-4 then return -INF end
			local gain = now.income == -INF and after or after + math.log10(1 - 10 ^ (now.income - after))
			local back = gain + math.log10(o.horizon or 600)
			if cost >= back then return -INF end
			return back + (cost > -INF and math.log10(math.max(1 - 10 ^ (cost - back), 1e-12)) or 0)
		end
		local function offer(new, what, key, cost, res)
			if o.bad and o.bad[key] then return end
			local w = worth(res.income, cost)
			if w > -INF and res.lost <= now.lost and (not best or w > best.worth) then
				best = { worth = w, list = new, income = res.income, gain = res.income - now.income, cost = cost, what = what, key = key }
			end
		end
		local function with(changes)                                  -- { [index] = entry or false }, plus any in `changes.add`
			local new = {}
			for i, e in ipairs(list) do
				local c = changes[i]
				if c == nil then new[#new + 1] = e elseif c then new[#new + 1] = c end
			end
			for _, e in ipairs(changes.add or {}) do new[#new + 1] = e end
			return new
		end
		-- a change that touches the ores' way: sampled first, then in full
		local function test(new, what, key, cost)
			if o.bad and o.bad[key] then return false end
			local mark = key
			for i, e in ipairs(new) do if e ~= list[i] then mark ..= ("/%g,%g,%d"):format(e.x, e.z, e.r) break end end
			if tried[mark] then return false end
			used += 0.25
			X.breathe()
			local L, l = build(new), {}
			local seen = {}
			if leadIs then
				for i, e in ipairs(new) do if e == leadIs then
					local one = {}
					dropperRun(L, new, i, one)
					if not one[1] or not one[1].v or rates(one[1]) <= rates(lead) + 1e-4 then tried[mark] = true return false end
					break
				end end
			end
			for i, e in ipairs(new) do if map[e.id].Type == "Dropper" then
				seen[e.id] = (seen[e.id] or 0) + 1
				if seen[e.id] <= 2 and #seen < 8 then seen[#seen + 1] = i; dropperRun(L, new, i, l) end
			end end
			local s = tally(l)
			if s.lost > sampleNow.lost or s.income <= sampleNow.income + 1e-4 then tried[mark] = true return false end
			if best and worth(now.income + (now.income > -INF and s.income - sampleNow.income or 0), cost) < best.worth - 0.02 then return true end
			local res = P.judge(new)
			offer(new, what, key, cost, res)
			return true
		end
		local function shuffled(t) for i = #t, 2, -1 do local j = rng:NextInteger(1, i) t[i], t[j] = t[j], t[i] end return t end
		-- what could go in, best first
		local drops, ups, furns = {}, {}, {}
		for id, it in pairs(map) do
			if not it.World and it.Size and Lanes[tonumber(id) or 0] and not never(id) and not special(id) and price(id) then
				if it.Type == "Dropper" and tonumber(it.Delay) and tonumber(it.Delay) > 0 and X.lg(it.Value) then
					drops[#drops + 1] = { id = id, s = X.lg(it.Value) + math.log10(X.shiny(id)) - math.log10(tonumber(it.Delay)) }
				elseif it.Type == "Upgrader" then ups[#ups + 1] = { id = id, s = FX.hope(id, 5) }
				elseif it.Type == "Processor" and X.lg(it.Value) then furns[#furns + 1] = { id = id, s = X.lg(it.Value) + math.log10(X.shiny(id)) + FX.kind(id).bonus } end
			end
		end
		for _, l in ipairs({ drops, ups, furns }) do table.sort(l, function(a, b) if a.s ~= b.s then return a.s > b.s end return tonumber(a.id) < tonumber(b.id) end) end
		local function nameOf(id) return X.name and X.name(id) or "item " .. id end

		-- one dropper swapped or added: only its own ores change, so only they are followed
		local standing
		local function dropOnly(id) local l = Lanes[tonumber(id)] for i = 1, #l, 20 do if l[i] ~= 3 then return false end end return true end
		local function withDropper(new, at)
			local e = new[at]
			if not dropOnly(e.id) or list[at] and not dropOnly(list[at].id) then return build(new) end
			standing = standing or build(list)
			local L, one = table.clone(standing), build({ e })
			L.Items, L.Drops = table.clone(L.Items), table.clone(L.Drops)
			L.Items[at], L.Drops[at] = one.Items[1], one.Drops[1]
			return L
		end
		local function tryDropper(id, spots, skip, what, key)
			local cost = price(id)
			if not cost or (o.bad and o.bad[key]) then return false end
			local mark = key .. "#" .. (skip or 0)
			if tried[mark] then return false end
			tried[mark] = true
			for _, p in ipairs(spots) do
				for r = 0, 3 do
					local w, d = dims(id, r)
					local xs, zs = p.sx and { p.x + p.sx * w / 2 } or { p.x }, p.sz and { p.z + p.sz * d / 2 } or { p.z }
					local x, z = p.sx and xs[1] or snapTo(p.x, w), p.sz and zs[1] or snapTo(p.z, d)
					if used >= tries * 2 then return false end
					if clear(w, d, x, z, skip) then
						local e = { id = id, x = x, z = z, r = r, w = w, d = d }
						local new = with(skip and { [skip] = e } or { add = { e } })
						used += 0.25
						X.breathe()
						local l = {}
						for _, rec in ipairs(recs) do if rec.i ~= skip then l[#l + 1] = rec end end
						local n = #l
						dropperRun(withDropper(new, skip or #new), new, skip or #new, l)
						local good = #l > n
						for i = n + 1, #l do if not l[i].v then good = false end end
						if good then
							local res = tally(l)
							res.lost = math.min(res.lost, now.lost)
							if res.income > now.income + 1e-4 then tried[mark] = nil end
							offer(new, what, key, cost, res)
							return true
						end
					end
				end
			end
			return false
		end
		-- rotations whose biggest belt runs towards (fx, fz), and how far that belt is from the item's middle
		local flows = {}
		local function flowing(id, fx, fz)
			local key = id .. fx .. fz
			if not flows[key] then
				flows[key] = {}
				for r = 0, 3 do
					local c, area
					for _, b in ipairs(build({ { id = id, x = 0, z = 0, r = r } }).Items[1].Convs) do
						local a = b.HalfW * b.HalfL
						if not area or a > area then c, area = b, a end
					end
					if c and c.LX * fx + c.LZ * fz > 0.7 then table.insert(flows[key], { r = r, x = c.PartX, z = c.PartZ }) end
				end
			end
			return flows[key]
		end
		-- room for one more: what ends a line (furnace or sender) moves along and an upgrader goes in front of it
		local function lengthen(i, e)
			local plate = platesOf(e.id)[1]
			if not plate then return end
			local ox, oz, pw, pd = turnBox(plate, e.r)
			local px, pz = e.x + ox, e.z + oz
			for _, f in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
				-- is something feeding it from this side?
				local sx, sz = px - f[1] * (pw / 2 + 1), pz - f[2] * (pd / 2 + 1)
				local fed = false
				for j, g in ipairs(list) do
					if j ~= i and map[g.id].Type ~= "Dropper" and map[g.id].Type ~= "Processor" and math.abs(g.x - sx) < g.w / 2 and math.abs(g.z - sz) < g.d / 2 then fed = true end
				end
				if fed then
					local n = 0
					for _, c in ipairs(ups) do
						if n >= 4 or used >= tries then break end
						local cost = price(c.id)
						if cost and (placed[c.id] or 0) == 0 then
							for _, t in ipairs(flowing(c.id, f[1], f[2])) do
								local w, d = dims(c.id, t.r)
								local long = f[1] ~= 0 and w or d
								local x = f[1] ~= 0 and px - f[1] * pw / 2 + f[1] * w / 2 or snapTo(px - t.x, w)
								local z = f[2] ~= 0 and pz - f[2] * pd / 2 + f[2] * d / 2 or snapTo(pz - t.z, d)
								local moved = { id = e.id, x = e.x + f[1] * long, z = e.z + f[2] * long, r = e.r, w = e.w, d = e.d, state = e.state }
								if clear(w, d, x, z, i) and clear(e.w, e.d, moved.x, moved.z, i)
									and not (math.abs(moved.x - x) < (e.w + w) / 2 - 0.01 and math.abs(moved.z - z) < (e.d + d) / 2 - 0.01) then
									n += 1
									if test(with({ [i] = moved, add = { { id = c.id, x = x, z = z, r = t.r, w = w, d = d } } }), ("%s added to the line"):format(nameOf(c.id)), "u" .. c.id, cost) then break end
								end
							end
						end
					end
				end
			end
		end
		local moves, full = {}, false
		for i, e in ipairs(list) do
			if aura and aura.part[i] then continue end
			if #platesOf(e.id) > 0 then moves[#moves + 1] = function() lengthen(i, e) end end
			local it, sp = map[e.id], special(e.id)
			if it.Type == "Dropper" then
				moves[#moves + 1] = function()
					local mine = X.lg(it.Value) and (X.lg(it.Value) + math.log10(X.shiny(e.id)) - math.log10(tonumber(it.Delay) or 1)) or -INF
					for n = 1, math.min(#drops, 6) do
						local c = drops[n]
						if c.s > mine + 1e-6 then
							local spots = { { x = e.x, z = e.z } }
							-- other sizes: keep one edge where it was
							for _, s in ipairs({ 1, -1 }) do
								spots[#spots + 1] = { x = e.x - s * e.w / 2, sx = s, z = e.z }
								spots[#spots + 1] = { x = e.x, z = e.z - s * e.d / 2, sz = s }
							end
							if tryDropper(c.id, spots, i, ("%s instead of %s"):format(nameOf(c.id), nameOf(e.id)), "d" .. c.id .. ">" .. e.id) then break end
						end
					end
				end
			elseif it.Type == "Conveyor" and not sp or it.Type == "Upgrader" and (not sp or tags(e.id).Receiver) then
				moves[#moves + 1] = function()
					-- droppers beside this belt, if the base has room for more ores
					for _, s in ipairs(shuffled({ 1, 2, 3, 4 })) do
						local p = s == 1 and { x = e.x + e.w / 2, sx = 1, z = e.z } or s == 2 and { x = e.x - e.w / 2, sx = -1, z = e.z }
							or s == 3 and { x = e.x, z = e.z + e.d / 2, sz = 1 } or { x = e.x, z = e.z - e.d / 2, sz = -1 }
						for n = 1, math.min(#drops, 3) do if tryDropper(drops[n].id, { p }, nil, ("another %s"):format(nameOf(drops[n].id)), "a" .. drops[n].id .. "@" .. e.x .. "," .. e.z) then break end end
					end
				end
				if it.Type == "Conveyor" then moves[#moves + 1] = function()
					-- an upgrader in this belt's place, or in the place of it and the next one
					local spots = { { e.w, e.d, e.x, e.z } }
					for j, f in ipairs(list) do
						if j ~= i and f.r == e.r and map[f.id].Type == "Conveyor" and not special(f.id) then
							local along = e.r % 2 == 0
							if along and f.x == e.x and f.w == e.w and math.abs(f.z - e.z - (e.d + f.d) / 2) < 0.01 then spots[#spots + 1] = { e.w, e.d + f.d, e.x, e.z + f.d / 2, j }
							elseif not along and f.z == e.z and f.d == e.d and math.abs(f.x - e.x - (e.w + f.w) / 2) < 0.01 then spots[#spots + 1] = { e.w + f.w, e.d, e.x + f.w / 2, e.z, j } end
						end
					end
					local n = 0
					for _, c in ipairs(ups) do
						if n >= 5 or used >= tries then break end
						local cost = price(c.id)
						if cost and (placed[c.id] or 0) == 0 then
							local tried = false
							for _, p in ipairs(spots) do for r = 0, 3 do
								local w, d = dims(c.id, r)
								if w == p[1] and d == p[2] and used < tries then
									local change = { [i] = { id = c.id, x = p[3], z = p[4], r = r, w = w, d = d } }
									if p[5] then change[p[5]] = false end
									tried = true
									if test(with(change), ("%s put into the line"):format(nameOf(c.id)), "u" .. c.id, cost) then break end
								end
							end end
							if tried then n += 1 end
						end
					end
				end
				else moves[#moves + 1] = function()
					local n = 0
					for _, c in ipairs(ups) do
						if n >= 5 or used >= tries then break end
						local cost = price(c.id)
						if cost and (placed[c.id] or 0) == 0 then
							local tried = false
							for r = 0, 3 do
								local w, d = dims(c.id, r)
								if w == e.w and d == e.d and used < tries then
									tried = true
									if test(with({ [i] = { id = c.id, x = e.x, z = e.z, r = r, w = w, d = d } }), ("%s instead of %s"):format(nameOf(c.id), nameOf(e.id)), "u" .. c.id .. ">" .. e.id, cost) then break end
								end
							end
							if tried then n += 1 end
						end
					end
				end end
			elseif it.Type == "Processor" and not sp then
				moves[#moves + 1] = function()
					local mine = X.lg(it.Value) and X.lg(it.Value) + math.log10(X.shiny(e.id)) + FX.kind(e.id).bonus or -INF
					local from = platesOf(e.id)[1]
					if not from then return end
					local ox, oz = turnBox(from, e.r)
					for _, c in ipairs(furns) do
						if c.s <= mine + 1e-6 or used >= tries then break end
						-- its sell plate goes exactly where the old one's was
						for _, plate in ipairs(platesOf(c.id)) do for r = 0, 3 do
							local w, d = dims(c.id, r)
							local px, pz = turnBox(plate, r)
							local x, z = snapTo(e.x + ox - px, w), snapTo(e.z + oz - pz, d)
							if math.abs(x + px - e.x - ox) < 1 and math.abs(z + pz - e.z - oz) < 1 and clear(w, d, x, z, i) then
								if test(with({ [i] = { id = c.id, x = x, z = z, r = r, w = w, d = d } }), ("%s instead of %s"):format(nameOf(c.id), nameOf(e.id)), "f" .. c.id, price(c.id)) then return end
							end
						end end
					end
				end
			elseif sp and tags(e.id)["Lap Counter"] and tonumber(e.state) then
				table.insert(moves, 1, function()
					for _, k in ipairs({ 1, -1, 2, -2, 4 }) do
						local s = tonumber(e.state) + k
						if s >= 1 then
							local c = table.clone(e)
							c.state = s
							test(with({ [i] = c }), ("%d laps instead of %d"):format(s, tonumber(e.state)), "l" .. s, -INF)
						end
					end
				end)
			elseif sp and tags(e.id)["Ore Filter"] then
				table.insert(moves, 1, function()
					local num, mode = string.match(tostring(e.state), "^(.-)~(%d)$")
					local v = num and X.lg(X.read(num))
					if not v or v == -INF then return end
					for _, k in ipairs({ 0.05, -0.05, 0.3, -0.3, 1 }) do
						local c = table.clone(e)
						c.state = X.number(v + k) .. "~" .. mode
						test(with({ [i] = c }), "the filter's value", "v" .. math.floor((v + k) * 20 + 0.5), -INF)
					end
				end)
			end
		end
		shuffled(moves)
		for _, m in ipairs(moves) do
			if used >= tries then full = true break end
			m()
		end
		now.more = full                                              -- some ideas are left for next time
		if best then for _, e in ipairs(rest) do best.list[#best.list + 1] = e end end
		return best, now
	end
	if X.judgeOnly then return P end

	-- how each item fits a straight line flowing towards +Z --------------------------------------------------------
	local TEST, FURN = { Type = "Dropper" }, { Type = "Processor" }
	local function probe(belt, middle, len)
		local list = {
			{ id = "-1", x = 0, z = -4, y = 4, r = 0, info = TEST },
			{ id = belt.id, x = belt.x, z = -belt.d / 2, r = belt.r } }
		for _, m in ipairs(middle) do list[#list + 1] = m end
		list[#list + 1] = { id = belt.id, x = belt.x, z = len + belt.d / 2, r = belt.r }
		list[#list + 1] = { id = "-2", x = 0, z = len + belt.d + 3, y = 0.45, r = 0, info = FURN }
		return list
	end
	local function turns(id)                                    -- rotations whose main belt runs towards +Z
		local out = {}
		for r = 0, 3 do
			local lay = build({ { id = id, x = 0, z = 0, r = r } })
			local best, area
			for _, c in ipairs(lay.Items[1].Convs) do
				local a = c.HalfW * c.HalfL
				if not area or a > area then best, area = c, a end
			end
			if best and best.LZ > 0.7 then out[#out + 1] = { r = r, cx = best.PartX, top = best.CY } end
		end
		return out
	end
	local function all(lay, list, sizes, goal, patience)
		local res
		for n, size in ipairs(sizes) do
			res = follow(lay, list, 1, 1, size, nil, n, patience)
			if res.sold ~= goal then return nil end
		end
		return res
	end
	local lineFit = {}
	-- in the middle of a line: rotation, sideways offset, length, seconds, upgrade zones hit; false if ores don't get by.
	-- `riser` is a piece that lifts ores first, for items whose belt is higher than the rest.
	local function fitLine(id, riser)
		if not Lanes[tonumber(id) or 0] or not map[id].Size then return false end
		local tries = turns(id)
		do                                                         -- the biggest belt isn't always the one ores follow: every way round, if need be
			local l, belts, has = Lanes[tonumber(id)], false, {}
			for i = 1, #l, 20 do if l[i] == 1 then belts = true end end
			for _, t in ipairs(tries) do has[t.r] = true end
			if belts then for r = 0, 3 do if not has[r] then tries[#tries + 1] = { r = r, cx = 0 } end end end
		end
		for _, t in ipairs(tries) do
			local w, d = dims(id, t.r)
			local x0 = snapTo(-t.cx, w)
			local lift = riser and riser.d or 0
			for _, dx in ipairs({ 0, x0 > -t.cx and -3 or 3 }) do
				local x = x0 + dx
				local list, at
				if P.belt then
					local mid = { { id = id, x = x, z = lift + d / 2, r = t.r, state = X.default(id) } }
					if riser then table.insert(mid, 1, { id = riser.id, x = riser.x, z = lift / 2, r = riser.r }) end
					list, at = probe(P.belt, mid, lift + d), riser and 4 or 3
				else
					list = { { id = "-1", x = 0, z = d / 4, y = 4, r = 0, info = TEST }, { id = id, x = x, z = d / 2, r = t.r },
						{ id = "-2", x = 0, z = d + 3, y = 0.45, r = 0, info = FURN } }
					at = 2
				end
				local res = all(build(list), list, X.sizes, #list, 60)
				if res then
					return { id = id, r = t.r, x = x, w = w, d = d, t = math.max(res.t - (P.idle or 0) - (riser and riser.t or 0), 0.05), parts = res.parts, hit = (res.hits[at] or 0) > 0, hits = res.hits[at] or 0, high = riser and true or nil,
						riser = riser or nil, shove = P.belt and math.abs((res.endX or 0) - (P.idleX or 0)) > 0.3 or nil }           -- it leaves ores off to one side
				end
			end
		end
		return false
	end
	-- X.cache: what's been found out about items before. Only geometry and belt speed matter to it.
	local store = X.cache or {}
	local stamp = ("%g/%g/%g/%g/%s"):format(X.speed, X.cashSpeed, X.plateX, X.plateZ, table.concat(X.sizes, ","))
	local known2 = {}
	local function remembered(kind)
		local k = stamp .. "/" .. (P.belt and P.belt.id or "") .. "/" .. kind
		if not known2[k] then store[k] = store[k] or {}; known2[k] = store[k] end
		return known2[k]
	end
	local function tryLine(id, riser)
		local t = remembered(riser and "over " .. riser.id .. riser.r or "line")
		if t[id] == nil then t[id] = fitLine(id, riser) end
		return t[id]
	end
	local risers = {}
	local function inLine(id)
		local f = lineFit[id]
		if f == nil then
			f = tryLine(id)
			if not f then for _, r in ipairs(risers) do f = tryLine(id, r) if f then break end end end
			lineFit[id] = f
		end
		return f
	end
	-- At the end of a line (furnaces, senders). The sell plate is what has to meet the belt, not the middle of the machine:
	-- it's often off to one side or at the back. Each plate, each way round, is lined up with the belt's centre line.
	local function atEnd(id, riser)
		local endFit = remembered(riser and "end over " .. riser.id .. riser.r or "end")
		local f = endFit[id]
		if f ~= nil then return f end
		endFit[id] = false
		if not Lanes[tonumber(id) or 0] or not map[id].Size then return false end
		local b, best = P.belt, nil
		local up = riser and riser.d or 0
		local runs                                                 -- a belt of its own takes ores to the plate: only the ways round where it does
		do local l = Lanes[tonumber(id)] for i = 1, #l, 20 do if l[i] == 1 then runs = {} end end end
		if runs then for _, t in ipairs(turns(id)) do runs[t.r] = true end end
		for _, plate in ipairs(platesOf(id)) do
			for r = 0, 3 do
				local w, d = dims(id, r)
				local px, pz, pw, pd = turnBox(plate, r)
				local x0 = snapTo(-px, w)
				for _, dx in ipairs({ 0, 1.5, -1.5, 3, -3 }) do
					local x = x0 + dx
					local off = math.abs(x + px)                          -- how far the belt's middle is from the plate's
					local reach = math.abs(pz - pd / 2 + d / 2)           -- how far the plate is behind the machine's edge
					if math.abs(x - snapTo(x, w)) < 0.01 and off <= pw / 2 - 1 and (reach < 1 or runs and reach < d) and (not runs or runs[r]) then
						local list = { { id = "-1", x = 0, z = -4, y = 4, r = 0, info = TEST }, { id = b.id, x = b.x, z = -b.d / 2, r = b.r }, { id = id, x = x, z = up + d / 2, r = r } }
						if riser then list[4] = { id = riser.id, x = riser.x, z = up / 2, r = riser.r } end
						local res = all(build(list), list, X.sizes, 3, 30)
						if res and (not best or off < best.off - 0.1 or (off < best.off + 0.1 and (w * d < best.w * best.d or w * d == best.w * best.d and w < best.w))) then
							best = { id = id, r = r, x = x, w = w, d = d, t = 0.5, off = off, high = riser and true or nil, riser = riser or nil }
						end
					end
				end
			end
		end
		if best then endFit[id] = best end
		return endFit[id]
	end
	local function ending(id)                                    -- the same, over a ramp when the sell part is too high for a plain belt
		local f = atEnd(id)
		if not f then for _, r in ipairs(risers) do f = atEnd(id, r) if f then break end end end
		return f
	end
	-- Corners leave ores off to one side (teleporters put them back in the middle): does this still catch them?
	local function wide(f, last)
		if f.wide == nil then
			f.wide = false
			if not f.high and not f.lifts then
				local good = true
				for _, x in ipairs({ -2.3, 2.3, -1.2, 1.2 }) do
					local list, b = nil, P.belt
					if last then list = { { id = "-1", x = x, z = -4, y = 4, r = 0, info = TEST }, { id = b.id, x = b.x, z = -b.d / 2, r = b.r }, { id = f.id, x = f.x, z = f.d / 2, r = f.r } }
					else list = probe(b, { { id = f.id, x = f.x, z = f.d / 2, r = f.r, state = X.default(f.id) } }, f.d); list[1].x = x end
					local res = all(build(list), list, X.sizes, #list, 60)
					-- and the upgrade still has to touch them
					if not res or (f.hits and (res.hits[3] or 0) < f.hits) then good = false break end
				end
				f.wide = good
			end
		end
		return f.wide
	end
	-- a dropper beside a belt, on the +X side (side = 1) or the -X side
	local function beside(id, side)
		local key = id .. ":" .. side
		local sideFit = remembered("side")
		local f = sideFit[key]
		if f ~= nil then return f end
		sideFit[key] = false
		local drops, b = dropsOf(id), P.belt
		if #drops == 0 or not map[id].Size then return false end
		local n = math.ceil(24 / b.d)
		for k = 0, 19 do
			local r, gap = k % 4, k // 4 * 3
			local w, d = dims(id, r)
			local list = { { id = id, x = side * (3 + gap + w / 2), z = snapTo(0, d), r = r } }
			for i = 1, n do list[#list + 1] = { id = b.id, x = b.x, z = -12 + (i - 0.5) * b.d, r = b.r } end
			list[#list + 1] = { id = "-2", x = 0, z = -12 + n * b.d + 3, y = 0.45, r = 0, info = FURN }
			local lay, good = build(list), true
			for _, dn in ipairs(drops) do
				for k = 1, 3 do if follow(lay, list, 1, dn, X.oreSize(id), nil, k, 60).sold ~= #list then good = false break end end
				if not good then break end
			end
			if good then f = { id = id, r = r, x = side * (3 + gap + w / 2), w = w, d = d, drops = drops, gap = gap } sideFit[key] = f return f end
		end
		return false
	end
	-- Upgraders without a belt (portables, trophies, auras) stand beside a piece of belt and reach over it: one on each side.
	-- `sides[1]` and `sides[-1]` say how it stands there; `id` is the belt that carries the ores past.
	local carriers
	local function beam(id)
		if not Lanes[tonumber(id) or 0] or not map[id].Size then return false end
		if not carriers then
			carriers = { P.belt }
			-- some only reach a belt that's three wide
			local slim
			for c, it in pairs(map) do
				local l = Lanes[tonumber(c) or 0]
				if it.Type == "Conveyor" and l and #l == 20 and l[1] == 1 and it.Size and next(tags(c)) == nil and not it.World and cells(it.Size.X) == 3 and cells(it.Size.Z) <= 6 and math.abs(l[4]) < 1.5 and available(c) >= 4 then
					local line = tryLine(c)
					if line and (not slim or line.t / line.d < slim.t / slim.d or line.t / line.d == slim.t / slim.d and tonumber(c) < tonumber(slim.id)) then slim = line end
				end
			end
			carriers[2] = slim
		end
		local fits = remembered("beam" .. (carriers[2] and carriers[2].id or ""))
		local f = fits[id]
		if f ~= nil then return f end
		fits[id] = false
		for _, c in ipairs(carriers) do
			local best
			for r = 0, 3 do
				local w, d = dims(id, r)
				local n = math.ceil(d / c.d - 0.01)
				local sides, got, hits, parts, t, loose = {}, 0, 0, nil, 0, true
				for _, side in ipairs({ 1, -1 }) do
					local x = side * (c.w / 2 + w / 2) + (c.x or 0)
					if math.abs(x - snapTo(x, w)) < 0.01 then
						local mid = {}
						for i = 1, n do mid[i] = { id = c.id, x = c.x, z = (i - 0.5) * c.d, r = c.r } end
						mid[n + 1] = { id = id, x = x, z = d / 2, r = r, state = X.default(id) }
						local list = probe(P.belt, mid, n * c.d)
						local lay, least, res = build(list), nil, nil
						for _, x0 in ipairs({ 0, 0.9, -0.9 }) do                -- ores aren't always in the middle
							list[1].x = x0
							lay = build(list)
							res = all(lay, list, X.sizes, #list, 60)
							local h = res and res.hits[n + 3] or 0
							least = math.min(least or h, h)
							if h == 0 then break end
							if x0 == 0 then parts, t = res.parts, res.t end
						end
						if least and least > 0 then sides[side] = { id = id, r = r, x = x, z = d / 2, w = w, d = d }; got += 1; hits = hits == 0 and least or math.min(hits, least) end
					end
				end
				if got > 0 then
					local fit = { id = c.id, r = c.r, x = c.x, w = c.w, d = n * c.d, beam = true, each = c.d, n = n, sides = sides, hit = true, hits = hits, parts = parts, wide = false,
						t = math.max(t - (P.idle or 0), 0.05) / got, reach = w }
					if not best or fit.d * (w + 3) / got < best.d * (best.reach + 3) / (best.sides[1] and best.sides[-1] and 2 or 1) then best = fit end
				end
			end
			if best then fits[id] = best return best end
		end
		return false
	end
	P.fits = { inLine = inLine, atEnd = ending, beside = beside, beam = beam }

	local leftSeen = {}
	local function leave(id, why)
		if X.owned(id) > 0 and not leftSeen[id] then leftSeen[id] = true; P.left[#P.left + 1] = { id = id, why = why } end
	end

	local function chooseBelt()
		local belts = {}
		for id, it in pairs(map) do
			local l = Lanes[tonumber(id) or 0]
			if it.Type == "Conveyor" and l and #l == 20 and l[1] == 1 and it.Size and next(tags(id)) == nil and not it.World
				and cells(it.Size.X) == 6 and cells(it.Size.Z) <= 12 and available(id) >= (X.minBelts or 8) then belts[#belts + 1] = id end
		end
		table.sort(belts, function(a, b)
			local x, y = tonumber(map[a].Speed) or 0, tonumber(map[b].Speed) or 0
			if x ~= y then return x > y end
			return tonumber(a) < tonumber(b)
		end)
		for _, id in ipairs(belts) do
			P.belt, P.idle = nil, 0
			local f = tryLine(id)
			if f then
				P.belt = f
				local list = probe(f, {}, 0)
				local r = follow(build(list), list, 1, 1, X.sizes[1], nil, 1, 60)
				if r.sold then P.idle, P.idleX = r.t, r.endX or 0 return true end
			end
		end
		P.belt = nil
		return false
	end
	if not chooseBelt() then P.why = "no plain conveyor to build lines with (you need 8, or the money for them)" return P end

	local ids = {}
	for id, it in pairs(map) do if available(id) >= 1 and not it.World and Lanes[tonumber(id) or 0] and it.Size then ids[#ids + 1] = id end end
	table.sort(ids, function(a, b) return tonumber(a) < tonumber(b) end)

	-- pieces that lift ores onto higher belts: slopes, ramps and launchers that work on the flat and send ores up
	local function climbs(id)
		if tagged(id, "Set Item Directional Velocity") or tagged(id, "Add Item Directional Velocity") or tagged(id, "Ramp") then return true end
		local l = Lanes[tonumber(id)]
		for i = 1, #l, 20 do if l[i] == 1 and math.abs(l[i + 15]) > 0.1 then return true end end
		return false
	end
	do
		local want = {}                                           -- the raised things you could use: furnaces first
		for _, id in ipairs(ids) do
			if map[id].Type == "Processor" and not tags(id).Sender and not never(id) and X.lg(map[id].Value) and #platesOf(id) > 0 and not atEnd(id) then want[#want + 1] = id end
			X.breathe()
		end
		local function carries(id, r) if map[id].Type == "Processor" then return atEnd(id, r) end return tryLine(id, r) end
		for _, id in ipairs(ids) do
			if map[id].Type == "Upgrader" and not never(id) and not tryLine(id) and #turns(id) > 0 then want[#want + 1] = id end
			X.breathe()
		end
		if #want > 0 then
			local best = {}
			for _, id in ipairs(ids) do
				if (map[id].Type == "Conveyor" or map[id].Type == "Upgrader") and not never(id) and climbs(id) then
					-- a launcher can throw against its own belt, so every way round is tried
					local ways, lengthwise = {}, {}
					for _, t in ipairs(turns(id)) do ways[#ways + 1] = t; lengthwise[t.r] = true end
					for q = 0, 3 do if not lengthwise[q] then ways[#ways + 1] = { r = q, cx = 0 } end end
					for _, t in ipairs(ways) do
						local w, d = dims(id, t.r)
						local one = remembered("ramps")
						local r = one[id .. "/" .. t.r]
						if not r then r = { id = id, r = t.r, x = snapTo(-t.cx, w), w = w, d = d, t = 0.8, lifts = true } one[id .. "/" .. t.r] = r end
						local n = 0
						for i = 1, math.min(#want, 12) do X.breathe(); if carries(want[i], r) then n += 1 end end
						if n > 0 then r.n = n; best[#best + 1] = r break end
					end
				end
			end
			for _, r in ipairs(best) do r.lots = available(r.id) >= 12 end                 -- plenty of them
			table.sort(best, function(a, b) if a.lots ~= b.lots then return a.lots end if a.n ~= b.n then return a.n > b.n end if a.d ~= b.d then return a.d < b.d end return tonumber(a.id) < tonumber(b.id) end)
			for i = 1, #best do
				-- each one has to lift something the ones before it don't
				local new = i == 1
				if not new and #risers < 4 then
					for k = 1, math.min(#want, 40) do
						local before = false
						for _, r in ipairs(risers) do if carries(want[k], r) then before = true break end end
						if not before and carries(want[k], best[i]) then new = true break end
					end
				end
				if new then risers[#risers + 1] = best[i] end
			end
			table.clear(lineFit)
		end
		P.riser = risers[1] and risers[1].id
	end

	-- corners: a plain 6 x 6 piece that turns the flow from +Z to +X (side 1) or -X (side -1)
	-- Ores come in anywhere across the belt and at any speed, so a corner has to take them all.
	local corner = {}
	for _, id in ipairs(ids) do
		if map[id].Type == "Conveyor" and cells(map[id].Size.X) == 6 and cells(map[id].Size.Z) == 6 and available(id) >= 2 and not tagged(id, "Receiver") and not never(id) and not FX.kind(id).harm then
			X.breathe()
			local b = P.belt
			local quick = setmetatable({ Speed = math.max(tonumber(map[b.id].Speed) or 10, 20) }, { __index = map[b.id] })
			local cornerFit = remembered("corner")
			for r = 0, 3 do for _, side in ipairs({ 1, -1 }) do
				local took, good = 0, true
				local ck = id .. "/" .. r .. "/" .. side
				if cornerFit[ck] ~= nil then good = cornerFit[ck] and true or false; took = cornerFit[ck] or 0 else
				for _, info in ipairs({ map[b.id], quick }) do
					for _, x in ipairs({ 0, -2, -1, 1, 2 }) do
						if good then
							-- up, round two corners, and back down
							local list = { { id = "-1", x = x, z = -4, y = 4, r = 0, info = TEST }, { id = b.id, x = b.x, z = -b.d / 2, r = b.r, info = info },
								{ id = id, x = 0, z = 3, r = r }, { id = id, x = 6 * side, z = 3, r = (r + side) % 4 },
								{ id = b.id, x = 6 * side - b.x, z = -b.d / 2, r = (b.r + 2) % 4 }, { id = "-2", x = 6 * side, z = -b.d - 3, y = 0.45, r = 0, info = FURN } }
							local res = all(build(list), list, X.sizes, #list, 30)
							if res then took = math.max(took, res.t) else good = false end
						end
					end
				end
				cornerFit[ck] = good and took
				end
				if good and (not corner[side] or took < corner[side].t) then corner[side] = { id = id, r = r, t = took } end
			end end
		end
	end
	P.corners = (corner[1] and 1 or 0) + (corner[-1] and 1 or 0)
	-- a belt that brings ores back to the middle, wherever across it they come in
	local centre
	do
		local seen = remembered("centre")
		for _, id in ipairs(ids) do
			if map[id].Type == "Conveyor" and cells(map[id].Size.X) == 6 and cells(map[id].Size.Z) == 6 and #Lanes[tonumber(id)] > 20 and next(tags(id)) == nil and available(id) >= 4 then
				X.breathe()
				local f = seen[id]
				if f == nil then
					f = false
					local line = tryLine(id)
					if line and not line.high then
						local good = true
						for _, x in ipairs({ -2.3, 2.3, -1.2, 1.2, 0 }) do
							local list = probe(P.belt, { { id = id, x = line.x, z = line.d / 2, r = line.r } }, line.d)
							list[1].x = x
							for _, size in ipairs(X.sizes) do
								local res = follow(build(list), list, 1, 1, size, nil, 1, 60)
								if res.sold ~= #list or math.abs(res.endX or 9) > 0.8 then good = false break end
							end
							if not good then break end
						end
						f = good and line
					end
					seen[id] = f
				end
				if f and (not centre or f.t < centre.t) then centre = f end
			end
		end
	end
	P.centre = centre and centre.id
	-- Can `b` stand right behind `a` in a line? Some items throw ores on or push them aside, and the next one misses them.
	-- Returns the belts to put between (none: {}), tested in the simulator once per pair; nil when nothing helps.
	local function over(f) return f.high and f.riser.id .. "^" .. f.riser.r or "0" end
	local function lined(middle, size, x, at, need)            -- does an ore get through these, `at` upgrading it `need` times?
		local mid, z = {}, 0
		for _, f in ipairs(middle) do
			if f.stand or f.beam then for i = 1, f.n do mid[#mid + 1] = { id = f.id, x = f.x, z = z + (i - 0.5) * f.each, r = f.r } end
			else mid[#mid + 1] = { id = f.id, x = f.x, z = z + f.d / 2, r = f.r, state = X.default(f.id) } end
			z += f.d
		end
		local list = probe(P.belt, mid, z)
		list[1].x = x
		local res = follow(build(list), list, 1, 1, size, nil, 1, 60)
		if res.sold ~= #list then return nil end
		if need and (res.hits[#list - 2] or 0) < need then return nil end
		return res.endX or 0
	end
	-- the places across the belt where an item takes ores
	local function takes(f)
		local seen = remembered("takes")
		local key = f.id .. "/" .. f.r .. "/" .. over(f)
		local got = seen[key]
		if not got then
			got = {}
			for _, x in ipairs({ 0, 0.9, -0.9, 0.45, -0.45 }) do
				local good = true
				for _, size in ipairs(X.sizes) do if not lined(f.high and { f.riser, f } or { f }, size, x, nil, not (f.stand or f.beam) and f.hit and f.hits or nil) then good = false break end end
				if good then got[#got + 1] = x end
				if #got >= 3 then break end
			end
			seen[key] = got
		end
		return got
	end
	local function join(a, b)
		local ca, cb = a.stand or a.beam, b.stand or b.beam
		local key = a.id .. "/" .. a.r .. "/" .. over(a) .. ">" .. b.id .. "/" .. b.r .. "/" .. over(b) .. (ca and "c" or "") .. (cb and "c" or "")
		local seen = remembered("join" .. (centre and centre.id or ""))
		local got = seen[key]
		if got ~= nil then return got or nil end
		local tests = { {}, { P.belt }, centre and { centre } or nil, centre and { P.belt, centre } or nil }
		local result = false
		for n = 1, 4 do
			local gap = tests[n]
			if gap then
				local mid = {}
				if a.high then mid[1] = a.riser end
				mid[#mid + 1] = a
				for _, g in ipairs(gap) do mid[#mid + 1] = g end
				if b.high and not (a.high and a.riser == b.riser and #gap == 0) then mid[#mid + 1] = b.riser end
				mid[#mid + 1] = b
				local good = true
				for _, x in ipairs(takes(a)) do
					for _, size in ipairs(X.sizes) do
						local off = lined(mid, size, x, nil, not cb and b.hit and b.hits or nil)
						if not off or cb and b.w < 6 and math.abs(off) > 1.3 then good = false break end
					end
					if not good then break end
				end
				if good then result = gap break end
			end
		end
		seen[key] = result
		return result or nil
	end
	local function clicks(a, c)                                  -- belts needed between `a` and a counter or filter `c` so that it sees every ore
		local seen = remembered("clicks" .. (centre and centre.id or ""))
		local key = a.id .. "/" .. a.r .. "/" .. over(a) .. ((a.stand or a.beam) and "c" or "") .. ">" .. c.id
		if seen[key] ~= nil then return seen[key] or nil end
		local sees = { id = c.id, r = c.r, x = c.x, w = c.w, d = c.d }
		local result = false
		for _, gap in ipairs({ {}, { P.belt }, { P.belt, P.belt }, centre and { P.belt, centre } or nil }) do
			local mid, good = {}, true
			if a.high then mid[1] = a.riser end
			mid[#mid + 1] = a
			for _, g in ipairs(gap) do mid[#mid + 1] = g end
			local z, list = 0, {}
			for _, f in ipairs(mid) do
				if f.stand or f.beam then for i = 1, f.n do list[#list + 1] = { id = f.id, x = f.x, z = z + (i - 0.5) * f.each, r = f.r } end
				else list[#list + 1] = { id = f.id, x = f.x, z = z + f.d / 2, r = f.r, state = X.default(f.id) } end
				z += f.d
			end
			-- set to let the very first ore out to the side: one that comes out straight on wasn't seen
			list[#list + 1] = { id = sees.id, x = sees.x, z = z + sees.d / 2, r = sees.r, state = tags(c.id)["Ore Filter"] and "1e+300~2" or 1 }
			local all = probe(P.belt, list, z + sees.d)
			for _, x in ipairs(takes(a)) do for _, size in ipairs(X.sizes) do
				all[1].x = x
				if follow(build(all), all, 1, 1, size, nil, 1, 60).sold == #all then good = false end
			end end
			if good then result = gap break end
		end
		seen[key] = result
		return result or nil
	end
	-- seconds lost between two neighbours, for the sums on paper
	local between = {}
	local function spacing(a, b)
		local row = between[a]
		if not row then row = {} between[a] = row end
		local t = row[b]
		if t then return t end
		t = 0
		local gap = a ~= 0 and (join(a, b) or { centre }) or {}
		for _, g in ipairs(gap) do t += g.t end
		if b.high and not (#gap == 0 and a ~= 0 and a.high and a.riser == b.riser) then t += b.riser.t end
		row[b] = t
		return t
	end
	P.drive = function(list) local r = follow(build(list), list, 1, 1, 1, nil, 1, 60) return r.sold == #list and ('%.2f'):format(r.endX or 0) or tostring(r.why) end

	local ups, furns, drop, pairsOf, filters, laps, dups = {}, {}, {}, {}, {}, {}, {}
	local hops, hopV = {}, 0                                    -- pairs whose receiver upgrades (Wormhole, Lep-Porter...): ores go through each once
	for _, id in ipairs(ids) do
		X.breathe()
		local it, n, t = map[id], available(id), tags(id)
		if t.Receiver then
			local c = tostring(t.Receiver[1])
			local f = inLine(id)
			pairsOf[c] = pairsOf[c] or {}
			if it.Type == "Upgrader" and not never(id) and not FX.kind(id).harm then pairsOf[c].rid = id end
			if f and not f.high then
				if not pairsOf[c].recv or f.d < pairsOf[c].recv.d then pairsOf[c].recv = f end
				if it.Type == "Upgrader" and f.hit and not never(id) then
					local v = 0
					for p in pairs(f.parts) do local r = FX.rules(id)[p] if r and r.times and not r.cash then v += r.v end end
					if v > 0.001 and not FX.kind(id).harm then pairsOf[c].v, pairsOf[c].recv = v, f end
				end
			end
		elseif t.Sender then
			local c = tostring(t.Sender[1])
			local f = atEnd(id)
			if f then
				pairsOf[c] = pairsOf[c] or {}
				if not pairsOf[c].send or f.d < pairsOf[c].send.d then pairsOf[c].send, pairsOf[c].n = f, n end
			end
		elseif t["Ore Filter"] or t["Lap Counter"] then
			local f = inLine(id)
			if f and not f.high then table.insert(t["Ore Filter"] and filters or laps, f) end
		elseif it.Type == "Upgrader" or it.Type == "Processor" or it.Type == "Dropper" then
			local why = never(id)
			if why then leave(id, why)
			elseif it.Type == "Dropper" then
				local a, delay = beside(id, 1), tonumber(it.Delay)
				local b = a and beside(id, -1)
				if a and b and delay and delay > 0 and X.lg(it.Value) then
					drop[#drop + 1] = { id = id, a = a, b = b, n = n, rate = #a.drops / delay, v = X.lg(it.Value) + math.log10(X.shiny(id)), size = X.oreSize(id), glitch = tagged(id, "Glitch") and (tonumber(tags(id).Glitch[1]) or 0.1) or nil }
				else leave(id, "doesn't drop onto a belt beside it") end
			elseif it.Type == "Processor" then
				local f = ending(id)
				if f and X.lg(it.Value) then
					furns[#furns + 1] = { id = id, f = f, v = (X.lg(it.Value) or 0) + math.log10(X.shiny(id)) + X.furnaceBuff + FX.kind(id).bonus, order = FX.kind(id).order }
				else leave(id, "its sell part can't be reached from a belt") end
			else
				local f = inLine(id)
				if not f or not f.hit then f = beam(id) or f end
				if not f then leave(id, #turns(id) == 0 and "can't reach a belt beside it" or "ores don't get past it in a line")
				elseif not f.hit then leave(id, "ores miss its upgrade zone in a line")
				else
					local k = FX.kind(id)
					local u = { id = id, f = f, n = n, rules = {}, order = k.order, harm = k.harm, cure = k.cure, d = f.d }
					local shared = {}                                          -- beams with one tag share its limit: that's one rule, touched more often
					for p in pairs(f.parts) do
						local r = FX.rules(id)[p] or FX.rules(id)[1]
						if r and not shared[r.tag] then shared[r.tag] = true; u.rules[#u.rules + 1] = r end
					end
					u.zones = {}
					for p in pairs(f.parts) do u.zones[#u.zones + 1] = p end
					table.sort(u.zones)
					u.per = math.max(math.floor(f.hits / #u.zones + 0.01), 1)      -- touches of each zone in one pass
					u.touch = math.max(math.floor(f.hits / math.max(#u.rules, 1) + 0.01), 1)      -- touches of each tag in one pass
					local gain, lower = 0, false
					for _, r in ipairs(u.rules) do
						if r.cash then u.cash = true elseif r.times then gain += r.v; lower = lower or r.v < -1e-9 else gain += 1e-6; u.adds = true end
					end
					if tagged(id, "Tailwind") then
						-- ores fly on from here and upgrades after it are weaker: it goes last, just before the furnace
						u.row = math.max(math.min(u.rules[1] and u.rules[1].limit or 1, X.owned(id), 4), 1)
						u.dup, u.order = gain * u.row, false
						if u.dup > 0 then dups[#dups + 1] = u end
					elseif k.copies then u.dup = math.log10(1 + k.copies); u.order = false; dups[#dups + 1] = u
					elseif u.cash then ups[#ups + 1] = u
					elseif lower and not u.order then leave(id, "lowers the value")
					elseif gain > 1e-9 or u.order then u.order = u.order or lower; ups[#ups + 1] = u
					else leave(id, "doesn't raise the value") end
				end
			end
		end
	end
	-- nothing to end a line with, or to start one: say what it takes
	local function lacking(kind, what, where)
		local best
		for id, it in pairs(map) do
			if it.Type == kind and not it.World and (kind == "Dropper" or not tags(id).Sender) then
				if X.owned(id) > 0 then return ("none of your %ss works %s"):format(what, where) end
				local c = buyable(id)
				if c and c > -INF and (not best or c < best) then best = c end
			end
		end
		if not best then return ("you have no %s"):format(what) end
		return ("you have no %s, and the cheapest costs $%s: more than there is to spend"):format(what, best < 6 and tostring(math.floor(10 ^ best + 0.5)) or ("%.1fe%d"):format(10 ^ (best % 1), math.floor(best)))
	end
	if #furns == 0 then P.why = lacking("Processor", "furnace", "at the end of a belt") return P end
	if #drop == 0 then P.why = lacking("Dropper", "dropper", "beside a belt") return P end
	local glitchy = {}
	if not X.purse then
		for i = #drop, 1, -1 do if drop[i].glitch and #drop > 1 then glitchy[#glitchy + 1] = table.remove(drop, i) end end
	end
	table.sort(drop, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.rate > b.rate end)
	table.sort(furns, function(a, b) if a.v ~= b.v then return a.v > b.v end return tonumber(a.id) < tonumber(b.id) end)
	local furn = furns[1]

	-- A receiver no belt leads onto (its own is shorter than the item): ores only ever arrive by teleporter, so it's tested with one
	local function landing(id, send)
		local b = P.belt
		for _, t in ipairs(turns(id)) do
			local w, d = dims(id, t.r)
			local x0 = snapTo(-t.cx, w)
			for _, dx in ipairs({ 0, 3, -3 }) do
				local x, off = x0 + dx, 36
				local list = { { id = "-1", x = 0, z = -4, y = 4, r = 0, info = TEST }, { id = b.id, x = b.x, z = -b.d / 2, r = b.r }, { id = send.id, x = send.x, z = send.d / 2, r = send.r },
					{ id = id, x = off + x, z = d / 2, r = t.r }, { id = b.id, x = off + b.x, z = d + b.d / 2, r = b.r }, { id = "-2", x = off, z = d + b.d + 3, y = 0.45, r = 0, info = FURN } }
				local good, parts, hits = true, nil, 0
				for n = 1, 6 do for _, size in ipairs(X.sizes) do
					local r = follow(build(list), list, 1, 1, size, nil, n * 17, 60)
					if r.sold ~= #list or (r.hits[4] or 0) < 1 then good = false break end
					parts, hits = r.parts, r.hits[4]
				end if not good then break end end
				if good then
					local v = 0
					for p in pairs(parts) do local r = FX.rules(id)[p] if r and r.times and not r.cash then v += r.v end end
					if v > 0.001 then return { id = id, r = t.r, x = x, w = w, d = d, t = 0.8, parts = parts, hit = true, hits = hits }, v end
				end
			end
		end
		return nil, nil
	end
	local colours = {}
	for c, p in pairs(pairsOf) do if p.send and p.rid and not p.recv and not (X.noColour and X.noColour[c]) then p.recv, p.v = landing(p.rid, p.send) end
	if p.recv and p.send and not (X.noColour and X.noColour[c]) then
		if p.v then hops[#hops + 1] = { name = c, recv = p.recv, send = p.send, v = p.v }
		elseif p.n >= 2 then colours[#colours + 1] = { name = c, recv = p.recv, send = p.send } end
	end end
	table.sort(hops, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.name < b.name end)
	for i = #hops, 4, -1 do hops[i] = nil end
	for _, h in ipairs(hops) do hopV += h.v end
	table.sort(colours, function(a, b) return a.name < b.name end)
	local function shortest(l) table.sort(l, function(a, b) if a.d ~= b.d then return a.d < b.d end return tonumber(a.id) < tonumber(b.id) end) return l[1] end
	local filter, lap = shortest(filters), shortest(laps)
	P.colours, P.hasFilter, P.hasLap, P.hops = #colours, filter ~= nil, lap ~= nil, hops

	-- The base-wide boost: a marked dropper and the pillar it feeds, as a little line of their own anywhere on the plate. It
	-- works on every ore of the base, so it's always worth its few squares. Best is the dropper dropping straight into the pillar.
	local side
	do
		local best
		for _, id in ipairs(ids) do
			local b = map[id].Type == "Processor" and boostOf(id)
			if b and b[3] ~= nil and not never(id) and X.owned(id) >= 1 then
				for _, who in ipairs(ids) do
					local strong = map[who].Type == "Dropper" and X.owned(who) >= 1 and not never(who) and markOf(who, tostring(b[3]))
					local delay, mouths = tonumber(map[who].Delay), dropsOf(who)
					if strong and delay and delay > 0 and #mouths > 0 then
						X.breathe()
						local m, size = math.log10((tonumber(b[1]) or 1) * strong), X.oreSize(who)
						local spots = {}
						local l, dw, dd = Lanes[tonumber(who)], dims(who, 0)
						local mx, mz
						for i = 1, #l, 20 do if l[i] == 3 then mx, mz = l[i + 2], l[i + 4] break end end
						for r = 0, 3 do for _, plate in ipairs(platesOf(id)) do
							local w, d = dims(id, r)
							local px, pz = turnBox(plate, r)
							for _, sx in ipairs({ 0, 3, -3 }) do for _, sz in ipairs({ 0, 3, -3 }) do
								local x, z = snapTo(mx - px, w) - snapTo(0, dw) + sx, snapTo(mz - pz, d) - snapTo(0, dd) + sz
								if math.abs(x) >= (w + dw) / 2 - 0.01 or math.abs(z) >= (d + dd) / 2 - 0.01 then
									spots[#spots + 1] = { { id = who, x = 0, z = 0, r = 0, w = dw, d = dd }, { id = id, x = x, z = z, r = r, w = w, d = d } }
								end
							end end
						end end
						-- or over a short belt
						local f, e = beside(who, 1), atEnd(id)
						if f and e then
							local t, z = {}, 0
							while z < math.max(f.d, 6) do t[#t + 1] = { id = P.belt.id, x = P.belt.x, z = z + P.belt.d / 2, r = P.belt.r, w = P.belt.w, d = P.belt.d }; z += P.belt.d end
							table.insert(t, 1, { id = who, x = f.x, z = z - f.d / 2, r = f.r, w = f.w, d = f.d })
							t[#t + 1] = { id = id, x = e.x, z = z + e.d / 2, r = e.r, w = e.w, d = e.d }
							spots[#spots + 1] = t
						end
						for _, t in ipairs(spots) do
							local x0, z0, x1, z1 = INF, INF, -INF, -INF
							for _, p in ipairs(t) do x0, z0, x1, z1 = math.min(x0, p.x - p.w / 2), math.min(z0, p.z - p.d / 2), math.max(x1, p.x + p.w / 2), math.max(z1, p.z + p.d / 2) end
							-- whole cells, whatever the sizes
							local area = (x1 - x0) * (z1 - z0)
							if (not best or m > best.m + 1e-6 or m > best.m - 1e-6 and area < best.area) and math.abs(x0 / 3 - math.floor(x0 / 3 + 0.5) - (t[1].x - t[1].w / 2) / 3 + math.floor((t[1].x - t[1].w / 2) / 3 + 0.5)) < 0.01 then
								local good = true
								local lay = build(t)
								for _, dn in ipairs(mouths) do for k = 1, 4 do if follow(lay, t, 1, dn, size, nil, k * 13, 60).sold ~= #t then good = false break end end end
								if good then best = { m = m, area = area, every = delay, list = t, x0 = x0, z0 = z0, x1 = x1, z1 = z1, who = who, id = id } end
							end
						end
					end
				end
			end
		end
		if best then
			side = best
			P.side = side
			local list = {}
			for i, p in ipairs(best.list) do list[i] = { id = p.id, x = p.x, z = p.z, r = p.r, w = p.w, d = p.d, role = "aura" } end
			side.block = function() local c = {} for i, p in ipairs(list) do c[i] = table.clone(p) end return { list = c, keep = {}, lo = best.x0, hi = best.x1, bottom = best.z0, len = best.z1 - best.z0 } end
			side.shared = side.block()
			side.aura = { at = best.every, m = best.m, by = best.id }
			setAura(side.aura)
			-- what stands there can't stand in the main line as well
			for i = #drop, 1, -1 do if drop[i].id == side.who then drop[i].n -= 1 if drop[i].n < 1 then table.remove(drop, i) end end end
			for i = #furns, 1, -1 do if furns[i].id == side.id and available(side.id) < 2 and #furns > 1 then table.remove(furns, i) end end
			furn = furns[1]
			if #drop == 0 then P.why = "no dropper left for the main line" return P end
		end
	end

	-- the best item for each tag: a second one with the same tag does nothing
	local cashUps, mults, special, taken, twins = {}, {}, {}, {}, {}
	for _, u in ipairs(ups) do u.hope = FX.hope(u.id, 20) end
	table.sort(ups, function(a, b)
		if a.hope ~= b.hope then return a.hope > b.hope end
		return tonumber(a.id) < tonumber(b.id)
	end)
	for _, u in ipairs(ups) do
		u.free, u.most = {}, 1
		for _, r in ipairs(u.rules) do if not r.cash then
			if not taken[r.tag] then u.free[#u.free + 1] = r end
			u.most = math.max(u.most, math.min(r.limit, 60))
		end end
		if u.cash then cashUps[#cashUps + 1] = u
		elseif u.order then special[#special + 1] = u               -- placed later, by trying
		elseif #u.free == 0 then twins[#twins + 1] = u
		else
			for _, r in ipairs(u.free) do taken[r.tag] = true end
			mults[#mults + 1] = u
		end
	end
	table.sort(cashUps, function(a, b)
		local x, y = a.rules[1].v / a.f.t, b.rules[1].v / b.f.t
		if x ~= y then return x > y end
		return tonumber(a.id) < tonumber(b.id)
	end)

	-- the sums -----------------------------------------------------------------------------------------------------
	local recvT, sendT, EDGE = 0.8, 0.3, -0.05                    -- EDGE: the filter lets ores go a little under the cash limit
	local function gainOf(u, k)
		if u.dup then return u.dup end
		local g = 0
		for _, r in ipairs(u.free or {}) do if r.times then g += r.v * math.min(r.limit, k * (u.touch or 1)) end end
		return g
	end
	-- best droppers first, until the base would be full
	local function crew(D, worth)
		local made, total, used, room, busy = 0, -INF, {}, D.slots, 0
		for _, d in ipairs(drop) do
			if room <= 0 or busy >= X.limit * 0.999 then break end
			local v, time = worth(d)
			if v and v > -INF and v < INF then
				local spare = (X.limit - busy) / (d.rate * time)
				local n = math.min(d.n, room, math.ceil(spare))
				if n > 0 then
					local r = math.min(n, spare) * d.rate
					used[#used + 1] = { d = d, n = n, t = time, v = v }
					made += r
					busy += r * time
					room -= n
					total = lgAdd(total, math.log10(r) + v)
				end
			end
		end
		if X.goal then
			local arr = {}
			for i, u in ipairs(used) do arr[i] = { t = u.t, v = u.v, r = u.d.rate * u.n } end
			if #arr == 0 then return -INF, used, made, busy end
			return (raceOf(arr, 1, INF)), used, made, busy
		end
		return total, used, made, busy
	end
	local function cashTop(D)
		local top = -INF
		for _, u in ipairs(D.cash) do for _, r in ipairs(u.rules) do if r.cash then top = math.max(top, r.high) end end end
		return top
	end
	-- D: { cash, loop, once, dups = lists of upgraders, laps, slots = room for droppers }
	-- With nothing that depends on order, plain arithmetic does; otherwise the ore is played through, effects and all.
	local function plainSum(D)
		local t = 1.5 + 0.6                                          -- average feeder ride, furnace
		for _, u in ipairs(D.once) do t += u.f.t * (u.row or 1) end
		for _, u in ipairs(D.dups) do t += u.f.t * (u.row or 1) end
		if D.laps > 1 then
			local lapT = recvT + lap.t + sendT
			for _, u in ipairs(D.loop) do lapT += u.f.t end
			t += lapT * D.laps
		end
		local cashT, top = 0, -INF
		if #D.cash > 0 then
			cashT, top = recvT + filter.t + sendT, cashTop(D)
			for _, u in ipairs(D.cash) do cashT += u.f.t end
		end
		local dup = 0
		for _, u in ipairs(D.dups) do dup += u.dup end
		return crew(D, function(d)
			local v, extra = d.v, 0
			if #D.cash > 0 then
				for n = 1, 400 do
					local was = v
					for _, u in ipairs(D.cash) do for _, r in ipairs(u.rules) do
						if r.cash and v < r.high and v >= r.low then v = r.times and v + r.v or lgAdd(v, r.v) end
					end end
					extra += cashT
					if v >= top + EDGE then break end
					if v <= was + 1e-9 or n == 400 then return nil end         -- never reaches the filter: it would go round for ever
				end
			end
			for _, l in ipairs({ D.loop, D.once }) do for _, u in ipairs(l) do
				local k = l == D.loop and D.laps or u.row or 1
				for _, r in ipairs(u.free) do if not r.times then v = lgAdd(v, r.v + math.log10(math.max(math.min(r.limit, k * (u.touch or 1)), 1))) end end
				v += gainOf(u, k)
			end end
			return v + furn.v + hopV + dup, t + extra
		end)
	end
	local played = 0
	local probing = false
	local slack, reshuffle = 1, nil
	local roomCap
	local function roomOf(D)
		local a = 0
		for _, l in ipairs({ D.loop, D.once }) do for _, u in ipairs(l) do a += u.f.d * (u.f.beam and u.f.reach + 3 or math.max(u.f.w, 6)) * (u.row or 1) end end
		return a
	end
	local ride0
	local afterCash = {}
	ride0 = function(D, d, FX, top)
		played += 1
		if played % 4 == 0 then X.breathe() end
		local o, t, stretch = FX.new(d.v), 1.5, (D.shop and 1.04 or slack) * (1 + (d.glitch or 0))
		FX.born(o, d.id) if o.dead then return nil end
		local function pass(list)
			local before = 0
			for _, u in ipairs(list) do
				for _ = 1, u.row or 1 do
					t += spacing(before, u.f) before = u.f
					for n = 1, u.per do for z, zone in ipairs(u.zones) do FX.touch(o, u.id, zone, t + u.f.t * ((n - 1) * #u.zones + z) / (u.per * #u.zones + 1)) end end
					t += u.f.t * stretch + 0
					if o.dead then return false end
				end
			end
			return true
		end
		local key
		if D.shop and #D.cash > 0 then
			-- what comes out of the cash loop is the same whatever follows it
			key = { d.id, FX == readings[1] and "" or tostring(FX) }
			for _, u in ipairs(D.cash) do key[#key + 1] = u.id .. "x" .. (u.row or 1) end
			key = table.concat(key, ",")
			local m = afterCash[key]
			if m == false then return nil end
			if m then o, t = FX.copy(m[1]), m[2] end
		end
		if #D.cash > 0 and not afterCash[key or 0] then
			if key then afterCash[key] = false end
			for n = 1, 400 do
				local was = o.v
				t += recvT
				if not pass(D.cash) then return nil end
				t += filter.t
				FX.advance(o, t)
				if o.dead then return nil end
				if o.v >= top + EDGE then break end
				if o.v <= was + 1e-9 or n == 400 then return nil end
				t += sendT
			end
		end
		if key and not afterCash[key] then afterCash[key] = { FX.copy(o), t } end
		if D.laps > 1 then
			for _ = 1, D.laps do
				t += recvT
				if not pass(D.loop) then return nil end
				t += lap.t + sendT
			end
		end
		if not pass(D.once) or not pass(D.dups) then return nil end
		t += 0.6
		if not D.shop and furn.f.high then t += furn.f.riser.t end
		o.v += hopV
		local v = FX.sell(o, not D.shop and furn.id or nil, t)
		return v, t
	end
	local function playSum(D)
		local top = cashTop(D)
		local function ride(d, FX) return ride0(D, d, FX, top) end
		local risky = false
		for _, l in ipairs({ D.cash, D.loop, D.once, D.dups }) do for _, u in ipairs(l) do if u.harm then risky = true end end end
		if probing then
			-- a quick look while shuffling: one ore of the best dropper, as many of them as the ore limit has room for. The other
			-- readings are only asked (`ask`) about orders that are about to be kept.
			local d = drop[1]
			local v, t = ride(d, FX)
			if not v then return -INF end
			local score
			if X.goal then score = raceOf({ { t = t, v = v, r = math.min(d.rate * math.min(d.n, D.slots), X.limit / t) } }, 1, INF)
			else score = v + math.log10(math.min(d.rate * math.min(d.n, D.slots), X.limit / t)) end
			if not risky and not harmful(d.id) then return score end
			return score, function()
				for i = 2, #readings do if not ride(d, readings[i]) then return false end end
				return true
			end
		end
		return crew(D, function(d)
			local v, t = ride(d, FX)
			if v and (risky or harmful(d.id)) then
				for i = 2, #readings do
					local v2 = ride(d, readings[i])
					if not v2 then return nil end
				end
			end
			return v, t
		end)
	end
	local function sum(D)
		if D.shop then
			local s, used, f = D.value(D)
			if f then furn = f end
			return s, used or {}
		end
		if D.play or furn.order then return playSum(D) end
		return plainSum(D)
	end
	local function cost(D, used)
		local need, c = {}, -INF
		local function want(id, n) need[id] = (need[id] or 0) + n end
		for _, l in ipairs({ D.cash, D.loop, D.once, D.dups }) do for _, u in ipairs(l) do want(u.id, u.row or 1) end end
		for _, u in ipairs(used) do want(u.d.id, u.n) end
		want(furn.id, 1)
		for id, n in pairs(need) do
			local short = n - X.owned(id)
			if short > 0 and buyable(id) then c = lgAdd(c, buyable(id) + math.log10(short)) end
		end
		return c
	end
	local TINY = 0.0005                                         -- a tenth of a percent: not worth its space
	-- take out whatever the base earns as much without, until nothing is left to gain (and it can be paid for)
	local function improve(D)
		local best, used = sum(D)
		while true do
			X.breathe()
			local over = cost(D, used) > X.budget
			local top, pick, from = over and -INF or best - TINY, nil, nil
			for _, l in ipairs({ D.loop, D.once, D.cash, D.dups }) do
				for i = #l, 1, -1 do
					local u = l[i]
					if not over or (u.row or 1) > X.owned(u.id) then
						table.remove(l, i)
						local s = sum(D)
						if s > top + 1e-9 then top, pick, from = s, i, l end
						table.insert(l, i, u)
					end
				end
			end
			if not pick then
				if not over or D.slots <= 2 then break end
				D.slots = math.max(D.slots - 2, 2)                     -- droppers are what costs too much
			else table.remove(from, pick) end
			if #D.loop == 0 then D.laps = 1 end
			best, used = sum(D)
		end
		return best, used
	end

	-- Growing a base while it runs. Whatever is put in right before the furnace works on ores that are already on their way,
	-- so income goes up at once; a new furnace in the old one's place, better droppers where the old ones stand and droppers
	-- further up the feeding belts don't stop anything either. P.grow(list, o) looks for what pays itself back soonest.
	-- o: { horizon = seconds something may take to pay for itself, most = upgraders at once }. Returns a new list or nil,
	-- what the base earns now, what it would earn, and what was done.
	P.grow = function(list, o)
		local horizon = o.horizon or 15
		local money = X.budget > -INF and X.budget or -INF
		local l = known(list)
		for _, e in ipairs(l) do e.w, e.d = dims(e.id, e.r) end
		local L = build(l)
		local now = o.now or P.glance(l)
		if now.income == -INF then return nil, now end
		local aura = auraOf(l, L)
		setAura(aura)
		local function rot(x, z, q) for _ = 1, q % 4 do x, z = z, -x end return x, z end
		local placed = {}
		for _, e in ipairs(l) do placed[e.id] = (placed[e.id] or 0) + 1 end
		local left = 1                                             -- of the money, in shares
		local function price(id, n)                                -- what n more of it cost, as a share of the money
			local short = (placed[id] or 0) + n - X.owned(id)
			if short <= 0 then return 0 end
			short = math.min(short, n)
			local c = buyable(id)
			if not c then return INF end
			return c == -INF and 0 or short * 10 ^ math.min(c - money, 6)
		end
		local function pays(cost, gain)                            -- seconds until it has paid for itself; gain = log10 of the factor
			if gain <= 0 then return INF end
			return cost * 10 ^ (money - now.income) / (10 ^ math.min(gain, 5) - 1)
		end
		-- one ore of each kind of dropper, to the furnace
		local kinds, furnaceAt, ends = {}, nil, 0
		for i, e in ipairs(l) do
			if map[e.id].Type == "Dropper" and not (aura and aura.part[i]) then
				local k = kinds[e.id]
				if not k then
					local d = dropsOf(e.id)[1]
					local v = X.lg(map[e.id].Value)
					if d and v then
						local r = follow(L, l, i, d, X.oreSize(e.id), v + math.log10(X.shiny(e.id)), i * 7 + d, 600)
						if not r.sold then return nil, now end
						if furnaceAt and furnaceAt ~= r.sold then return nil, now end
						furnaceAt = r.sold
						k = { n = 0, r = r, i = i, rate = #dropsOf(e.id) / (tonumber(map[e.id].Delay) or 1) }
						kinds[e.id] = k
					end
				end
				if k then k.n += 1 end
			end
		end
		if not furnaceAt then return nil, now end
		local F = l[furnaceAt]
		local main, weight
		for id, k in pairs(kinds) do
			local s = FX.sell(FX.copy(k.r.ore), F.id, k.r.t)
			if not s then return nil, now end
			k.v = s
			local w = s + math.log10(k.n * k.rate)
			if not weight or w > weight then main, weight = id, w end
		end
		local K = kinds[main]
		local full = now.ores and now.ores >= X.limit * 0.98          -- the ore limit is what holds it back: time costs money
		local function slower(dt) return full and math.log10((now.time + dt) / now.time) or 0 end

		-- what could go in before the furnace
		local add, gained = {}, 0
		local ore, t = FX.copy(K.r.ore), K.r.t
		local sold = K.v
		local furnNow = nil
		for _, f in ipairs(furns) do if f.id == F.id then furnNow = f end end
		if not furnNow then return nil, now end
		local taken = {}
		for round = 1, o.most or 6 do
			local best
			for _, u in ipairs(ups) do
				if not u.cash and not u.dup and not taken[u.id] then
					local used = 0
					for _, r in ipairs(u.rules) do used = math.max(used, r.limit and (ore.used[r.tag] or 0) >= r.limit and 1 or 0) end
					if used == 0 and price(u.id, 1) <= left then
						local c, t2, n, top, topN, topC, topT = FX.copy(ore), t, 0, 0, 0, nil, t
						local most = math.min(u.most, 16)
						while n < most do
							n += 1
							if price(u.id, n) > left then break end
							for k = 1, u.per do for z, zone in ipairs(u.zones) do FX.touch(c, u.id, zone, t2 + u.f.t * ((k - 1) * #u.zones + z) / (u.per * #u.zones + 1)) end end
							t2 += u.f.t
							if c.dead then break end
							local s = FX.sell(FX.copy(c), F.id, t2 + 0.5)
							if not s then break end
							local g = s - sold - slower(t2 - t)
							if g > top + 0.01 and pays(price(u.id, n), g) <= horizon then top, topN, topC, topT = g, n, FX.copy(c), t2 end
						end
						if topN > 0 then
							local p = pays(price(u.id, topN), top)
							-- soonest paid back first; among the nearly free ones, the biggest
							local score = top / (p + 1)
							if not best or score > best.score then best = { u = u, n = topN, g = top, ore = topC, t = topT, score = score } end
						end
					end
				end
			end
			if not best then break end
			taken[best.u.id] = true
			left -= price(best.u.id, best.n)
			placed[best.u.id] = (placed[best.u.id] or 0) + best.n
			add[#add + 1] = best
			gained += best.g
			ore, t = best.ore, best.t
			sold = FX.sell(FX.copy(ore), F.id, t + 0.5)
		end
		-- a better furnace
		local furnNew = furnNow
		for _, f in ipairs(furns) do
			local g = f.v - furnNew.v
			if g > 0.005 then
				local c = price(f.id, 1)
				if c <= left and pays(c, g) <= horizon then furnNew = f end
			end
		end

		local out = table.clone(l)
		local function clear(e, skip, also)
			if math.abs(e.x) + e.w / 2 > X.plateX / 2 + 0.01 or math.abs(e.z) + e.d / 2 > X.plateZ / 2 + 0.01 then return false end
			if o.side and e.x * o.side - e.w / 2 < -(o.strip or 0) - 0.01 then return false end
			for _, b in ipairs(o.avoid or {}) do
				if not b.w then b.w, b.d = dims(b.id, b.r) end
				if math.abs(b.x - e.x) < (b.w + e.w) / 2 - 0.01 and math.abs(b.z - e.z) < (b.d + e.d) / 2 - 0.01 then return false end
			end
			for _, b in ipairs(out) do if b ~= skip and not (also and also[b]) and math.abs(b.x - e.x) < (b.w + e.w) / 2 - 0.01 and math.abs(b.z - e.z) < (b.d + e.d) / 2 - 0.01 then return false end end
			return true
		end
		local did = {}
		if #add > 0 or furnNew ~= furnNow then
			local q0 = (F.r - furnNow.f.r) % 4
			local ramp = furnNow.f.high and furnNow.f.riser or nil
			local sx, sz = rot(furnNow.f.x, furnNow.f.d / 2 + (ramp and ramp.d or 0), q0)
			local start = { x = F.x - sx, z = F.z - sz, q = q0, off = true, new = {} }
			local goes = {}                                          -- the ramp up to the old furnace makes way as well
			if ramp then
				local rx, rz = rot(ramp.x, ramp.d / 2, q0)
				for _, e in ipairs(out) do if e.id == ramp.id and math.abs(e.x - start.x - rx) < 1 and math.abs(e.z - start.z - rz) < 1 then goes[e] = true end end
				if not next(goes) then return nil, now end
			end
			-- pieces of the line: each goes on at the cursor, or round a corner when there's no way on
			local function piece(c, f)
				local made = {}
				local function one(id, x, z, r, w, d, role)
					local ex, ez = rot(x, z, c.q)
					if c.q % 2 == 1 then w, d = d, w end
					made[#made + 1] = { id = id, x = c.x + ex, z = c.z + ez, r = (r + c.q) % 4, w = w, d = d, state = X.default(id), role = role }
				end
				if f.stand then
					for i = 1, f.n do one(f.id, f.x, (i - 0.5) * f.each, f.r, f.w, f.each, "belt") end
					for _, s in ipairs(f.stand) do one(s.id, s.x, s.z, s.r, s.w, s.d, "upgrade") end
				else one(f.id, f.x, f.d / 2, f.r, f.w, f.d, "upgrade") end
				for _, e in ipairs(made) do
					if not clear(e, F, goes) then return nil end
					for _, b in ipairs(c.new) do if math.abs(b.x - e.x) < (b.w + e.w) / 2 - 0.01 and math.abs(b.z - e.z) < (b.d + e.d) / 2 - 0.01 then return nil end end
				end
				local dx, dz = rot(0, f.d, c.q)
				local n = { x = c.x + dx, z = c.z + dz, q = c.q, off = c.off, new = table.clone(c.new) }
				for _, e in ipairs(made) do n.new[#n.new + 1] = e end
				return n
			end
			local function bend(c, side)
				local k = corner[side]
				if not k then return nil end
				local n = piece(c, { id = k.id, x = 0, d = 6, w = 6, r = k.r })
				if not n then return nil end
				local x, z = rot(3 * side, 3, c.q)
				n.x, n.z, n.q, n.off = c.x + x, c.z + z, (c.q + side) % 4, true
				return n
			end
			local steps = 0
			local function go(c, seq, i, bends)
				steps += 1
				if steps > 900 then return nil end
				if steps % 40 == 0 then X.breathe() end
				local last = i > #seq
				local f = last and furnNew.f or seq[i]
				local n
				local ok = not c.off or not centre or (last and wide(f, true) or not last and not f.stand and wide(f))
				local pre = {}
				if not ok then pre[1] = centre
				elseif c.last and not last then for k, g in ipairs(join(c.last, f) or centre and { centre } or {}) do pre[k] = g end end
				if f.high and not (#pre == 0 and c.last and c.last.high and c.last.riser == f.riser) then pre[#pre + 1] = f.riser end
				n = c
				for _, g in ipairs(pre) do n = n and piece(n, g) end
				if n then
					if not ok then n.off = false end
					n = piece(n, f)
					if n then n.last = f end
				end
				if n then
					if last then return n end
					local r = go(n, seq, i + 1, bends)
					if r then return r end
				end
				if bends <= 0 then return nil end
				for _, side in ipairs({ 1, -1 }) do
					local b = bend(c, side)
					if b then
						local r = go(b, seq, i, bends - 1)
						if r then return r end
					end
				end
				return nil
			end
			-- if not all of it fits, as much as does
			local done
			for n = #add, 0, -1 do
				local seq, open = {}, nil
				for i = 1, n do
					for _ = 1, add[i].n do
						local f = add[i].u.f
						if f.beam then
							local side
							if open and open.id == f.id and open.d == f.d and f.sides[open.free] then side = open.free
							else
								side = f.sides[1] and 1 or -1
								open = { id = f.id, r = f.r, x = f.x, w = f.w, d = f.d, each = f.each, n = f.n, stand = {}, free = -side }
								seq[#seq + 1] = open
							end
							open.stand[#open.stand + 1] = f.sides[side]
							if #open.stand > 1 then open = nil end
						else
							open = nil
							seq[#seq + 1] = f
						end
					end
				end
				if n == 0 and furnNew == furnNow then break end
				steps = 0
				done = go(start, seq, 1, #seq == 0 and 0 or 2)
				if done then
					local keep = {}
					for _, e in ipairs(out) do if e ~= F and not goes[e] then keep[#keep + 1] = e end end
					for _, e in ipairs(done.new) do keep[#keep + 1] = e end
					out = keep
					for i = 1, n do did[#did + 1] = "+" .. add[i].n .. " " .. add[i].u.id end
					if furnNew ~= furnNow then did[#did + 1] = "furnace " .. furnNew.id end
					break
				end
			end
		end

		-- droppers: better ones in the places of the old, then more of them up the feeding belts
		local spots, per = {}, {}
		for _, e in ipairs(out) do
			if map[e.id].Type == "Dropper" then
				for _, d in ipairs(drop) do if d.id == e.id then
					for _, fit in ipairs({ d.a, d.b }) do
						local q = (e.r - fit.r) % 4
						local x, z = rot(fit.x, 0, q)
						-- the belt it drops on: is there one where this way round says?
						local ax, az = e.x - x, e.z - z
						for _, b in ipairs(out) do
							if map[b.id].Type == "Conveyor" and math.abs(b.x - ax) < b.w / 2 and math.abs(b.z - az) < b.d / 2 then spots[#spots + 1] = { e = e, d = d, q = q, x = ax, z = az, side = fit == d.a and 1 or -1, belt = b } break end
						end
						if #spots > 0 and spots[#spots].e == e then break end
					end
				end end
			end
		end
		local function worth(id)                                     -- what one ore of another dropper would sell for, from the first one's place
			if per[id] ~= nil then return per[id] end
			per[id] = false
			for _, d in ipairs(drop) do if d.id == id then
				for _, s in ipairs(spots) do
					if s.d.a.w == d.a.w and s.d.a.d == d.a.d and s.d.a.gap == d.a.gap then
						local fit = s.side == 1 and d.a or d.b
						local x, z = rot(fit.x, 0, s.q)
						local try = table.clone(l)
						local i = table.find(l, s.e)
						if i then
							try[i] = { id = id, x = s.x + x, z = s.z + z, r = (fit.r + s.q) % 4, w = s.e.w, d = s.e.d }
							local r = follow(build(try), try, i, d.a.drops[1], d.size, d.v, i * 7, 600)
							local v = r.sold == furnaceAt and FX.sell(r.ore, F.id, r.t)
							if v and harmful(id) then for k = 2, #readings do
								local r2 = follow(build(try), try, i, d.a.drops[1], d.size, d.v, i * 7, 600, readings[k])
								if not (r2.sold == furnaceAt and readings[k].sell(r2.ore, F.id, r2.t)) then v = nil break end
							end end
							per[id] = v and { v = v, t = r.t, rate = d.rate } or false
						end
						break
					end
				end
			end end
			return per[id]
		end
		for id, k in pairs(kinds) do per[id] = { v = k.v, t = k.r.t, rate = k.rate } end
		local function share(w) return 10 ^ (w.v - K.v) * (full and 1 / w.t or w.rate) end      -- what one is worth: per second on the base, or per dropper
		local best
		for _, d in ipairs(drop) do
			local c = d.id ~= main and price(d.id, 1) or INF
			if c <= left then
				local w = worth(d.id)
				if w then
					local rel = full and share(w) / share(per[main]) or share(w) / share(per[main])
					if rel > 1.15 and (not best or rel > best.rel) then best = { d = d, w = w, rel = rel, c = c } end
				end
			end
		end
		if best then
			local n = 0
			for _, s in ipairs(spots) do
				local d = best.d
				if s.d.a.w == d.a.w and s.d.a.d == d.a.d and s.d.a.gap == d.a.gap and s.d.id ~= d.id and share(per[s.d.id]) < share(best.w) * 0.87 then
					local c = price(d.id, 1)
					-- each swaps one share of the income for a better one
					if c > left or c * 10 ^ (money - now.income) * math.max(#spots, 1) / (best.rel - 1) > horizon + now.time then break end
					local fit = s.side == 1 and d.a or d.b
					local x, z = rot(fit.x, 0, s.q)
					local i = table.find(out, s.e)
					local e = { id = d.id, x = s.x + x, z = s.z + z, r = (fit.r + s.q) % 4, w = s.e.w, d = s.e.d }
					out[i] = e
					left -= c
					placed[d.id] = (placed[d.id] or 0) + 1
					placed[s.e.id] -= 1
					s.e, s.d = e, d
					n += 1
				end
			end
			if n > 0 then did[#did + 1] = n .. " x dropper " .. best.d.id end
		end
		if not full then
			-- more of the one that pays best, next to the ones there are
			local room = math.floor((X.limit / math.max(now.time, 1) - (now.rate or 0)) / math.max(K.rate, 1e-9))
			local n = 0
			local q = table.clone(spots)
			local at = 1
			while at <= #q and n < math.min(room, 60) do
				local s = q[at]
				at += 1
				local d = s.d
				local w = per[d.id]
				local c = price(d.id, 1)
				if w and c <= left and pays(c, math.log10(1 + share(w) / share(per[main]) * K.rate / math.max(now.rate, K.rate))) <= horizon + now.time * 0.5 then
					for _, dir in ipairs({ -1, 1 }) do
						local dx, dz = rot(0, (s.d.a.d) * dir, s.q)
						local e = { id = d.id, x = s.e.x + dx, z = s.e.z + dz, r = s.e.r, w = s.e.w, d = s.e.d }
						if clear(e) then
							-- a belt under its mouth?
							local ax, az = s.x + dx, s.z + dz
							local under
							for _, b in ipairs(out) do if b.id == s.belt.id and b.r == s.belt.r and math.abs(b.x - ax) < b.w / 2 and math.abs(b.z - az) < b.d / 2 then under = b end end
							local more
							if not under and dir == -1 then
								local bx, bz = rot(0, -P.belt.d, s.q)
								local b = { id = s.belt.id, x = s.belt.x + bx, z = s.belt.z + bz, r = s.belt.r, w = s.belt.w, d = s.belt.d }
								if clear(b) and math.abs(b.x - ax) < b.w / 2 and math.abs(b.z - az) < b.d / 2 then more, under = b, b end
							end
							if under then
								if more then out[#out + 1] = more end
								out[#out + 1] = e
								left -= c
								placed[d.id] = (placed[d.id] or 0) + 1
								n += 1
								q[#q + 1] = { e = e, d = d, q = s.q, x = ax, z = az, side = s.side, belt = under }
								break
							end
						end
					end
				end
			end
			if n > 0 then did[#did + 1] = "+" .. n .. " droppers" end
		end
		if #did == 0 then return nil, now end
		local j = P.glance(out)
		if j.lost > now.lost or j.income < now.income + 0.004 then return nil, now, j, table.concat(did, ", ") end
		return out, now, j, table.concat(did, ", ")
	end
	if X.tools then return P end
	-- The shopper: with money to make the most of (X.purse), what to buy matters as much as how to place it. Everything is
	-- chosen together: upgraders, how many of each in a row, laps, furnace and droppers, against what it all costs on top of
	-- what's owned already. Whole baskets are changed a little at a time and the better ones kept (simulated annealing),
	-- starting from the last basket (X.basket) and from a few built up one item at a time.
	local function shopper(strictly)
		local money = X.budget > -INF and X.budget or -INF
		local plateCells = X.plateX * X.plateZ * (X.fill or 0.6)
		local pool, byId = {}, {}
		for _, u in ipairs(ups) do
			if not u.dup then
				u.price = buyable(u.id) or INF
				u.space = u.f.beam and u.f.d * (u.f.reach + 3) or u.f.d * math.max(u.f.w, 6)
				u.owned = X.owned(u.id)
				pool[#pool + 1] = u
				byId[u.id] = u
			end
		end
		local lots = {}                                           -- droppers: the ones owned, and ones to buy
		for _, d in ipairs(drop) do
			local own, p = X.owned(d.id), buyable(d.id)
			d.space = d.a.d * (d.a.w + (d.a.gap or 0)) + 9 * d.a.d / 3
			d.own, d.price = own, p or INF
		end
		-- furnaces worth having: nothing cheaper is as good
		local shops = {}
		do
			local top = INF
			for _, f in ipairs(furns) do                             -- best first
				local c = X.owned(f.id) > 0 and -INF or buyable(f.id) or INF
				if c <= money and c < top then shops[#shops + 1] = { f = f, cost = c, v = f.v }; top = c end
			end
		end
		if #shops == 0 then return {} end
		local function linear(l) return l == -INF and 0 or 10 ^ (l - money) end      -- money as a share of the budget
		-- the droppers that make most of what's left of the money, the room and the ore limit
		local function staff(D, rides, left, room)
			local top = -INF
			for _, r in ipairs(rides) do top = math.max(top, r.v) end
			if top == -INF then return -INF end
			local best, crewed, made = -INF, nil, 0
			local kinds = #rides
			local offers = {}
			for _, r in ipairs(rides) do
				local d, w = r.d, 10 ^ (r.v - top) * r.d.rate
				local price = linear(d.price)
				if d.own > 0 then offers[#offers + 1] = { r = r, d = d, n = d.own, c = 0, w = w } end
				if d.price < INF and price <= left then offers[#offers + 1] = { r = r, d = d, n = price > 0 and math.floor(math.min(left / price, 400)) or 400, c = price, w = w } end
			end
			for way = 1, 3 + math.min(#offers, 3) do
				-- by what an ore is worth for its time, by slot, by price; or one kind first and then by price
				for _, o in ipairs(offers) do
					o.k = way == 1 and o.w / (o.d.rate * o.r.t) or way == 2 and o.w / o.d.space or o.c == 0 and 1e30 + o.w or o.w / o.c
				end
				if way > 3 then offers[way - 3].k = math.huge end
				table.sort(offers, function(a, b) if a.k ~= b.k then return a.k > b.k end return a.d.v > b.d.v end)
				local cash, space, busy, slotsLeft, total, used, rate = left, room, 0, D.slots, 0, {}, 0
				for _, o in ipairs(offers) do
					local each = o.d.rate * o.r.t
					local n = math.min(o.n, slotsLeft, math.ceil((X.limit - busy) / each - 1e-6), math.floor(space / o.d.space))
					if o.c > 0 then n = math.min(n, math.floor(cash / o.c + 1e-9)) end
					if n > 0 then
						local full = math.min(n * each, X.limit - busy)
						total += o.w * full / each
						rate += full / o.r.t
						busy += full
						cash -= n * o.c
						space -= n * o.d.space
						slotsLeft -= n
						local same
						for _, x in ipairs(used) do if x.d == o.d then same = x end end
						if same then same.n += n else used[#used + 1] = { d = o.d, n = n, t = o.r.t, v = o.r.v } end
					end
				end
				if total > best then best, crewed, made = total, used, rate end
			end
			if best <= 0 then return -INF end
			return top + math.log10(best), crewed, made
		end
		local looks = 0
		local function rides(D, k)
			local out = {}
			local top = cashTop(D)
			for i, d in ipairs(drop) do
				if d.use then
					local v, t = ride0(D, d, FX, top)
					if v and t then out[#out + 1] = { d = d, v = v, t = t } end
				end
			end
			return out
		end
		-- log10 of what a basket earns, with the best furnace and droppers for it
		local function value(D)
			looks += 1
			if looks % 8 == 0 then X.breathe() end
			local spent, room = 0, plateCells - 18 * 36
			for _, l in ipairs({ D.cash, D.loop, D.once }) do for _, u in ipairs(l) do
				local n = (u.row or 1)
				room -= u.space * n
				if n > u.owned then spent += linear(u.price) * (n - u.owned) end
			end end
			if spent > 1 or room <= 0 then return -INF end
			local rs = rides(D)
			if #rs == 0 then return -INF end
			local best, crewed, with, made = -INF, nil, nil, 0
			for _, s in ipairs(shops) do
				local left = 1 - spent - linear(s.cost)
				if left >= 0 then
					local s0, u0, r0 = staff(D, rs, left, room)
					if s0 > -INF and s0 + s.v > best then best, crewed, with, made = s0 + s.v, u0, s.f, r0 end
				end
			end
			-- a hair for tidiness: of two that earn the same, the smaller one
			local t = 0
			if crewed and X.hurry then                                  -- in a run, every second an ore is under way holds up the next step
				for _, u in ipairs(crewed) do t = math.max(t, u.t) end
			end
			if X.goal and crewed then
				local sum, n = 0, 0
				for _, u in ipairs(crewed) do sum += u.t * u.n; n += u.n end
				return aim(best, sum / math.max(n, 1)) - 1e-5 * (#D.loop + #D.once + #D.cash), crewed, with, made
			end
			return best - 1e-5 * (#D.loop + #D.once + #D.cash) - t * (X.hurry or 0), crewed, with, made
		end
		-- does every ore live whichever way the rules are read? That's asked at the end; when none of the finalists passes, the search runs
		-- again with `strictly`, asking about everything it's about to keep. (Always asking finds worse bases.)
		local function safe(D, used)
			if #readings < 2 or not strictly then return true end
			local top = cashTop(D)
			for _, u in ipairs(used or {}) do for k = 2, #readings do if not ride0(D, u.d, readings[k], top) then return false end end end
			return true
		end
		-- which droppers are in the running: what's owned, and the few best that the money reaches
		do
			local n = 0
			for _, d in ipairs(drop) do                               -- most valuable first
				d.use = d.own > 0 and n < 6 or d.price <= money and n < 4
				if d.use then n += 1 end
			end
			local cheap
			for _, d in ipairs(drop) do if d.price <= money and (not cheap or d.price < cheap.price) then cheap = d end end
			if cheap and money < 9 then cheap.use = true end
		end
		local function copyD(D)
			local N = { laps = D.laps, slots = D.slots, play = true, dups = {}, shop = true }
			for _, k in ipairs({ "cash", "loop", "once" }) do N[k] = table.clone(D[k]) end
			return N
		end
		local function with(u, row) local c = table.clone(u) c.row = row return c end
		local function most(u) return u.cash and 24 or math.max(math.min(u.most, 24), 1) end
		local function affordable(u) return u.owned > 0 or u.price <= money end
		local can = {}
		for _, u in ipairs(pool) do if affordable(u) then can[#can + 1] = u end end
		local rng = X.random or Random.new(11)
		local function inside(D, id) for _, l in ipairs({ D.cash, D.loop, D.once }) do for i, u in ipairs(l) do if u.id == id then return l, i end end end return nil end
		local okLoop, okCash = lap ~= nil and #colours >= 2, filter ~= nil and #colours >= 3
		local sweepSpots = 2
		local function spotsIn(n, most)
			local out, seen = {}, {}
			for i = 0, most do
				local p = math.floor(n * i / most + 0.5) + 1
				if not seen[p] then seen[p] = true; out[#out + 1] = p end
			end
			return out
		end
		-- one item at a time, every sensible way of using it (or not at all) against everything else as it stands
		local function ways(D, u)
			local out = {}
			local l0, i0 = inside(D, u.id)
			local N0 = D
			if l0 then
				N0 = copyD(D)
				local l, i = inside(N0, u.id)
				table.remove(l, i)
				out[1] = N0
			end
			local function tryIn(key, at, row)
				if l0 == D[key] and l0[i0].row == row and (at == 99 or at == i0) then return end
				local M = copyD(N0)
				table.insert(M[key], math.clamp(at, 1, #M[key] + 1), with(u, row))
				out[#out + 1] = M
			end
			local was = l0 and l0[i0].row
			if u.cash then
				if okCash then
					if was then for _, row in ipairs({ was - 1, was + 1, was * 2, math.ceil(was / 2) }) do if row >= 1 and row <= 24 and row ~= was then tryIn("cash", i0, row) end end
					else for _, row in ipairs({ 1, 3, 8 }) do tryIn("cash", 99, row) end end
				end
				return out
			end
			local lim, touch = most(u), u.touch or 1
			local at = u.adds and 1 or 99
			local function rows(need) return need <= 1 and { 1 } or need <= 3 and { need, 1 } or { need, math.ceil(need / 2), 1 } end
			if D.laps > 1 then
				for _, row in ipairs(rows(math.max(math.ceil(lim / (D.laps * touch)), 1))) do
					if u.order then for _, p in ipairs(spotsIn(#D.loop, sweepSpots)) do tryIn("loop", p, row) end else tryIn("loop", l0 == D.loop and i0 or at, row) end
				end
			end
			for _, row in ipairs(rows(math.max(math.ceil(lim / touch), 1))) do
				if row <= 16 then
					if u.order then for _, p in ipairs(spotsIn(#D.once, sweepSpots)) do tryIn("once", p, row) end else tryIn("once", l0 == D.once and i0 or at, row) end
				end
			end
			return out
		end
		local function sweep(D, rounds, few)
			local cur = value(D)
			sweepSpots = few or 2
			for round = 1, rounds do
				local from = cur
				for _, u in ipairs(can) do
					local pick
					for _, N in ipairs(ways(D, u)) do
						local s, used = value(N)
						if s > cur + 1e-4 and safe(N, used) then cur, pick = s, N end
					end
					if pick then D = pick end
				end
				-- laps, with the rows to match
				if okLoop then
					for _, k in ipairs({ D.laps - 1, D.laps + 1, D.laps - 2, D.laps + 2, D.laps * 2, math.ceil(D.laps / 2) }) do
						if k >= 1 and k <= 24 and k ~= D.laps then
							local N = copyD(D)
							N.laps = k
							if k == 1 then for _, u in ipairs(N.loop) do table.insert(N.once, with(u, math.min(u.row * D.laps, most(u)))) end N.loop = {}
							else for i, u in ipairs(N.loop) do N.loop[i] = with(u, math.max(math.ceil(most(u) / (k * (u.touch or 1)) - 0.34), 1)) end end
							local s, used = value(N)
							if s > cur + 1e-4 and safe(N, used) then D, cur = N, s end
						end
					end
				end
				if cur - from < 0.02 then break end
			end
			return D, cur
		end
		local LIMIT = X.slots or 200
		local starts = {}
		if X.basket then
			local D = { laps = X.basket.laps, slots = LIMIT, cash = {}, loop = {}, once = {}, dups = {}, play = true, shop = true }
			for _, k in ipairs({ "cash", "loop", "once" }) do for _, e in ipairs(X.basket[k]) do if byId[e.id] then table.insert(D[k], with(byId[e.id], e.row)) end end end
			if D.laps > 1 and not okLoop then D.laps = 1 for _, u in ipairs(D.loop) do table.insert(D.once, u) end D.loop = {} end
			local s, used = value(D)
			if s > -INF and safe(D, used) then starts[1] = sweep(D, 2, 2) end
		end
		if #starts == 0 or X.fresh then
			for _, k in ipairs(okLoop and { 1, 2, 4, 8, 16 } or { 1 }) do
				starts[#starts + 1] = sweep({ laps = k, slots = LIMIT, cash = {}, loop = {}, once = {}, dups = {}, play = true, shop = true }, 1, 1)
			end
		end
		local out = {}
		local tries = X.shuffle or 400
		local function anneal(D, n, hot)
			local cur = value(D)
			local top, bestD = cur, D
			local heat = hot
			local cool = (0.003 / hot) ^ (1 / math.max(n, 1))
			for _ = 1, n do
				heat *= cool
				local N, did = copyD(D), false
				local lists = { N.loop, N.once, N.cash }
				local key = N.laps > 1 and rng:NextInteger(1, 2) == 1 and 1 or 2
				if #N.cash > 0 and rng:NextNumber() < 0.15 then key = 3 end
				local a = lists[key]
				local k = rng:NextNumber()
				if k < 0.30 then                                          -- something that isn't in
					local u = can[rng:NextInteger(1, #can)]
					if u and not inside(N, u.id) then
						if u.cash then if okCash then table.insert(N.cash, with(u, ({ 1, 2, 4, 8, 12 })[rng:NextInteger(1, 5)])) did = true end
						else
							local l = key == 1 and N.loop or N.once
							local need = math.max(math.ceil(most(u) / ((l == N.loop and N.laps or 1) * (u.touch or 1))), 1)
							local c = with(u, rng:NextNumber() < 0.6 and need or rng:NextInteger(1, need))
							if rng:NextNumber() < 0.35 and #l > 0 then l[rng:NextInteger(1, #l)] = c else table.insert(l, rng:NextInteger(1, #l + 1), c) end
							did = true
						end
					end
				elseif k < 0.45 then if #a > 0 then table.remove(a, rng:NextInteger(1, #a)) did = true end
				elseif k < 0.65 then                                      -- more or fewer of one in a row
					if #a > 0 then
						local i = rng:NextInteger(1, #a)
						local u = a[i]
						local row = math.clamp(rng:NextNumber() < 0.3 and (rng:NextInteger(0, 1) == 1 and u.row * 2 or math.ceil(u.row / 2)) or u.row + rng:NextInteger(0, 1) * 2 - 1, 1, most(u))
						if row ~= u.row then a[i] = with(u, row) did = true end
					end
				elseif k < 0.75 then                                      -- laps, with the rows to match
					if okLoop then
						local was = N.laps
						local now = math.clamp(rng:NextNumber() < 0.4 and (rng:NextInteger(0, 1) == 1 and was * 2 or math.ceil(was / 2)) or was + rng:NextInteger(0, 1) * 2 - 1, 1, 24)
						if now ~= was then
							N.laps = now did = true
							if now == 1 then for _, u in ipairs(N.loop) do table.insert(N.once, with(u, math.min(u.row * was, most(u)))) end N.loop = {}
							elseif rng:NextNumber() < 0.7 then for i, u in ipairs(N.loop) do N.loop[i] = with(u, math.max(math.ceil(most(u) / (now * (u.touch or 1))), 1)) end end
						end
					end
				elseif k < 0.88 then                                      -- somewhere else
					if #a > 0 and key ~= 3 then
						local u = table.remove(a, rng:NextInteger(1, #a))
						local b = N.laps > 1 and rng:NextInteger(1, 2) == 1 and N.loop or N.once
						if b ~= a then u = with(u, math.max(math.ceil(most(u) / ((b == N.loop and N.laps or 1) * (u.touch or 1))), 1)) end
						table.insert(b, rng:NextInteger(1, #b + 1), u)
						did = true
					end
				elseif #a > 1 then local i, j = rng:NextInteger(1, #a), rng:NextInteger(1, #a) if i ~= j then a[i], a[j] = a[j], a[i] did = true end end
				if did then
					local s, used = value(N)
					if s > -INF and (s >= cur or rng:NextNumber() < math.exp((s - cur) / heat)) and safe(N, used) then
						D, cur = N, s
						if s > top + 1e-9 then top, bestD = s, N end
					end
				end
			end
			return bestD, top
		end
		local ranked = {}
		for _, D in ipairs(starts) do local s = value(D) if s > -INF then ranked[#ranked + 1] = { D = D, s = s } end end
		if #can > 0 then
			table.sort(ranked, function(a, b) return a.s > b.s end)
			for i = #ranked, 3, -1 do ranked[i] = nil end
			for _, r in ipairs(ranked) do r.D, r.s = sweep(r.D, 2, 2) end
			table.sort(ranked, function(a, b) return a.s > b.s end)
			local r = ranked[1]
			if r and tries > 0 then
				local D, s = anneal(r.D, tries, 0.08)
				D, s = sweep(D, 2, 4)
				if s > r.s then table.insert(ranked, 1, { D = D, s = s }) end
			end
		end
		P.looks = looks
		for i, r in ipairs(ranked) do
			if i <= 3 then
				local D = r.D
				if #D.loop == 0 then D.laps = 1 end
				local s, used, f, made = value(D)
				-- the other ways of reading the rules must all leave the ores alive
				local fine = s > -INF
				if fine then
					for _, u in ipairs(used) do for k = 2, #readings do if fine and not ride0(D, u.d, readings[k], cashTop(D)) then fine = false end end end
				end
				if fine then
					local n = 0
					for _, u in ipairs(used) do n += u.n end
					D.feeds = math.clamp(math.ceil(n / 18), 1, 9)
					D.furn, D.value = f, value
					-- it didn't fit: the same again with less room to use, instead of dropping whatever's in the way
					D.refit = function(E1)
						plateCells *= 0.93
						local N, s1 = sweep(E1, 2, 1)
						if s1 == -INF then return nil end
						local s2, used2, f2 = value(N)
						N.furn, N.value, N.refit = f2, value, E1.refit
						return N, s2, used2, f2
					end
					local t = 0
					for _, u in ipairs(used) do t = math.max(t, u.t) end
					if X.worth and not X.worth(s + t * (X.hurry or 0), t) then P.good = true continue end
					out[#out + 1] = { s = s, D = D, used = used, furn = f }
				end
			end
		end
		return out
	end
	local slots = math.max(math.floor((X.plateZ - 12) / 6) * 2, 2)
	local ideas = {}
	if X.start and X.start.late and not X.purse and #glitchy > 0 then
		for _, d in ipairs(glitchy) do drop[#drop + 1] = d end
		table.sort(drop, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.rate > b.rate end)
		glitchy = {}
	end
	local function begin()
		local by, D = {}, { laps = X.start.laps, slots = slots, play = true }
		for _, l in ipairs({ ups, dups }) do for _, u in ipairs(l) do by[u.id] = u end end
		for _, name in ipairs({ "cash", "loop", "once", "dups" }) do
			D[name] = {}
			for _, e in ipairs(X.start[name]) do
				local u = by[e[1]]
				if u then
					u = table.clone(u)
					u.row = e[2]
					table.insert(D[name], u)
				end
			end
		end
		if #D.loop == 0 then D.laps = 1 end
		local I = { s = -INF, D = D, used = {}, furn = furn, tight = true }
		for _, f in ipairs(furns) do if f.id == X.start.furn then I.furn = f end end
		local was = furn
		furn = I.furn
		I.s, I.used = playSum(D)
		furn = was
		return I
	end
	local begun = X.start and not X.purse and begin() or nil
	if begun and begun.s > -INF and #begun.used > 0 then
		local I = begin()
		I.tight = nil
		ideas[1] = I
	elseif X.purse then ideas = shopper() if #ideas == 0 and not P.good then ideas = shopper(true) end if X.paper then X.paper(ideas) end else
	for _, useCash in ipairs(#cashUps > 0 and #colours >= 2 and filter and { false, true } or { false }) do
		for _, k in ipairs({ 1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 30, 45, 60 }) do
			local any = k == 1
			for _, l in ipairs({ mults, special }) do for _, u in ipairs(l) do if u.most >= k then any = true end end end
			if any and (k == 1 or (lap and #colours >= (useCash and 3 or 2))) then
				local D = { laps = k, loop = {}, once = {}, cash = {}, dups = table.clone(dups), slots = slots }
				for _, u in ipairs(mults) do
					local c = table.clone(u)
					if k > 1 and u.most > 1 then table.insert(D.loop, c)
					else c.row = k == 1 and math.max(math.min(u.most, available(u.id), 12), 1) or 1; table.insert(D.once, c) end
				end
				if useCash then for i = 1, math.min(#cashUps, 4) do table.insert(D.cash, cashUps[i]) end end
				local s, used = improve(D)
				if k > 1 and #D.loop == 0 and #special > 0 then D.laps = k end   -- a loop may still pay for the special ones
				if #used > 0 and s > -INF and (not useCash or #D.cash > 0) then ideas[#ideas + 1] = { s = s, D = D, used = used } end
			end
		end
	end
	end
	if #ideas == 0 then P.why = P.good and "what's standing is as good as it gets for this money" or "nothing here earns anything yet" return P end
	if not X.purse then
	-- adders first, so everything after multiplies them; then wide ones together
	local function tidy(list)
		table.sort(list, function(a, b)
			local x, y = a.adds and true or false, b.adds and true or false
			if x ~= y then return x end
			if (a.f.high and 1 or 0) ~= (b.f.high and 1 or 0) then return a.f.high == true end
			if a.f.w ~= b.f.w then return a.f.w > b.f.w end
			return tonumber(a.id) < tonumber(b.id)
		end)
	end
	for _, I in ipairs(ideas) do tidy(I.D.loop); tidy(I.D.once) end
	table.sort(ideas, function(a, b) return a.s > b.s end)

	-- effects: try each item that depends on its place in different places, with a cure beside it when it would kill -----
	local function spots(n, most)
		local out, seen = {}, {}
		for i = 0, most do
			local p = math.floor(n * i / most + 0.5) + 1
			if not seen[p] then seen[p] = true; out[#out + 1] = p end
		end
		return out
	end
	local function season(I)
		local D = I.D
		D.play = true
		local best = playSum(D)
		local budget = played + 2600
		local cures = {}
		for _, u in ipairs(special) do if u.cure then cures[#cures + 1] = u end end
		local function lists() return D.laps > 1 and { D.loop, D.once } or { D.once } end
		local inUse = {}
		local function try(u, most)                                -- the best place for one item
			local at, list, top
			for _, l in ipairs(lists()) do for _, p in ipairs(spots(#l, most)) do
				if played > budget then return top, list, at end
				table.insert(l, p, u)
				local s = playSum(D)
				table.remove(l, p)
				if s > -INF and (not top or s > top) then top, list, at = s, l, p end
			end end
			return top, list, at
		end
		local later = {}
		for round = 1, 2 do
			for _, u0 in ipairs(round == 1 and special or later) do
				if played > budget then break end
				if not inUse[u0.id] then
					local u = table.clone(u0)
					u.row = 1
					local top, list, at = try(u, 9)
					if top and top > best + TINY then
						table.insert(list, at, u)
						best, inUse[u.id] = top, true
					elseif u.harm then
						-- it kills the ore or costs more than it gives: with one of the cures, before or after it?
						local gain, plan = best + TINY, nil
						for _, c0 in ipairs(cures) do
							if not inUse[c0.id] and c0.id ~= u.id and played < budget then
								local c = table.clone(c0)
								c.row = 1
								for _, l in ipairs(lists()) do for _, p in ipairs(spots(#l, 4)) do
									for _, gap in ipairs({ 0, 1, 2, 4, 8 }) do
										if p + gap <= #l + 1 and played < budget then
											for _, first in ipairs(gap == 0 and { true, false } or { false }) do
												-- first: the cure goes in front (immunity, shield); otherwise `gap` items after
												table.insert(l, p, first and c or u)
												table.insert(l, p + 1 + gap, first and u or c)
												local s = playSum(D)
												table.remove(l, p + 1 + gap)
												table.remove(l, p)
												if s > gain then gain, plan = s, { l, p, gap, first, c } end
											end
										end
									end
								end end
							end
						end
						if plan then
							table.insert(plan[1], plan[2], plan[4] and plan[5] or u)
							table.insert(plan[1], plan[2] + 1 + plan[3], plan[4] and u or plan[5])
							best, inUse[u.id], inUse[plan[5].id] = gain, true, true
						end
					elseif round == 1 then later[#later + 1] = u0 end       -- maybe once the others are in
				end
			end
		end
		-- pairs that only pay together: one puts an effect on, the other answers to it (with a cure after, if it kills)
		for _, a0 in ipairs(special) do
			local gives
			for _, b0 in ipairs(special) do
				if a0 ~= b0 and not (inUse[a0.id] and inUse[b0.id]) and played < budget + 800 then
					gives = gives or FX.gives(a0.id)
					local match = false
					for name in pairs(FX.wants(b0.id)) do if gives[name] then match = true end end
					if match then
						local a, b = table.clone(a0), table.clone(b0)
						a.row, b.row = 1, 1
						-- whichever is in already comes out while the two are tried together
						local back = {}
						for _, l in ipairs(lists()) do for i = #l, 1, -1 do if l[i].id == a.id or l[i].id == b.id then table.insert(back, 1, { l, i, table.remove(l, i) }) end end end
						local gain, plan = best + TINY, nil
						for _, l in ipairs(lists()) do for _, p in ipairs(spots(#l, 6)) do for _, gap in ipairs({ 0, 1, 3 }) do
							if p + gap <= #l + 1 and played < budget + 1500 then
								for _, first in ipairs({ a, b }) do
									local second = first == a and b or a
									table.insert(l, p, first)
									table.insert(l, p + 1 + gap, second)
									local s = playSum(D)
									if s > gain then gain, plan = s, { l, p, gap, first, second } end
									if a.harm and s == -INF then
										for n = 1, math.min(#cures, 4) do
											local c0 = cures[n]
											if not inUse[c0.id] and c0.id ~= a.id and c0.id ~= b.id then
												local c = table.clone(c0)
												c.row = 1
												table.insert(l, p + 2 + gap, c)
												local s3 = playSum(D)
												table.remove(l, p + 2 + gap)
												if s3 > gain then gain, plan = s3, { l, p, gap, first, second, c } end
											end
										end
									end
									table.remove(l, p + 1 + gap)
									table.remove(l, p)
								end
							end
						end end end
						if plan then
							table.insert(plan[1], plan[2], plan[4])
							table.insert(plan[1], plan[2] + 1 + plan[3], plan[5])
							if plan[6] then table.insert(plan[1], plan[2] + 2 + plan[3], plan[6]); inUse[plan[6].id] = true end
							best, inUse[a.id], inUse[b.id] = gain, true, true
						else for _, x in ipairs(back) do table.insert(x[1], x[2], x[3]) end end
					end
				end
			end
		end
		-- and once more round: does anything do better elsewhere, or not at all?
		for _, l in ipairs(lists()) do
			local i = 1
			while i <= #l and played < budget + 600 do
				local u = l[i]
				if u.order then
					table.remove(l, i)
					local without = playSum(D)
					local top, list, at = try(u, 7)
					if without >= best - TINY and (not top or top <= without + TINY) then best, inUse[u.id] = without, nil
					elseif top and top > best + TINY then table.insert(list, at, u); best = top; if list == l and at <= i then i += 1 end
					else table.insert(l, i, u); i += 1 end
				else i += 1 end
			end
		end
		if D.laps > 1 and #D.loop == 0 then D.laps = 1 end
		I.s, I.used = playSum(D)
		-- the others may not be worth their time any more
		for _, l in ipairs(lists()) do
			for i = #l, 1, -1 do
				local u = table.remove(l, i)
				local s, used = playSum(D)
				if #l > 0 and s >= I.s - TINY then I.s, I.used = s, used else table.insert(l, i, u) end
				if played > budget + 1500 then break end
			end
		end
	end
	-- Effects that set each other up, wait for each other or undo each other only pay in the right order, and placing them one
	-- at a time misses most of those combinations. So whole orders are shuffled about: move, swap, add, leave out, more or
	-- fewer laps. Worse ones are kept now and then, less and less, so it can get past a poor start (simulated annealing).
	local pool = {}
	for _, l in ipairs({ special, mults }) do for _, u in ipairs(l) do pool[#pool + 1] = u end end
	local function shuffle(I, tries, rng, hot)
		local D = I.D
		D.play = true
		probing = true
		local cur = playSum(D)
		local top, bestD = cur, D
		local heat = hot or 0.35
		local cool = (0.004 / heat) ^ (1 / tries)
		for n = 1, tries do
			heat *= cool
			local N = table.clone(D)
			N.loop, N.once = table.clone(D.loop), table.clone(D.once)
			local two = N.laps > 1
			local a = two and rng:NextInteger(1, 2) == 1 and N.loop or N.once
			local b = two and rng:NextInteger(1, 2) == 1 and N.loop or N.once
			local k, did = rng:NextNumber(), false
			if k < 0.22 and #a > 0 then                              -- somewhere else entirely
				local u = table.remove(a, rng:NextInteger(1, #a))
				table.insert(b, rng:NextInteger(1, #b + 1), u)
				did = true
			elseif k < 0.45 and #a > 1 then                          -- a little earlier or later
				local i = rng:NextInteger(1, #a)
				local u = table.remove(a, i)
				table.insert(a, math.clamp(i + rng:NextInteger(-3, 3), 1, #a + 1), u)
				did = true
			elseif k < 0.62 and #a > 0 and #b > 0 then               -- two change places
				local i, j = rng:NextInteger(1, #a), rng:NextInteger(1, #b)
				a[i], b[j] = b[j], a[i]
				did = a ~= b or i ~= j
			elseif k < 0.86 and #pool > 0 then                       -- one that isn't in, alone or in place of another
				local u = pool[rng:NextInteger(1, #pool)]
				local inside = false
				for _, l in ipairs({ N.loop, N.once }) do for _, x in ipairs(l) do if x.id == u.id then inside = true break end end end
				if not inside then
					local c = table.clone(u)
					c.row = 1
					if k > 0.78 and #b > 0 then b[rng:NextInteger(1, #b)] = c else table.insert(b, rng:NextInteger(1, #b + 1), c) end
					did = true
				end
			elseif k < 0.95 and #a > 0 then table.remove(a, rng:NextInteger(1, #a)); did = true
			elseif two then N.laps = math.max(N.laps + (rng:NextInteger(0, 1) * 2 - 1) * rng:NextInteger(1, 2), 2); did = true end
			if did and (not roomCap or roomOf(N) <= roomCap) then
				local s, ask = playSum(N)
				if s > -INF and (s >= cur or rng:NextNumber() < math.exp((s - cur) / heat)) and (not ask or ask()) then
					D, cur = N, s
					if s > top + 1e-9 then top, bestD = s, N end
				end
			end
		end
		probing = false
		if #bestD.loop == 0 then bestD.laps = 1 end
		local s, used = playSum(bestD)
		if s > I.s or s > -INF and I.s == -INF then I.D, I.s, I.used = bestD, s, used end
	end
	reshuffle = function(I, by, tries, hot, seed)
		slack = by
		I.s = playSum(I.D)
		shuffle(I, tries or 1200, X.random or Random.new(seed or 5), hot or 0.2)
		local s = playSum(I.D)
		slack = 1
		return s > -INF
	end
	if #special > 0 then
		local keep = {}
		for i = 1, math.min(#ideas, 4) do season(ideas[i]); keep[i] = ideas[i] end
		local rng = X.random or Random.new(11)
		local tries, plainOnes = X.shuffle or 3000, nil
		if tries > 0 and #special > 1 then
			-- a short go at every number of laps, a long one at the best few
			for i = 5, math.min(#ideas, 14) do ideas[i].D.play = true; keep[i] = ideas[i] end
			-- the plain arrangements stay in the race: what's best on paper doesn't always lay out best
			local plain = {}
			for i = 1, math.min(#ideas, 4) do
				local D = table.clone(ideas[i].D)
				D.loop, D.once = table.clone(D.loop), table.clone(D.once)
				plain[i] = { s = ideas[i].s, D = D, used = ideas[i].used, plain = true }
			end
			table.sort(plain, function(a, b) return a.s > b.s end)
			plainOnes = plain
			for _, I in ipairs(keep) do if cost(I.D, I.used) <= X.budget + 1e-9 then shuffle(I, math.floor(tries * 0.15), rng) end end
			table.sort(keep, function(a, b) return a.s > b.s end)
			for i = 1, math.min(#keep, 2) do
				local I, best = keep[i], nil
				for _ = 1, 5 do
					local J = { D = I.D, s = I.s, used = I.used }
					shuffle(J, math.floor(tries / 5), rng, 0.3)
					if not best or J.s > best.s then best = J end
				end
				I.D, I.s, I.used = best.D, best.s, best.used
			end
		end
		for i = 1, math.min(plainOnes and #plainOnes or 0, 2) do keep[#keep + 1] = plainOnes[i] end
		-- nothing it can't pay for
		for i = #keep, 1, -1 do if cost(keep[i].D, keep[i].used) > X.budget + 1e-9 and cost(keep[i].D, keep[i].used) > -INF then
			keep[i].s, keep[i].used = improve(keep[i].D)
		end end
		ideas = keep
		table.sort(ideas, function(a, b) return a.s > b.s end)
	else for _, I in ipairs(ideas) do if #I.D.loop == 0 then I.D.laps = 1 end end end
	end
	if not X.purse then
		for _, I in ipairs(ideas) do I.furn = I.furn or furn end
		-- furnaces that answer to effects or tags: one with a lower price on it can sell for more
		local base, others = furn, {}
		for _, f in ipairs(furns) do
			if f ~= base and (f.order or base.order) and #others < 3 then
				local most = f.v
				for _, e in ipairs(FX.effectsOf(f.id)) do
					local m = tonumber(e[2][1])
					if string.find(e[1], "Reaction") and m and m > 1 then most += math.log10(m)
					elseif string.find(e[1], "Reactions") then for _, r in pairs(e[2]) do if type(r) == "table" and tonumber(r[1]) and r[1] > 1 then most += math.log10(r[1]) end end end
				end
				if most > base.v + 0.005 or base.order then others[#others + 1] = f end
			end
		end
		for _, f in ipairs(others) do
			furn = f
			for i = 1, math.min(#ideas, 2) do
				local from = ideas[i]
				if from.furn == base then
					local D = table.clone(from.D)
					D.loop, D.once, D.play = table.clone(D.loop), table.clone(D.once), true
					local I = { D = D, furn = f, used = from.used, s = -INF }
					I.s, I.used = playSum(D)
					if #special > 1 and (X.shuffle or 3000) > 0 and I.s > -INF then reshuffle(I, 1, math.floor((X.shuffle or 3000) * 0.4), 0.25) I.s, I.used = playSum(I.D) end
					if I.s > -INF and I.s > from.s + 0.002 and cost(I.D, I.used) <= X.budget + 1e-9 then ideas[#ideas + 1] = I end
				end
			end
		end
		furn = base
		table.sort(ideas, function(a, b) return a.s > b.s end)
	end
	if begun then
		local base = furn
		furn = begun.furn
		if #special > 0 and (X.shuffle or 3000) > 0 then reshuffle(begun, 1, X.shuffle or 3000, 0.08) end
		begun.s, begun.used = playSum(begun.D)
		furn = base
		if begun.s > -INF and #begun.used > 0 and cost(begun.D, begun.used) <= X.budget + 1e-9 then table.insert(ideas, 1, begun) end
		-- and just as it was: whatever comes of the rest, this look can't end up with less
		local same = begin()
		if same.s > -INF and #same.used > 0 then table.insert(ideas, 1, same) end
	end
	local best = ideas[1]
	if best.furn then furn = best.furn end
	if #best.used == 0 or best.s == -INF then P.why = "nothing here earns anything yet" return P end
	P.ideal, P.played = best.s, played
	if X.enough and best.s < X.enough then P.why = "nothing much better" return P end

	-- laying it out ------------------------------------------------------------------------------------------------
	local fullLen, halfX, halfZ = math.floor(X.plateZ / 6) * 6, math.floor(X.plateX / 6) * 3, math.floor(X.plateZ / 6) * 3
	local guided = {}
	local lift = risers[1]
	local care = 0                                              -- about items that push ores aside: 0 none, 1 narrow items before them, 2 nothing narrow after them either
	-- A block is one run of items in lanes side by side: up, round two corners, down, round, up... `seq` is the run:
	-- { f = fit, state, role, exit = colour whose sender stands beside it }.
	local hopping = #hops > 0
	local joins = true                                          -- neighbours kept apart where they need it; given up before items are
	local function lanesOf(seq, maxLen, colour, foldFirst)
		local blocks, lanes = {}, nil
		local function lane(from, way) lanes[#lanes + 1] = { from = from, way = way, z = from, list = {}, lo = -3, hi = 3 } return lanes[#lanes] end
		local function block() lanes = {} blocks[#blocks + 1] = lanes return lane(0, 1) end
		local l = block()
		local off = false                                          -- past a corner: ores run off the middle
		local function catches(e)
			if centre and guided[e.f.id] and e.role == 'upgrade' and not e.steady then return false end
			return not off or wide(e.f, e.role == "furnace" or e.role == "loop" or e.role == "feed" or e.role == "link")
		end
		local function room(d) return l.way == 1 and l.z + d <= maxLen or l.way == -1 and l.z - d >= 0 end
		local function put(e)
			local f = e.f
			local at = (l.z - l.from) * l.way + f.d / 2
			l.list[#l.list + 1] = { e = e, f = f, at = at }
			l.z += f.d * l.way
			local lo, hi = f.x - f.w / 2, f.x + f.w / 2
			for _, s in ipairs(f.stand or {}) do lo, hi = math.min(lo, s.x - s.w / 2), math.max(hi, s.x + s.w / 2) end
			if e.exit then
				local one = build({ { id = f.id, x = 0, z = 0, r = f.r } }).Items[1]
				if not one.TeleX then return false end
				local side = one.TeleX > 0 and 1 or -1
				local s = e.exit.send
				e.ex = f.x + side * (f.w / 2 + s.w / 2)
				lo, hi = math.min(lo, e.ex - s.w / 2), math.max(hi, e.ex + s.w / 2)
			end
			if care >= 2 and f.shove and not (e.role == "link" or e.role == "loop" or e.role == "exit" or e.role == "furnace" or e.role == "feed") then off = true end
			if l.way == -1 then lo, hi = -hi, -lo end
			l.lo, l.hi = math.min(l.lo, lo), math.max(l.hi, hi)
			return true
		end
		-- what has to lie between the last piece of this lane and `e`: a centring belt, room to land, the ramp up to it
		local function lead(e)
			local before = l.list[#l.list] and l.list[#l.list].e
			local pre, d = {}, 0
			if not catches(e) then
				if not centre then return nil end
				pre[1] = centre
			elseif joins and before and (before.role == "upgrade" or before.role == "carry") and (e.role == "upgrade" or e.role == "carry") then
				for k, g in ipairs(join(before.f, e.f) or centre and { centre } or {}) do pre[k] = g end
			elseif before and (before.role == "upgrade" or before.role == "carry") and (e.role == "laps" or e.role == "filter") then
				for k, g in ipairs(clicks(before.f, e.f) or { P.belt, P.belt }) do pre[k] = g end
			end
			local level = #pre == 0 and before and before.f.high and before.f.riser
			if e.f.high and level ~= e.f.riser then pre[#pre + 1] = e.f.riser end
			for _, g in ipairs(pre) do d += g.d end
			return pre, d
		end
		for i, e in ipairs(seq) do
			if e.hop then                                            -- through a teleporter that upgrades: the line goes on elsewhere
				local c = e.hop
				if off and not wide(c.send, true) then
					if not centre or not room(centre.d) then return nil end
					put({ f = centre, role = "belt" })
					off = false
				end
				if not room(c.send.d) then return nil end
				put({ f = c.send, role = "link" })
				l = block()
				off = false
				put({ f = c.recv, role = "link" })
				continue
			end
			local after = i < #seq and 6 or 0
			local pre, d = lead(e)
			if not pre or not room(d + e.f.d + after) then
				local fold = (centre or catches(e)) and corner[l.way] and #l.list > 0 and (l.way == 1 and l.z + 6 <= maxLen or l.way == -1 and l.z - 6 >= 0)
				local c = not (fold and foldFirst) and colour() or nil
				if fold and not c then
					l = lane(l.z, -l.way)
					off = true
				else
					if not c or not room(c.send.d) or off and not wide(c.send, true) then return nil end
					off = false
					put({ f = c.send, role = "link" })
					l = block()
					put({ f = c.recv, role = "link" })
				end
				pre, d = lead(e)
				if not pre or not room(d + e.f.d + after) then return nil end
			end
			for _, g in ipairs(pre) do
				put({ f = g, role = g.lifts and "riser" or "belt" })
				if g == centre then off = false end
			end
			if not put(e) then return nil end
		end
		return blocks
	end
	-- a block's items around its own corner: { list, w, len }
	local function settle(lanes)
		local out, keep, axis, b = {}, {}, 0, P.belt                -- keep: room that has to stay free, so ores touch nothing beside them
		local lo, hi, top, bottom = INF, -INF, -INF, INF
		local function add(id, x, z, r, w, d, e)
			if r % 2 ~= 0 and e and e.turned then w, d = d, w end
			out[#out + 1] = { id = id, x = x, z = z, r = r % 4, w = w, d = d, state = e and e.state, role = e and e.role or "belt", drops = e and e.drops, size = e and e.size, v = e and e.v, rate = e and e.rate }
			lo, hi, bottom, top = math.min(lo, x - w / 2), math.max(hi, x + w / 2), math.min(bottom, z - d / 2), math.max(top, z + d / 2)
		end
		for i, l in ipairs(lanes) do
			if i > 1 then
				local before = lanes[i - 1]
				local gap = math.max(math.ceil((before.hi - l.lo) / 3 - 1e-6) * 3, 6)
				while (gap - 6) % b.d ~= 0 do gap += 3 end
				-- two corners and the belts between them
				local c, way = corner[before.way], before.way
				local zc = before.z + 3 * way
				add(c.id, axis, zc, c.r + (way == -1 and 2 or 0), 6, 6, { role = "corner" })
				for x = axis + 3 + b.d / 2, axis + gap - 3 - b.d / 2 + 0.01, b.d do add(b.id, x, zc - b.x, b.r + 1, b.d, b.w) end
				axis += gap
				add(c.id, axis, zc, c.r + 1, 6, 6, { role = "corner" })
			end
			for _, p in ipairs(l.list) do
				local f, e = p.f, p.e
				if f.stand then
					local turn = l.way == -1 and 2 or 0
					for i = 1, f.n do add(f.id, axis + f.x * l.way, l.from + (p.at - f.d / 2 + (i - 0.5) * f.each) * l.way, f.r + turn, f.w, f.each, e) end
					for _, s in ipairs(f.stand) do add(s.id, axis + s.x * l.way, l.from + (p.at - f.d / 2 + s.z) * l.way, s.r + turn, s.w, s.d, { role = "upgrade" }) end
				else add(f.id, axis + f.x * l.way, l.from + p.at * l.way, f.r + (l.way == -1 and 2 or 0), f.w, f.d, e) end
				if f.w < 6 then keep[#keep + 1] = { x = axis, z = l.from + p.at * l.way, w = 6, d = f.d } end
				if e.exit then
					local s = e.exit.send
					add(s.id, axis + e.ex * l.way, l.from + (p.at + snapTo(0, s.d) - snapTo(0, f.d)) * l.way, s.r, s.w, s.d, { role = "exit" })
				end
				for _, side in ipairs(e.beside or {}) do add(side.f.id, axis + side.f.x, l.from + side.z, side.f.r, side.f.w, side.f.d, side) end
			end
		end
		return { list = out, keep = keep, lo = math.floor(lo / 3 + 1e-6) * 3, hi = math.ceil(hi / 3 - 1e-6) * 3, bottom = math.floor(bottom / 3 + 1e-6) * 3, len = math.ceil((top - math.floor(bottom / 3 + 1e-6) * 3) / 3 - 1e-6) * 3 }
	end
	-- Fits the blocks into each other: every block is the cells its items cover, turned any way, put wherever the
	-- rectangle round everything grows least.
	-- Returns a function that makes the list, and the area; nil when it can't be done in less than `cap` cells.
	local function pack(blocks, mix, cap, done)
		local maxX, maxZ = halfX * 2 / 3, halfZ * 2 / 3
		cap = cap or INF
		local total = 0
		for _, k in ipairs(blocks) do
			if not k.at then
				-- its cells, the ones on the edge first: that's where two pieces clash
				local lx, lz, hx, hz = INF, INF, -INF, -INF
				for _, l in ipairs({ k.list, k.keep }) do for _, e in ipairs(l) do
					lx, lz, hx, hz = math.min(lx, e.x - e.w / 2), math.min(lz, e.z - e.d / 2), math.max(hx, e.x + e.w / 2), math.max(hz, e.z + e.d / 2)
				end end
				local cover, edge, rest = {}, {}, {}
				for _, l in ipairs({ k.list, k.keep }) do for _, e in ipairs(l) do
					local x, z = e.x - lx, e.z - lz
					local z0, z1 = math.floor((z - e.d / 2) / 3 + 0.01), math.ceil((z + e.d / 2) / 3 - 0.01) - 1
					for i = math.floor((x - e.w / 2) / 3 + 0.01), math.ceil((x + e.w / 2) / 3 - 0.01) - 1 do for j = z0, z1 do cover[i * 64 + j] = true end end
				end end
				for c in pairs(cover) do
					if c % 64 > 0 and cover[c - 1] and cover[c + 1] and cover[c - 64] and cover[c + 64] then rest[#rest + 1] = c else edge[#edge + 1] = c end
				end
				table.move(rest, 1, #rest, #edge + 1, edge)
				k.W, k.D, k.lx, k.lz, k.hx, k.hz = math.ceil((hx - lx) / 3 - 0.01), math.ceil((hz - lz) / 3 - 0.01), lx, lz, hx, hz
				k.at, k.js = { [0] = edge }, {}
			end
			total += #k.at[0]
		end
		if total >= cap then return nil end
		local order, rank = table.clone(blocks), {}
		for i, k in ipairs(blocks) do rank[k] = (k.hi - k.lo) * k.len * (mix and mix[(i - 1) % #mix + 1] or 1) end
		table.sort(order, function(a, b) return rank[a] > rank[b] end)
		if done then                                                -- the same pieces in the same order were tried before
			local key = {}
			for i, k in ipairs(order) do
				if not k.no then done.n = (done.n or 0) + 1; k.no = done.n end
				key[i] = k.no
			end
			key = table.concat(key, ",")
			if done[key] then return nil end
			done[key] = true
		end
		local taken, boxW, boxD, put = {}, 0, 0, {}
		for n, k in ipairs(order) do
			local best, bq, bx, bz, score
			for q = 0, n == 1 and 1 or 3 do
				local tW, tD = k.W, k.D
				if q % 2 == 1 then tW, tD = tD, tW end
				if tW <= maxX and tD <= maxZ then
					local at = k.at[q]
					if not at then
						-- turned once more: cell (i, j) goes to (j, last - i)
						local from, w = k.at[0], k.W
						local d = k.D
						at = table.create(#from)
						for c = 1, #from do
							local i, j = from[c] // 64, from[c] % 64
							if q == 1 then at[c] = j * 64 + w - 1 - i
							elseif q == 2 then at[c] = (w - 1 - i) * 64 + d - 1 - j
							else at[c] = (d - 1 - j) * 64 + i end
						end
						k.at[q] = at
					end
					local js = k.js[q]
					if not js then
						js = table.create(#at)
						for c = 1, #at do js[c] = at[c] % 64 end
						k.js[q] = js
					end
					local cells = #at
					local lastZ = n == 1 and 0 or math.min(maxZ - tD, boxD)
					X.breathe()
					for x = 0, n == 1 and 0 or math.min(maxX - tW, boxW) do
						local w = x + tW
						if w < boxW then w = boxW end
						local z = 0
						while z <= lastZ do
							local d, step = z + tD, 1
							if d < boxD then d = boxD end
							local area = w * d
							if area >= cap then break end
							local s = area + (w > d and w - d or d - w) * 0.05 + (x + z) * 0.001
							if not score or s < score then
								local clear, off = true, x * 64 + z
								for c = 1, cells do
									local stop = taken[at[c] + off]
									if stop then
										clear = false
										-- this cell of the piece is blocked until the filled run ends
										step = stop - js[c] - z
										break
									end
								end
								if clear then best, bq, bx, bz, score = at, q, x, z, s end
							end
							z += step
						end
					end
				end
			end
			if not best then return nil end
			local off = bx * 64 + bz
			local hit = {}
			for c = 1, #best do local cell = best[c] + off taken[cell] = 0; hit[cell // 64] = true end
			for row in pairs(hit) do
				local stop
				for cell = row * 64 + 63, row * 64, -1 do
					if taken[cell] then stop = stop or cell % 64 + 1; taken[cell] = stop else stop = nil end
				end
			end
			put[n] = { k, bq, bx, bz }
			boxW, boxD = math.max(boxW, bx + (bq % 2 == 1 and k.D or k.W)), math.max(boxD, bz + (bq % 2 == 1 and k.W or k.D))
		end
		return function()
			local out = {}
			local ox, oz = math.max(-math.floor(boxW / 2) * 3, -halfX), math.max(-math.floor(boxD / 2) * 3, -halfZ)
			for _, p in ipairs(put) do
				local k, q = p[1], p[2]
				-- where the block's lowest corner ends up once it's turned
				local lx, lz
				if q == 0 then lx, lz = k.lx, k.lz elseif q == 1 then lx, lz = k.lz, -k.hx elseif q == 2 then lx, lz = -k.hx, -k.hz else lx, lz = -k.hz, k.lx end
				for _, e in ipairs(k.list) do
					local x, z, w, d = e.x, e.z, e.w, e.d
					for _ = 1, q do x, z, w, d = z, -x, d, w end
					local c = table.clone(e)
					c.x, c.z, c.w, c.d, c.r = x - lx + p[3] * 3 + ox, z - lz + p[4] * 3 + oz, w, d, (e.r + q) % 4
					out[#out + 1] = c
				end
			end
			return out
		end, boxW * boxD * 9
	end
	-- `opt`, for the packing search: a lane length and a way to fold for each run, how many feeders, an order to pack in
	local function feedsFor(used) local n = 0 for _, u in ipairs(used) do n += u.n end return math.clamp(math.ceil(n / 18), 1, 12) end
	local function lay(B, maxLen, foldFirst, tight, opt)
		local D = B.D
		local runs, feedLen = 0, maxLen
		local function nextRun()
			runs += 1
			if opt then maxLen, foldFirst = opt.len[runs], opt.fold[runs] end
		end
		local spare, blocks = table.clone(colours), {}
		local function colour() return table.remove(spare, 1) end
		-- links may only use colours the loops themselves don't need
		local needed = (#D.cash > 0 and 1 or 0) + (D.laps > 1 and 1 or 0) + ((#D.cash > 0 or D.laps > 1) and 1 or 0)
		local function linkColour() if #spare > needed then return colour() end return nil end
		local function fits(from, out)                             -- with a riser wherever the line has to climb
			local high, list = false, from
			local shoved = foldFirst
			if care >= 1 then for _, u in ipairs(from) do if u.f.shove then shoved = true end end end
			if shoved and not centre then                            -- narrow ones before the first corner, or anything that pushes ores aside
				list = {}
				for _, u in ipairs(from) do if not u.order and not wide(u.f) then list[#list + 1] = u end end
				for _, u in ipairs(from) do if u.order or wide(u.f) then list[#list + 1] = u end end
			end
			local open
			for _, u in ipairs(list) do for _ = 1, u.row or 1 do
				if u.f.beam then
					local f, side = u.f, nil
					if open and open.id == f.id and open.d == f.d and f.sides[open.free] then side = open.free
					else
						side = f.sides[1] and 1 or -1
						open = { id = f.id, r = f.r, x = f.x, w = f.w, d = f.d, each = f.each, n = f.n, wide = f.wide, stand = {}, free = -side }
						out[#out + 1] = { f = open, role = "carry" }
						high = false
					end
					open.stand[#open.stand + 1] = f.sides[side]
					if #open.stand > 1 then open = nil end
					continue
				end
				open = nil
				high = u.f.high or false
				out[#out + 1] = { f = u.f, role = "upgrade" }
			end end
			return out
		end
		local memo = opt and opt.memo
		local function again(key, f)
			if not memo then return f() end
			key = key .. "/" .. #spare .. "/" .. needed
			local m = memo[key]
			if m == nil then
				local from, before = #blocks, #spare
				if f() then m = { table.move(blocks, from + 1, #blocks, 1, {}), before - #spare } else m = false end
				memo[key] = m
				return m and true or false
			end
			if not m then return false end
			for _, b in ipairs(m[1]) do blocks[#blocks + 1] = b end
			for _ = 1, m[2] do table.remove(spare, 1) end
			return true
		end
		local function run(seq)
			return again(runs .. "/" .. maxLen .. "/" .. tostring(foldFirst), function()
			local made = lanesOf(seq, maxLen, linkColour, foldFirst)
			if not made then return false end
			for _, l in ipairs(made) do blocks[#blocks + 1] = settle(l) end
			return true
			end)
		end
		-- feeder: a belt with droppers down both sides
		local feeders = {}
		for i = 1, (D.laps > 1 or #D.cash > 0) and (opt and not D.shop and opt.feeds or D.shop and feedsFor(B.used) or 1) or 1 do feeders[i] = { [1] = 0, [-1] = 0, stand = {}, seq = {} } end
		for _, u in ipairs(B.used) do
			for _ = 1, u.n do
				local f, side = feeders[1], 1
				for _, g in ipairs(feeders) do for _, sd in ipairs({ 1, -1 }) do if g[sd] < f[side] then f, side = g, sd end end end
				local fit = side == 1 and u.d.a or u.d.b
				if f[side] + fit.d > feedLen - 12 then break end
				f.stand[#f.stand + 1] = { f = fit, z = f[side] + fit.d / 2, role = "dropper", drops = fit.drops, size = u.d.size, v = u.d.v, rate = u.d.rate }
				f[side] += fit.d
			end
		end
		local length = 0
		for _, f in ipairs(feeders) do
			f.len = 0
			while f.len < math.max(f[1], f[-1]) do f.seq[#f.seq + 1] = { f = P.belt, role = "belt" } f.len += P.belt.d end
			if X.goal then for _, s in ipairs(f.stand) do s.z = f.len - s.z end end
			if #f.seq == 0 then return nil end
			length = math.max(length, f.len)
		end
		local seq, stand = feeders[1].seq, feeders[1].stand
		local into
		local function close(c)                                     -- the droppers' belt ends: hang the droppers on it
			return again("feed" .. #feeders, function()
			for _, f in ipairs(feeders) do
				if c then f.seq[#f.seq + 1] = { f = c.send, role = "feed" } end
				local made = lanesOf(f.seq, INF, linkColour)
				local l = made and made[1][1]
				if not l then return false end
				l.list[1].e = { f = l.list[1].e.f, role = "belt", beside = f.stand }
				blocks[#blocks + 1] = settle(made[1])
			end
			return true
			end)
		end
		if #D.cash > 0 then
			local a = colour()
			needed -= 1
			if not a or not close(a) then return nil end
			nextRun()
			seq = fits(D.cash, { { f = a.recv, role = "loop" } })
			into = colour()
			needed -= 1
			if not into then return nil end
			seq[#seq + 1] = { f = filter, role = "filter", state = X.number(cashTop(D) + EDGE) .. "~1", exit = into }
			seq[#seq + 1] = { f = a.send, role = "loop" }
			if not run(seq) then return nil end
		end
		if D.laps > 1 then
			local a = into or colour()
			if not into then needed -= 1 end
			if not a or (not into and not close(a)) then return nil end
			nextRun()
			seq = fits(D.loop, { { f = a.recv, role = "loop" } })
			into = colour()
			needed -= 1
			if not into then return nil end
			seq[#seq + 1] = { f = lap, role = "laps", state = D.laps, exit = into }
			seq[#seq + 1] = { f = a.send, role = "loop" }
			if not run(seq) then return nil end
		end
		nextRun()
		if into then seq = { { f = into.recv, role = "exit" } } end
		fits(D.once, seq)
		for _, u in ipairs(D.dups) do for _ = 1, u.row or 1 do seq[#seq + 1] = { f = u.f, role = "upgrade" } end end
		if hopping then
			-- spread through the last stretch
			local n = #seq
			for k = #hops, 1, -1 do table.insert(seq, into and math.max(math.floor(n * k / (#hops + 1)), 1) + 1 or n + 1, { hop = hops[k] }) end
		end
		seq[#seq + 1] = { f = furn.f, role = "furnace" }
		if into then if not run(seq) then return nil end
		else
			-- no loop at all: one line from the droppers to the furnace
			local made = lanesOf(seq, math.max(maxLen, length + 12), linkColour, foldFirst)
			if not made or made[1][1].z < length and #made[1] == 1 then return nil end
			made[1][1].list[1].e = { f = made[1][1].list[1].e.f, role = "belt", beside = stand }
			for _, s in ipairs(stand) do made[1][1].lo = math.min(made[1][1].lo, s.f.x - s.f.w / 2) made[1][1].hi = math.max(made[1][1].hi, s.f.x + s.f.w / 2) end
			for _, l in ipairs(made) do blocks[#blocks + 1] = settle(l) end
		end

		if side then blocks[#blocks + 1] = tight and side.shared or side.block() end
		if embers then
			local w, d = cells(map[embers].Size.X), cells(map[embers].Size.Z)
			blocks[#blocks + 1] = { list = { { id = embers, x = w / 2, z = d / 2, r = 0, w = w, d = d, role = "aura" } }, keep = {}, lo = 0, hi = w, bottom = 0, len = d }
		end
		if tight then
			local make, area = pack(blocks, opt and opt.mix, opt and opt.cap, opt and opt.done)
			if not make then return nil end
			if opt then
				local n = { link = 0, corner = 0, belt = 0 }
				for _, k in ipairs(blocks) do for _, e in ipairs(k.list) do if n[e.role] then n[e.role] += 1 end end end
				return make, area, n.link .. "," .. n.corner .. "," .. n.belt .. "," .. #blocks
			end
			return make(), area
		end
		-- blocks into columns, longest first, side by side; short ones fill the gaps
		table.sort(blocks, function(a, b) if a.len ~= b.len then return a.len > b.len end return a.hi - a.lo > b.hi - b.lo end)
		local cols, tall = {}, 0
		for _, k in ipairs(blocks) do tall = math.max(tall, k.len) end
		if tall > fullLen then return nil end
		for _, k in ipairs(blocks) do
			local w, col = k.hi - k.lo, nil
			for _, c in ipairs(cols) do if c.z + k.len <= tall and w <= c.w and (not col or c.w < col.w) then col = c end end
			if not col then col = { z = 0, w = w, list = {} } cols[#cols + 1] = col end
			col.list[#col.list + 1] = { k, col.z }
			col.z += k.len
		end
		local width = 0
		for _, c in ipairs(cols) do width += c.w end
		if width > halfX * 2 then return nil end
		local out, at, low = {}, -math.floor(width / 6) * 3, -math.floor(tall / 6) * 3
		if D.shop then
			for i, c in ipairs(cols) do
				local has = false
				for _, pair in ipairs(c.list) do for _, e in ipairs(pair[1].list) do if e.role == "furnace" then has = true end end end
				if has then table.remove(cols, i) cols[#cols + 1] = c break end
			end
			at = -halfX
			low = -halfZ
		end
		if low - 1e-6 < -halfZ then low = -halfZ end
		for _, c in ipairs(cols) do
			for _, pair in ipairs(c.list) do
				local k = pair[1]
				for _, e in ipairs(k.list) do
					e.x += at - k.lo
					e.z += low + pair[2] - k.bottom
					out[#out + 1] = e
				end
			end
			at += c.w
		end
		return out, width * tall
	end

	-- proof: every dropper's ore has to come out of the furnace, alive
	local chiefs                                                 -- { [dropper id] = true }: only look at these
	local function prove(list, light)
		local L = build(list)
		if side then setAura(auraOf(list, L)) end                    -- does the boost's own line still work here?
		local n, total, time, rate, low, high, notes = 0, -INF, 0, 0, INF, -INF, {}
		local live = 0                                              -- the planned share of ores that don't make it (log10 of the rest)
		local tested, risky, arr = {}, false, {}
		for _, e in ipairs(list) do if e.role == "upgrade" and harmful(e.id) then risky = true end end
		for i, e in ipairs(list) do
			if e.role == "dropper" and not (chiefs and not chiefs[e.id]) then
				for _, d in ipairs(e.drops) do
					-- the same dropper further along the same belt does the same thing: the first two of a kind tell
					local key = e.id .. ":" .. d .. ":" .. e.r
					local t = tested[key]
					if not light or not t or t.n < light then
						local r = follow(L, list, i, d, e.size, e.v, i * 7 + d)
						if not r.sold then return nil, r end
						if list[r.sold].role ~= "furnace" then r.why = "ores end up in the wrong place" return nil, r end
						local worth = FX.sell(r.ore, furn.id, r.t)
						if not worth then r.why, r.by = "ores are destroyed (" .. tostring(r.ore.dead) .. ")", r.ore.deadBy return nil, r end
						if risky or harmful(e.id) then
							for k = 2, #readings do
								local r2 = follow(L, list, i, d, e.size, e.v, i * 7 + d, nil, readings[k])
								if not r2.sold then return nil, r2 end
								local w2 = readings[k].sell(r2.ore, furn.id, r2.t)
								if not w2 then r2.why, r2.by = "ores are destroyed (" .. tostring(r2.ore.dead) .. ")", r2.ore.deadBy return nil, r2 end
										end
						end
						live = math.min(live, r.ore.live)
						if r.ore.size > 1.01 or r.ore.size < 0.95 then                              -- grown ores have to get round as well
							local big = follow(L, list, i, d, e.size * r.ore.size, e.v, i * 7 + d)
							if not big.sold then big.why = r.ore.size > 1 and "ores grow too big and get stuck" or "ores get so small they slip away" return nil, big end
						end
						for _, note in ipairs(r.ore.notes) do notes[note[1] .. "|" .. note[2] .. "|" .. tostring(note[3])] = note end
						t = { n = (t and t.n or 0) + 1, v = worth, t = r.t }
						tested[key] = t
					end
					local per = e.rate / #e.drops
					n += 1
					rate += per
					time += t.t * per
					low, high = math.min(low, t.v), math.max(high, t.v)
					total = lgAdd(total, math.log10(per) + t.v)
					if X.goal then arr[#arr + 1] = { t = t.t, v = t.v, r = per } end
				end
			end
		end
		if n == 0 then return nil, { why = "no dropper fits" } end
		time /= rate
		local flow = math.min(1, X.limit / (rate * time))
		if side then setAura(side.aura) end
		local earns = total + math.log10(flow)
		local score, eta = earns, nil
		if X.goal then score, eta = raceOf(arr, flow, time + X.limit / rate) end
		return { income = score, eta = eta, earns = earns, time = time, rate = rate * flow, ores = math.min(rate * time, X.limit), drops = n, low = low, high = high, notes = notes, planned = 1 - 10 ^ live }
	end
	local function overlap(list)
		for i = 1, #list do for j = i + 1, #list do
			local a, b = list[i], list[j]
			if math.abs(a.x - b.x) < (a.w + b.w) / 2 - 0.01 and math.abs(a.z - b.z) < (a.d + b.d) / 2 - 0.01 then return a, b end
		end end
		return nil
	end
	local function one(B, maxLen, light, foldFirst, tight, made, size)
		X.breathe()
		local list, area = made, size
		if not list then list, area = lay(B, maxLen or fullLen, foldFirst, tight) end
		if not list then return nil, nil, "it doesn't fit" end
		do
			local ramps = {}
			for _, e in ipairs(list) do if e.role == "upgrade" then ramps[e.id] = (ramps[e.id] or 0) + 1 end end      -- a launcher may upgrade as well
			for _, e in ipairs(list) do if e.role == "riser" then
				ramps[e.id] = (ramps[e.id] or 0) + 1
				if ramps[e.id] > math.max(X.owned(e.id), available(e.id)) then
					-- too few: the item it would have lifted has to go
					for _, u in ipairs(list) do if u.role == "upgrade" and u.id ~= e.id then
						local f = inLine(u.id)
						if f and f.high and f.riser and f.riser.id == e.id and math.abs(u.x - e.x) + math.abs(u.z - e.z) < (u.w + u.d + e.w + e.d) / 2 then return nil, u.id, "not enough ramps" end
					end end
					return nil, nil, "not enough ramps"
				end
			end end
		end
		local a, b = overlap(list)
		if a then return nil, a.role == "upgrade" and a.id or b.role == "upgrade" and b.id or nil, ("items %s and %s overlap"):format(a.id, b.id) end
		local res, r = prove(list, light)
		if res then res.area = area return list, res end
		if r.by then return nil, r.by, r.why end
		-- blame whatever the ore stopped nearest to
		local near
		for _, e in ipairs(list) do if e.role == "upgrade" and e.w < 6 and r.why == "ores fall off" and r.x
			and math.abs(e.x - r.x) < 4.6 and math.abs(e.z - r.z) < e.d / 2 + 1 then return nil, e.id, r.why end end        -- slipped past a narrow one
		for _, e in ipairs(list) do if (e.role == "upgrade" or e.role == "corner") and r.x then
			local dist = math.max(math.abs(e.x - r.x) - e.w / 2, 0) + math.max(math.abs(e.z - r.z) - e.d / 2, 0)
			if not near or dist < near[2] then near = { e.role == "corner" and "corner" or e.id, dist } end
		end end
		return nil, near and near[1], r.why
	end
	-- links between strips through teleporters, or lanes folded round corners: whichever earns more, then is smaller
	-- the last word on a layout: several different ores from every dropper all have to get out. nil, or the first that didn't
	local function astray(list)
		local L, drops = build(list), 0
		for _, e in ipairs(list) do if e.role == "dropper" then drops += #e.drops end end
		local times = math.clamp(math.ceil(150 / math.max(drops, 1)), 3, 12)
		local risky = false
		for _, e in ipairs(list) do if harmful(e.id) then risky = true end end
		for i, e in ipairs(list) do if e.role == "dropper" then for _, d in ipairs(e.drops) do for k = 1, times do
			local o = follow(L, list, i, d, e.size, e.v, k * 131 + i * 7 + d)
			if risky and readings[2] and o.sold and list[o.sold].role == "furnace" then o = follow(L, list, i, d, e.size, e.v, k * 131 + i * 7 + d, nil, readings[2]) end
			if not (o.sold and list[o.sold].role == "furnace") then
				o.why = o.why or "ores end up in the wrong place"
				local near
				for _, u in ipairs(list) do if u.role == "upgrade" and o.x and not (o.ore and o.ore.dead) then
					local dist = math.max(math.abs(u.x - o.x) - u.w / 2, 0) + math.max(math.abs(u.z - o.z) - u.d / 2, 0)
					if not near or dist < near then near, o.by = dist, u.id end
				end end
				return o
			end
		end end end end
		return nil
	end
	local attempt
	local function attemptWith(B, maxLen, light, tight)
		light = light and 2
		local l1, r1, w1 = one(B, maxLen, light, false, tight)
		if not l1 and not tight and w1 == "it doesn't fit" then l1, r1, w1 = one(B, maxLen, light, false, true) end
		if not corner[1] then return l1, r1, w1 end
		local l2, r2, w2 = one(B, maxLen, light, true, tight)
		if l1 and l2 then
			if r2.income > r1.income + 2 * TINY or (r2.income > r1.income - 2 * TINY and r2.area < r1.area) then return l2, r2 end
			return l1, r1
		end
		if l2 then return l2, r2 end
		if not l1 and r1 == "corner" and r2 ~= "corner" then return l2, r2, w2 end
		return l1, r1, w1
	end
	local attempt1
	attempt = function(B, maxLen, light, tight)
		hopping = #hops > 0 and not B.D.still
		local l, r, w = attempt1(B, maxLen, light, tight)
		if not l and hopping and not B.D.must and (w == "it doesn't fit" or w == nil or w ~= nil and r == nil) then
			hopping = false
			local l2, r2, w2 = attempt1(B, maxLen, light, tight)
			if l2 then B.D.still = true return l2, r2, w2 end
			hopping = true
		end
		return l, r, w
	end
	attempt1 = function(B, maxLen, light, tight)
		care = 0
		joins = true
		local l, r, w = attemptWith(B, maxLen, light, tight)
		if not l and not B.D.shop and (w == "it doesn't fit" or w == nil or w == "ores fall off") then
			joins = false
			local l2, r2, w2 = attemptWith(B, maxLen, light, tight)
			if l2 then return l2, r2 end
			if w ~= "ores fall off" then l, r, w = l2, r2, w2 else joins = true end
		end
		if l or w ~= "ores fall off" then return l, r, w end
		for c = 1, 2 do
			care = c
			local l2, r2 = attemptWith(B, maxLen, light, tight)
			if l2 then r2.care = c return l2, r2 end
		end
		care = 0
		return l, r, w
	end
	local function affordable(D, used) local c = cost(D, used) return c == -INF or c <= X.budget + 1e-9 end
	-- strict: everything is tried and every dropper's ores are sent through many times. Ideas that are only being compared do without
	-- it; the one that wins is put through it at the end, and if it fails, everything is looked at again the strict way.
	local strict = X.purse ~= nil
	local function finish(try)
		local D = best.D
		-- other lap counts, proven the same way: an upgrade zone can touch an ore more than once a pass
		local compare, proven = strict and D.play and not D.shop, nil
		if compare then
			local kinds = {}
			for _, e in ipairs(P.list) do if e.role == "dropper" then kinds[e.id] = (kinds[e.id] or 0) + e.rate * 10 ^ math.clamp(e.v, -300, 300) end end
			chiefs = {}
			for _ = 1, 2 do
				local top
				for id, w in pairs(kinds) do if not chiefs[id] and (not top or w > kinds[top] or w == kinds[top] and id < top) then top = id end end
				if top then chiefs[top] = true end
			end
			local r, was = prove(P.list, 1), P.result
			if r then r.area, r.care, P.result = was.area, was.care, r else chiefs, compare = nil, false end
		end
		if strict and D.laps > 1 and not D.shop then
			local won, way = D.laps, nil
			for _, dir in ipairs({ -1, 1 }) do
				local k, misses = won + dir, 0
				while k >= 2 and misses < 2 and way ~= -dir do
					D.laps = k
					local _, used = sum(D)
					local l2, r2 = attempt({ D = D, used = used }, nil, true)
					if l2 and affordable(D, used) and r2.income > P.result.income + TINY then P.list, P.result, won, best.used, way, misses = l2, r2, k, used, dir, 0
					else misses += 1 end
					k += dir
				end
			end
			D.laps = won
		end
		-- The puzzle: the same base with its lines cut up and fitted together in many ways. All are laid out first, which is
		-- quick; then the smallest are driven through the simulator until one earns the same (X.trade: how much income, in
		-- log10, space may cost).
		local function squeeze(tries, proofs)
			local start, size = P.list, P.result.area
			local rng, found, seen = X.random or Random.new(7), {}, {}
			local feeds = 1
			if D.laps > 1 or #D.cash > 0 then for _, c in ipairs(colours) do feeds = math.max(feeds, math.min(available(c.send.id) - 1, 3)) end end
			local memo, done = {}, {}
			local floor, poor, wrong = P.result.income - math.max(X.trade or 0, 0.0022), {}, {}        -- half a percent
			-- Folding or linking each run decides which upgrades an ore gets and when, and so what class of income a layout can
			-- reach. One of each way is driven first; the search keeps to the ways that pay.
			local ways = {}
			for bits = 0, corner[1] and tries > 0 and 7 or 0 do
				local fold, ok = { bits % 2 == 1, bits // 2 % 2 == 1, bits // 4 == 1 }, true
				for len = fullLen, 48, -24 do
					local make, area = lay(best, fullLen, false, true, { len = { len, len, len }, fold = fold, feeds = 1, memo = memo })
					if make then
						local l, r = one(best, nil, 1, false, true, make(), area)
						if l and r.income > P.result.income + 2 * TINY and area <= size * 1.02 and prove(l) and not astray(l) then P.list, P.result, start = l, r, l; floor = r.income - math.max(X.trade or 0, 0.0022) end
						if l then ok = r.income >= floor - 0.08 break elseif r then ok = false end
					end
				end
				if ok then ways[#ways + 1] = fold end
			end
			if #ways == 0 then ways[1] = { false, false, false } end
			local good = {}                                             -- the smallest so far: from half way on, changes to those
			local plain = {}
			if tries > 0 then for len = fullLen, 30, -3 do for _, fold in ipairs(ways) do plain[#plain + 1] = { len, fold } end end end
			for n = 1 - #plain, tries do
				local opt
				if n <= 0 then
					local p = plain[n + #plain]
					opt = { len = { p[1], p[1], p[1] }, fold = p[2], mix = { 1, 1, 1, 1, 1, 1, 1 }, feeds = 1 }
				elseif n > tries * 0.4 and #good > 0 and rng:NextNumber() < 0.75 then
					local from = good[rng:NextInteger(1, #good)][2]
					opt = { len = table.clone(from.len), fold = from.fold, mix = table.clone(from.mix), feeds = from.feeds }
					for _ = 1, rng:NextInteger(1, 3) do
						local k = rng:NextInteger(1, 10)
						if k <= 5 then local i = rng:NextInteger(1, 3) opt.len[i] = math.clamp(opt.len[i] + rng:NextInteger(-3, 3) * 3, 24, fullLen)
						elseif k == 6 then opt.fold = ways[rng:NextInteger(1, #ways)]
						elseif k == 7 then opt.feeds = rng:NextInteger(1, feeds)
						else opt.mix[rng:NextInteger(1, 7)] = 0.4 + rng:NextNumber() * 1.6 end
					end
				else
					opt = { len = {}, fold = ways[rng:NextInteger(1, #ways)], mix = {}, feeds = rng:NextInteger(1, feeds) }
					local base = rng:NextInteger(10, fullLen // 3) * 3
					for i = 1, 3 do
						opt.len[i] = rng:NextNumber() < 0.6 and base or rng:NextInteger(8, fullLen // 3) * 3
					end
					for i = 1, 7 do opt.mix[i] = n % 3 == 1 and 1 or 0.4 + rng:NextNumber() * 1.6 end
				end
				opt.cap, opt.memo, opt.done = size / 9 - 0.01, memo, done
				X.breathe()
				local make, area, sort = lay(best, fullLen, false, true, opt)
				if make then
					local key = area .. "/" .. sort
					if (seen[key] or 0) < 3 then
						seen[key] = (seen[key] or 0) + 1
						found[#found + 1] = { make, area, sort, opt.fold }
						if #good < 12 then good[#good + 1] = { area, opt }
						else
							local w = 1
							for i = 2, 12 do if good[i][1] > good[w][1] then w = i end end
							if area < good[w][1] then good[w] = { area, opt } end
						end
					end
				end
			end
			table.sort(found, function(a, b) return a[2] < b[2] end)
			-- layouts with the same pieces in their lines take ores equally long: one that earns too little speaks for its kind
			local finals = {}
			for _, f in ipairs(found) do
				if proofs <= 0 then break end
				local kind = string.match(f[3], '^%d+,%d+')                     -- so many links, so many corners
				if (poor[f[3]] or 0) < 3 and (wrong[kind] or 0) < 14 then
					proofs -= 1
					local l, r = one(best, nil, 1, false, true, f[1](), f[2])
					if l and r.income >= floor then
						finals[#finals + 1] = { l, f[2], r.income }
						-- effects make finalists differ: a batch of them is compared; otherwise the first (smallest) will do
						if not D.play or #finals >= 12 then break end
					else
						if l or r == "corner" then poor[f[3]] = (poor[f[3]] or 0) + 1 end
						wrong[kind] = (wrong[kind] or 0) + 1
					end
				end
			end
			local top = P.result.income
			for _, f in ipairs(finals) do top = math.max(top, f[3]) end
			for _, f in ipairs(finals) do                              -- still smallest first
				if f[3] >= top - math.max(X.trade or 0, 0.0022) then
					local whole = prove(f[1])
					if whole and not astray(f[1]) then whole.area = f[2]; P.list, P.result = f[1], whole return true end
				end
			end
			P.list = start
			return false
		end
		care = P.result.care or 0                                    -- packed the way it was laid out
		local mine = care
		-- Effects work over time, so how long the lines are changes what ores earn: the best-paying cut of them comes first
		if strict and D.play and not D.shop then
			local looked, cuts, top = {}, { { P.list, P.result, P.result.area } }, P.result.income
			local function cut(len)
				for _, fold in ipairs(corner[1] and { false, true } or { false }) do
					X.breathe()
					local make, area, sort = lay(best, len, fold, true, { len = { len, len, len }, fold = { fold, fold, fold }, feeds = 1, short = true })
					if make and not looked[sort .. area] then
						looked[sort .. area] = true
						local l, r = one(best, nil, 1, false, true, make(), area)
						if l then cuts[#cuts + 1] = { l, r, area, len }; top = math.max(top, r.income) end
					end
				end
			end
			-- every eighth length first, then around the best of them
			for len = fullLen, 30, -24 do cut(len) end
			local at
			for _, c in ipairs(cuts) do if c[4] and (not at or c[2].income > at[2].income) then at = c end end
			if at then for _, by in ipairs({ -15, -12, -9, -6, -3, 3, 6, 9, 12 }) do if at[4] + by <= fullLen and at[4] + by >= 30 then cut(at[4] + by) end end end
			local pick
			local near = X.goal and 0.0005 or 0.0022
			for _, c in ipairs(cuts) do if c[2].income >= top - near and (not pick or c[3] < pick[3]) then pick = c end end
			chiefs = nil
			-- (a corner or a narrow item may trouble some other dropper's ores)
			table.sort(cuts, function(a, b) return a[2].income > b[2].income end)
			local tries = { pick }
			for k = 1, math.min(#cuts, 4) do if cuts[k] ~= pick then table.insert(tries, cuts[k]) end end
			for _, c in ipairs(cuts) do if not c[4] and not table.find(tries, c) then table.insert(tries, 3, c) end end      -- the way it was has been looked at before
			for _, c in ipairs(tries) do
				local good = prove(c[1])
				if good and not astray(c[1]) then pick, proven = c, good break end
			end
			P.list, P.result = pick[1], pick[2]
		end
		chiefs = nil
		-- every single dropper once, for the final word
		local full, r
		if proven then full = proven elseif strict then full, r = prove(P.list) else full = P.result end
		if full and strict and not proven then
			local o = astray(P.list)
			if o then full, r = nil, o end
		end
		if not full then return false, r end
		full.area = P.result.area
		P.result, P.tries, P.design, P.furnace = full, try, D, furn.id
		P.cost = cost(D, best.used)
		P.plate = furn.f.off
		local function count()
			local inIt, filled = {}, 0
			for _, e in ipairs(P.list) do inIt[e.id] = true; filled += e.w * e.d end
			P.result.filled, P.result.share = filled / P.result.area, P.result.area / (X.plateX * X.plateZ)
			return inIt
		end
		local inIt = count()
		-- packing can wait until the design is wanted (X.lazy)
		P.polish = function()
			P.polish = nil
			care = mine
			if (X.effort or 600) > 0 then squeeze(X.effort or 600, 110) end
			count()
		end
		local tagged_ = {}
		for id in pairs(inIt) do if map[id] and map[id].Type == "Upgrader" then for _, r in pairs(FX.rules(id)) do if not r.cash then tagged_[r.tag] = true end end end end
		for _, u in ipairs(ups) do if not inIt[u.id] then
			local same = #u.rules > 0
			for _, r in ipairs(u.rules) do if r.cash or not tagged_[r.tag] then same = false end end
			leave(u.id, same and "an ore only gets this upgrade once, and a better version of it is in" or u.harm and "costs more than it gives, even with a cure" or u.order and "its effect doesn't pay here" or u.cash and "another cash-limit upgrader does it faster" or X.goal and "the price comes sooner without it: its trip takes longer than what it adds is worth" or "no room, or not worth its time")
		end end
		for _, u in ipairs(furns) do if u.id ~= furn.id and not inIt[u.id] then leave(u.id, "a better furnace is used") end end
		for _, u in ipairs(dups) do if not inIt[u.id] then leave(u.id, "no room left for it") end end
		return true
	end
	-- one idea, laid out and put right until every ore gets to the furnace
	local function settleIdea(most)
	local cut = {}                                              -- taken out for room, not for fault
	for try = 1, most do
		local D = best.D
		local list, blame, why = attempt(best, nil, true)
		-- belts and teleporters cost money too: all of it has to be payable (X.purse: log10 of what there is)
		if list and X.purse then
			local need, c = {}, -INF
			for _, e in ipairs(list) do need[e.id] = (need[e.id] or 0) + 1 end
			for id, n in pairs(need) do
				local short = n - X.owned(id)
				if short > 0 then c = buyable(id) and lgAdd(c, buyable(id) + math.log10(short)) or INF end
			end
			if c > X.purse then
				list, blame, why = nil, nil, "not enough money for all of it"
				if D.slots > 2 then
					D.slots = math.max(D.slots - (D.slots > 12 and 4 or 2), 2)
					best.s, best.used = sum(D)
					P.lastWhy = why
					if #best.used > 0 then continue end
				end
			end
		end
		if list then
			P.list, P.result = list, blame
			-- whatever was taken out only for room gets another go, best first: the gaps may have the space now
			table.sort(cut, function(x, y) return x.g > y.g end)
			for i = 1, math.min(#cut, strict and 30 or 8) do
				local c = cut[i]
				local to = c.from == "loop" and (D.laps > 1 and D.loop or D.once) or D[c.from]
				if c.from ~= "cash" or #D.cash > 0 then
					table.insert(to, c.u)
					local s, used = sum(D)
					local l2, r2 = attempt({ D = D, used = used }, nil, true)
					if l2 and affordable(D, used) and r2.income > P.result.income + TINY then P.list, P.result, best.s, best.used = l2, r2, s, used
					else table.remove(to) end
				end
			end
			P.cut = #cut
			local ok, r = finish(try)
			if ok then return true end
			P.list, blame, why = nil, r.by, r.why
		end
		P.lastWhy = why
		if why == "ores fall off" or why == "ores get stuck" or why == "ores never get out" or why == "ores end up in the wrong place" then
			for _, l in ipairs({ D.dups }) do for _, u in ipairs(l) do if tagged(u.id, "Tailwind") then blame = u.id end end end
		end
		if X.say then X.say(try, blame, why, #D.loop, #D.once) end
		if blame == "corner" then blame = nil end                      -- no one's fault: it has to get shorter
		if not D.shop and reshuffle and D.play and why and string.find(why, "destroyed") and (best.anew or 0) < 2 then
			best.anew = (best.anew or 0) + 1
			if reshuffle(best, best.anew == 1 and 1.06 or 1.12) then continue end
			D = best.D
		end
		if D.shop and D.refit and not blame and (why == "it doesn't fit" or why == nil) then
			local N, s2, used2, f2 = D.refit(D)
			if N and #used2 > 0 then best.D, best.s, best.used = N, s2, used2 if f2 then furn = f2 best.furn = f2 end continue end
		end
		if D.shop and blame and why and string.find(why, "destroyed") and not D.cured then
			-- it burned longer than on paper: the cure goes right behind what did it
			D.cured = true
			for _, l in ipairs({ D.loop, D.once }) do
				local from, cure
				for i, u in ipairs(l) do if u.id == blame then from = i end end
				for i, u in ipairs(l) do if u.cure and u.id ~= blame then cure = i end end
				if from and cure then
					local u = table.remove(l, cure)
					for i, x in ipairs(l) do if x.id == blame then from = i end end
					table.insert(l, from + 1, u)
				end
			end
			best.s, best.used = sum(D)
			if #best.used > 0 then continue end
		end
		if blame and centre and not guided[blame] and why == 'ores fall off' then guided[blame] = true continue end
		-- take out the item at fault; with no one to blame, the one that earns least for the room it takes
		local worst, from, at, name
		for key, l in pairs({ once = D.once, loop = D.loop, cash = D.cash, dups = D.dups }) do
			for i, u in ipairs(l) do
				local g
				if blame then g = u.id == blame and 0 or nil
				else g = (u.order and u.hope * 0.5 or gainOf(u, l == D.loop and D.laps or u.row or 1)) + (l == D.cash and 5 or 0); g /= u.f.d * (u.f.reach or u.f.w) * (u.row or 1) end
				if g and (not worst or g < worst) then worst, from, at, name = g, l, i, key end
			end
		end
		if from then
			local u = table.remove(from, at)
			if blame then leave(u.id, why) else cut[#cut + 1] = { u = u, from = name, g = u.order and u.hope * 0.5 or gainOf(u, name == "loop" and D.laps or u.row or 1) } end
			if #D.loop == 0 then D.laps = 1 end
		elseif D.slots > 2 then D.slots = math.max(math.floor(D.slots / 2), 2)
		else break end
		best.s, best.used = sum(D)
		if #best.used == 0 then
			break                                                     -- what's left can't keep an ore alive: on to the next idea
		end
	end
	return false
	end
	-- The best idea on paper isn't always the best on the ground: while the next one promises clearly more than what's been
	-- laid out so far, it gets its turn as well.
	local winner, baseLeft, past = nil, P.left, {}
	for n = 1, math.min(#ideas, 16) do
		if n == 2 and winner and not X.purse and winner.cut > 3 and reshuffle then
			-- the first one only went down with a good deal left out
			roomCap = roomOf(winner.design) * 1.02
			for k = 1, 2 do
				local D = table.clone(winner.design)
				D.loop, D.once, D.play = table.clone(D.loop), table.clone(D.once), true
				local I = { s = -INF, D = D, used = winner.best.used, plain = true, tight = true }
				if reshuffle(I, 1, 5000, k == 1 and 0.35 or 0.12) then table.insert(ideas, 2, I) end
			end
			roomCap = nil
		end
		best = ideas[n]
		if best.furn then furn = best.furn end
		-- (with effects, the two plain arrangements always get their turn)
		if winner and not best.tight and not (best.plain and best.s > winner.result.income + 0.01) and (n > 5 or best.s <= winner.result.income + 0.05) then continue end
		P.left, leftSeen = table.clone(baseLeft), {}
		for _, l in ipairs(baseLeft) do leftSeen[l.id] = true end
		P.list, P.result, P.polish = nil, nil, nil
		if settleIdea(winner and not best.tight and 14 or 90) and (not winner or P.result.income > winner.result.income + TINY) then
			if winner then past[#past + 1] = winner end
			winner = { cut = P.cut or 0, best = best, list = P.list, result = P.result, tries = P.tries, design = P.design, furnace = P.furnace, cost = P.cost, plate = P.plate, polish = P.polish, left = P.left, how = { hopping, joins } }
		end
	end
	local function challenge(I, most)                             -- does this one lay out to more than the best so far?
		best = I
		if best.furn then furn = best.furn end
		P.left, leftSeen = table.clone(baseLeft), {}
		for _, l in ipairs(baseLeft) do leftSeen[l.id] = true end
		P.list, P.result, P.polish = nil, nil, nil
		if settleIdea(most) and (not winner or P.result.income > winner.result.income + TINY) then
			if winner then past[#past + 1] = winner end
			winner = { cut = P.cut or 0, best = best, list = P.list, result = P.result, tries = P.tries, design = P.design, furnace = P.furnace, cost = P.cost, plate = P.plate, polish = P.polish, left = P.left, how = { hopping, joins } }
			return true
		end
		return false
	end
	local function again()                                        -- the winner's design, to change
		local D = table.clone(winner.design)
		for _, k in ipairs({ "cash", "loop", "once", "dups" }) do D[k] = table.clone(D[k]) end
		D.play = true
		return { D = D, furn = winner.best.furn, used = winner.best.used, s = -INF, tight = true }
	end
	if winner and not X.purse and (X.shuffle or 3000) > 0 and #special > 1 then
		-- What the ground said against it on the way may be fine in another place, and what earns most depends on how long the
		-- lines really are: the orders are shuffled once more with everything in play and the time as it turned out.
		local stuck = 0
		for k = 1, X.rounds or 5 do
			local I = again()
			if winner.best.furn then furn = winner.best.furn end
			local _, used = playSum(I.D)
			local paper = used and used[1] and used[1].t or 0
			local by = paper > 0 and math.clamp(winner.result.time / paper, 1, 1.35) or 1
			reshuffle(I, by, 2600, stuck == 0 and 0.12 or 0.4, 40 + k)
			slack = by
			local s, u2 = playSum(I.D)
			slack = 1
			I.s, I.used = s, u2
			if s > winner.result.income + 0.01 and challenge(I, 10) then stuck = 0 else stuck += 1 end
			if stuck >= 2 then break end
		end
	end
	if winner and #hops > 0 and winner.design.still then
		-- the teleporters that upgrade had no room: is something else worth less than they are?
		local I = again()
		I.D.still, I.D.must = nil, true
		if winner.best.furn then furn = winner.best.furn end
		I.s, I.used = playSum(I.D)
		if #I.used > 0 then challenge(I, 12) end
	end
	if winner and #glitchy > 0 then
		for _, d in ipairs(glitchy) do drop[#drop + 1] = d end
		table.sort(drop, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.rate > b.rate end)
		local I = again()
		if winner.best.furn then furn = winner.best.furn end
		I.s, I.used = playSum(I.D)
		if not (I.s > winner.result.income + 0.01 and challenge(I, 3)) then
			for i = #drop, 1, -1 do if drop[i].glitch then table.remove(drop, i) end end
			for _, d in ipairs(glitchy) do leave(d.id, "its ores jump back, and that costs more than it brings") end
		end
	end
	-- Items that share an upgrade with a better one had to stand back. Where the better one didn't make it, they're next in line.
	if winner and #twins > 0 and not X.purse then
		local tries = 0
		for _, u0 in ipairs(twins) do
			local have, free = {}, false
			for _, name in ipairs({ "cash", "loop", "once", "dups" }) do for _, u in ipairs(winner.design[name]) do for _, r in ipairs(u.rules or {}) do if not r.cash then have[r.tag] = true end end end end
			u0.free = {}
			for _, r in ipairs(u0.rules) do if not r.cash and not have[r.tag] then table.insert(u0.free, r) free = true end end
			if free and tries < 6 and u0.hope > 0.1 then
				local I = again()
				if winner.best.furn then furn = winner.best.furn end
				local top, list, at
				for _, l in ipairs(I.D.laps > 1 and { I.D.loop, I.D.once } or { I.D.once }) do
					for p = 1, #l + 1, math.max(math.ceil(#l / 10), 1) do
						table.insert(l, p, u0)
						local s2 = playSum(I.D)
						table.remove(l, p)
						if s2 > -INF and (not top or s2 > top) then top, list, at = s2, l, p end
					end
				end
				if top and top > winner.result.income + 0.01 then
					tries += 1
					local c = table.clone(u0)
					c.row = 1
					table.insert(list, at, c)
					I.s, I.used = playSum(I.D)
					if #I.used > 0 then challenge(I, 4) end
				end
			end
		end
	end
	-- a race: whatever the price is reached sooner without goes, one by one
	if winner and X.goal and not X.purse then
		local I = again()
		if winner.best.furn then furn = winner.best.furn end
		local was, used = playSum(I.D)
		local now, some = was, false
		while now > -INF do
			local top, from, at
			for _, l in ipairs({ I.D.once, I.D.loop, I.D.dups, I.D.cash }) do
				for i = #l, 1, -1 do
					local u = table.remove(l, i)
					if not (l == I.D.cash and #l == 0) and not (l == I.D.loop and #l == 0) then
						local s2 = playSum(I.D)
						if s2 > now + TINY and (not top or s2 > top) then top, from, at = s2, l, i end
					end
					table.insert(l, i, u)
				end
			end
			if not top then break end
			table.remove(from, at)
			now, some = top, true
		end
		if some then
			I.s, I.used = playSum(I.D)
			if #I.used > 0 then challenge(I, 8) end
		end
	end
	-- the winner's turn to prove itself
	if winner and not strict then
		strict = true
		local function final()
			best = winner.best
			if best.furn then furn = best.furn end
			P.list, P.result, P.left, leftSeen = winner.list, winner.result, table.clone(baseLeft), {}
			for _, l in ipairs(baseLeft) do leftSeen[l.id] = true end
			hopping, joins = winner.how[1], winner.how[2]
			best.D = winner.design
			local ok, r = finish(winner.tries)
			if not ok then return false, r and r.by end
			winner = { cut = winner.cut, best = best, list = P.list, result = P.result, tries = P.tries, design = P.design, furnace = P.furnace, cost = P.cost, plate = P.plate, polish = P.polish, left = P.left, how = winner.how }
			return true
		end
		local fine, by = final()
		if not fine then
			-- what it beat may still be fine; and put right, so may this one
			local I = again()
			if winner.best.furn then furn = winner.best.furn end
			I.s, I.used = playSum(I.D)
			winner = nil
			for k = 0, math.min(#past - 1, X.start and 2 or 5) do
				winner = past[X.start and k == 2 and 1 or #past - k]
				if final() then break end
				winner = nil
			end
			-- without the item at fault
			for _, l in ipairs({ I.D.once, I.D.loop, I.D.cash, I.D.dups }) do for i = #l, 1, -1 do if l[i].id == by then table.remove(l, i) end end end
			if #I.D.loop == 0 then I.D.laps = 1 end
			I.s, I.used = playSum(I.D)
			local safe = winner
			strict = false
			if I.s > -INF and #I.used > 0 and not (X.start and winner) and challenge(I, 10) then
				strict = true
				if not final() then winner = safe end
			end
			strict = true
			if not winner then for n = 1, math.min(#ideas, 16) do if challenge(ideas[n], n == 1 and 90 or 20) and n >= 3 then break end end end
		end
	end
	if winner then
		do                                                         -- nothing that's in the base is "left out"
			local inIt, l = {}, {}
			for _, e in ipairs(winner.list) do inIt[e.id] = true end
			for _, x in ipairs(winner.left) do if not inIt[x.id] then l[#l + 1] = x end end
			for _, u in ipairs(twins) do if not inIt[u.id] and X.owned(u.id) > 0 then l[#l + 1] = { id = u.id, why = "an ore only gets this upgrade once, and a better version of it is in" } end end
			winner.left = l
		end
		P.late = X.start and X.start.late or false
		for _, e in ipairs(winner.list) do for _, d in ipairs(drop) do if d.glitch and d.id == e.id then P.late = true end end end
		best = winner.best
		for _, k in ipairs({ "list", "result", "tries", "design", "furnace", "cost", "plate", "polish", "left" }) do P[k] = winner[k] end
		if X.goal then                                              -- outside, income means income
			local function show() P.result.score, P.result.income = P.result.income, P.result.earns end
			local polish = P.polish
			P.polish = polish and function()
				P.result.income = P.result.score
				polish()
				show()
			end
			show()
		end
		if not X.lazy then P.polish() end
		return P
	end
	P.list = nil
	P.why = "couldn't find a layout that works" .. (P.lastWhy and (": " .. P.lastWhy) or "")
	return P
end

------------------------------------------------------------------------------------------------ base builder
-- Feeds the planner with your real items, stats and base, then puts its design down. Building: remember the base that's
-- there (also in GardenOfEden/enos/oldbase.json), take it all back to the inventory, place the design in a few big
-- requests, try anything refused once more. Then it measures: if the money coming in is lower than before once the
-- new base has warmed up, the old base goes back.
do
	GS.buildSpend, GS.buildUndo, GS.buildAuto, GS.baseIsOurs, GS.buildTrade, GS.buildTune, GS.buildRebirth = 50, true, false, false, 0, false, true
	GF.lossText, GF.jumpText, GF.tuneText = "-", "-", "off"
	local LEARNED = CACHE .. "/enos/caution.json"
	GF.builderText, GF.designText, GF.nowText, GF.gainText = "-", "No design yet. Press Design My Base: nothing is placed until you press Build It.", "-", "-"
	local OLD_FILE = CACHE .. "/enos/oldbase.json"
	local lib = {}
	do
		local function get(name, f)
			local ok, m = pcall(function() return require(f()) end)
			lib[name] = ok and type(m) == "table" and m or nil
		end
		local RL, CL = ReplicatedStorage.Libraries, nil
		pcall(function() CL = game:GetService("ReplicatedFirst").Client.Libraries end)
		get("OreSim", function() return RL.OreSim end)
		get("WingPoint", function() return RL.WingPoint end)
		get("ItemStates", function() return RL.ItemStates end)
		get("Stats", function() return CL.Stats end)
		get("ItemValues", function() return CL.ItemValues end)
		get("Known", function() return ReplicatedStorage.Data.Stats end)
		get("Winter", function() return RL.Winter end)
		get("Halloween", function() return RL.Halloween end)
		get("IceFishing", function() return RL.IceFishing end)
		get("Challenges", function() return RL.Challenges end)
	end
	local function plate()
		local base = E.base()
		local p = base and base:FindFirstChild("Base")
		return p and p:IsA("BasePart") and p or nil
	end
	local function main() return LocalPlayer:GetAttribute("World") == nil end
	-- The challenge you're in: its name and its rules (Libraries.Challenges), or nil. Placing an item of a tier it doesn't
	-- allow would cancel it, so nothing here ever does.
	E.challenge = function()
		local name = E.getU("Challenges", "Active")
		if type(name) ~= "string" or name == "" then return nil end
		return name, lib.Challenges and lib.Challenges.Data and lib.Challenges.Data[name] or nil
	end
	local function forbidden(it)
		local name, rules = E.challenge()
		if not name or not it then return false end
		local tiers = rules and rules.AllowedTiers or { true, true, true, true }
		return not tiers[it.Tier]
	end
	local function stat(name, default)
		-- the game's lookup waits for ever on a stat it doesn't have
		if not (lib.Known and lib.Known[name] ~= nil) then return default end
		local ok, v = pcall(function() return lib.Stats.GetValue(name) end)
		return ok and v ~= nil and v or default
	end
	-- Never hold a frame up: some sums, then let the game draw. FAST while you're waiting for it (a button, a new life with
	-- nothing on the base), SLOW for what goes on in the background.
	local FAST, SLOW = 0.04, 0.01
	do
		local gameTime = 0.008                                   -- a frame's own work without the sums, measured
		E.room = function(cap, fps) return math.clamp(1 / fps - gameTime, 0.003, cap) end
		E.pause = function()
			local t = os.clock()
			task.wait()
			local back = os.clock()
			gameTime = gameTime * 0.8 + math.min(back - t, 0.1) * 0.2
			return back
		end
		E.pace = function() return gameTime end
	end
	local lastBreath, slice = os.clock(), SLOW
	local sumsFor                                                -- the life the sums are about: a new one makes them pointless
	local function breathe()
		if os.clock() - lastBreath > E.room(slice, slice >= FAST and 30 or 55) then
			lastBreath = E.pause()
			if sumsFor and E.life() ~= sumsFor then error("a new life began", 0) end
		end
	end
	local function atSpeed(speed, f)
		local was, wasFor = slice, sumsFor
		slice, sumsFor, lastBreath = speed, E.life(), os.clock()
		local r = table.pack(pcall(f))
		slice, sumsFor = was, wasFor
		if not r[1] then error(r[2], 0) end
		return table.unpack(r, 2, r.n)
	end
	local itemFacts = {}                                         -- how items fit a line: worked out once, kept by the planner
	local function folders()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/enos") then makefolder(CACHE .. "/enos") end
		end
	end

	-- Watching the real ores: the server tells the game which were sold, which destroyed and which are burning (OreWire's
	-- "OreDelta" packets, read the way Client.Libraries.Items does). Only ores from your own droppers, and only counted.
	local FX_NAMES = { "Fire", "Poison", "Overload", "Hungry Pyre", "Plasma", "Shadowflame", "Purity Particles", "Destroy Immunity", "Sparkles", "Mass Force", "Marked for Death", "Frightened",
		"Static Shock", "Sparkling", "Spider Spires", "Mysterious Collisions", "Rougher Times" }
	local KILLERS = { Fire = true, Poison = true, Overload = true }
	local watch = { live = {}, done = 0, lost = 0, by = {}, from = 0, from_ = {} }      -- from_: the same for each dropper
	E.note = E.note or function() end                            -- the data log listens here (see "data log"); everything below only tells it
	E.oreWatch = watch
	local function resetOres() if watch.tap then watch.tap.ores, watch.tap.live = {}, 0 end watch.live, watch.done, watch.lost, watch.by, watch.from, watch.mine, watch.from_, watch.due = {}, 0, 0, {}, os.clock(), nil, {}, nil end
	watch.stat = { packets = 0, spawned = 0, mine = 0, gone = 0, from = {}, samples = {} }
	-- should the game ever name droppers by something other than their Id: look for what it does use, once
	local function learnNames()
		local stat, folder = watch.stat, E.itemsFolder()
		if watch.alias or not folder then return end
		watch.alias = {}
		local wanted = {}
		for id in pairs(stat.from) do wanted[tostring(id)] = true end
		for _, m in ipairs(folder:GetChildren()) do
			local uid = m:GetAttribute("Id")
			local ok, all = pcall(function() return m:GetAttributes() end)
			for k, v in pairs(ok and type(all) == "table" and all or {}) do
				if k ~= "Id" and uid ~= nil and wanted[tostring(v)] then watch.alias[tostring(v)] = tostring(uid) end
			end
		end
	end
	local function isMine(dropper)
		if not watch.mine or os.clock() - watch.mineAt > 5 then
			watch.mine, watch.mineAt = {}, os.clock()
			for _, id in ipairs(E.baseItemIds()) do watch.mine[tostring(id)] = true end
		end
		local name = tostring(dropper)
		return watch.mine[name] == true or watch.alias ~= nil and watch.alias[name] ~= nil
	end
	-- An ore that's done. Most sales aren't announced: the ore just goes, like one that's destroyed. But it goes when it has had the time to
	-- reach the furnace (watch.due: seconds by dropper, from the sums); whatever goes well before that never got there.
	local function finished(ore, lost)
		watch.done += 1
		local w = watch.from_[tostring(ore.from)]
		if not w then w = { done = 0, lost = 0 } watch.from_[tostring(ore.from)] = w end
		w.done += 1
		if not lost then return end
		watch.lost += 1
		w.lost += 1
		local why, now = "nothing seen on it", os.clock()
		-- nothing in the game kills sooner than this after it's put on
		for name, e in pairs(ore.on) do if (e.off == nil or now - e.off < 0.3) and now - e.at > 1.8 then why = name end end
		watch.by[why] = (watch.by[why] or 0) + 1
	end
	local function readOres(b)
		local len, at = buffer.len(b), 0
		local sim = lib.OreSim and lib.OreSim.Config and lib.OreSim.Config.ServerAuthority == true
		local function u8() local v = buffer.readu8(b, at) at += 1 return v end
		local function u16() local v = buffer.readu16(b, at) at += 2 return v end
		local function u32() local v = buffer.readu32(b, at) at += 4 return v end
		if len < 8 then return end
		local n = u16()
		if sim then at += 8 end
		for _ = 1, n do
			local id, from = u32(), u32()
			if sim then at += 3 end
			local stat = watch.stat
			stat.spawned += 1
			if stat.n == nil or stat.n < 40 then if stat.from[from] == nil then stat.n = (stat.n or 0) + 1 end stat.from[from] = true end
			if isMine(from) then
				stat.mine += 1
				if watch.alias and watch.alias[tostring(from)] then from = watch.alias[tostring(from)] end
				watch.live[id] = { from = from, on = {}, at = os.clock() }
				local tap = watch.tap
				local kind = tap and tap.kind[tonumber(from) or from]
				if kind then
					tap.count[kind] = (tap.count[kind] or 0) + 1
					if tap.live < 16 and os.clock() >= (tap.next[kind] or 0) and not E.baseBusy then
						local n = (tap.n[kind] or 0) + 1
						tap.n[kind], tap.next[kind], tap.live = n, os.clock() + math.min(15 + n * 3, 300), tap.live + 1
						tap.ores[id] = { from = from, kind = kind, base = tap.base, at = os.clock(), log = {}, fx = {} }
					end
				end
				local rec = watch.rec
				if rec and rec.n < rec.most and (rec.per[from] or 0) < rec.each then
					rec.n += 1
					rec.per[from] = (rec.per[from] or 0) + 1
					rec.all = rec.all or {}
					rec.ores[id] = { from = from, at = os.clock(), log = {}, fx = {} }
					rec.all[rec.n] = rec.ores[id]
				end
			end
		end
		for _ = 1, u16() do
			local oid = u32()
			local ore = watch.live[oid]
			local seen = watch.rec and watch.rec.ores[oid]
			local tap = watch.tap
			local also = tap and tap.ores[oid]
			local f = u8()
			if bit32.btest(f, 1) then
				local m, x = buffer.readf64(b, at), nil
				at += 8
				x = buffer.readi32(b, at)
				if x == -2147483648 then x = buffer.readf64(b, at + 4) at += 12 else at += 4 end
				if seen and m > 0 and #seen.log < 400 then seen.log[#seen.log + 1] = { math.floor((os.clock() - seen.at) * 100 + 0.5) / 100, math.floor((math.log10(m) + x) * 1e4 + 0.5) / 1e4 } end
				if also and m > 0 and #also.log < 400 then also.log[#also.log + 1] = { math.floor((os.clock() - also.at) * 100 + 0.5) / 100, math.floor((math.log10(m) + x) * 1e4 + 0.5) / 1e4 } end
				if sim then at += 2 end
			end
			if also and bit32.btest(f, 2) then
				also.sold = math.floor((os.clock() - also.at) * 100 + 0.5) / 100
				tap.ores[oid], tap.live, tap.done[#tap.done + 1] = nil, tap.live - 1, also
			end
			if bit32.btest(f, 2) then at += 4; if ore then watch.live[oid] = nil if not E.baseBusy then finished(ore, false) end end if seen then seen.sold = math.floor((os.clock() - seen.at) * 100 + 0.5) / 100 seen.gone = seen.sold watch.rec.ores[oid] = nil watch.rec.done += 1 end end
			if bit32.btest(f, 4) then at += 8 end
			if bit32.btest(f, 8) then
				for _ = 1, u8() do
					local k = u8()
					local kind = bit32.band(k, 127)
					at += (kind == 1 or kind == 2) and 12 or kind == 5 and 2 or 4
					if bit32.btest(k, 128) then at += 4 end
				end
			end
			if bit32.btest(f, 16) then
				for _ = 1, u8() do
					local k = u8()
					local name = FX_NAMES[bit32.band(k, 127)]
					if seen and #seen.fx < 60 then seen.fx[#seen.fx + 1] = { math.floor((os.clock() - seen.at) * 100 + 0.5) / 100, name or k, bit32.btest(k, 128) and 1 or 0 } end
					if also and #also.fx < 60 then also.fx[#also.fx + 1] = { math.floor((os.clock() - also.at) * 100 + 0.5) / 100, name or k, bit32.btest(k, 128) and 1 or 0 } end
					if ore and name and KILLERS[name] then
						if bit32.btest(k, 128) then ore.on[name] = { at = os.clock() } elseif ore.on[name] then ore.on[name].off = os.clock() end
					end
				end
			end
		end
		if at + 2 > len then return end
		local before, gone = 0, {}
		for _ in pairs(watch.live) do before += 1 end
		for _ = 1, u16() do
			local id = u32()
			local ore = watch.live[id]
			local seen = watch.rec and watch.rec.ores[id]
			if seen then
				seen.gone = math.floor((os.clock() - seen.at) * 100 + 0.5) / 100
				watch.rec.ores[id] = nil
				watch.rec.done += 1
			end
			if ore then
				watch.live[id] = nil
				local due = watch.due and watch.due[tostring(ore.from)]
				ore.early = due and os.clock() - ore.at < due * 0.9 - 1
				if due then gone[#gone + 1] = ore end                 -- without a time to go by it says nothing
				local tap = watch.tap
				local also = tap and tap.ores[id]
				if also then
					also.gone, also.due, also.early = math.floor((os.clock() - also.at) * 100 + 0.5) / 100, due, ore.early or nil
					tap.ores[id], tap.live = nil, tap.live - 1
					if not (E.baseBusy or E.reining) then tap.done[#tap.done + 1] = also end
				end
			end
		end
		-- Ores that all go at once, or while the base is being changed, weren't destroyed by anything on it: the base was cleared.
		-- They say nothing, and least of all that whatever happened to burn just then had killed them.
		local unsold = 0
		for _, ore in ipairs(gone) do if ore.early then unsold += 1 end end
		if E.baseBusy or E.reining or os.clock() - watch.from < 1.5 or unsold >= 6 and unsold >= before * 0.25 then return end
		for _, ore in ipairs(gone) do finished(ore, ore.early) end
	end
	local function onOres(...)
		local b, stat = nil, watch.stat
		stat.packets += 1
		for i = 1, select("#", ...) do local v = select(i, ...) if typeof(v) == "buffer" then b = v break end end
		if not b then stat.shape = typeof((...)) return end
		if watch.rec and #stat.samples < 6 and buffer.len(b) <= 1500 then
			stat.samples[#stat.samples + 1] = (string.gsub(buffer.tostring(b), ".", function(c) return string.format("%02x", string.byte(c)) end))
		end
		local ok, err = pcall(readOres, b)
		if not ok then stat.err = tostring(err) end
		if not ok and not watch.failed then watch.failed = true; elog("builder: ore packets: " .. tostring(err)) end
	end
	-- share of your ores that were destroyed, and by what; nil until enough have finished
	E.oreLosses = function(least)
		if watch.done < (least or 40) then return nil, nil, watch.done end
		local top, most
		for why, n in pairs(watch.by) do if KILLERS[why] and (not most or n > most) then top, most = why, n end end
		return watch.lost / watch.done, top, watch.done, most and most / watch.done or 0
	end
	-- What your real base teaches. When more ores burn than the sums say, the cure isn't quick enough: from then on it has to come
	-- sooner (caution: a step for each effect). Only when the cure right behind it doesn't help either is an item left out.
	local learned
	local STEPS = { 0.5, 0.35, 0.22 }
	local function lessons()
		if not learned then
			local ok, t = pcall(function() return isfile(LEARNED) and HttpService:JSONDecode(readfile(LEARNED)) end)
			learned = ok and type(t) == "table" and t.v == 2 and t or { v = 2 }      -- (1 was learned from ores that had only been sold)
			learned.level, learned.bans = type(learned.level) == "table" and learned.level or {}, type(learned.bans) == "table" and learned.bans or {}
		end
		return learned
	end
	local function bans() return lessons().bans end
	local function keepLessons() pcall(function() folders(); writefile(LEARNED, HttpService:JSONEncode(lessons())) end) end
	local function wary()
		local out = {}
		for name, l in pairs(lessons().level) do out[name] = STEPS[math.clamp(tonumber(l) or 1, 1, #STEPS)] end
		return out
	end
	GF.forgetLearned = function()
		learned = { v = 2, level = {}, bans = {} }
		keepLessons()
		GF.builderText = "forgotten: every item may be used again"
	end

	-- log10 of the money a life starts with (the StartingMoney stat is only the upgrade's level)
	E.startMoney = function()
		local ok, v = pcall(function() return E.Prog.CalculateStartingMoney(LocalPlayer) end)
		return ok and v ~= nil and E.lg(v) or -math.huge
	end
	local meter = { from = os.clock() }
	local function unearned() meter = { from = os.clock() } end
	local function metering()
		local m = E.lg(E.money())
		local was = meter.last
		meter.last = m
		if not (m and was) or m <= was then return end
		local now = os.clock()
		meter[#meter + 1] = { now, m + math.log10(1 - 10 ^ (was - m)) }
		if #meter > 4000 then table.move(meter, 1001, #meter, 1) for i = #meter, #meter - 999, -1 do meter[i] = nil end end
	end
	-- log10 a second over the last `sec` seconds, nil when the base hasn't stood that long, -inf when nothing came in
	E.earned = function(sec)
		local now = os.clock()
		if now - meter.from < sec then return nil end
		local top, sum = -math.huge, 0
		for i = #meter, 1, -1 do if meter[i][1] < now - sec then break end top = math.max(top, meter[i][2]) end
		if top == -math.huge then return top end
		for i = #meter, 1, -1 do if meter[i][1] < now - sec then break end sum += 10 ^ (meter[i][2] - top) end
		return top + math.log10(sum / sec)
	end
	task.spawn(function()
		local alive = true
		root:add(function() alive = false end)
		while alive do task.wait(0.1) pcall(metering) end
	end)
	-- With next to nothing, all of it goes into the first dropper and furnace: they're worth it within seconds
	local POOR = 2.5
	local barred = {}
	local retry = { fails = 0, at = -1e4 }                      -- designs that didn't work out, and when to try the next
	E.bar = function(id, why) barred[tostring(id)] = { till = os.clock() + 600, why = why or "the game wouldn't place it just now" } end
	E.isBarred = function(id) local b = barred[tostring(id)] return b ~= nil and os.clock() < b.till end
	local function allBans()
		local out = table.clone(bans())
		for id, b in pairs(barred) do if os.clock() < b.till then out[id] = b.why end end
		return out
	end
	-- everything the planner works with
	E.builderInput = function()
		if not (lib.OreSim and lib.OreSim.Layout and lib.OreSim.Bake) then return nil, "the game's ore simulator isn't loaded" end
		local p = plate()
		if not p then return nil, "you have no base yet" end
		local okM, raw = pcall(function() return E.Items.GetItemMap() end)
		local okL, lanes = pcall(function() return lib.OreSim.Lanes() end)
		if not (okM and okL and type(raw) == "table" and type(lanes) == "table") then return nil, "the item list isn't loaded" end
		local map, owned = {}, {}
		for id, it in pairs(raw) do map[tostring(id)] = it end
		local money = E.lg(E.money()) or -math.huge
		local X = { Layout = lib.OreSim.Layout, Bake = lib.OreSim.Bake, Lanes = lanes, map = map, lg = E.lg, breathe = breathe, describe = E.describeEffect,
			plateX = p.Size.X, plateZ = p.Size.Z, limit = math.max(E.oreLimit() * 0.95, 1),
			budget = GS.buildSpend > 0 and money + math.log10(GS.buildSpend / 100) or -math.huge,
			speed = (tonumber(stat("ConveyorSpeed", 1)) or 1) * (tonumber(ReplicatedStorage:GetAttribute("Speed")) or 1),
			cashSpeed = tonumber(stat("CashgradeSpeed", 0)) or 0,
			cashAdd = E.lg(stat("CashgradeLimit", 0)) or -math.huge, cashLow = E.lg(stat("CashgradeCap", 0)) or -math.huge,
			cache = itemFacts, safe = 0.7, again = true, bans = allBans(), wary = wary(), name = E.nameOf, buttons = GS.holdButtons == true, trade = -math.log10(1 - math.clamp(GS.buildTrade, 0, 50) / 100),
			furnaceBuff = math.max(E.lg(stat("ProcessorBuff", 1)) or 0, 0) }
		if GS.buildSpend > 0 and money < 3.5 then X.budget = money + 1e-9 end
		if retry.fails > 0 then X.random = Random.new(retry.fails * 13 + 1) end        -- not the same design again
		if X.budget < POOR then X.onOne = 1.001 end
		X.owned = function(id)
			local n = owned[id]
			if not n then n = forbidden(map[id]) and 0 or E.owned(id); owned[id] = n end
			return n
		end
		if E.inRun and (E.inRun() or E.climbing) then                -- a run is against the clock: all the money works
			X.budget, X.purse, X.minBelts = money + math.log10(0.97), money + math.log10(0.99), 2
			if money < POOR then X.budget, X.purse = money + 1e-7, money + 1e-7 end      -- the first dropper and furnace can take the last dollar
			X.onOne = E.runPace.onOne                                  -- how much of it may go on one kind of item: 1 / this
			X.hurry, X.fill, X.shuffle, X.buttons = E.runPace.hurry * (E.run and E.run.climb or E.runPace.climb), E.runPace.fill, E.runPace.tries, true
			X.basket = E.run and E.run.basket or nil                   -- last time's choices: the search starts there
			if E.run then E.run.rng = E.run.rng or Random.new() X.random = E.run.rng end      -- every look tries something different
			X.worth = E.run and E.run.worth or nil
			X.fresh = true                                             -- and from scratch too: last time's can be a dead end
		end
		-- how much of the collection you have, the way its own bonus counts it: every item once, Exclusives left out
		do
			local have, all = 0, 0
			for id, it in pairs(map) do
				if it.Tier ~= 99 and it.Tier ~= 100 and not it.CollectionHidden and not it.Hidden then
					all += 1
					if E.owned(id) > 0 then have += 1 end
				end
			end
			X.collection = all > 0 and have / all or 0
		end
		if E.farming and E.farming() and not E.climbing then
			X.budget, X.buttons = -math.huge, true
			X.goal = { need = E.lg(E.price()) or 0, skips = 0 }
			X.age = math.clamp(E.farm.lasted or 90, 20, 1800)         -- how old its items get in one life
		end
		-- bonuses that go by what you've done, worked out the way the game's own descriptions do
		X.scaling = function(name, a)
			local function num(group, key) return tonumber((E.getU(group, key))) or 0 end
			if name == "Dedicated" then return ((tonumber(a[1]) or 1) - 1) * math.sqrt(math.min(num("GameStats", "Playtime") / 86400 / math.max(tonumber(a[2]) or 1, 1e-9), 1)) + 1
			elseif name == "Robux Scaling" then
				local spent = num("GameStats", "RobuxSpent")
				return 1 + 0.1 * math.clamp(spent > 0 and math.log10(spent) * 5 / 3 or 0, 0, 5)
			elseif name == "Gift Scaling" then
				local g = math.clamp(math.log10(num("GameStats", "RobuxGifted") + 10), 0, 4)
				return g <= 1 and 1 + g or g
			elseif name == "Stuffing Scaling" then return math.min((tonumber(a[1]) or 0) * math.floor(math.max(num("Thanksgiving", "Fed"), 0) / math.max(tonumber(a[2]) or 1, 1e-9)) + 1, tonumber(a[3]) or math.huge)
			elseif name == "Shadowflame" then
				return (num("GameStats", "Reincarnation") ^ (5 / 6) + num("GameStats", "PreAlphaReincarnations") * (tonumber(a[3]) or 2)) / 100 * (tonumber(a[1]) or 1) + 1
			elseif name == "Knock Scaling" then return lib.Halloween.KnockBonus(a[1], num("Halloween", lib.Halloween.TrickOrTreat.Prizes[a[1]].Count))
			elseif name == "Wish Scaling" then return lib.Winter.WellBonus(num("Winter", "StormGifts"))
			elseif name == "Skill Scaling" then return lib.Winter.ObbyBonus(num("Winter", "ObbyBest"))
			elseif name == "Flawless Scaling" then
				if table.find(lib.Winter.Minigames.Order, a[1]) then return lib.Winter.FlawlessBonus(num("Winter", "Flawless" .. a[1])) end
				return lib.Halloween.FlawlessBonus(num("Halloween", "Flawless" .. a[1]))
			elseif name == "Fish Scaling" or name == "Unique Fish Scaling" then
				local F = lib.IceFishing
				local c = F.Counts(E.getU("Winter", "FishCaught"))
				return F.FishBonus(name == "Fish Scaling" and F.Total(c) or F.Unique(c), a[1], a[2])
			end
			return nil
		end
		X.shop = function(it) local t = E.Tiers and E.Tiers[it.Tier] return type(t) == "table" and t.Shop == "Money" end
		do                                                         -- how many different Fusions, Evolutions, Reignited... you could have standing
			local n = 0
			for id, it in pairs(map) do
				local tier = E.Tiers and E.Tiers[it.Tier]
				local name = type(tier) == "table" and tostring(tier.Name) or ""
				if E.owned(id) > 0 and (name:find("Fusion") or name:find("Evolution") or name:find("Reignited") or name:find("Conglomeration")) then n += 1 end
			end
			X.smart = n * 0.6
		end
		X.shiny = function(id)
			local ok, m = pcall(function() return lib.ItemValues.ShinyMultiplier(id) end)
			return ok and tonumber(m) and tonumber(m) > 0 and tonumber(m) or 1
		end
		X.read = function(s) local ok, w = pcall(lib.WingPoint.new, s) return ok and w or nil end
		X.number = function(l)                                      -- a WingPoint as text, the way filters store it
			local e = math.floor(l)
			return ("%.6ge%+d"):format(10 ^ (l - e), e)
		end
		X.oreSize = function(id)
			local s = map[id].OreSize
			return typeof(s) == "Vector3" and s.X or tonumber(s) or 1
		end
		X.default = function(id)
			local t = map[id].SpecialTags
			if type(t) ~= "table" then return nil end
			if t["Lap Counter"] then return 5 end
			if t["Ore Filter"] then return "1e+300~1" end
			local ok, v = pcall(function() return lib.ItemStates.Default(map[id]) end)
			return ok and v or nil
		end
		-- belts are tested with the smallest and biggest ore your droppers make
		X.measure = function()
		local lo, hi
		for id, it in pairs(map) do
			if it.Type == "Dropper" and (X.owned(id) > 0 or (X.shop(it) and E.lg(it.Cost) and E.lg(it.Cost) <= X.budget)) then
				local s = X.oreSize(id)
				lo, hi = math.min(lo or s, s), math.max(hi or s, s)
			end
		end
		X.sizes = lo and (hi > lo + 0.05 and { lo, hi } or { lo }) or { 1 }
		end
		X.measure()
		if E.run and E.run.tweak then E.run.tweak(X) end
		return X
	end

	-- Every item's real data in one file, for tuning the builder outside the game: prices, values, limits, effects, sizes,
	-- shapes and how many you own. Nothing about who you are. One JSON line per item; written by itself once per game version.
	local CATALOGUE = CACHE .. "/enos/catalogue.jsonl"
	GF.catalogueText = "-"
	local function plain(v, depth)
		local t = typeof(v)
		if t == "number" then
			if v ~= v then return { ["$"] = "nan" } end
			if v == math.huge or v == -math.huge then return { ["$"] = v > 0 and "inf" or "-inf" } end
			return v
		end
		if t == "string" or t == "boolean" then return v end
		if t == "Vector3" then return { ["$v"] = { v.X, v.Y, v.Z } } end
		if t == "EnumItem" then return v.Name end
		if t ~= "table" or depth > 8 then return nil end
		if type(rawget(v, "Mantissa")) == "number" and type(rawget(v, "Exponent")) == "number" then
			local l = E.lg(v)
			return { ["$l"] = l == -math.huge and "0" or l }
		end
		local n, strings, count = #v, true, 0
		for k in pairs(v) do count += 1; if type(k) ~= "string" then strings = false end end
		if count == 0 then return { ["$p"] = {} } end
		if count == n then
			local out, whole = {}, true
			for i = 1, n do out[i] = plain(v[i], depth + 1); if out[i] == nil then whole = false break end end
			if whole then return out end
		elseif strings then
			local out = {}
			for k, x in pairs(v) do out[k] = plain(x, depth + 1) end
			return next(out) ~= nil and out or { ["$p"] = {} }
		end
		local out = {}                                             -- lists with holes and the like: as pairs
		for k, x in pairs(v) do
			local key, val = plain(k, depth + 1), plain(x, depth + 1)
			if key ~= nil and val ~= nil then out[#out + 1] = { key, val } end
		end
		return { ["$p"] = out }
	end
	E.saveCatalogue = function()
		local X, why = E.builderInput()
		if not X then GF.catalogueText = tostring(why) return false end
		GF.catalogueText = "saving..."
		local stats, tiers, scaling = {}, {}, {}
		for name in pairs(lib.Known or {}) do local v = stat(name, nil) if v ~= nil then stats[name] = plain(v, 1) end end
		for k, t in pairs(E.Tiers or {}) do if type(t) == "table" then tiers[tostring(k)] = { Name = t.Name, Shop = t.Shop, Order = t.Order, Multiplier = t.Multiplier } end end
		local ok, err = pcall(atSpeed, SLOW, function()
			local lines = { HttpService:JSONEncode({ what = "head", version = game.PlaceVersion, stats = stats, tiers = tiers, plateX = X.plateX, plateZ = X.plateZ, speed = X.speed, cashSpeed = X.cashSpeed,
				cashAdd = X.cashAdd > -math.huge and X.cashAdd or nil, cashLow = X.cashLow > -math.huge and X.cashLow or nil, furnaceBuff = X.furnaceBuff, limit = E.oreLimit(), life = E.life(), ascension = E.ascension() }) }
			local ids = {}
			for id in pairs(X.map) do ids[#ids + 1] = id end
			table.sort(ids, function(a, b) return (tonumber(a) or 0) < (tonumber(b) or 0) end)
			for _, id in ipairs(ids) do
				breathe()
				local it, info = X.map[id], {}
				for k, v in pairs(it) do if type(k) == "string" then info[k] = plain(v, 1) end end
				local bonus = {}
				for z = 0, 8 do
					local tags = it["SpecialTags" .. (z > 0 and z or "")]
					for name, args in pairs(type(tags) == "table" and tags or {}) do
						local okS, m = pcall(X.scaling, string.gsub(name, "<%d+>$", ""), type(args) == "table" and args or { args })
						if okS and tonumber(m) then bonus[name] = m end
					end
				end
				lines[#lines + 1] = HttpService:JSONEncode({ what = "item", id = id, info = info, lanes = X.Lanes[tonumber(id) or 0], owned = E.owned(id), shiny = X.shiny(id), oreSize = X.oreSize(id), bonus = next(bonus) and bonus or nil })
			end
			folders()
			writefile(CATALOGUE, table.concat(lines, "\n"))
			GF.catalogueText = ("saved: %d items"):format(#ids)
		end)
		if not ok then GF.catalogueText = "couldn't save: " .. tostring(err); elog("catalogue: " .. tostring(err)) end
		return ok
	end
	GF.saveCatalogue = function() GF.queue(E.saveCatalogue) end
	task.spawn(function()
		task.wait(25)
		local mark = CACHE .. "/enos/catalogue.version"
		local now = tostring(game.PlaceVersion) .. "/1"
		local ok, had = pcall(function() return isfile(mark) and isfile(CATALOGUE) and readfile(mark) end)
		if ok and had == now then GF.catalogueText = "up to date" return end
		for _ = 1, 20 do
			if E.saveCatalogue() then pcall(writefile, mark, now) return end
			task.wait(15)
		end
	end)

	-- your base as a list: { id, x, z, r, state } from the plate's centre
	E.readBase = function()
		local p, folder = plate(), E.itemsFolder()
		local out = {}
		if not (p and folder and main()) then return out end
		for _, m in ipairs(folder:GetChildren()) do
			local box = m:FindFirstChild("Hitbox") or m.PrimaryPart
			if box and m:GetAttribute("Id") ~= nil then
				local cf = p.CFrame:ToObjectSpace(box.CFrame)
				local look = cf.LookVector
				out[#out + 1] = { id = m.Name, uid = m:GetAttribute("Id"), x = math.floor(cf.X / 1.5 + 0.5) * 1.5, z = math.floor(cf.Z / 1.5 + 0.5) * 1.5,
					r = look.Z < -0.5 and 0 or look.X < -0.5 and 1 or look.Z > 0.5 and 2 or 3, state = m:GetAttribute("State") }
			end
		end
		return out
	end

	local function perSecond(l) return l and l > -math.huge and ("$" .. E.short({ Mantissa = 1, Exponent = l }) .. "/s") or "nothing" end
	local function describe(P, X)
		local D, R = P.design, P.result
		local n = {}
		for _, e in ipairs(P.list) do local k = e.role .. ":" .. e.id; n[k] = (n[k] or 0) + 1 end
		local out = {}
		local function names(role)
			local t = {}
			for k, c in pairs(n) do
				local r, id = string.match(k, "^(.-):(.+)$")
				if r == role then t[#t + 1] = (c > 1 and c .. " x " or "") .. E.nameOf(id) end
			end
			table.sort(t)
			return table.concat(t, ", ")
		end
		local function these(list)
			local t = {}
			for _, u in ipairs(list) do t[#t + 1] = ((u.row or 1) > 1 and u.row .. " x " or "") .. E.nameOf(u.id) end
			return table.concat(t, ", ")
		end
		out[#out + 1] = "<b>Droppers</b>  " .. names("dropper")
		if #D.cash > 0 then out[#out + 1] = "<b>First loop, up to the cash limit</b>  " .. these(D.cash) end
		if D.laps > 1 then out[#out + 1] = ("<b>Main loop, %d laps</b>  "):format(D.laps) .. these(D.loop) end
		if #D.once > 0 then out[#out + 1] = "<b>Once on the way out</b>  " .. these(D.once) end
		if #D.dups > 0 then out[#out + 1] = "<b>Last, before selling</b>  " .. these(D.dups) end
		if P.side then out[#out + 1] = ("<b>Boost for the whole base</b>  %s feeds %s: every ore is worth %sx"):format(E.nameOf(P.side.who), E.nameOf(P.side.id), E.short(10 ^ P.side.m)) end
		do
			local t = {}
			for _, h in ipairs(P.hops or {}) do if n["link:" .. h.recv.id] then t[#t + 1] = ("%s (%sx)"):format(E.nameOf(h.recv.id), E.short(10 ^ h.v)) end end
			if #t > 0 then out[#out + 1] = "<b>Teleporters that upgrade</b>  " .. table.concat(t, ", ") end
		end
		out[#out + 1] = "<b>Furnace</b>  " .. E.nameOf(P.furnace) .. ((P.plate or 0) < 0.1 and ", its sell part in line with the belt" or "")
		if #(R.notes or {}) > 0 then
			-- effects that would lose ores on their own, and why they don't here
			local t = {}
			for _, note in ipairs(R.notes) do t[#t + 1] = ("%s from %s: %s"):format(tostring(note[2]), E.nameOf(note[1]), tostring(note[3] or "harmless here")) end
			table.sort(t)
			out[#out + 1] = "<b>Harmful effects, handled</b>  " .. table.concat(t, ", ")
		end
		out[#out + 1] = ("<b>Space</b>  %d%% of your base, %d%% of that filled%s"):format(math.ceil(R.share * 100), math.floor(R.filled * 100 + 0.5),
			n["corner:" .. tostring(P.belt and P.belt.id)] and ", lines folded round corners" or "")
		out[#out + 1] = ("%d items, %s per ore, each sells for about $%s, %d of %d ores at once"):format(#P.list, E.duration(R.time),
			E.short({ Mantissa = 1, Exponent = R.high }), math.floor(R.ores + 0.5), math.floor(X.limit + 0.5))
		local buy = {}
		local count = {}
		for _, e in ipairs(P.list) do count[e.id] = (count[e.id] or 0) + 1 end
		for id, c in pairs(count) do if c > X.owned(id) then buy[#buy + 1] = (c - X.owned(id)) .. " x " .. E.nameOf(id) end end
		table.sort(buy)
		if #buy > 0 then out[#out + 1] = "<b>Buys</b>  " .. table.concat(buy, ", ") end
		if D.laps == 1 and not (P.hasLap and P.colours >= 2) then
			out[#out + 1] = "<b>Tip</b>  a Lap Counter and two colours of Sender (2 each) and Receiver (1 each) would let it loop, which usually earns far more"
		end
		if #P.left > 0 then
			local t = {}
			for i, l in ipairs(P.left) do
				if i > 25 then t[#t + 1] = ("and %d more"):format(#P.left - 25) break end
				t[#t + 1] = ("%s (%s)"):format(E.nameOf(l.id), l.why)
			end
			out[#out + 1] = "<b>Left out</b>  " .. table.concat(t, ", ")
		end
		return (table.concat(out, "\n\n"):gsub("&", "&amp;"))
	end

	-- think of a design, and judge the base that's there by the same sums
	local design, working = nil, false
	local function better(a, b) return a.list and (not b.list or a.result.income >= b.result.income) and a or b.list and b or a end
	local function planned(X, now)
		if X.goal or X.purse or X.budget == -math.huge or now and now > X.budget + 3 then return E.planner(X) end
		local S = table.clone(X)
		S.purse, S.budget, S.onOne, S.minBelts, S.fill, S.hurry, S.shuffle, S.fresh = X.budget, X.budget < POOR and X.budget or X.budget + math.log10(0.98), 1.001, 2, 0.6, 0.002, 1500, true
		local P = E.planner(S)
		if P.list and P.result.income < math.min(X.budget + 2.5, 24) then return P end
		return better(P, E.planner(X))
	end
	-- `quick`: leave the packing for later (buildDesign does it when the design is worth building)
	E.designBase = function(quick, speed)
		if working then return nil, "already working on it" end
		if not main() then return nil, "go back to your main base first" end
		working = true
		GF.builderText = "designing..."
		local ok, P, X, now = pcall(atSpeed, speed or FAST, function()
			local X, why = E.builderInput()
			if not X then error(why, 0) end
			X.lazy = quick
			local J = X.purse and E.run.now or E.planner(setmetatable({ judgeOnly = true, safe = 1, again = false }, { __index = X })).judge(E.readBase())
			local share = E.oreLosses()                                  -- what's really being lost counts too
			if share and share > 0.02 and J.lost == 0 and not X.purse then J.income += math.log10(math.max(1 - share, 1e-3)) end
			return planned(X, J.income), X, J
		end)
		working = false
		if not ok then
			if P ~= "a new life began" then elog("builder: " .. tostring(P)) end
			GF.builderText = tostring(P)
			return nil, tostring(P)
		end
		GF.nowText = perSecond(now.income) .. (now.lost > 0 and ("  ·  %d of %d drops get lost%s"):format(now.lost, now.drops, now.why and ": " .. now.why or "") or "")
		if not P.list then
			design = nil
			GF.builderText, GF.gainText = (P.good and "" or "no design: ") .. tostring(P.why), "-"
			GF.designText = (P.good and "Nothing new: " or "No design: ") .. tostring(P.why) .. "."
			return nil, P.why
		end
		design = { P = P, X = X, now = now.income, at = os.clock(), life = E.life() }
		E.note("idea", X.purse and "overlord run" or "builder", P.list, P.result.income, P, X)
		local more = now.income > -math.huge and P.result.income - now.income or math.huge
		GF.gainText = perSecond(P.result.income) .. (more == math.huge and "" or more > 0.0043 and ("  ·  %sx more"):format(E.short({ Mantissa = 1, Exponent = more })) or "  ·  no better than now")
		GF.designText = describe(P, X)
		GF.builderText = "design ready"
		return design
	end
	-- the packing a quick design left out
	E.packDesign = function(speed)
		local D = design
		if not (D and D.P.polish) then return end
		GF.builderText = "packing it tight"
		local ok, err = pcall(atSpeed, speed or FAST, D.P.polish)
		if not ok and err ~= "a new life began" then elog("builder: packing: " .. tostring(err)) end
		if design == D then GF.designText = describe(D.P, D.X) end
		if ok and not D.told then D.told = true E.note("idea", "builder, packed", D.P.list, D.P.result.income, D.P, D.X) end
	end

	-- Are the sums right? Some of your real ores are watched from dropper to furnace, with every change of their value, and
	-- put next to what the sums expect for the same base. Saved in GardenOfEden/enos/orecheck.jsonl: the base's items and
	-- places, the ores' values over time, nothing about you.
	local MEASURED = CACHE .. "/enos/orecheck.jsonl"
	local measuredLines, measuredOf = {}, {}
	GF.measureText = "-"
	E.measureOres = function()
		if watch.rec then return false end
		if not E.Net.ok or not main() then GF.measureText = "go to your main base first" return false end
		local list = E.readBase()
		local X, why = E.builderInput()
		if not X then GF.measureText = tostring(why) return false end
		local drops, mark = 0, 0
		for _, e in ipairs(list) do
			if X.map[e.id] and X.map[e.id].Type == "Dropper" then drops += 1 end
			mark += e.x * 7 + e.z * 13 + e.r + (tonumber(e.id) or 0) * 0.37
		end
		if drops == 0 then GF.measureText = "no droppers on your base" return false end
		local P = E.planner(setmetatable({ judgeOnly = true, safe = 1, again = false }, { __index = X }))
		local J = P.glance(list)
		local rec = { ores = {}, n = 0, done = 0, per = {}, most = 40, each = math.max(math.ceil(40 / drops), 2) }
		watch.rec = rec
		local had = { packets = watch.stat.packets, spawned = watch.stat.spawned }
		watch.stat.samples, watch.stat.err, watch.stat.shape, watch.stat.from, watch.stat.n, why = {}, nil, nil, {}, 0, nil
		if watch.alias and next(watch.alias) == nil then watch.alias = nil end
		local t0, stop = os.clock(), math.clamp((J.time or 60) * 2 + 60, 90, 900)
		local changed = false
		local cash, cashAt = E.lg(E.money()), t0                         -- what really comes in meanwhile
		while os.clock() - t0 < stop and rec.done < rec.most and not changed and not (rec.done >= 12 and os.clock() - t0 > (J.time or 60) * 1.3 + 30) do
			local waited, stat = os.clock() - t0, watch.stat
			if rec.n > 0 then GF.measureText = ("%d on the way, %d of %d through (about %s each)"):format(rec.n - rec.done, rec.done, rec.most, E.duration(J.time or 60))
			elseif waited < 12 then GF.measureText = "waiting for the next ore to drop"
			else
				if stat.spawned - had.spawned > 20 then learnNames() end
				why = stat.packets == had.packets and (E.Net.has and not E.Net.has("OreDelta") and "the game has no ore channel" or "no ore messages from the game")
					or stat.shape and "ore messages in a shape I don't know: " .. tostring(stat.shape)
					or stat.err and "can't read the ore messages: " .. tostring(stat.err)
					or stat.spawned == had.spawned and "messages arrive, but no new ores: are your droppers running?"
					or ("%d ores seen, none from your droppers"):format(stat.spawned - had.spawned)
				GF.measureText = why
				if waited > 45 then break end
			end
			task.wait(1)
			local now = 0
			for _, e in ipairs(E.readBase()) do now += e.x * 7 + e.z * 13 + e.r + (tonumber(e.id) or 0) * 0.37 end
			changed = math.abs(now - mark) > 0.01
		end
		watch.rec = nil
		local cash2, earned = E.lg(E.money()), nil
		if cash and cash2 and cash2 > cash then earned = cash2 + math.log10(math.max(1 - 10 ^ (cash - cash2), 1e-12)) - math.log10(math.max(os.clock() - cashAt, 1)) end
		local ores, stories, gaps = {}, {}, {}
		for _, o in pairs(rec.all or {}) do
			if o.gone then
				local key = tostring(o.from)
				if stories[key] == nil then stories[key] = P.story(list, o.from) or false end
				local s, last = stories[key], o.log[#o.log]
				if s and last and o.sold and s.pay then gaps[#gaps + 1] = last[2] - s.pay end      -- both with the furnace's share in it
				ores[#ores + 1] = { from = o.from, log = o.log, fx = o.fx, sold = o.sold, gone = o.gone }
			end
		end
		if #ores < 3 or #gaps == 0 then
			if changed then GF.measureText = "the base changed while measuring" return false end
			-- what did arrive, so the reason can be found: a few raw ore messages and the numbers on both sides
			local from, stat = {}, watch.stat
			for id in pairs(stat.from) do from[#from + 1] = id end
			local keys = {}
			local folder = E.itemsFolder()
			local first = folder and folder:GetChildren()[1]
			pcall(function() for k, v in pairs(first and first:GetAttributes() or {}) do keys[#keys + 1] = k .. "=" .. typeof(v) end end)
			pcall(function()
				folders()
				measuredLines[#measuredLines + 1] = HttpService:JSONEncode({ kind = "orefail", version = game.PlaceVersion, why = why or "no ores came through", packets = stat.packets - had.packets, spawned = stat.spawned - had.spawned,
					mine = stat.mine, seen = rec.n, through = rec.done, sold = #gaps, ores = table.move(rec.all or {}, 1, math.min(rec.n, 4), 1, {}), shape = stat.shape, err = stat.err, samples = stat.samples, from = from, ids = E.baseItemIds(), keys = keys, time = J.time, waited = os.clock() - t0 })
				writefile(MEASURED, table.concat(measuredLines, "\n"))
			end)
			GF.measureText = (why or ("%d ores followed, only %d got through"):format(rec.n, rec.done)) .. "  ·  details saved"
			return false
		end
		table.sort(gaps)
		local gap = gaps[#gaps // 2 + 1]
		E.oreGap = gap
		local told, shiny = {}, {}
		for k, s in pairs(stories) do if s then told[k] = s end end
		for _, e in ipairs(list) do shiny[e.id] = X.shiny(e.id) end
		local ok, err = pcall(function()
			measuredLines[#measuredLines + 1] = HttpService:JSONEncode({ kind = "orecheck", version = game.PlaceVersion, run = E.challenge() or "", limit = X.limit, speed = X.speed, cashSpeed = X.cashSpeed, furnaceBuff = X.furnaceBuff,
				buttons = X.buttons and true or false, cashAdd = X.cashAdd > -math.huge and X.cashAdd or nil, cashLow = X.cashLow > -math.huge and X.cashLow or nil, earned = earned, took = os.clock() - cashAt, left = E.oreCount and E.oreCount() or nil, sums = J.income > -math.huge and J.income or nil,
				gap = gap, base = list, shiny = shiny, ores = ores, stories = told })
			folders()
			writefile(MEASURED, table.concat(measuredLines, "\n"))
		end)
		if not ok then elog("orecheck: " .. tostring(err)) end
		GF.measureText = (math.abs(gap) < 0.05 and "the sums are right" or ("real ores are worth %sx %s"):format(E.short({ Mantissa = 1, Exponent = math.abs(gap) }), gap > 0 and "more" or "less"))
			.. (earned and J.income > -math.huge and math.abs(earned - J.income) > 0.15 and ("  ·  money comes in %sx %s than they say"):format(E.short({ Mantissa = 1, Exponent = math.abs(earned - J.income) }), earned > J.income and "faster" or "slower") or "")
			.. ("  ·  %d ores, %s"):format(#ores, ok and "saved" or "couldn't save")
		return true
	end
	GF.measureNow = function() GF.queue(function()
		local ok, err = pcall(E.measureOres)
		watch.rec = nil
		if not ok then GF.measureText = "stopped: " .. tostring(err); elog("orecheck: " .. tostring(err)) end
	end) end
	-- by itself: once for the base you have, and now and then in an Overlord run, where the rules matter most
	task.spawn(function()
		local alive, times = true, 0
		root:add(function() alive = false end)
		task.wait(60)
		while alive do
			local inRun = E.inRun ~= nil and E.inRun()
			if times < (inRun and 10 or 1) and E.Net.ok and main() and not E.baseBusy and #E.readBase() > 3 then
				local ok, good = pcall(E.measureOres)
				watch.rec = nil
				if not ok then elog("orecheck: " .. tostring(good)) end
				if good == true then times += 1 end
			end
			task.wait(inRun and 8 or 30)
		end
	end)

	-- putting a list down -----------------------------------------------------------------------------------------
	local function clearBase()
		local folder = E.itemsFolder()
		local ids = E.baseItemIds()
		if #ids > 0 then E.Net.send("WithdrawItem", ids) end
		local t0 = os.clock()
		while folder and #folder:GetChildren() > 0 and os.clock() - t0 < 12 do task.wait(0.1) end
		return not folder or #folder:GetChildren() == 0
	end
	local function putDown(list)
		local p = plate()
		local map = E.Items.GetItemMap()
		local entries = {}
		for _, e in ipairs(list) do
			local it = map[e.id] or map[tonumber(e.id)]
			if it and it.Size then
				entries[#entries + 1] = { Name = e.id, State = e.state, entry = e,
					CFrame = p.CFrame * CFrame.new(e.x, p.Size.Y / 2 + it.Size.Y / 2, e.z) * CFrame.Angles(0, e.r * math.pi / 2, 0) }
			end
		end
		local failed = {}
		local function send(from)
			local missed = {}
			for i = 1, #from, 40 do
				local batch = table.move(from, i, math.min(i + 39, #from), 1, {})
				GF.builderText = ("placing %d of %d"):format(math.min(i + 39, #from), #from)
				local sent = {}
				for k, x in ipairs(batch) do sent[k] = { Name = x.Name, State = x.State, CFrame = x.CFrame } end
				local a, _, d = E.request("PlaceItem", sent)
				for k, entry in ipairs(batch) do
					local done
					if type(d) == "table" then done = type(d[k]) == "table" and d[k].Id ~= nil
					else done = type(a) == "table" and a[k] ~= nil end
					if not done then missed[#missed + 1] = entry end
				end
				if #from > 40 then task.wait(0.1) end
			end
			return missed
		end
		if E.farm.placing and #entries > 40 and not E.farm.slowly then
			local rank = { belt = 1, dropper = 2, loop = 3 }
			table.sort(entries, function(a, b) return (rank[a.entry.role] or 4) < (rank[b.entry.role] or 4) end)
			local parts, open = {}, 0
			for i = 1, #entries, 40 do
				open += 1
				task.spawn(function()
					local ok, missed = pcall(send, table.move(entries, i, math.min(i + 39, #entries), 1, {}))
					parts[i] = ok and missed or {}
					if not ok then elog("placing: " .. tostring(missed)) end
					open -= 1
				end)
			end
			while open > 0 do task.wait() end
			for _, missed in pairs(parts) do for _, x in ipairs(missed) do failed[#failed + 1] = x end end
			if #failed > 5 then E.farm.slowly = true end
		else failed = send(entries) end
		if #failed > 0 then
			task.wait(0.5)
			local again = {}
			for _, entry in ipairs(failed) do for _, m in ipairs(send({ entry })) do again[#again + 1] = m end end
			failed = again
		end
		return #entries - #failed, failed
	end

	local old                                                    -- the base before the last build
	local function keepOld(list)
		old = list
		pcall(function()
			folders()
			writefile(OLD_FILE, HttpService:JSONEncode(list))
		end)
	end
	local function loadOld()
		if old then return old end
		local ok, list = pcall(function() return isfile(OLD_FILE) and HttpService:JSONDecode(readfile(OLD_FILE)) end)
		return ok and type(list) == "table" and #list > 0 and list or nil
	end
	local lastBuild, watching = -1e4, nil
	local lastDesign, fixes                                      -- what was built last; how often it's had to be put right
	GS.baseWasOurs = false
	-- only the difference between what stands and `list`: takes back what has to go, then places what's missing
	local function change(list)
		local folder, want = E.itemsFolder(), {}
		local function key(e) return ("%s|%.1f|%.1f|%d|%s"):format(e.id, e.x, e.z, e.r, tostring(e.state)) end
		for _, e in ipairs(list) do local k = key(e) want[k] = want[k] or {}; table.insert(want[k], e) end
		local gone, stay = {}, {}
		for _, e in ipairs(E.readBase()) do
			local l = want[key(e)]
			if l and l[1] then stay[table.remove(l)] = true else gone[#gone + 1] = e.uid end
		end
		local add = {}
		for _, e in ipairs(list) do if not stay[e] then add[#add + 1] = e end end
		local n = folder and #folder:GetChildren() or 0
		if #gone > 0 then
			E.Net.send("WithdrawItem", gone)
			local t0 = os.clock()
			while folder and #folder:GetChildren() > n - #gone and os.clock() - t0 < 6 do task.wait(0.05) end
			if folder and #folder:GetChildren() > n - #gone then error("an item wouldn't come back to the inventory", 0) end
		end
		if #add == 0 then return 0, {} end
		return putDown(add)
	end
	-- swap the base for `list`, with the placer, the blueprint rebuild and the ore limit kept off it meanwhile
	local function swap(list, what, little)
		local safe, why = E.safeToCall()
		if not safe then GF.builderText = "requests off: " .. why return false end
		if E.baseBusy then GF.builderText = "your base is being rebuilt already" return false end
		do
			local map = E.Items.GetItemMap()
			for _, e in ipairs(list) do
				if forbidden(map[e.id] or map[tonumber(e.id)]) then
					GF.builderText = ("not during the challenge: %s isn't allowed and would cancel it"):format(E.nameOf(e.id))
					return false
				end
			end
		end
		E.baseBusy = true
		local ok, res = pcall(function()
			local t0 = os.clock()
			while E.placing and os.clock() - t0 < 15 do task.wait(0.05) end
			if little then return { change(list) } end
			GF.builderText = "taking the base back to your inventory"
			if not clearBase() then error("the old base wouldn't clear; nothing was placed", 0) end
			task.wait(0.3)
			return { putDown(list) }
		end)
		E.baseBusy = false
		resetOres()
		unearned()
		if not little then lastBuild = os.clock() end
		if not ok then elog("builder: " .. tostring(res)); GF.builderText = tostring(res) return false end
		local n, failed = res[1], res[2]
		E.refusedIds = {}
		for _, f in ipairs(failed) do E.refusedIds[tostring(f.Name)] = true elog("builder: the game refused " .. E.nameOf(f.Name)) end
		do                                                         -- the doctor's copy: what went down, without what was refused
			local no = {}
			for _, f in ipairs(failed) do no[f.entry or f] = true end
			local up = {}
			for _, e in ipairs(list) do if not no[e] then up[#up + 1] = e end end
			E.nowStanding(up)
		end
		if little then return true, #failed end
		GF.builderText = ("%s: %d of %d placed"):format(what, n, #list) .. (#failed > 0 and (", refused: " .. E.nameOf(failed[1].Name)) or "")
		return true, #failed
	end
	local function rateLg(sec) local r = E.earned(sec or 30) return r and r > -math.huge and r or nil end

	-- your own base (not one of Babel's designs) goes back, or `list` when a design has to make way for what it replaced
	E.putBack = function(why, list)
		local ours = list ~= nil and GS.baseWasOurs or false
		list = list or loadOld()
		if not list then GF.builderText = "no old base remembered" return false end
		watching = nil
		local ok = swap(list, why or "your old base is back")
		if ok then GS.baseIsOurs = ours; if GF.markDirty then GF.markDirty() end end
		return ok
	end
	E.buildDesign = function()
		if not design then GF.builderText = "press Design My Base first" return false end
		if os.clock() - design.at > 600 or design.life ~= E.life() then       -- money and items have changed since
			E.designBase()
			if not design then return false end
		end
		if not main() then GF.builderText = "go back to your main base first" return false end
		E.packDesign()
		if design.life ~= E.life() then GF.builderText = "a new life began: designing again" return false end
		local before, rate, D = E.readBase(), rateLg(), design
		GS.baseWasOurs = GS.baseIsOurs
		if #before > 0 and not GS.baseIsOurs then keepOld(before) end
		local ok, refused = swap(D.P.list, "built", E.inRun ~= nil and E.inRun())       -- in a run only what differs is moved: the rest goes on earning
		if not ok then return false end
		if refused > 0 then
			-- a dropper less only means fewer ores. Any other hole in the line loses them all: without that item, and at once
			local map, hole = E.Items.GetItemMap(), nil
			for id in pairs(E.refusedIds or {}) do
				local it = map[id] or map[tonumber(id)]
				if not (it and it.Type == "Dropper") then hole = id E.bar(id) end
			end
			if hole and #before > 0 and GS.buildUndo then
				E.putBack(nil, before)
				E.again()
				GF.builderText = ("the game wouldn't place %s: designing without it"):format(E.nameOf(hole))
				return false
			elseif hole then E.again() end
		end
		GS.baseIsOurs = true
		if E.stopBuild then E.stopBuild() end
		if GF.markDirty then GF.markDirty() end
		lastDesign = { time = D.P.result.time, planned = D.P.result.planned, before = before, at = os.clock(), fixes = fixes }
		-- what it earned before, and never more than the sums give it: a gift or a sale of something else isn't income
		if rate and D.now > -math.huge then rate = math.min(rate, D.now + 0.1) end
		watching = #before > 0 and rate and GS.buildUndo and { before = rate, list = before, plan = D.P.result.income, trip = D.P.result.time, from = os.clock() + D.P.result.time * 1.5 + 20, life = E.life() } or nil
		if watching then GF.builderText ..= "  ·  measuring once it's warmed up" end
		return true
	end

	-- the design is shown as soon as it's there; packing it tight comes after
	GF.designNow = function() GF.queue(function() if E.designBase(true) then E.packDesign() GF.builderText = "design ready" end end) end
	GF.buildNow = function() GF.queue(E.buildDesign) end
	-- What would be worth crafting: the most promising items you have the materials for, and those only a little is missing for, are
	-- each given to the planner as if you had one (without what goes into it), and the designs compared.
	GF.adviceText = "press What Should I Craft"
	E.craftAdvice = function()
		if working then GF.adviceText = "busy designing: try again in a moment" return end
		working = true
		local ok, err = pcall(atSpeed, FAST, function()
			local X0, why = E.builderInput()
			if not X0 then error(why, 0) end
			local FX = E.effects(setmetatable({ safe = 1, again = false }, { __index = X0 }))
			local list = {}
			for id, r in pairs(E.Recipes or {}) do
				id = tostring(id)
				local it = X0.map[id]
				local kind = it and it.Type
				if it and not it.World and it.Size and X0.owned(id) == 0 and type(r) == "table" and type(r.Recipe) == "table" and #r.Recipe > 0 and (kind == "Upgrader" or kind == "Dropper" or kind == "Processor") and not FX.kind(id).never then
					local lack, uses = {}, {}
					for _, need in ipairs(r.Recipe) do
						local what, want = tostring(need[1]), tonumber(need[2]) or 1
						uses[what] = want
						if E.owned(what) < want then lack[#lack + 1] = ("%d %s"):format(want - E.owned(what), E.nameOf(what)) end
					end
					if #lack <= 1 then
						local hope = kind == "Upgrader" and FX.hope(id, 1) or (X0.lg(it.Value) or 0) + math.log10(X0.shiny(id)) - (kind == "Dropper" and 2 or 0)
						list[#list + 1] = { id = id, uses = uses, lack = lack, hope = hope - #lack * 0.5 }
					end
				end
			end
			if #list == 0 then GF.adviceText = "nothing new can be crafted with what you have" return end
			table.sort(list, function(a, b) if a.hope ~= b.hope then return a.hope > b.hope end return a.id < b.id end)
			local function earn(c)
				local X = E.builderInput()
				X.lazy, X.rounds, X.shuffle = true, 1, 800
				if c then
					local own = X.owned
					X.owned = function(id) return id == c.id and 1 or math.max(own(id) - (c.uses[id] or 0), 0) end
				end
				local P = E.planner(X)
				return P.list and P.result.income or -math.huge
			end
			GF.adviceText = "working out your best base first..."
			local now, good = earn(nil), {}
			for i = 1, math.min(#list, 8) do
				GF.adviceText = ("trying %s (%d of %d)"):format(E.nameOf(list[i].id), i, math.min(#list, 8))
				local with = earn(list[i])
				if with > now + 0.04 then good[#good + 1] = { c = list[i], gain = with - now } end
			end
			table.sort(good, function(a, b) return a.gain > b.gain end)
			local t = {}
			E.advice = {}
			for i = 1, math.min(#good, 4) do
				E.advice[i] = good[i].c.id
				local g = good[i]
				t[i] = ("%s: %sx%s"):format(E.nameOf(g.c.id), E.short(10 ^ g.gain), #g.c.lack > 0 and " (still needs " .. table.concat(g.c.lack, ", ") .. ")" or "")
			end
			GF.adviceText = #t > 0 and table.concat(t, "\n") or "nothing you can craft would earn more than your best base does now"
		end)
		working = false
		if not ok then GF.adviceText = tostring(err) end
	end
	-- (on a thread of its own: the other features go on meanwhile)
	GF.adviseCrafts = function() task.spawn(function() E.craftAdvice() end) end
	-- the ones it found go on the list of crafts you want
	GF.wantAdvice = function()
		local had, n = {}, 0
		for _, w in ipairs(E.wanted and E.wanted() or {}) do had[w.id] = true end
		for _, id in ipairs(E.advice or {}) do if not had[id] and E.toggleWanted then E.toggleWanted(id) n += 1 end end
		GF.adviceText = n > 0 and ("%d added to Crafts You Want (Items tab)"):format(n) or "nothing to add: press What Should I Craft first"
	end
	GF.putBackNow = function() GF.queue(function() E.putBack() end) end
	-- into a blueprint slot that has nothing in it; never over one of yours
	GF.saveDesign = function() GF.queue(function()
		local ok, slot = pcall(function()
			for i, b in pairs(E.Data:GetGroup("Blueprints")) do
				if not b.Locked and E.BaseSave.CountBlueprint(b.Items) == 0 and tonumber(i) and (tonumber(stat("BlueprintSlot" .. i, 1)) or 0) > 0 then return tonumber(i) end
			end
			return nil
		end)
		if not ok or not slot then GF.builderText = "no empty blueprint slot (clear one in the game's Blueprints menu)" return end
		local r = E.must("SaveBlueprint", slot)
		GF.builderText = r and not (type(r) == "table" and r.Reason) and ("your base is saved in blueprint slot %d"):format(slot) or "the game wouldn't save it"
	end) end

	-- watching a new base, and keeping it up to date
	local lastLook, seen = -100, nil
	local alive = true
	local function area(list)                                    -- square studs of the rectangle round a base
		local map = E.Items.GetItemMap()
		local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
		for _, e in ipairs(list) do
			local it = map[e.id] or map[tonumber(e.id)]
			if it and it.Size then
				local w, d = it.Size.X, it.Size.Z
				if e.r % 2 == 1 then w, d = d, w end
				x0, z0, x1, z1 = math.min(x0, e.x - w / 2), math.min(z0, e.z - d / 2), math.max(x1, e.x + w / 2), math.max(z1, e.z + d / 2)
			end
		end
		return x1 > x0 and (x1 - x0) * (z1 - z0) or 0
	end
	local tuned                                                  -- the last small change, until it's proved itself
	local function auto() return GS.buildAuto or GS.buildTune end
	local function running() return E.climbing == true or E.inRun ~= nil and E.inRun() end

	-- Reincarnating and ascending: the farming part says when either happens, however it happened (Babel, the game's own
	-- menu, or by itself). Everything remembered about the old life goes, and a base for the new one is considered.
	local newLife = { till = -1e4, at = 0 }
	E.builderLeads = function() return auto() or running() or E.farming() end                -- true: the builder rebuilds, and the blueprint is only a spare
	table.insert(E.onNewLife, function(what)
		watching, tuned, seen, lastLook = nil, nil, nil, -100
		E.nowStanding(nil)
		resetOres()
		E.forgetTuning()
		design = nil
		GF.gainText = "-"
		if running() or E.farming() or not (auto() or GS.buildRebirth) then return end
		newLife.till, newLife.at, newLife.what = os.clock() + (what == "ascended" and 1800 or 300), os.clock() + 0.7, what
		E.wantBuild = true
		newLife.spare = false
		GF.builderText = what .. ": considering a new base"
	end)
	-- about to reincarnate: no point in changing anything now
	local function leavingSoon()
		if not GS.autoRein or not E.eta then return false end
		local eta = E.eta(E.price())
		return eta ~= nil and eta > 0 and eta < 45
	end

	-- Real ores being destroyed by fire, poison or overload on one of Babel's designs: the sums were wrong about something.
	-- Every item there that gives that effect is out for good, and the base is designed again without them.
	local function putRight()
		local D = lastDesign
		if E.healthy() ~= false then return false end                -- as long as the money comes in there's nothing to put right
		if not GS.baseIsOurs or not (D or auto() or E.farming()) or tuned then return false end     -- a small change just made is undone by the tuner
		local share, why, n, part = E.oreLosses(watch.lost / math.max(watch.done, 1) > 0.5 and 15 or 40)      -- plain to see: no need to wait for more
		if not share or not why or part < 0.1 or part < (D and D.planned or 0) + 0.08 then return false end
		local X = E.builderInput()
		if not X then return false end
		local effects, list = E.planner(setmetatable({ judgeOnly = true }, { __index = X })).effects, E.readBase()
		D = D or {}                                                 -- built before Babel was last started
		local givers, any = {}, false
		for _, e in ipairs(list) do if X.map[e.id] and effects.gives(e.id)[why] then givers[e.id] = true any = true end end
		if not any then return false end                           -- nothing here does that
		local level = lessons().level
		local said
		if (level[why] or 0) < #STEPS then
			level[why] = (level[why] or 0) + 1
			said = ("%s was destroying ores, so now its cure comes sooner"):format(why)
		else
			-- the last one an ore meets: with its cure right behind it, it still burns
			local last
			local judge = E.planner(setmetatable({ judgeOnly = true }, { __index = X }))
			for _, e in ipairs(list) do if X.map[e.id] and X.map[e.id].Type == "Dropper" then
				local st = judge.story(list, e.uid)
				for _, ev in ipairs(st and st.events or {}) do if givers[ev[2]] and ev[3] == 1 then last = ev[2] end end
				if last then break end
			end end
			last = last or next(givers)
			bans()[last] = ("its %s kept destroying ores, even with the cure right behind it"):format(string.lower(why))
			said = ("%s was destroying ores, so it's rebuilt without %s"):format(why, E.nameOf(last))
		end
		keepLessons()
		elog(("builder: %s destroyed %.0f%% of %d ores: %s"):format(why, part * 100, n, said))
		if E.farming() then                                        -- the farming part designs again by itself
			E.farm.plan, E.farm.stand, E.farm.failed = nil, nil, nil
			E.farm.route.clear()
			resetOres()
			return true
		end
		local times = (D.fixes or 0) + 1
		local undo = watching
		watching = nil
		local d = times <= 5 and E.designBase()
		if d then
			fixes = times
			E.buildDesign()
			fixes = nil
			if watching and undo then watching.before, watching.list = undo.before, undo.list end     -- still measured against the base before all this
			GF.builderText = said
		elseif D.before and #D.before > 0 then
			E.putBack(("%s was destroying ores, so the base you had is back"):format(why), D.before)
		end
		return true
	end

	-- Constant tuning: one small change after another that pays for itself before the next big rebuild can be afforded.
	local tuneAt, badMoves, jump, jumpAt, jumpKey, tuneCount = 0, {}, nil, -1e4, nil, 0
	local triedFor, tried, idleFor = nil, {}, nil
	E.forgetTuning = function()
		jump, jumpAt, jumpKey, tuneAt, tuneCount, triedFor, idleFor = nil, -1e4, nil, 0, 0, nil, nil
		table.clear(badMoves)
	end
	local function background(f) return atSpeed(SLOW, f) end     -- sums while you play: smaller slices
	local function possessions()
		local own = 0
		for _, c in pairs(E.group("Items")) do own += E.count(c) end
		return math.floor(own)
	end
	-- the next design worth a rebuild, and what it costs: with ten, a hundred, a thousand times the money you have now
	local function nextJump(now, nowIncome)
		local money = E.lg(E.money())
		if not money or GS.buildSpend <= 0 then jump = nil return end
		local key = math.floor(money * 2) .. ":" .. E.life()
		if key == jumpKey and now - jumpAt < 300 then return end
		jumpAt, jumpKey, jump = now, key, nil
		for _, more in ipairs({ 1, 2, 3 }) do
			local X = E.builderInput()
			if not X then return end
			X.budget += more
			X.enough = nowIncome + math.log10(1.5) - 1.5               -- not even close on paper: don't lay it out
			X.effort = 0                                               -- only its income matters here, not how tight it packs
			local P = planned(X, nowIncome)
			if P.list and P.result.income > nowIncome + math.log10(1.5) and P.cost and P.cost > money + math.log10(GS.buildSpend / 100) then
				jump = { gain = P.result.income - nowIncome, cost = P.cost - math.log10(GS.buildSpend / 100) }
				return
			end
		end
	end
	local function jumpEta() return jump and E.eta and E.eta({ Mantissa = 10 ^ (jump.cost % 1), Exponent = math.floor(jump.cost) }) or nil end
	E.tuneStep = function(now)
		if running() or E.farming() then return end
		if not GS.buildTune then GF.tuneText = "off" return end
		if now < tuneAt or E.baseBusy or watching or E.wantBuild or not main() or not E.base() then return end
		if leavingSoon() then GF.tuneText = "waiting: about to reincarnate" tuneAt = now + 5 return end
		tuneAt = now + 20
		-- did the last change do what it should?
		if tuned then
			local share = E.oreLosses()
			local fine = E.healthy()
			if fine == nil and now - tuned.at < 900 then GF.tuneText = tuned.text .. "  ·  checking" return end
			local rate = rateLg()
			if fine == false and ((share or 0) > tuned.share + 0.05 or not rate or tuned.rate and rate < tuned.rate - 0.1) then
				for _, k in ipairs(tuned.keys) do badMoves[k] = true end
				local t = tuned
				tuned = nil
				swap(t.before, "", true)
				GF.tuneText = "undone, it earned less: " .. t.text
				return
			end
			tuneCount += #tuned.keys
			tuned = nil
		end
		local list = E.readBase()
		if #list == 0 then GF.tuneText = "nothing on your base to tune" return end
		-- the same base, the same items and about the same money as when there was nothing left to try: still nothing
		local sum = #list
		for i, e in ipairs(list) do sum += e.x * 7 + e.z * 13 + e.r + (tonumber(e.id) or 0) * 0.37 end
		local state = ("%.2f:%d:%d:%d"):format(sum, possessions(), math.floor((E.lg(E.money()) or -1) * 4), E.oreLimit())
		if state == idleFor then return end
		if state ~= triedFor then triedFor, tried = state, {} end
		local X, why = E.builderInput()
		if not X then GF.tuneText = tostring(why) return end
		local start, doing, keys, spent, more = nil, {}, {}, -math.huge, false
		local eta = jumpEta()
		local going = GS.autoRein and E.eta and E.eta(E.price()) or nil           -- what this life still has to pay back in
		if going and going > 0 then eta = math.min(eta or going, going) end
		local full = X.budget
		background(function()
			local P = E.planner(setmetatable({ judgeOnly = true }, { __index = X }))
			local rng = Random.new()
			for _ = 1, 4 do
				local m, was = P.tune(list, { horizon = math.clamp(eta or 1800, 60, 3600), bad = badMoves, random = rng, tries = 120, tried = #doing == 0 and tried or nil })
				more = more or was.more
				start = start or was
				if not m then break end
				list = m.list
				doing[#doing + 1] = m.what
				keys[#keys + 1] = m.key
				if m.cost > -math.huge then
					spent = math.max(spent, m.cost) + math.log10(1 + 10 ^ (math.min(spent, m.cost) - math.max(spent, m.cost)))
					if spent >= full then break end
					X.budget = full + math.log10(math.max(1 - 10 ^ (spent - full), 1e-9))
				end
				now = os.clock()
				start.after = m.income
			end
			nextJump(os.clock(), start.after or start.income)
		end)
		eta = jumpEta()
		GF.jumpText = jump and ("%sx more for $%s%s"):format(E.short({ Mantissa = 1, Exponent = jump.gain }), E.short({ Mantissa = 1, Exponent = jump.cost }), eta and ", in about " .. E.duration(eta) or "")
			or "nothing much better in reach"
		if #doing == 0 then
			GF.tuneText = ("nothing small left to improve%s  ·  %d made so far"):format(jump and ", saving for the next big one" or "", tuneCount)
			if more then tuneAt = os.clock() + 3 else idleFor = state end
			return
		end
		if E.baseBusy or not GS.buildTune then return end
		local before = E.readBase()
		if not GS.baseIsOurs then keepOld(before); GS.baseIsOurs = true end      -- your own base stays the one to go back to
		local share, rate = E.oreLosses() or 0, rateLg()
		local ok, refused = swap(list, "", true)
		local text = table.concat(doing, ", ")
		if not ok or refused > 0 then
			for _, k in ipairs(keys) do badMoves[k] = true end
			if ok then swap(before, "", true) end
			GF.tuneText = "the game refused: " .. text
			return
		end
		E.note("idea", "small change", list, start.after, nil, X, text)
		tuned = { at = os.clock(), before = before, keys = keys, text = text, share = share, rate = rate }
		GF.tuneText = ("%s  ·  %sx"):format(text, E.short({ Mantissa = 1, Exponent = start.after - (start.income > -math.huge and start.income or start.after) }))
		tuneAt = os.clock() + 25
	end

	-- the price is still far off, and the base is one Babel built: every bit of money can make it a better one
	local function early()
		if not (GS.baseIsOurs and GS.buildRebirth and E.eta and E.price) then return false end
		local price, money = E.lg(E.price()), E.lg(E.money())
		if not price or not money or money > price - 1 then return false end
		local eta = E.eta(E.price())
		return eta == nil or eta > 600
	end
	E.again = function() seen, lastLook, lastBuild = nil, -100, -1e4 end      -- think again at the next opportunity
	local ward = { looked = -100, tries = 0, fixes = 0 }          -- what's known of the base that stands
	-- how long each dropper's ores take and what the base should earn, for whatever stands; worked out anew when that changes
	E.expect = function()
		local n = #E.baseItemIds()
		if n == 0 or ward.sum and watch.due and ward.count == n then return end
		local given = {}
		local ok, J, due = pcall(atSpeed, SLOW, function()
			local X = E.builderInput()
			X.goal = nil
			local now = E.readBase()
			local J, recs = E.planner(setmetatable({ judgeOnly = true, safe = 1, again = false }, { __index = X })).judge(now)
			local due = {}
			for _, r in ipairs(recs) do if r.v then local k = tostring(now[r.i].uid) due[k] = math.min(due[k] or math.huge, r.t) end end
			given.X, given.now = X, now
			return J, due
		end)
		if not ok or E.baseBusy or #E.baseItemIds() ~= n then return end
		ward.sum, ward.trip, ward.count, watch.due = J.income, J.time or 0, n, due
		E.standing = { given.X, given.now, J }
		E.note("base", given.X, given.now, J)
	end
	E.builderStep = function(now)
		if not E.baseBusy and main() and E.base() then E.expect() end
		do
			local share, why, n = E.oreLosses()
			GF.lossText = share and ("%d%% of the last %d lost%s"):format(math.floor(share * 100 + 0.5), n, why and share >= 0.005 and ", most to " .. string.lower(why) or "") or ("counting: %d so far"):format(n or 0)
			if not E.baseBusy and main() and putRight() then return end
		end
		if running() or E.farming() then watching = nil return end    -- those have their own pace (below)
		if watching and now >= watching.from then
			if E.life() ~= watching.life then watching = nil return end           -- a new life: nothing to compare with
			if not main() then watching.from = now + 10 return end
			local w = watching
			local r = E.earned(math.clamp(w.trip, 20, 60))
			if not r then return end
			-- it earns what it should, or at least as much as the one before
			if r >= w.plan - 0.5 or r >= w.before - 0.046 then
				watching, retry.fails = nil, 0
				GF.builderText = ("working: %s, it was %s"):format(perSecond(r), perSecond(w.before))
				E.note("verdict", "kept", r, w.plan, w.before)
				return
			end
			if not w.second then w.second, w.from = true, now + math.max(w.trip, 20) return end       -- one slow stretch proves nothing
			watching = nil
			retry.fails += 1
			retry.at = now + math.min(120 * 2 ^ (retry.fails - 1), 1800)
			elog(("builder: earns 10^%.2f instead of 10^%.2f, the old base 10^%.2f"):format(r, w.plan, w.before))
			E.note("verdict", "undone", r, w.plan, w.before)
			E.putBack(("it earned less than planned, so the base you had is back. Another design in %s"):format(E.duration(retry.at - now)), w.list)
			seen = nil
			return
		end
		local young = now < newLife.till or early()                  -- money grows fastest early in a life: look more often
		if not (auto() or (GS.buildRebirth and (E.wantBuild or young))) then E.wantBuild = nil return end
		if not main() or E.baseBusy or watching or not E.base() then return end
		local fresh = E.wantBuild
		if not fresh and now < retry.at then return end
		if fresh then
			if now < newLife.at then return end
			-- without the switches above, a saved blueprint goes down first; then it's compared with what could be built
			if not auto() and E.building and E.building() and now < newLife.at + 40 then return end
		elseif now - lastLook < (young and 10 or 30) or now - lastBuild < (young and 30 or 60) or leavingSoon() then return end
		lastLook = now
		-- only think again when something that matters has changed
		local money, own = E.lg(E.money()) or -1, possessions()
		local key = ("%d:%d:%d:%d"):format(GS.buildSpend > 0 and math.floor(money * 2) or 0, math.floor(own), E.life(), E.oreLimit())
		if not fresh and key == seen then return end
		seen, E.wantBuild = key, false
		local d, why = E.designBase(true, fresh and #E.readBase() == 0 and FAST or SLOW)
		if not d then
			if fresh and auto() and GS.loadBp and not newLife.spare then newLife.spare = true; E.startBuild() end      -- too poor for a design: the blueprint will do
			GF.builderText = "waiting: " .. tostring(why)
			return
		end
		-- worth the interruption: half as much again, or nothing earning at all, or the same in a good deal less space
		local more = d.P.result.income - d.now
		if d.now == -math.huge or more > math.log10(1.5) then
			tuned = nil
			local what = fresh and newLife.what
			if E.buildDesign() and what then GF.builderText = what .. ": " .. GF.builderText end
			return
		end
		if GS.baseIsOurs and more > -0.001 then
			E.packDesign(SLOW)
			if design == d and d.P.result.area < area(E.readBase()) * 0.85 then
				tuned = nil
				if E.buildDesign() then GF.builderText = "rebuilt smaller: " .. GF.builderText end
				return
			end
		end
		do GF.builderText = "your base is already close to the best I can design" end
	end
	-- The Overlord challenge: from the starting money to 1e39 with shop items only, against the clock. Starting sends
	-- SetChallenge("Overlord"), stopping SetChallenge(""); reincarnating at the price wins it. The game keeps your money
	-- and items meanwhile. Babel plays it with its own pace: short looks, no measuring, all the money at work.
	GS.runPlay, GS.runAgain = true, false
	GF.runText, GF.runBest, GF.runBoard = "-", "-", "-"
	local RUN_FILE = CACHE .. "/enos/runbase.json"
	local run = { inIt = false, next = 0, built = -1e4, think = -1, builds = 0, steps = 0, armed = -100 }
	E.run = run
	E.inRun = function() return E.challenge() == "Overlord" end
	-- how the pace was chosen: whole runs played in a pretend shop with different numbers (see the tests)
	E.runPace = { gain = 0.05, wait = 1, payback = 15, onOne = 1.001, think = 0.5, steps = 6, climb = 0.02, slow = 0.002, memory = 90, hurry = 0.8, settle = 2, again = 20, flip = 8, fill = 0.5, strip = 3, save = 10, whole = 27, tries = 1500 }
	local function clockText(s)
		if not s then return "-" end
		s = math.floor(s)
		return s >= 3600 and ("%d:%02d:%02d"):format(s // 3600, s % 3600 // 60, s % 60) or ("%d:%02d"):format(s // 60, s % 60)
	end
	local stamp, stampAt
	E.runTime = function()                                       -- the game's own timer, which it sends now and then
		local t = tonumber(E.getU("GameStats", "ReincarnationTime"))
		if not t then return nil end
		if t ~= stamp then stamp, stampAt = t, os.clock() end
		return t + os.clock() - stampAt
	end
	local function readRunBase()
		local ok, list = pcall(function() return isfile(RUN_FILE) and HttpService:JSONDecode(readfile(RUN_FILE)) end)
		return ok and type(list) == "table" and #list > 0 and list or nil
	end
	local function fresh()
		run.next, run.built, run.think, run.builds, run.steps = 0, -1e4, -1, 0, 0
		run.now, run.basket, run.trip, run.refused, run.past, run.climb = nil, nil, nil, nil, nil, nil
		run.old, run.strip, run.whole = nil, nil, nil
		run.side, run.drain, run.tweak, run.worth, run.thought = nil, nil, nil, nil, nil
		watching, tuned, design = nil, nil, nil
		if E.stopBuild then E.stopBuild() end
		E.nowStanding(nil)
		resetOres()
		E.forgetTuning()
	end
	E.startRun = function()
		if E.inRun() then GF.runText = "already running" return false end
		if E.challenge() then GF.runText = "you're in another challenge" return false end
		if not main() then GF.runText = "go back to your main base first" return false end
		local safe, why = E.safeToCall()
		if not safe then GF.runText = "requests off: " .. why return false end
		local base = E.readBase()
		if #base > 0 then
			pcall(function() folders(); writefile(RUN_FILE, HttpService:JSONEncode(base)) end)
			run.base = base
		end
		E.Net.send("SetChallenge", "Overlord")
		local t0 = os.clock()
		while not E.inRun() and os.clock() - t0 < 10 do task.wait(0.1) end
		if not E.inRun() then GF.runText = "the game didn't start it" return false end
		return true
	end
	E.stopRun = function()
		if not E.inRun() then GF.runText = "not in the challenge" return false end
		run.stopped = true
		E.Net.send("SetChallenge", "")
		return true
	end
	-- both reset things, so both want a second press
	local function twice(what, text, f)
		return function()
			if run.armed ~= what or os.clock() - (run.armedAt or -100) > 6 then
				run.armed, run.armedAt = what, os.clock()
				GF.runText = text
				return
			end
			run.armed = nil
			GF.queue(f)
		end
	end
	GF.startRun = twice("start", "press Start again: your money and shop items are reset for the run", function() E.startRun() end)
	GF.stopRun = twice("stop", "press Stop again: the run's progress is lost", function() E.stopRun() end)
	GF.runBoardNow = function() GF.queue(function()
		GF.runBoard = "asking..."
		local list = E.request("GetChallengeBoard", "Overlord", "All")
		if type(list) ~= "table" then GF.runBoard = "the game didn't answer" return end
		local mine
		for i, v in ipairs(list) do if type(v) == "table" and v[1] == LocalPlayer.UserId then mine = i break end end
		local first = type(list[1]) == "table" and tonumber(list[1][2])
		GF.runBoard = (first and "fastest " .. clockText(first / 100) or "nobody yet") .. "  ·  you " .. (mine and "#" .. mine or ("not in the top %d"):format(#list))
	end) end

	-- money in seconds' worth, in log10s
	local function secondsFor(money, rate) return rate == -math.huge and math.huge or 10 ^ math.min(money - rate, 300) end
	-- The doctor: once a second it compares the base with what should be standing, and looks at what becomes of the ores of
	-- each dropper. A missing piece goes straight back; a dropper whose ores never arrive is taken off; a line that loses
	-- ores for no visible reason goes back to the last arrangement that worked.
	GF.doctorText = "-"
	E.doctor = function(now)
		if not (auto() or running() or E.farming()) or not GS.baseIsOurs or E.baseBusy or not main() or not E.base() then return false end
		local list = ward.standing
		if not list then return false end
		local folder = E.itemsFolder()
		local count = folder and #folder:GetChildren() or 0
		if count < #list or now - ward.looked > 8 then
			ward.looked = now
			local have, missing = {}, {}
			local function key(e) return ("%s|%.1f|%.1f|%d"):format(e.id, e.x, e.z, e.r) end
			for _, e in ipairs(E.readBase()) do local k = key(e) have[k] = (have[k] or 0) + 1 end
			for _, e in ipairs(list) do
				local k = key(e)
				if (have[k] or 0) > 0 then have[k] -= 1 else missing[#missing + 1] = e end
			end
			if #missing == 0 then ward.since, ward.tries = nil, 0
			elseif not ward.since then ward.since = now               -- maybe it's only just arriving: look again in a second
				return false
			elseif ward.tries < 3 and #missing < #list then
				ward.tries += 1
				E.baseBusy = true
				local ok, _, failed = pcall(putDown, missing)
				E.baseBusy = false
				ward.since = nil
				if ok and #failed == 0 then
					ward.fixes += 1
					GF.doctorText = ("put back %d missing: %s"):format(#missing, E.nameOf(missing[1].id))
					elog("doctor: " .. GF.doctorText)
				end
				return true
			elseif ward.tries >= 3 then
				-- you took it away on purpose, or it won't go there any more: this is the base now, and it's thought over again
				ward.standing, ward.tries, ward.since = E.readBase(), 0, nil
				GF.doctorText = "the base was changed: thinking again"
				run.think, run.sig, seen = -1, nil, nil
				return false
			end
		end
		local fine = E.healthy()
		if fine then ward.good = ward.standing end
		if fine ~= false then return false end
		-- ores, dropper by dropper
		local bad, good, all = {}, 0, 0
		for from, w in pairs(watch.from_) do
			if w.done >= 6 then
				all += 1
				if w.lost / w.done >= 0.8 then bad[from] = true else good += 1 end
			end
		end
		if next(bad) ~= nil and good > 0 then
			local keep, gone = {}, nil
			for _, e in ipairs(E.readBase()) do if bad[tostring(e.uid)] then gone = e else keep[#keep + 1] = e end end
			if gone then
				badMoves["a" .. gone.id .. "@" .. gone.x .. "," .. gone.z] = true
				if swap(keep, "", true) then
					ward.fixes += 1
					GF.doctorText = ("took off %s: its ores never arrived"):format(E.nameOf(gone.id))
					elog("doctor: " .. GF.doctorText)
					run.think, run.sig, seen = -1, nil, nil
				end
				return true
			end
		end
		local share = watch.done > 0 and watch.lost / watch.done or 0
		if watch.done >= 25 and share < 0.03 then ward.good = ward.standing end
		if watch.done >= 15 and share > 0.5 then
			local _, why = E.oreLosses(15)
			if why then return false end                               -- fire and the like: putRight knows which item it is
			local back = ward.good ~= ward.standing and ward.good or nil
			local before = tuned
			tuned = nil
			if before then for _, k in ipairs(before.keys) do badMoves[k] = true end end
			if back and swap(back, "", true) then
				ward.fixes += 1
				GF.doctorText = "ores were getting lost: back to the arrangement that worked"
				elog("doctor: " .. GF.doctorText)
			else
				GF.doctorText = "ores are getting lost: designing again"
				ward.standing, design = nil, nil
				E.wantBuild, seen = true, nil
			end
			run.think, run.sig = -1, nil
			return true
		end
		return false
	end

	-- true: the money comes in as it should. false: it doesn't, and it has had the time. nil: too early to say
	E.healthy = function()
		local T = ward.trip
		if not T or not ward.sum or ward.sum == -math.huge then return nil end
		local sec = math.clamp(T, 20, 60)
		local r = E.earned(T * 1.3 + 10 + sec) and E.earned(sec)
		if not r then return nil end
		return r >= ward.sum - 0.4
	end
	E.nowStanding = function(list) E.standing = nil ward.sum, ward.trip = nil, nil ward.standing, ward.since, ward.tries, ward.looked = list, nil, 0, os.clock() end
	local climbStep
	E.runStep = function(now)
		local active = E.inRun()
		SLOW = (active or E.climbing) and 0.014 or 0.005
		-- a timer that jumps back is a new run, even when the end of the last one went by unseen
		local clock = active and tonumber(E.getU("GameStats", "ReincarnationTime")) or nil
		local again = active and run.inIt and clock and run.clock and clock < run.clock - 5
		run.clock = clock
		if active ~= run.inIt or again then
			run.inIt = active
			fresh()
			if active then
				GS.baseIsOurs = true                                     -- what's built from here on is Babel's; your own base is remembered above
				run.from = now
				run.stopped = false
				elog("overlord: started")
				-- as many ores at once as the game allows; your own limit comes back afterwards
				local most = GF.ORE and GF.ORE.Max
				if GS.runPlay and most and E.setOreLimit and E.oreLimit() < most then
					run.limitWas = E.oreLimit()
					E.setOreLimit(most)
				end
			else
				local best = E.getU("ChallengeRecords", "Overlord")
				elog(("overlord: over after %s, %d builds, %d small steps"):format(clockText(run.last), run.builds, run.steps))
				GF.runText = run.won and ("won in " .. clockText(run.last)) or "stopped"
				GS.baseIsOurs = false
				local won = run.won
				run.won = nil
				if run.limitWas then E.setOreLimit(run.limitWas) run.limitWas = nil end
				run.after = { at = now + 3, again = won and GS.runAgain and not run.stopped }
			end
		end
		do
			local r = E.getU("ChallengeRecords", "Overlord")
			GF.runBest = type(r) == "table" and tonumber(r.Best) and clockText(tonumber(r.Best)) or "-"
		end
		if not active then
			-- afterwards: another go, or your own base back
			local a = run.after
			if a and now >= a.at and main() and not E.baseBusy then
				run.after = nil
				if a.again then E.startRun() return end
				if auto() then E.wantBuild = true
				elseif #E.readBase() == 0 then
					local list = run.base or readRunBase()
					if list then E.wantBuild = nil; E.putBack("your base from before the challenge is back", list); GS.baseIsOurs = false
					elseif GS.loadBp then E.startBuild() end
				end
			end
			return
		end
		run.last = E.runTime() or now - (run.from or now)
		local money, price = E.lg(E.money()) or -math.huge, E.lg(E.price()) or 39
		if not GS.runPlay then GF.runText = ("%s  ·  yours to play"):format(clockText(run.last)) return end
		if not main() then GF.runText = "paused: go back to your main base" return end
		if E.baseBusy or not E.base() then return end
		if money >= price then
			GF.runText = "reincarnating: that wins it"
			run.won = true
			run.last = E.runTime() or run.last
			if not E.reincarnate("Overlord") then run.won = nil end
			return
		end
		climbStep(now)
	end
	climbStep = function(now)
		local money = E.lg(E.money()) or -math.huge
		if now < run.next then return end
		run.next = now + E.runPace.wait
		-- The plate is used in two halves with a strip between them that either can grow into. A new base goes up on the empty one while the old one keeps earning; then only the
		-- old droppers go, and what's still on the old line sells until the first ores get through the new one.
		local pace, all = E.runPace, E.readBase()
		if #all > 0 and not run.side then                           -- a base Babel didn't lay out: take it as it is
			local right = 0
			for _, e in ipairs(all) do right += e.x > 0 and 1 or -1 end
			run.side = right >= 0 and 1 or -1
		end
		local function halves()
			local here, there = {}, {}
			for _, e in ipairs(all) do table.insert(run.old and run.old[e.x .. "/" .. e.z] and there or here, e) end
			return here, there
		end
		local list, rest = halves()
		if run.drain and (now >= run.drain or #rest == 0) then
			if #rest > 0 then swap(list, "", true) end
			run.drain, run.old = nil, nil
			all = E.readBase()
			list, rest = halves()
		end
		local X = E.builderInput()
		if not X then return end
		local held, stand = {}, {}
		for _, e in ipairs(rest) do held[e.id] = (held[e.id] or 0) + 1 end
		for _, e in ipairs(list) do stand[e.id] = (stand[e.id] or 0) + 1 end
		local total = X.owned
		-- 1. grow: whatever pays itself back soon goes in without stopping anything
		if #list > 0 then
			local out, was, will, what
			local ok, err = pcall(atSpeed, SLOW, function()
				local T = E.planner(setmetatable({ tools = true, lazy = true, owned = function(id) return math.max(total(id) - (held[id] or 0), 0) end }, { __index = X }))
				if T.grow then out, was, will, what = T.grow(list, { horizon = pace.payback, most = pace.steps, avoid = rest, side = run.side, strip = run.strip or 0 }) end
			end)
			if not ok then elog("overlord: growing: " .. tostring(err)) end
			if not running() then return end
			if was then run.now = was end
			if out then
				local together = table.clone(out)
				for _, e in ipairs(rest) do together[#together + 1] = e end
				local done, refused = swap(together, "", true)
				if done and refused > 0 then swap(all, "", true); run.refused = (run.refused or 0) + 1
				elseif done then
					run.steps += 1
					run.now = will
				end
				run.next = os.clock() + 0.3
				GF.runText = ("%s  ·  %s  ·  %d builds, %d small steps"):format(clockText(run.last), perSecond(will.income), run.builds, run.steps)
				GF.tuneText = tostring(what)
				if (run.refused or 0) < 6 then return end
			end
		end
		local J = run.now or { income = -math.huge }
		GF.runText = ("%s  ·  %s  ·  %d builds, %d small steps"):format(clockText(run.last), perSecond(J.income), run.builds, run.steps)
		-- how fast income has been climbing lately (log10 a second): what a pause costs, and a second more for an ore to get through
		local past = run.past
		if J.income > -math.huge then
			if not past then past = {} run.past = past end
			past[#past + 1] = { now, J.income }
			while #past > 2 and now - past[2][1] > pace.memory do table.remove(past, 1) end
			local span = math.max(now - past[1][1], 30)
			run.climb = math.clamp((J.income - past[1][2]) / span, pace.slow, pace.climb)
		end
		local rate = run.climb or pace.climb
		-- 2. a whole new base, when there's a good deal more to spend than last time
		if #rest > 0 then return end                                  -- the last one is still running dry
		local working = #list > 0 and J.income > -math.huge
		if working and money < run.think + pace.think and now - (run.thought or 0) < pace.again then return end
		if #list > 0 and now - run.built < pace.settle + (run.trip or 0) then return end
		-- first let the base that's just gone up earn a while: its first seconds bring in more than all that came before
		if working and 10 ^ math.min(money - J.income, 9) < pace.save then return end
		run.think, run.refused = money, 0
		-- late on, the best bases need the whole plate, and steps are far enough apart for a pause not to matter
		local whole = money >= pace.whole or run.whole == true
		local flip = working and not whole and (J.time or 0) > pace.flip
		if flip then                                               -- only next to a base that keeps to its own half
			local map, side = X.map, run.side or 1
			for _, e in ipairs(list) do
				local z = map[e.id].Size
				if side * e.x - (e.r % 2 == 1 and z.Z or z.X) / 2 < -0.1 then flip = false break end
			end
		end
		local function pause(t) return flip and math.max(t - J.time, 0) + 1 or t + 2 end
		-- not worth laying out when the sums already say it won't make up for the pause
		local price = not E.inRun() and E.price and E.lg(E.price()) or nil
		-- better: it grows by more than the pause costs, or the price comes sooner with it, pause and all
		local function better(income, t, slack)
			if not working then return true end
			if income - J.income > pause(t) * rate + pace.gain - slack then return true end
			if not price or price <= money then return false end
			local have = 10 ^ math.min(price - J.income, 12)
			return have < 3600 and pause(t) + 10 ^ math.min(price - income - slack, 12) < have * 0.8
		end
		run.worth = working and function(income, t) return better(income, t, 0.15) end or nil
		for go = 1, 2 do
		-- half a plate; on the other half, what stands here can't be used twice
		run.tweak = function(X)
			run.strip = X.plateX >= 140 and pace.strip or 3       -- half of it
			if whole then run.strip = X.plateX return end
			X.plateX = math.floor((X.plateX / 2 - run.strip) / 6) * 6
			if flip then
				local own = X.owned
				X.owned = function(id) return math.max(own(id) - (stand[id] or 0), 0) end
				X.noColour = {}                                            -- ores would jump from one base into the other
				for id in pairs(stand) do
					local t = X.map[id] and X.map[id].SpecialTags
					t = type(t) == "table" and (t.Sender or t.Receiver)
					if t then X.noColour[tostring(t[1])] = true end
				end
			end
		end
		local d = E.designBase(true, #list == 0 and FAST or SLOW)
		run.tweak, run.thought = nil, os.clock()
		if go == 2 or not working or whole then run.worth = nil end
		if not running() then run.worth = nil return end
		if d and better(d.P.result.income, d.P.result.time, 0) then
			run.worth = nil
			local side = flip and -run.side or run.side or 1
			local new = {}
			-- the furnace's end is laid out on the right: on the right half everything is turned round, so it faces the strip
			local shift = whole and 0 or math.floor((run.strip + d.X.plateX / 2) / 3 + 0.5) * 3
			for i, e in ipairs(d.P.list) do
				local c = table.clone(e)
				if side > 0 and not whole then c.x, c.z, c.r = -c.x, -c.z, (c.r + 2) % 4 end
				c.x += shift * side
				new[i] = c
			end
			local ok, refused
			if flip then
				run.old = {}                                               -- what's on the way out, by place
				for _, e in ipairs(list) do run.old[e.x .. "/" .. e.z] = true end
				local both = table.clone(new)
				for _, e in ipairs(list) do both[#both + 1] = e end
				ok, refused = swap(both, "", true)
				if not ok or refused > 0 then if ok then swap(list, "", true) end run.old = nil return end      -- not all of it went down: stay with what works
				if ok then
					-- the old droppers go; their line is left to run dry
					local map = X.map
					local left = table.clone(new)
					for _, e in ipairs(list) do if map[e.id].Type ~= "Dropper" then left[#left + 1] = e end end
					swap(left, "", true)
					run.drain = os.clock() + J.time + 2
				end
			else ok, refused = swap(new, "", true) end
			if ok then
				GS.baseIsOurs, GS.baseWasOurs = true, true
				watching, lastDesign = nil, nil
				run.whole = whole
				run.side, run.built, run.builds, run.trip = side, os.clock(), run.builds + 1, flip and 0 or d.P.result.time
				run.now = nil
				local D = d.P.design
				run.basket = { laps = D.laps }
				for _, k in ipairs({ "cash", "loop", "once" }) do
					run.basket[k] = {}
					for _, u in ipairs(D[k]) do table.insert(run.basket[k], { id = u.id, row = u.row or 1 }) end
				end
				if refused > 0 then run.think = -1 end
			end
			return
		end
		if whole or not working then return end
		-- nothing for the empty half that beats what stands: then everything, on the whole plate, in its place
		flip, whole = false, true
		end
	end

	-- An Overlord run, written down so it can be compared with the sums: the challenge's own rules and stats and the goal at
	-- the start, then money every 10 seconds next to what the sums say the base earns. GardenOfEden/enos/overlord.jsonl.
	local RUNLOG = CACHE .. "/enos/overlord.jsonl"
	GF.goalText = "-"
	E.runLog = { lines = {}, saved = 0 }
	E.runLogStep = function(now)
		local L = E.runLog
		local active = E.inRun()
		local price, money = E.price and E.lg(E.price()) or nil, E.lg(E.money())
		GF.goalText = price and "$" .. E.short({ Mantissa = 1, Exponent = price }) or "-"
		if active and not L.on then
			L.on, L.from, L.lines, L.n = true, now, {}, 0
			local stats = {}
			for name in pairs(lib.Known or {}) do local v = stat(name, nil) if v ~= nil then stats[name] = plain(v, 1) end end
			local name, rules = E.challenge()
			L.lines[1] = HttpService:JSONEncode({ kind = "start", version = game.PlaceVersion, challenge = name, rules = plain(rules or {}, 1), stats = stats, price = price, money = money ~= -math.huge and money or nil, life = E.life(), limit = E.oreLimit() })
		end
		if L.on then
			L.n += 1
			local J = run.now
			L.lines[#L.lines + 1] = HttpService:JSONEncode({ t = math.floor(now - L.from + 0.5), clock = E.runTime(), money = money and money ~= -math.huge and math.floor(money * 1e3) / 1e3 or nil, price = price, sums = J and J.income > -math.huge and math.floor(J.income * 1e3) / 1e3 or nil,
				builds = run.builds, steps = run.steps, items = #E.baseItemIds(), ores = E.oreCount and E.oreCount() or nil, limit = E.oreLimit(), text = GF.builderText })
			if not active then L.on = false end
			if L.n % 3 == 1 or not active then
				folders()
				writefile(RUNLOG, table.concat(L.lines, "\n"))
			end
		end
	end
	task.spawn(function()
		local alive = true
		root:add(function() alive = false end)
		while alive do
			task.wait(10)
			local ok, err = pcall(E.runLogStep, os.clock())
			if not ok and not E.runLog.failed then E.runLog.failed = true; elog("overlord log: " .. tostring(err)) end
		end
	end)

	-- Farming reincarnations. Every life is a race to the price, so the base isn't designed for income but for the seconds from
	-- an empty plate to the price: a lap, an upgrader or a belt only stays if the price is reached sooner with it. The same items survive every time, so the
	-- design is worked out while the last life is still running and goes down in a second once the new one starts.
	GS.reinFarm = false
	GF.farmText, GF.farmRate, GF.farmPlan = "off", "-", "-"
	local farm = { marks = {} }
	local FAR = 900                                              -- seconds: a climb from nothing takes about a quarter of an hour
	E.farm = farm
	E.farming = function() return GS.reinFarm == true and main() and E.challenge() == nil end
	local function stays(it)                                      -- does it survive a reincarnation?
		local tier = E.Tiers and E.Tiers[it.Tier]
		return it.ReincarnationProof == true or not (type(tier) == "table" and tier.Shop == "Money")
	end
	-- what you keep through a reincarnation, as one number
	local function keepsakes()
		local map, sum = E.Items.GetItemMap(), 0
		for id, c in pairs(E.group("Items")) do
			local it = map[tostring(id)] or map[tonumber(id)]
			if it and stays(it) then
				sum += ((tonumber(id) or 0) * 7919 % 10007 + 1) * math.min(math.floor(E.count(c) + 0.5), 40)
			end
		end
		return sum
	end
	-- can this be put down right now? log10 of what it costs, or nil
	local function payable(list)
		local map, need, cost = E.Items.GetItemMap(), {}, -math.huge
		for _, e in ipairs(list) do need[e.id] = (need[e.id] or 0) + 1 end
		for id, n in pairs(need) do
			local short = n - E.owned(id)
			if short > 0 then
				local it = map[id] or map[tonumber(id)]
				local tier = it and E.Tiers and E.Tiers[it.Tier]
				local c = it and it.Cost ~= nil and type(tier) == "table" and tier.Shop == "Money" and E.lg(it.Cost)
				if not c then return nil end
				if c > -math.huge then
					c += math.log10(short)
					cost = math.max(cost, c) + math.log10(1 + 10 ^ (math.min(cost, c) - math.max(cost, c)))
				end
			end
		end
		local money = E.lg(E.money()) or -math.huge
		return cost <= money and cost or nil
	end
	-- what can be put down with empty pockets: what's owned and what's free. The rest of a design follows when it can be paid for
	local function pocket(list, nextLife)
		local map, used, out = E.Items.GetItemMap(), {}, {}
		for _, e in ipairs(list) do
			local it = map[e.id] or map[tonumber(e.id)]
			used[e.id] = (used[e.id] or 0) + 1
			if used[e.id] <= ((not nextLife or it and stays(it)) and E.owned(e.id) or 0) or it and it.Cost ~= nil and E.lg(it.Cost) == -math.huge then out[#out + 1] = e end
		end
		return out
	end
	-- The first few dollars: a little line of its own (Luminium) or a short way to the furnace earns some while the main ores
	-- are still under way, and cheap shop items bought with it count for the whole life. How much is measured: the least of the last lives.
	local function seed()
		local low = math.huge
		if #(farm.early or {}) < 2 or farm.noSeed then return -math.huge end
		for _, l in ipairs(farm.early) do low = math.min(low, l) end
		return low > 2.5 and low - 0.5 or -math.huge
	end
	-- seconds until `goal` is reached with this income, the first of it `wait` seconds away
	local function left(goal, money, income, wait)
		if money >= goal then return 0 end
		return math.max(wait, 0) + 10 ^ math.min(goal - income, 300) * (1 - 10 ^ math.min(money - goal, 0))
	end
	-- What to aim for: the price and not a cent more, as that only costs time. The next life's is as much dearer as the last one's
	-- was, and the sums are within a half of what real ores make.
	local function wanted(nextLife) return (E.lg(E.price()) or 0) + 0.15 + (nextLife and farm.step or 0) end
	local function think(budget, quick, nextLife, look)
		local climbs = E.climbing                                  -- this one is about a race, also while a climb goes on
		E.climbing = nil
		local ok, X, why = pcall(E.builderInput)
		E.climbing = climbs
		if not ok then error(X, 0) end
		if not X then return nil, why end
		X.budget, X.lazy = budget, true
		if nextLife then                                             -- only with what will still be there, and the money a life starts with
			local own = X.owned
			X.owned = function(id) return stays(X.map[id]) and own(id) or 0 end
			X.budget = math.max(E.startMoney(), seed())
		end
		X.onOne = X.budget < POOR and 1.001 or nil
		X.goal.need = wanted(nextLife)
		-- the first one is there in seconds; the looks after it go on from the best so far, which is quick as well
		X.rounds, X.shuffle = quick and 0 or 2, quick and 600 or nil
		if look > 0 then farm.seeds = (farm.seeds or 0) + 1 X.random = Random.new(farm.seeds * 7919 + 13) end     -- another look starts somewhere new
		X.keen = ({ 8, 4, 16 })[look % 3 + 1]
		-- later ones go on from the best so far, or from what turned out better in the middle of a life; when the price is hard to
		-- reach, every other one starts afresh, as there's more to be missed
		if nextLife and look >= 1 and farm.plan and (farm.hint or (farm.plan.eta < 35 or look % 2 == 1) and (farm.seeds or 0) % 5 ~= 4) then
			X.start, farm.hint = farm.hint or farm.plan.start, nil
		end
		-- its own pace, and it goes on across lives: the next one is what it's for
		local slice, last = quick and FAST or 0.012, os.clock()
		X.breathe = function()
			if os.clock() - last > E.room(slice, slice >= FAST and 30 or 40) then
				last = E.pause()
				if not E.farming() then error("stopped", 0) end
			end
		end
		local P = E.planner(X)
		if not P.list then return nil, P.why end
		-- time: when the money starts, so that time + (what's wanted / income) is when the price is reached, ore by ore
		local R, need = P.result, X.goal and X.goal.need or 0
		local first = R.eta and R.eta < math.huge and math.clamp(R.eta - 10 ^ math.min(need - R.income, 12), 0, R.time) or R.time
		local D, start = P.design, { furn = P.furnace, late = P.late }
		start.laps = D.laps
		for _, name in ipairs({ "cash", "loop", "once", "dups" }) do
			start[name] = {}
			for _, u in ipairs(D[name]) do table.insert(start[name], { u.id, u.row or 1 }) end
		end
		local eta = R.eta or R.time
		E.note("idea", nextLife and "farming, next life" or "farming, this life", P.list, R.income, P, X)
		if nextLife and X.budget > -math.huge and #pocket(P.list, true) < #P.list then first += 1.2 eta += 1.2 end      -- what has to be earned first comes a moment later
		return { seed = X.budget, start = start, list = P.list, income = R.income, time = first, eta = eta, score = P.result.score, price = X.goal and X.goal.need or 0, limit = E.oreLimit(), text = describe(P, X), n = #P.list }
	end
	local function putIt(plan, why)
		if E.baseBusy then return false end
		local before, list = E.readBase(), plan.list
		local late = not payable(list)
		if late then
			-- at the start of a life: what there is goes down now, the cheap rest within seconds
			if #before > 0 or plan.seed == -math.huge then return false end
			list = pocket(list)
		end
		if #before > 0 and not GS.baseIsOurs then keepOld(before) end
		farm.placing = true
		local ok, refused = swap(list, "", true)
		farm.placing = false
		if not ok then return false end
		GS.baseIsOurs, GS.baseWasOurs = true, true
		watching, tuned, lastDesign = nil, nil, nil
		farm.stand = { income = plan.income, time = plan.time, at = os.clock(), life = E.life(), plan = plan, fresh = #before == 0, rest = late and plan or nil }
		farm.lives = farm.lives or {}
		if not farm.lives[E.life()] then farm.lives[E.life()] = farm.stand else farm.lives[E.life()].fresh = false end      -- changed during the life: says nothing
		GF.builderText = ("%s: %d items"):format(why, plan.n)
		if refused > 0 then
			-- a line with a hole in it loses every ore
			farm.refused = (farm.refused or 0) + 1
			farm.stand.income -= 3
			if farm.plan == plan then farm.plan = nil end
			elog(("farming: the game refused %d items"):format(refused))
		else farm.refused = 0 end
		return refused == 0
	end
	local goThink
	-- THE ROUTE. The sums agree with the real money to within a percent, so a life doesn't have to be felt out: which base goes down first, how
	-- much it has to earn, and which one comes after it is worked out beforehand, from many designs for many amounts of money, and then
	-- simply followed. What's standing is only replaced by something that brings the price closer, pause and all.
	local SWAP = 1.5                                             -- seconds between two bases
	local route = { lib = {}, node = {}, stale = 0, looks = 0 }
	farm.route = route
	route.clear = function() route.lib, route.node, route.stale, route.looks, route.target, route.solved = {}, {}, 0, 0, nil, nil end
	-- seconds from an empty plate with this design until there's `need`, with `have` in hand (log10s)
	local function reach(e, need, have)
		if have and have > -math.huge then
			if have >= need then return 0 end
			need += math.log10(1 - 10 ^ (have - need))
		end
		local got, speed, last = 0, 0, 0
		for _, a in ipairs(e.arr) do
			if speed > 0 and got + speed * (a.at - last) >= 1 then break end
			got += speed * (a.at - last)
			last = a.at
			local w = 10 ^ math.clamp(a.v - need, -300, 300)
			got += w
			if got >= 1 then return last end
			speed += w * a.r
		end
		if speed <= 0 then return math.huge end
		local T = last + (1 - got) / speed
		if e.flow < 1 and T > e.full then T = e.full + (T - e.full) / e.flow end
		return T
	end
	-- log10 of what has to be bought for it; nil when something can't be had
	local function bill(list, own)
		local map, need, cost = E.Items.GetItemMap(), {}, -math.huge
		for _, e in ipairs(list) do need[e.id] = (need[e.id] or 0) + 1 end
		for id, n in pairs(need) do
			if E.isBarred(id) then return nil end
			local short = n - own(id)
			if short > 0 then
				local it = map[id] or map[tonumber(id)]
				local tier = it and E.Tiers and E.Tiers[it.Tier]
				local c = it and not it.World and it.Cost ~= nil and type(tier) == "table" and tier.Shop == "Money" and E.lg(it.Cost)
				if not c then return nil end
				if c > -math.huge then
					c += math.log10(short)
					cost = math.max(cost, c) + math.log10(1 + 10 ^ (math.min(cost, c) - math.max(cost, c)))
				end
			end
		end
		return cost
	end
	local function kept(id)
		local map = E.Items.GetItemMap()
		local it = map[id] or map[tonumber(id)]
		return it and stays(it) and E.owned(id) or 0
	end
	-- one design. o = { way = "own" | "race" | "shop", budget, need = the money it's for (nil: as much as it can earn), seed }
	local function sketch(o)
		local climbs = E.climbing
		E.climbing = nil
		local ok, X, why = pcall(E.builderInput)
		E.climbing = climbs
		if not ok then error(X, 0) end
		if not X then return nil, why end
		X.owned = kept
		X.lazy, X.random, X.start, X.age = true, Random.new(o.seed), nil, 60
		X.goal = o.need and { need = o.need, skips = 0 } or nil
		X.budget = o.budget
		if o.way == "shop" then
			X.budget, X.purse = o.budget + math.log10(0.97), o.budget + math.log10(0.99)
			if o.budget < POOR then X.budget, X.purse = o.budget + 1e-7, o.budget + 1e-7 end
			X.onOne, X.minBelts, X.hurry, X.fill, X.shuffle, X.fresh = 1.001, 2, 0.012, 0.5, 1500, true
		else X.rounds, X.shuffle, X.onOne, X.keen = o.way == "own" and 0 or 1, 600, o.budget < POOR and 1.001 or 1.2, ({ 8, 4, 16 })[o.seed % 3 + 1] end
		X.measure()
		local last, slice = os.clock(), o.slice or 0.012
		X.breathe = function()
			if os.clock() - last > E.room(slice, slice >= FAST and 30 or 40) then
				last = E.pause()
				if not E.farming() then error("stopped", 0) end
			end
		end
		local P = E.planner(X)
		if not P.list then return nil, P.why end
		local Y = table.clone(X)
		Y.goal, Y.purse, Y.judgeOnly, Y.safe, Y.again = nil, nil, true, 1, false
		local J, recs = E.planner(Y).judge(P.list)
		if J.income == -math.huge then return nil, "it earns nothing" end
		local arr, sum, rate = {}, 0, 0
		for _, r in ipairs(recs) do
			rate += r.rate
			if r.v then
				arr[#arr + 1] = { at = r.t + 0.5 / r.rate, v = r.v, r = r.rate }
				sum += 10 ^ math.max(r.v - J.income, -300) * r.rate
			end
		end
		table.sort(arr, function(a, b) return a.at < b.at end)
		local cost = bill(P.list, kept)
		if not cost or cost > math.max(o.budget, -300) + 0.01 and cost > -math.huge then return nil, "it costs more than that" end
		E.note("idea", "farming route, " .. o.way, P.list, J.income, P, X)
		return { list = P.list, arr = arr, flow = math.min(1, 1 / math.max(sum, 1e-300)), full = X.limit / math.max(rate, 1e-9), income = J.income, trip = J.time or 0, time = arr[1] and arr[1].at or 0, cost = cost,
			budget = o.budget, way = o.way, n = #P.list, laps = P.design.laps, text = describe(P, X) }
	end
	-- the whole life, backwards: what comes best after each design, and how long until the price then. And forwards: how soon each can stand
	local function solve(price)
		local l, money = route.lib, E.startMoney()
		table.sort(l, function(a, b) return a.cost > b.cost end)
		for i, e in ipairs(l) do
			e.tail, e.next = reach(e, price), nil
			for j = 1, i - 1 do
				local f = l[j]
				if f.cost > e.cost + 0.1 and f.tail < e.tail then
					local t = reach(e, f.cost + 0.005) + SWAP + f.tail
					if t < e.tail * 0.97 - 0.3 then e.tail, e.next = t, f end
				end
			end
		end
		local first
		for i = #l, 1, -1 do
			local e = l[i]
			e.from = e.cost <= money and 0 or math.huge
			if e.from > 0 then for j = #l, i + 1, -1 do local f = l[j] if f.cost < e.cost then e.from = math.min(e.from, f.from + reach(f, e.cost + 0.005) + SWAP) end end end
			if e.from == 0 and (not first or e.tail < first.tail) then first = e end
		end
		route.first, route.eta, route.solved = first, first and first.tail or math.huge, price
		-- those that help nothing go
		if #l > 45 then
			local worst, at
			for i, e in ipairs(l) do if e ~= first and (not worst or e.from + e.tail > worst) then worst, at = e.from + e.tail, i end end
			table.remove(l, at)
		end
	end
	local function arrive(need)                                  -- the soonest this much can be there
		local t = math.huge
		for _, e in ipairs(route.lib) do if e.from < t then t = math.min(t, e.from + reach(e, need)) end end
		return t
	end
	local function steps()
		local out, e = {}, route.first
		while e and #out < 30 do out[#out + 1] = e e = e.next end
		return out
	end
	local function tell()
		if not route.first then return end
		local t = {}
		for i, e in ipairs(steps()) do t[i] = i == 1 and ("%d items"):format(e.n) or ("at $%s %d items"):format(E.short({ Mantissa = 10 ^ (e.cost % 1), Exponent = math.floor(e.cost) }), e.n) end
		GF.farmPlan = route.eta > FAR and "working out the route" or ("%s, then the price after %s"):format(table.concat(t, ", "), E.duration(route.eta))
		GF.designText = steps()[#steps()].text
	end
	-- what to work out next: the first base, then bases for more and more money as long as that can still save time, then better ones for the route there is
	local function nextJob(price)
		local money, node = E.startMoney(), route.node
		local rng = route.rng or Random.new(7)
		route.rng = rng
		if not node.own then node.own = true return { way = "own", budget = money, need = price, seed = 1 } end
		if not node.shop then node.shop = true return { way = "shop", budget = money, seed = 1 } end
		if #route.lib == 0 then return nil end
		local best = route.eta
		for k = math.floor(money / 0.6) + 1, math.floor((price - 0.4) / 0.6) do
			local b, done = k * 0.6, node[k] or 0
			if done < 3 then
				local t = arrive(b)
				if t + SWAP + 5 < math.min(best, 3600) and arrive(b + 0.6) > t + 1 then
					node[k] = done + 1
					return { way = done == 2 and "race" or "shop", budget = b, need = done ~= 1 and price or nil, seed = k * 10 + done }
				end
			end
		end
		if route.stale >= (best > 40 and 14 or 7) then return nil end
		route.looks += 1
		local l = steps()
		local i = rng:NextInteger(1, math.max(#l, 1))
		local e = l[i]
		if not e then return nil end
		local seed = 1000 + route.looks
		if i == 1 then return { way = rng:NextInteger(1, 3) == 1 and "shop" or "own", budget = money, need = e.next and e.next.cost + 0.01 or price, seed = seed } end
		-- a little less money comes sooner, a little more may buy a faster one
		return { way = ({ "shop", "shop", "race" })[rng:NextInteger(1, 3)], budget = math.max(e.cost + 0.02 + rng:NextNumber() * 0.9 - 0.35, money + 0.2), need = (e.next and rng:NextInteger(1, 2) == 1) and e.next.cost + 0.01 or price, seed = seed }
	end
	route.wanted = function()
		if GS.buildSpend <= 0 then return false end
		if not farm.plan then return farm.failed == keepsakes() end
		return farm.plan.eta > 45 or route.on and route.eta ~= nil and route.eta < farm.plan.eta * 0.95       -- one base for the whole life is enough when it's quick
	end
	route.think = function(now)
		if route.busy or farm.thinking then return end
		local price, sig = wanted(true), ("%d:%d"):format(keepsakes(), E.oreLimit())
		if route.sig ~= sig then
			-- other items: what can still be built stays, and there are a few more looks for what's new
			for i = #route.lib, 1, -1 do
				local c = bill(route.lib[i].list, kept)
				if c then route.lib[i].cost = c else table.remove(route.lib, i) end
			end
			if not route.cleared or now - route.cleared > 120 then route.node, route.cleared = {}, now end
			route.sig, route.stale, route.solved = sig, 0, nil
		end
		if farm.plan and farm.lookSig ~= keepsakes() and route.eta and route.eta < FAR then goThink("next", -math.huge, true) return end
		if route.solved ~= price then
			-- a dearer price: a few more looks every life, and all of it afresh once it's ten times dearer
			if route.solved then route.stale = math.min(route.stale, 6) end
			if not route.nodePrice or math.abs(price - route.nodePrice) > 0.9 then route.node, route.nodePrice = {}, price end
			solve(price)
			tell()
		end
		local job = nextJob(price)
		if not job then route.ready = true return end
		job.slice = route.eta < FAR and 0.012 or 0.022           -- nothing to go by yet: hurry
		route.busy = job
		task.spawn(function()
			local ok, e, why = pcall(sketch, job)
			route.busy = nil
			if not ok then
				if e ~= "stopped" and route.err ~= tostring(e) then route.err = tostring(e) elog("route: " .. route.err) end
				return
			end
			local was = route.eta or math.huge
			if e then
				route.lib[#route.lib + 1] = e
				solve(price)
				tell()
			end
			route.stale = route.eta < was * 0.97 and 0 or route.stale + (type(job.seed) == "number" and job.seed > 1000 and 1 or 0)
		end)
	end
	local function short(l) return "$" .. E.short({ Mantissa = 10 ^ (l % 1), Exponent = math.floor(l) }) end
	local function put(e, money, why)
		if E.baseBusy then return false end
		local before = E.readBase()
		if #before > 0 and not GS.baseIsOurs then keepOld(before) end
		E.climbing = nil
		farm.placing = true
		local ok, refused = swap(e.list, "", true)
		farm.placing = false
		if not ok then return false end
		GS.baseIsOurs, GS.baseWasOurs = true, true
		watching, tuned, lastDesign = nil, nil, nil
		farm.stand = { entry = e, income = e.income, time = e.time, at = os.clock(), life = E.life(), plan = e, have = E.lg(E.money()) or -math.huge }
		route.target, run.now = nil, nil
		GF.builderText = ("%s: %d items"):format(why, e.n)
		if refused > 0 then
			-- the line has a hole in it: never mind this one, the next best goes down without what was refused
			for id in pairs(E.refusedIds or {}) do E.bar(id) elog("route: the game refused " .. E.nameOf(id)) end
			for i = #route.lib, 1, -1 do if not bill(route.lib[i].list, kept) then table.remove(route.lib, i) end end
			farm.stand.entry, farm.stand.income, route.solved = nil, -math.huge, nil
			return false
		end
		return true
	end
	route.start = function()
		local e = route.first
		if not (e and route.eta < FAR and GS.buildSpend > 0 and #E.readBase() == 0) then return false end
		return put(e, nil, "next life")
	end
	-- true while the route has this life in hand
	route.follow = function(now)
		if E.baseBusy then return true end
		if #route.lib == 0 or not route.solved or not E.base() then return false end
		local price, money = (E.lg(E.price()) or 0) + 0.005, E.lg(E.money()) or -math.huge
		if money >= price then return true end
		local s, folder = farm.stand, E.itemsFolder()
		if s and s.life ~= E.life() then s = nil end
		local count = folder and #folder:GetChildren() or 0
		local e, gone = s and s.entry, s and now - s.at or 0
		local income = e and e.income or s and s.income or run.now and run.now.income or count > 0 and E.earned(20) or -math.huge
		-- seconds until this much is there, the way things stand
		local function til(need)
			if money >= need then return 0 end
			if count == 0 then return math.huge end
			if e and gone < e.trip * 1.1 + 2 then return math.max(reach(e, need, s.have) - gone, 0.3) end
			return 10 ^ math.min(need - income, 300) * (1 - 10 ^ (money - need))
		end
		local keep = til(price)
		-- does it do what the sums say? If not, it's out, and whatever is best without it comes instead
		if e and gone > reach(e, price, s.have) * 1.6 + 20 and gone > e.trip * 1.5 + 25 then
			local r = E.earned(math.clamp(e.trip, 20, 60))
			if r and r < e.income - 0.7 then
				elog(("route: earns 10^%.2f instead of 10^%.2f, out"):format(r, e.income))
				for i = #route.lib, 1, -1 do if route.lib[i] == e then table.remove(route.lib, i) end end
				s.entry, s.income, route.solved = nil, r, nil
				return true
			end
		end
		local best, total, wait, cost = nil, math.huge, 0, 0
		for _, f in ipairs(route.lib) do
			if f ~= e then
				local c = bill(f.list, E.owned)
				if c and (c <= money or f.cost > -math.huge) then
					local w = til(c + 0.005)
					if c <= money then w = 0 end
					local have = w == 0 and c > -math.huge and money + math.log10(math.max(1 - 10 ^ (c - money), 1e-12)) or w == 0 and money or nil
					local t = w + SWAP + math.min(reach(f, price, have), f.next and f.tail or math.huge)
					if t < total then best, total, wait, cost = f, t, w, c end
				end
			end
		end
		if not best or math.min(total, keep) > FAR then return false end      -- too far to see the end of: climb until it's in sight
		if E.climbing then E.climbing = nil fresh() if count > 0 and not e then farm.stand = { income = income, time = 0, at = now - 1e3, life = E.life() } end end
		if total < keep * 0.9 - 1 or count == 0 then
			if wait == 0 then
				put(best, money, count == 0 and "first base" or "next base")
				return true
			end
			GF.farmText = ("next base at %s, in about %s  ·  the price in about %s"):format(short(cost), E.duration(math.ceil(wait)), E.duration(math.ceil(total)))
			return true
		end
		GF.farmText = ("this base goes all the way  ·  the price in about %s"):format(E.duration(math.ceil(keep)))
		return true
	end
	-- straight after a reincarnation: the design that's ready goes down
	E.farmPlace = function()
		if not E.farming() then return false end
		local t0 = os.clock()
		while farm.plan and #E.readBase() > 0 and os.clock() - t0 < 3 do task.wait(0.05) end      -- the game is still clearing the old one
		if route.on and route.start() then return true end
		if not (farm.plan and farm.plan.eta <= FAR and #E.readBase() == 0 and putIt(farm.plan, "next life")) then return false end
		return true
	end
	-- can a plan still be put down with what's owned now?
	local function stillGood(plan)
		local map, need = E.Items.GetItemMap(), {}
		for _, e in ipairs(pocket(plan.list, true)) do need[e.id] = (need[e.id] or 0) + 1 end
		for _, e in ipairs(plan.list) do need[e.id] = (need[e.id] or 0) - 1 end
		for id, n in pairs(need) do
			local it = map[id] or map[tonumber(id)]
			local tier = it and E.Tiers and E.Tiers[it.Tier]
			-- short of some: all right for what the plan meant to buy
			if n < 0 and not (it and it.Cost ~= nil and type(tier) == "table" and tier.Shop == "Money" and (E.lg(it.Cost) or math.huge) <= plan.seed) then return false end
		end
		return true
	end
	local function predicted(plan, price) return left(price, -math.huge, plan.income, plan.time) end
	local function judged(plan) return predicted(plan, wanted(true)) + (plan.bias or farm.bias0 or 0) end
	local function usable(plan) return plan.limit == E.oreLimit() and (plan.sig == keepsakes() or stillGood(plan)) end
	local function pooled(plan)
		farm.pool = farm.pool or {}
		if not table.find(farm.pool, plan) then table.insert(farm.pool, plan) end
		for i = #farm.pool, 1, -1 do if not usable(farm.pool[i]) then table.remove(farm.pool, i) end end
		table.sort(farm.pool, function(a, b) return judged(a) < judged(b) end)
		while #farm.pool > 6 do table.remove(farm.pool) end
	end
	-- how this life went with the design that stood for all of it
	local function timed(plan, took, price)
		plan.runs = plan.runs or {}
		table.insert(plan.runs, took - predicted(plan, price))
		if #plan.runs > 4 then table.remove(plan.runs, 1) end
		local sum = 0 for _, x in ipairs(plan.runs) do sum += x end
		plan.bias, plan.took = sum / #plan.runs, took
		local low
		for _, p in ipairs(farm.pool or {}) do if p.bias and (not low or p.bias < low) then low = p.bias end end
		farm.bias0 = low
		pooled(plan)
		-- a design that's really slower makes way for the fastest one there is
		local best = farm.pool[1]
		if best and best ~= farm.plan and farm.plan and judged(best) < judged(farm.plan) - 0.25 then
			elog(("farming: %s really takes %.1f s; back to one that takes %.1f s"):format(farm.plan.n .. " items", judged(farm.plan), judged(best)))
			farm.plan = best
		end
	end
	goThink = function(kind, budget, quick)
		farm.thinking = kind
		farm.thoughtAt, farm.thoughtMoney = os.clock(), E.lg(E.money()) or -math.huge
		local sig = keepsakes()
		local look = kind == "next" and farm.lookSig == sig and (farm.looks or 0) or 0
		if kind == "next" then farm.lookSig, farm.looks, farm.lifeLooks = sig, look + 1, (farm.lifeLooks or 0) + 1 end
		task.spawn(function()
			local ok, plan, why = pcall(think, budget, quick, kind == "next", look)
			farm.thinking = nil
			if not ok then plan, why = nil, plan end
			if not plan then
				if why ~= "stopped" and not farm.plan then GF.farmPlan = "no design: " .. tostring(why) end
				farm.nextTry = os.clock() + 20
				if kind == "next" then farm.failed = sig end
				return
			end
			plan.sig = sig
			if kind == "next" then
				local was = farm.plan
				local want = wanted(true)
				if was and (was.sig == sig or stillGood(was)) and was.limit == plan.limit and judged(was) <= judged(plan) + 0.05 then
					was.price, was.sig = want, sig                        -- the one there is stays the best
					farm.stale = (farm.stale or 0) + 1
					return
				end
				farm.plan, farm.stale = plan, 0
				pooled(plan)
				GF.farmPlan = plan.eta > FAR and "too little to go on yet: climbing from the starting money" or ("the price after about %s, then %s"):format(E.duration(judged(plan)), perSecond(plan.income))
				GF.designText = plan.text
			end
			if kind == "more" and farm.plan and plan.eta < farm.plan.eta * 0.97 then
				farm.hint, farm.looks, farm.stale = plan.start, math.min(farm.looks or 0, 9), 0
			end
			farm.offer = plan                                         -- maybe worth changing to in this life already
		end)
	end
	E.farmStep = function(now)
		if not E.farming() then
			if farm.on then
				farm.on, farm.stand = false, nil
				if farm.limitWas then E.setOreLimit(farm.limitWas) farm.limitWas = nil end
			end
			E.climbing, route.on = nil, nil
			GF.farmText = GS.reinFarm and "waiting: you're away from your base or in a challenge" or "off"
			return
		end
		local life, price, money = E.life(), E.lg(E.price()) or 0, E.lg(E.money()) or -math.huge
		if not farm.on then
			farm.on, farm.life, farm.since, farm.marks = true, life, now, { { now, life } }
			if E.stopBuild then E.stopBuild() end
			watching, tuned = nil, nil
			local most = GF.ORE and GF.ORE.Max
			if most and E.setOreLimit and E.oreLimit() < most then
				farm.limitWas = E.oreLimit()
				E.setOreLimit(most)
			end
			elog("farming: started")
		end
		if life ~= farm.life then
			farm.lasted = now - (farm.since or now)
			local st = farm.lives and farm.lives[farm.life]
			if farm.took and st and st.plan and st.fresh and farm.priceWas then timed(st.plan, farm.took, farm.priceWas) end
			farm.lives = { [life] = farm.lives and farm.lives[life] }
			farm.took = nil
			if farm.priceWas then farm.step = math.clamp(price - farm.priceWas, 0, 1) end
			farm.life, farm.since, farm.lifeLooks = life, now, 0
			if E.climbing then fresh() end                            -- the next climb starts over
			farm.offer, farm.spent = nil, nil
			route.target = nil
			local m = farm.marks
			m[#m + 1] = { now, life }
			while #m > 2 and now - m[2][1] > 1200 do table.remove(m, 1) end
		end
		do
			local a, b = farm.marks[1], farm.marks[#farm.marks]
			GF.farmRate = b[2] > a[2] and ("%s an hour, last life took %s"):format(E.short((b[2] - a[2]) / math.max(now - a[1], 1) * 3600), E.duration(farm.lasted or 0)) or "after the first one"
		end
		farm.priceWas = price
		local s = farm.stand
		if s and s.life ~= life then s = nil farm.stand = nil end
		local eta = s and left(price, money, s.income, s.time - (now - s.at))
		if not route.on or money >= price then GF.farmText = money >= price and GF.planText or s and ("about %s to go"):format(E.duration(eta)) or farm.thinking and "designing the base for it" or "starting" end
		if E.baseBusy or not E.base() then return end
		local base = E.readBase()
		route.on = route.wanted()
		if route.on then
			farm.offer = nil
			route.think(now)
			if route.follow(now) then return end
		end
		if #base == 0 and farm.plan and farm.plan.eta <= FAR and putIt(farm.plan, "next life") then return end
		-- something better has been worked out: use it now if this life gets done sooner with it, taking the pause into account
		local offer = farm.offer
		if offer and money < price then
			farm.offer = nil
			if #base == 0 then if putIt(offer, "this life") then return end
			else
				local have = eta
				if not have then
					-- a base Babel didn't just put there: what does it make?
					local ok, J = pcall(function()
						local X = E.builderInput()
						X.goal = nil
						return atSpeed(SLOW, function() return E.planner(setmetatable({ judgeOnly = true, safe = 1, again = false }, { __index = X })).glance(base) end)
					end)
					have = ok and J.income > -math.huge and left(price, money, J.income, 0) or math.huge
					if ok and J.income > -math.huge then farm.stand = { income = J.income, time = J.time or 0, at = now - 1e3, life = life } end
				end
				local cost = payable(offer.list)
				if cost then
					local after = cost > -math.huge and money + math.log10(math.max(1 - 10 ^ math.min(cost - money, 0), 1e-9)) or money
					if left(price, after, offer.income, offer.time + 2) < have * 0.8 then putIt(offer, "faster base") return end
				end
			end
		end
		-- 0. The price is far out of reach: after ascending there's only the starting money and what little is kept. Then this life comes first,
		-- and it's played like an Overlord run: from the first dollars up, all the money at work, small steps and new bases as they pay.
		if GS.buildSpend > 0 and (farm.plan and farm.plan.eta > FAR or not farm.plan and farm.failed == keepsakes()) then
			if money >= price then return end
			if not E.climbing then
				E.climbing = true
				fresh()
				if #base > 0 and not GS.baseIsOurs then keepOld(base) end
				farm.stand, farm.offer, GS.baseIsOurs = nil, nil, true
			end
			run.last = now - (farm.since or now)
			local was = GF.runText
			climbStep(now)
			GF.farmText, GF.runText = "climbing from the start: " .. GF.runText, was
			if not farm.thinking and not route.busy and E.climbing and farm.lookSig ~= keepsakes() then goThink("next", -math.huge, true) end
			return
		end
		if E.climbing then
			E.climbing = nil
			fresh()
		end
		if farm.thinking or now < (farm.nextTry or 0) then return end
		-- 1. the base for the next life: whenever what you own, the price or the ore limit has changed
		local sig, p = keepsakes(), farm.plan
		if (farm.refused or 0) > 3 then GF.farmPlan = "the game keeps refusing items: have a look at your base" return end
		local more = p and seed() > math.max(p.seed, 0) + 1       -- there's early money to be had that the plan doesn't know of
		if not p and farm.failed ~= sig or more or p and (p.sig ~= sig or p.limit ~= E.oreLimit() or wanted(true) > p.price + 0.1 or wanted(true) < p.price - 0.7) then
			if more then p.seed = seed() end
			if p then                                                  -- on from what there is, with a few looks to go
				farm.looks, farm.lookSig, farm.stale = math.clamp(farm.looks or 1, 1, 7), sig, 0
			end
			goThink("next", -math.huge, not p)
			return
		end
		-- and a few more looks for a faster one while there's nothing else to do
		if p and farm.lookSig == sig and ((farm.looks or 0) < (p.eta > 35 and 14 or 10) and (farm.stale or 0) < (p.eta > 35 and 6 or 3) or (farm.lifeLooks or 0) < 3) and now - (farm.thoughtAt or 0) > 2 and #base > 0 then goThink("next", -math.huge, false) return end
		-- 2. a long life: what the money so far could do, at no more than a tenth of the price
		if GS.buildSpend > 0 and (not eta or eta > 60) and money > (farm.spent or 2) + 1 and money < price then
			farm.spent = money
			goThink("more", math.min(money, price - 1), false)
		end
	end
	-- the rest of a design that went down before it could all be paid for; and what a life makes in its first seconds
	local function opening(now)
		local s = farm.stand
		if not s or s.life ~= E.life() then return end
		if s.fresh and not s.seen and now - s.at >= 2 then
			s.seen = true
			local l = farm.early or {}
			farm.early = l
			local have = E.lg(E.money()) or -math.huge
			table.insert(l, math.max(have, s.paid or -math.huge))
			if #l > 3 then table.remove(l, 1) end
		end
		if s.rest and not E.baseBusy then
			local cost = payable(s.rest.list)
			if cost then
				local rest = s.rest
				s.rest, s.paid = nil, math.max(cost, E.lg(E.money()) or cost)
				local ok, refused = swap(rest.list, "", true)
				if not ok or refused > 0 then farm.refused = (farm.refused or 0) + 1 else GF.builderText = ("next life: %d items"):format(rest.n) end
			elseif now - s.at > 12 then                              -- it didn't come: without that from now on
				s.rest, farm.noSeed, farm.plan, farm.looks = nil, true, nil, 0
				farm.stand.income -= 3
			end
		end
	end
	-- The moment the price is reached counts, so it's watched all the time and not just whenever the other features are done.
	task.spawn(function()
		local next, wait = 0, 0
		while alive do
			task.wait(E.farming() and 0.05 or 0.5)
			if E.farming() then
				local ok, err = pcall(opening, os.clock())
				do                                                    -- how long each life really took, whoever reincarnated
					local l, t = E.life(), os.clock()
					if l ~= farm.seenLife then
						farm.took = farm.seenLife and l == farm.seenLife + 1 and t - farm.lifeAt or nil
						farm.seenLife, farm.lifeAt = l, t
					end
				end
				if ok and route.on and os.clock() >= (route.nextTick or 0) then
					route.nextTick = os.clock() + 0.2
					ok, err = pcall(route.follow, os.clock())
				end
				if not ok and farm.err ~= tostring(err) then farm.err = tostring(err) elog("farming: " .. farm.err) end
			end
			if E.farming() and E.reincarnate and not E.reining and not E.baseBusy and not E.quiet() and os.clock() >= next then
				local ok, go = pcall(E.shouldReincarnate, os.clock())
				if ok and go then
					local done, went = pcall(E.reincarnate, "farming")
					if done and went then wait = 0 else wait = math.min(math.max(wait * 2, 0.5), 30) end      -- refused: a little longer each time
					next = os.clock() + wait
				end
			end
		end
	end)
	-- what the challenge doesn't allow, or what would only cost the run time: turned down before it's sent
	local BLOCKED = { LoadBlueprint = true, PurchaseBlueprintItems = true, Unbox = true, PurchaseBox = true, Craft = true, Ascend = true }
	E.runBlocks = function(name) return (BLOCKED[name] or string.find(name, "^Salvage") ~= nil) and E.challenge() ~= nil end

	task.spawn(function()
		while alive do
			task.wait(1)
			if not E.quiet() then
				local ok, err = pcall(E.doctor, os.clock())
				if ok and not err then ok, err = pcall(E.builderStep, os.clock()) else err = ok and nil or err end
				if ok then ok, err = pcall(E.tuneStep, os.clock()) end
				if ok then ok, err = pcall(E.farmStep, os.clock()) end
				if ok then ok, err = pcall(E.runStep, os.clock()) end
				if not ok then elog("builder: " .. tostring(err)); GF.builderText = "error: " .. tostring(err); task.wait(10) end
			end
		end
	end)
	task.spawn(function()
		while alive do                                             -- the game makes its ore channel anew now and then
			if E.Net and E.Net.ok and E.Net.listen then pcall(E.Net.listen, "OreDelta", onOres) end
			task.wait(5)
		end
	end)
	root:add(function() alive = false; pcall(function() E.Net.unlisten("OreDelta", onOres) end) end)
end

------------------------------------------------------------------------------------------------ autopilot
-- One switch for everything that earns without costing you something you'd miss. Left for you to switch on: ascending
-- (resets your lives), salvage, rerolls and reigniting, spending Cosmite, wishes, and minigames (they take the screen).
do
	GS.autopilot, GS.autoSet = false, ""
	local LIST = { "autoRein", "reinSmart", "loadBp", "bpBuy", "autoChoice", "autoUpg", "upgMoney", "upgRein", "autoGift", "autoBoxes", "crates",
		"autoMile", "autoCraft", "craftNewOnly", "holdButtons", "openGifts", "placer", "autoGiftMile", "autoExtras", "stormGifts", "autoLost",
		"autoHandIn", "autoTree", "autoPick", "autoAppraise", "autoCheerShop", "autoFish", "fishGo", "fishSell", "fishUpg", "fishRod", "autoBait", "oreAuto", "clearStuck" }
	-- settings saved before a feature existed: with the autopilot on, the new one starts on too
	GF.newToAutopilot = function(saved)
		if not GS.autopilot then return end
		for _, k in ipairs(LIST) do
			if saved[k] == nil and GS[k] == false then
				GS[k] = true
				GS.autoSet ..= (GS.autoSet == "" and "" or ",") .. k
				if TOGGLES[k] then TOGGLES[k].set(true) end
			end
		end
	end
	GF.setAutopilot = function(v)
		GS.autopilot = v
		if v then
			local changed = {}
			for _, k in ipairs(LIST) do
				if GS[k] == false then
					GS[k] = true
					changed[#changed + 1] = k
					if TOGGLES[k] then TOGGLES[k].set(true) end
				end
			end
			GS.autoSet = table.concat(changed, ",")
		else
			-- switch off what it switched on; anything you had on before stays on
			for k in string.gmatch(GS.autoSet, "[^,]+") do
				if type(GS[k]) == "boolean" then
					GS[k] = false
					if TOGGLES[k] then TOGGLES[k].set(false) end
				end
			end
			GS.autoSet = ""
		end
		if GF.markDirty then GF.markDirty() end
	end
	GF.autoLine = function()
		local on = 0
		for _, k in ipairs(LIST) do if GS[k] then on += 1 end end
		return ("%d of %d on"):format(on, #LIST)
	end
	GF.doingLine = function()
		if E.quiet() then return "starting in a moment" end
		if E.travelling then return "away: " .. E.travelling end
		if E.baseBusy then return "rebuilding your base" end
		if E.farming and E.farming() then return "farming reincarnations: " .. GF.farmText end
		if GS.autoRein then return GF.planText end
		return GS.autopilot and "running" or "off"
	end
end

------------------------------------------------------------------------------------------------ click tracer
-- For the first 40 clicks after loading, the session log gets what was under the mouse: the topmost objects in the
-- game's screens (PlayerGui) and in Babel's (CoreGui), whether the game said it had handled the click, and whether
-- a text box had the keyboard. That shows what catches a click meant for one of the game's buttons.
do
	local GuiService = game:GetService("GuiService")
	local traced = 0
	local function names(list)
		local out = {}
		for i = 1, math.min(#list, 5) do
			local o = list[i]
			local tag = o:IsA("GuiButton") and " [button]" or (o.Active and " [active]" or "")
			out[i] = o:GetFullName() .. tag
		end
		return #out > 0 and table.concat(out, " | ") or "nothing"
	end
	root:add(UIS.InputBegan:Connect(function(i, processed)
		if traced >= 40 or i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		traced += 1
		local x, y = i.Position.X, i.Position.Y
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local inset = GuiService:GetGuiInset()
		local function at(container)
			local ok, list = pcall(function() return container:GetGuiObjectsAtPosition(x, y) end)
			if ok and #list == 0 then ok, list = pcall(function() return container:GetGuiObjectsAtPosition(x, y + inset.Y) end) end
			return ok, list
		end
		local okP, game_ = at(pg)
		local okC, mine = at(CoreGui)
		local box = UIS:GetFocusedTextBox()
		elog(("click %d at %d,%d  handled=%s  window=%s  textbox=%s  selected=%s"):format(traced, x, y, tostring(processed),
			shown and "open" or "hidden", box and box:GetFullName() or "none", GuiService.SelectedObject and GuiService.SelectedObject:GetFullName() or "none"))
		elog("   game ui: " .. (okP and names(game_) or ("error " .. tostring(game_))))
		elog("   core ui: " .. (okC and names(mine) or ("error " .. tostring(mine))))
	end))
end

------------------------------------------------------------------------------------------------ self-check
-- Everything Babel depends on, tested on load and with the Check Everything button. Each line goes to the session
-- log too, so a feature that does nothing can be traced to the piece that's missing.
do
	GF.checks = {}
	local function line(name, ok, detail) GF.checks[#GF.checks + 1] = { name = name, ok = ok, detail = detail } end
	E.selfCheck = function()
		table.clear(GF.checks)
		local ready = GF.ready()
		line("Game libraries", ready == "ready", ready)
		local safe, why = E.safeToCall()
		line("Game requests", safe, safe and "sent directly (the game's caller check is never run)" or why)
		local missing = E.blueprintNeeds and E.blueprintNeeds(math.floor(GS.bpSlot))
		line("Blueprint", missing ~= nil, missing and ("slot " .. math.floor(GS.bpSlot) .. " is saved") or ("slot " .. math.floor(GS.bpSlot) .. " is empty: save your layout in the game's Blueprints menu"))
		local okData, loaded = pcall(function() return E.Data and E.Data:IsLoaded() end)
		line("Your data", okData and loaded == true, okData and loaded and "loaded" or "not loaded yet")
		line("Your base", E.base() ~= nil, E.base() and E.base().Name or "the game hasn't given you a base")
		local world = LocalPlayer:GetAttribute("World")
		line("World", true, world and tostring(world) or "main world")
		local lacks = {}
		for _, f in ipairs({ { "getgc", getgc }, { "firetouchinterest", firetouchinterest }, { "fireproximityprompt", fireproximityprompt },
			{ "getconnections", getconnections }, { "debug.setupvalue", debug.setupvalue } }) do
			if not f[2] then lacks[#lacks + 1] = f[1] end
		end
		line("Executor", #lacks == 0, #lacks == 0 and "has everything Babel uses" or ("no " .. table.concat(lacks, ", ")))
		local net = E.fishNet and E.fishNet()
		line("Fishing channel", net == true, net and "found" or (E.Net.ok and "appears once you're in the fishing area" or E.Net.why))
		line("Fishing rod", E.rod and E.rod() ~= nil, E.rod and E.rod() and "in your backpack" or "none: the tackle shop by the ice hole gives one")
		local xmas = Workspace:FindFirstChild("Christmas World")
		local hole = xmas and xmas:FindFirstChild("Ice Fishing")
		line("Ice hole", hole ~= nil, hole and "loaded" or (xmas and "not loaded: go through the Fishing Portal" or "the Christmas world isn't loaded"))
		line("Minigames", E.Minigame ~= nil and E.MiniLib ~= nil, (E.Minigame and E.MiniLib) and "ready" or "the game's minigame modules aren't loaded")
		local okT, open = pcall(function() return E.Winter.TreeOpen(Workspace:GetServerTimeNow()) end)
		line("Christmas event", E.Winter ~= nil, E.Winter and (okT and open and "running" or "library loaded, tree closed") or "not loaded")
		line("Item effects", GF.effectsLine ~= nil, GF.effectsLine and GF.effectsLine() or "not looked at yet")
		line("Requests sent", true, GF.netText)
		for _, c in ipairs(GF.checks) do elog(("check  %-16s %s  %s"):format(c.name, c.ok and "ok" or "NO", tostring(c.detail))) end
		local bad = 0
		for _, c in ipairs(GF.checks) do if not c.ok then bad += 1 end end
		GF.checkText = bad == 0 and "everything ready" or (bad .. " thing" .. (bad == 1 and "" or "s") .. " not ready (see below)")
	end
	GF.checkText = "running in a few seconds"
	GF.checkLine = function(i)
		return function()
			local c = GF.checks[i]
			if not c then return "-" end
			return (c.ok and "" or "NO  ·  ") .. tostring(c.detail)
		end
	end
	GF.checkName = function(i) local c = GF.checks[i]; return c and c.name or "-" end
	GF.runCheck = function() GF.queue(E.selfCheck) end
	-- Test Connection: one read-only request (GetStatValue, as the game's Stats library sends at load). Requests from
	-- Babel and from the game share one numbering sequence, so if this one is answered the server is accepting
	-- requests from this client, the game's own included; if it isn't, the connection itself is the problem.
	GF.connText = "not tested"
	GF.testConnection = function() GF.queue(function()
		GF.connText = "testing..."
		local t0 = os.clock()
		local ok, r = E.request("GetStatValue")
		local ms = math.floor((os.clock() - t0) * 1000 + 0.5)
		local n = 0
		if type(r) == "table" then for _ in pairs(r) do n += 1 end end
		if ok and type(r) == "table" then
			GF.connText = ("answered in %d ms (%d stats): the server accepts requests from you"):format(ms, n)
		else
			GF.connText = ("NO answer after %d ms (%s): the server isn't accepting requests from you"):format(ms, tostring(r))
		end
		elog("connection test: " .. GF.connText)
	end) end
	task.delay(8, GF.runCheck)
end

------------------------------------------------------------------------------------------------ new in the game
-- Every effect on every item is looked up once, a few seconds after loading: one with no rule in Babel is read from the game's
-- own description (see ore effects). Items are compared with the ones seen last time (GardenOfEden/enos/seen.json), so the
-- window can say what the game added. Nothing here changes anything in the game.
do
	local SEEN = CACHE .. "/enos/seen.json"
	local newItems, firstLook, total, fresh = nil, false, 0, {}
	local function esc(t) return (string.gsub(tostring(t), "[&<>]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" })) end
	local function look()
		local map = E.Items and E.Items.GetItemMap and E.Items.GetItemMap()
		if type(map) ~= "table" or not E.effects then return false end
		-- the effects, through the planner's own reading of them
		E.readEffects = E.readEffects or {}
		local F = E.effects({ map = {}, shiny = function() return 1 end, lg = E.lg, describe = E.describeEffect, cashAdd = -math.huge, cashLow = -math.huge, furnaceBuff = 0 })
		local names = {}
		for _, it in pairs(map) do
			for z = 0, 8 do
				local tags = it[z == 0 and "SpecialTags" or "SpecialTags" .. z]
				if type(tags) == "table" then
					for k, v in pairs(tags) do
						local name = string.gsub(tostring(k), "<%d+>$", "")
						if not names[name] then
							names[name] = true
							total += 1
							if not F.knows(name) and E.readEffects[name] == nil then
								local text = E.describeEffect(name, type(v) == "table" and v or { v })
								local as, args = F.read(text)
								E.readEffects[name] = { text = text, as = as, args = as and args or nil, why = not as and args or nil }
							end
						end
					end
				end
			end
		end
		-- the items
		local seen = {}
		if isfile and isfile(SEEN) then
			local ok, data = pcall(function() return HttpService:JSONDecode(readfile(SEEN)) end)
			if ok and type(data) == "table" and type(data.items) == "table" then for _, id in ipairs(data.items) do seen[tostring(id)] = true end end
		end
		firstLook = next(seen) == nil
		newItems = {}
		local all = {}
		for id, it in pairs(map) do
			all[#all + 1] = tostring(id)
			if not firstLook and not seen[tostring(id)] and type(it) == "table" then newItems[#newItems + 1] = tostring(it.Name or id) end
		end
		table.sort(newItems)
		pcall(function()
			if isfolder and makefolder and not isfolder(CACHE .. "/enos") then makefolder(CACHE .. "/enos") end
			-- the ones found new stay new for this session; next time they're old news
			writefile(SEEN, HttpService:JSONEncode({ items = all }))
		end)
		return true
	end
	local function rule(r)
		local a = r.args or {}
		if r.as == "Multiply" then return ("x%s value"):format((string.gsub(("%.3f"):format(tonumber(a[1]) or 1), "%.?0+$", ""))) end
		if r.as == "Overload" then return ("x%s over %s s, then the ore is destroyed"):format((string.gsub(("%.3f"):format(tonumber(a[1]) or 1), "%.?0+$", "")), tostring(a[2])) end
		if r.as == "Destroy Chance" then return ("%d%% chance the ore is destroyed"):format(math.floor((tonumber(a[1]) or 0) * 100 + 0.5)) end
		return tostring(r.as)
	end
	GF.effectsLine = function()
		if total == 0 then return nil end
		local n = 0 for _ in pairs(E.readEffects or {}) do n += 1 end
		return n == 0 and ("%d in the game, all known"):format(total) or ("%d in the game, %d new ones read from its descriptions"):format(total, n)
	end
	GF.newsText = function()
		if not newItems then return "Looking..." end
		local lines = {}
		local list = {}
		for name, r in pairs(E.readEffects or {}) do list[#list + 1] = { name, r } end
		table.sort(list, function(a, b) return a[1] < b[1] end)
		if #list > 0 then lines[#lines + 1] = "<b>Effects new to Babel</b>" end
		for _, e in ipairs(list) do
			local r = e[2]
			lines[#lines + 1] = ("%s  ·  %s"):format(esc(e[1]), r.as == "nothing" and "doesn't change an ore's value" or r.as and ("used as " .. rule(r)) or ("left out: " .. esc(r.why or "can't be read")))
		end
		if firstLook then
			lines[#lines + 1] = (#lines > 0 and "\n" or "") .. "First look: every item there is now has been noted. Items the game adds from now on show up here."
		elseif #newItems > 0 then
			lines[#lines + 1] = (#lines > 0 and "\n" or "") .. ("<b>%d new item%s since last time</b>"):format(#newItems, #newItems == 1 and "" or "s")
			for i = 1, math.min(#newItems, 15) do lines[#lines + 1] = esc(newItems[i]) end
			if #newItems > 15 then lines[#lines + 1] = ("and %d more"):format(#newItems - 15) end
		end
		if #lines == 0 then return "Nothing new since last time. Every effect in the game has a rule in Babel." end
		return table.concat(lines, "\n")
	end
	task.spawn(function()
		for _ = 1, 20 do
			task.wait(6)
			local ok, done = pcall(look)
			if ok and done then return end
			if not ok then elog("new in the game: " .. tostring(done)) end
		end
	end)
end

------------------------------------------------------------------------------------------------ data log
-- Writes down everything Babel gets to see while you play, in GardenOfEden/enos/data, for later use:
--   ores/<tier>/<dropper>.json             one file per kind of ore: value, size, speed, effects, and what real ones did
--   ores/<tier>/<dropper> journeys.jsonl   real ores followed from dropper to furnace, one per line
--   components/<type>/<tier>/<item>.json   one file per item: multipliers, limits, effects, prices, and what it really gave
--   effects/<effect>.json                  what each effect does, which items have it, and how it went on real ores
--   designs/ideas, designs/bases           every design worked out; every base that stood, what it should earn and what it did
--   lives, income, activity, changes       one file a day; game/: the game's own tables; you/items.json: what you own
-- It only listens: nothing here sends a request or touches the game. The builder tells it (E.note) what it had worked out
-- anyway, real ores come from the messages the builder reads anyway, and the writing is done on a thread of its own: a
-- thousandth of a second per frame at most, one file at a time, and nothing while a base is being placed.
do
	GS.dataLog = true
	local DIR = CACHE .. "/enos/data"
	local MOST = 500e6                                           -- bytes of history; after that only the item files go on
	local alive, ready = true, false
	local index = { v = 1, files = {}, bytes = 0 }               -- what's in each file (a hash), so that only what changed is written
	local jobs, first, tail, dropped = {}, 1, 0, 0               -- things to do, in order: jobs[first] .. jobs[tail]
	local lines, order = {}, {}                                  -- history waiting to be written, by file
	local count = { items = 0, total = 0, ores = 0, ideas = 0, bases = 0, lives = 0 }
	local last, slice, lastErr = os.clock(), 0.001, nil

	local function busy() return E.baseBusy or E.reining or not GS.dataLog end
	local function rest()                                         -- the next frame; less of it when frames are slow
		local dt = task.wait()
		if slice < 1 then slice = type(dt) == "number" and dt > 1 / 40 and 0.0005 or 0.001 end
		while alive and busy() do task.wait(0.25) end
		last = os.clock()
	end
	local function breathe() if os.clock() - last > slice then rest() end end
	local function job(f)
		if tail - first > 600 then dropped += 1 return end
		tail += 1
		jobs[tail] = f
	end
	local function complain(what, err)
		err = what .. ": " .. tostring(err)
		if lastErr ~= err then lastErr = err elog("data log: " .. err) end
	end
	local function now() return os.date("!%Y-%m-%dT%H:%M:%SZ") end
	local function day() return os.date("%Y-%m-%d") end
	local function round(x, n) local k = 10 ^ (n or 4) return math.floor(x * k + 0.5) / k end

	-- files ---------------------------------------------------------------------------------------------------------
	local made = {}
	local function folder(path)
		if made[path] or not (isfolder and makefolder) then return end
		local up = string.match(path, "^(.*)/[^/]+$")
		if up then folder(up) end
		if not isfolder(path) then makefolder(path) end
		made[path] = true
	end
	local function clean(s)                                       -- fit for a file name
		s = string.gsub(string.gsub(tostring(s), "<[^>]->", ""), '[%c<>:"/\\|%?%*]', "")
		s = string.gsub(string.gsub(s, "^%s+", ""), "[%s%.]+$", "")
		return s == "" and "unnamed" or string.sub(s, 1, 80)
	end
	local function put(path, txt)
		path = DIR .. "/" .. path
		folder(string.match(path, "^(.*)/"))
		writefile(path, txt)
		if slice < 1 then rest() end
	end
	-- readable JSON with the keys in order: the same data always gives the same text
	local ESC = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
	local function quote(s) return '"' .. string.gsub(s, '[%c"\\]', function(c) return ESC[c] or ("\\u%04x"):format(string.byte(c)) end) .. '"' end
	local function show(v, pad)
		local t = type(v)
		if t == "number" then
			if v ~= v then return '"nan"' elseif v == math.huge then return '"infinite"' elseif v == -math.huge then return '"-infinite"' end
			return v % 1 == 0 and math.abs(v) < 1e15 and ("%d"):format(v) or ("%.7g"):format(v)
		elseif t == "boolean" then return tostring(v)
		elseif t ~= "table" then return quote(tostring(v)) end
		if next(v) == nil then return "{}" end
		local list, deep, out, size = #v > 0, pad .. "\t", {}, 0
		if list then for i = 1, #v do out[i] = show(v[i], deep) size += #out[i] end
		else
			local keys = {}
			for k in pairs(v) do keys[#keys + 1] = tostring(k) end
			table.sort(keys)
			for i, k in ipairs(keys) do
				local x = v[k]
				if x == nil then x = v[tonumber(k)] end
				out[i] = quote(k) .. ": " .. show(x, deep)
				size += #out[i]
			end
		end
		local a, b = list and "[" or "{", list and "]" or "}"
		local flat = size < 110
		if flat then for _, x in ipairs(out) do if string.find(x, "\n", 1, true) then flat = false break end end end
		if flat then return a .. " " .. table.concat(out, ", ") .. " " .. b end
		return a .. "\n" .. deep .. table.concat(out, ",\n" .. deep) .. "\n" .. pad .. b
	end
	local function hash(s)
		local h = 5381
		for i = 1, #s - 3, 4 do h = (h * 33 + (string.unpack("<I4", s, i))) % 4294967296 end
		for i = #s - #s % 4 + 1, #s do h = (h * 33 + string.byte(s, i)) % 4294967296 end
		return ("%08x%x"):format(h, #s)
	end
	-- history: one line each, kept for a few seconds and then added to the file in one go
	local function line(path, t)
		if index.bytes > MOST then return end
		local ok, txt = pcall(function() return HttpService:JSONEncode(t) end)
		if not ok then complain("a line", txt) return end
		if not lines[path] then lines[path] = {} order[#order + 1] = path end
		table.insert(lines[path], txt)
	end
	local function flush(path)
		local l = lines[path]
		if not l then return end
		lines[path] = nil
		local full, txt = DIR .. "/" .. path, table.concat(l, "\n") .. "\n"
		folder(string.match(full, "^(.*)/"))
		index.bytes += #txt
		if not isfile(full) then writefile(full, txt)
		elseif appendfile then appendfile(full, txt)
		else writefile(full, readfile(full) .. txt) end
	end

	-- the game's values as plain data ---------------------------------------------------------------------------------
	local function big(l)                                        -- log10 -> readable, and exact enough to count with
		if not l then return nil end
		if l == -math.huge then return 0 end
		if l < 9 and l > -4 then return round(10 ^ l, 5) end
		return { text = E.short({ Mantissa = 10 ^ (l % 1), Exponent = math.floor(l) }), log10 = round(l, 5) }
	end
	local function tidy(v, depth, seen, left)
		breathe()
		local t = typeof(v)
		if t == "number" or t == "boolean" or t == "string" then return v end
		if t == "Vector3" then return { round(v.X), round(v.Y), round(v.Z) } end
		if t == "EnumItem" then return v.Name end
		if t == "Color3" then return "#" .. v:ToHex() end
		if t ~= "table" or depth > 9 or seen[v] or left.n <= 0 then return nil end
		left.n -= 1
		if type(rawget(v, "Mantissa")) == "number" and type(rawget(v, "Exponent")) == "number" then return big(E.lg(v)) end
		seen[v] = true
		local out, n, total = {}, #v, 0
		for _ in pairs(v) do total += 1 end
		for k, x in pairs(v) do
			local y = tidy(x, depth + 1, seen, left)
			if total == n then if y == nil then y = "?" end out[k] = y      -- no holes in a list
			elseif type(k) == "string" or type(k) == "number" then out[tostring(k)] = y end
		end
		seen[v] = nil
		return out
	end
	local function plain(v) return tidy(v, 0, {}, { n = 30000 }) end
	local function bare(s) return type(s) == "string" and (string.gsub(string.gsub(s, "<[^>]->", ""), "%s+", " ")) or nil end

	-- one file per item -----------------------------------------------------------------------------------------------
	local docs, dirty = {}, {}                                   -- id -> { path, facts, sum, seen }
	local fxSeen, fxDirty = {}, {}                               -- effect -> what it did on real ores
	local FOLDERS = { Upgrader = "Upgraders", Dropper = "Droppers", Processor = "Furnaces", Conveyor = "Conveyors", Decoration = "Decorations" }
	local function tierOf(it) local t = E.Tiers and E.Tiers[it.Tier] return type(t) == "table" and t.Name ~= nil and tostring(t.Name) or "Tier " .. tostring(it.Tier) end
	local function pathOf(id, it)
		local name = ("%s (%s)"):format(clean(it.Name or id), clean(id))
		if it.Type == "Dropper" then return ("ores/%s/%s"):format(clean(tierOf(it)), name) end
		local kind = tostring(it.Type or "Other")
		return ("components/%s/%s/%s"):format(FOLDERS[kind] or clean(kind), clean(tierOf(it)), name)
	end
	local function readBack(path)
		local full = DIR .. "/" .. path
		if not isfile(full) then return nil end
		local ok, t = pcall(function() return HttpService:JSONDecode(readfile(full)) end)
		return ok and type(t) == "table" and t or nil
	end
	local function facts(id, it, X, F)
		local shiny = X.shiny(id)
		local d = { id = id, name = it.Name, type = it.Type, tier = tierOf(it), about = bare(it.Description), shinyMultiplier = shiny ~= 1 and shiny or nil,
			keptWhenReincarnating = it.ReincarnationProof == true or not X.shop(it), keptWhenAscending = it.AscensionProof, world = plain(it.World), event = plain(it.Event) }
		if it.Cost ~= nil then d.price = big(E.lg(it.Cost)) end
		local value = E.lg(it.Value)
		if value and value > -math.huge then value += math.log10(shiny) end
		if it.Type == "Dropper" then
			local each, every = tonumber(it.DropCount) or 1, math.max(tonumber(it.Delay) or 1, 0.05)
			d.ore = { value = big(value), size = X.oreSize(id), material = plain(it.Material), perDrop = each, secondsBetween = every,
				perSecond = round(each / every), valuePerSecond = big(value and value + math.log10(each / every)) }
		elseif it.Type == "Processor" then d.sellsAt = { multiplier = big(value) } end
		local okR, rules = pcall(F.rules, id)
		for zone, q in pairs(okR and rules or {}) do
			d.upgrades = d.upgrades or {}
			d.upgrades["part " .. zone] = { does = q.times and "multiplies" or "adds", by = big(q.v), timesPerOre = q.limit, countsTogetherWith = q.tag,
				worksFromOreValue = q.cash and q.low and q.low > -math.huge and big(q.low) or nil, worksUpToOreValue = q.cash and big(q.high) or nil }
		end
		for z = 0, 8 do
			local tags = it[z == 0 and "SpecialTags" or "SpecialTags" .. z]
			for k, v in pairs(type(tags) == "table" and tags or {}) do
				local name = string.gsub(tostring(k), "<%d+>$", "")
				local args = type(v) == "table" and v or { v }
				local new = E.readEffects and E.readEffects[name]
				local ok, says = pcall(E.describeEffect, name, args)
				d.effects = d.effects or {}
				table.insert(d.effects, { name = name, part = z > 0 and z or nil, values = plain(args), says = ok and bare(says) or nil, key = tostring(k),
					usedAs = new and (new.as or "left out: " .. tostring(new.why)) or nil })
			end
		end
		if d.effects then table.sort(d.effects, function(a, b) if a.key ~= b.key then return a.key < b.key end return (a.part or 0) < (b.part or 0) end) end
		local r = E.Recipes and (E.Recipes[id] or E.Recipes[tonumber(id)])
		if type(r) == "table" and type(r.Recipe) == "table" then
			d.madeFrom = {}
			for _, need in ipairs(r.Recipe) do d.madeFrom[#d.madeFrom + 1] = { item = E.nameOf(tostring(need[1])), id = tostring(need[1]), amount = tonumber(need[2]) or 1 } end
		end
		d.raw = {}                                                 -- every field the game has for it, also the ones nobody knows yet
		for k, v in pairs(it) do if type(k) == "string" and k ~= "Creators" then d.raw[k] = plain(v) end end
		return d
	end
	local function seenOf(id)                                      -- what real ores showed about an item; goes on from the file
		local D = docs[id]
		if not D then return nil end
		if not D.seen then
			local old = readBack(D.path .. ".json")
			D.seen = old and type(old.seen) == "table" and old.seen or {}
		end
		return D.seen
	end
	local function writeItem(id)
		local D = docs[id]
		local seen = seenOf(id)
		D.facts.seen = next(seen) and seen or nil
		local txt = show(D.facts, "")
		D.facts.seen = nil
		put(D.path .. ".json", txt)
		index.files[D.path] = D.sum
	end
	local function changes(id, D)                                 -- the game changed an item: what was it before?
		local old = readBack(D.path .. ".json")
		if not (old and type(old.raw) == "table") then return end
		local raw = HttpService:JSONDecode(show(D.facts.raw, ""))     -- as it reads back
		local keys, what = {}, {}
		for k in pairs(old.raw) do keys[k] = true end
		for k in pairs(raw) do keys[k] = true end
		for k in pairs(keys) do
			if show(old.raw[k], "") ~= show(raw[k], "") then what[#what + 1] = { field = k, was = old.raw[k], now = raw[k] } end
		end
		if #what > 0 then line("changes/" .. day() .. ".jsonl", { t = now(), version = game.PlaceVersion, id = id, name = D.facts.name, changed = what }) end
	end
	local function survey(X)
		local F = E.effects(X)
		local map, ids, effects = X.map, {}, {}
		for id in pairs(map) do ids[#ids + 1] = id end
		table.sort(ids, function(a, b) return (tonumber(a) or 0) < (tonumber(b) or 0) end)
		count.total = #ids
		for i, id in ipairs(ids) do
			local ok, err = pcall(function()
				local it = map[id]
				local D = { path = pathOf(id, it), facts = facts(id, it, X, F) }
				breathe()
				D.sum = hash(show(D.facts, ""))
				docs[id] = D
				for _, e in ipairs(D.facts.effects or {}) do
					local x = effects[e.name] or { name = e.name, items = {} }
					effects[e.name] = x
					x.rule = e.usedAs and "read from the game's description: " .. e.usedAs or "has its own rule in Babel"
					table.insert(x.items, { item = it.Name, id = id, type = it.Type, part = e.part, values = e.values, says = e.says })
				end
				breathe()
				if index.files[D.path] ~= D.sum or not isfile(DIR .. "/" .. D.path .. ".json") then
					changes(id, D)
					breathe()
					writeItem(id)
					task.wait(0.04)
					last = os.clock()
				end
			end)
			if not ok then complain("item " .. tostring(id), err) end
			count.items = i
			if not alive then return end
		end
		for name, x in pairs(effects) do
			local D = { path = "effects/" .. clean(name), facts = x }
			D.sum = hash(show(x, ""))
			docs["fx:" .. name] = D
			breathe()
			if index.files[D.path] ~= D.sum or not isfile(DIR .. "/" .. D.path .. ".json") then writeItem("fx:" .. name) task.wait(0.04) last = os.clock() end
			if not alive then return end
		end
	end
	local function keep(path, t)                                  -- a table as it is now, written when it's different
		local txt = show(t, "")
		local sum = hash(txt)
		if txt == "{}" or index.files[path] == sum then return end
		put(path .. ".json", txt)
		index.files[path] = sum
	end
	local function tables()                                       -- the game's own
		for name, t in pairs({ tiers = E.Tiers, currencies = E.Currencies, recipes = E.Recipes, upgrades = E.Upgrades, boxes = E.Boxes, milestones = E.Milestones }) do
			if type(t) == "table" then
				local out = plain(t) or {}
				-- some only hand their table out: GetBoxMap, GetTypeMap...
				for k, f in pairs(t) do
					if type(f) == "function" and type(k) == "string" and string.find(k, "^Get%a+Map$") then
						local ok, got = pcall(f)
						if ok and type(got) == "table" then out[string.sub(k, 4)] = plain(got) end
					end
				end
				keep("game/" .. name, out)
			end
		end
	end
	local function belongings()
		local own = {}
		for id, c in pairs(E.group("Items")) do
			breathe()
			local n = math.floor(E.count(c) + 0.5)
			if n > 0 then own[("%s (%s)"):format(E.nameOf(id), tostring(id))] = n end
		end
		keep("you/items", own)
	end

	-- bases and designs -------------------------------------------------------------------------------------------------
	local function flat(list)                                      -- a copy, as the builder goes on changing its own
		local out = {}
		for i, e in ipairs(list) do out[i] = { e.id, e.x, e.z, e.r, e.state ~= nil and tostring(e.state) or nil } end
		return out
	end
	local function nameOf(items)                                   -- the same layout always has the same name
		local a, b = 0, 0
		for _, e in ipairs(items) do
			local k = (((tonumber(e[1]) or #tostring(e[1])) * 31 + e[2] * 2 + 1000) * 2003 + e[3] * 2 + 1000) * 4 + e[4]
			a = (a + k * 16777619 % 4294967296) % 4294967296
			b = (b + (k % 65521) * (k % 65519)) % 4294967296
		end
		return ("%08x%08x"):format(a, b)
	end
	local function contents(items)
		local n, out = {}, {}
		for _, e in ipairs(items) do n[e[1]] = (n[e[1]] or 0) + 1 end
		for id, c in pairs(n) do out[E.nameOf(id)] = c end
		return out
	end
	local function lg(l) return type(l) == "number" and l > -math.huge and l < math.huge and round(l) or nil end
	local known, knownN = {}, 0                                    -- layout -> how it was thought of
	local base                                                     -- the base that stands now
	local tap = { ores = {}, live = 0, kind = {}, next = {}, n = {}, count = {}, done = {}, base = nil }      -- filled by the builder's reading of the ore messages
	local function closeBase(why)
		local b = base
		base = nil
		if not b or os.clock() - b.at < 3 then return end
		count.bases += 1
		local stood = round(os.clock() - b.at, 1)
		job(function()
			line("designs/bases/" .. day() .. ".jsonl", { t = now(), base = b.id, from = b.began, stood = stood, ended = why, by = known[b.id] or (b.ours and "Babel" or "you, or a blueprint"), life = b.life, ascension = b.asc, oreLimit = b.limit,
				shouldEarn = lg(b.should), earned = lg(b.best), earnedLast = lg(b.last), lost = b.lost, lostTo = b.lostTo, tripSeconds = lg(b.trip), oresAtOnce = lg(b.ores), contents = contents(b.items), items = b.items })
		end)
	end
	local said = {}
	said.base = function(X, list, J)                              -- what stands now, and what the sums make of it
		local items = flat(list)
		local id = nameOf(items)
		tap.kind, tap.base = {}, { X = X, list = list, stories = {}, n = 0 }
		for _, e in ipairs(list) do
			local it = X.map[e.id]
			if it and it.Type == "Dropper" and tonumber(e.uid) then tap.kind[tonumber(e.uid)] = e.id end
		end
		if base and base.id == id and base.life == E.life() then base.should = J.income return end
		closeBase("changed")
		base = { id = id, items = items, at = os.clock(), began = now(), life = E.life(), asc = E.ascension(), limit = E.oreLimit(), should = J.income, trip = J.time, ores = J.ores, ours = GS.baseIsOurs }
	end
	said.idea = function(how, list, income, P, X, text)           -- a design
		if tail - first > 300 then dropped += 1 return end
		local items, D, R = flat(list), P and P.design, P and P.result
		local t = { t = now(), how = how, what = text, life = E.life(), ascension = E.ascension(), money = lg(E.lg(E.money())), oreLimit = E.oreLimit(), earns = lg(income), items = items }
		if R then t.tripSeconds, t.oresAtOnce, t.sellsFor, t.space, t.secondsToPrice = lg(R.time), lg(R.ores), lg(R.high), lg(R.share), lg(R.eta) end
		if P then t.costs, t.furnace = lg(P.cost), P.furnace end
		if X then t.budget = lg(X.budget) end
		if D then
			t.laps = D.laps
			for _, k in ipairs({ "cash", "loop", "once", "dups" }) do
				local l = {}
				for _, u in ipairs(D[k] or {}) do l[#l + 1] = { u.id, u.row or 1 } end
				if #l > 0 then t[k] = l end
			end
		end
		if how == "builder" and P and P.left then t.leftOut = {} for i, l in ipairs(P.left) do t.leftOut[i] = { l.id, tostring(l.why) } end end
		job(function()
			t.base, t.contents = nameOf(items), contents(items)
			if not known[t.base] then
				knownN += 1
				if knownN > 5000 then known, knownN = {}, 1 end
				known[t.base] = how
			end
			t.furnace = t.furnace and E.nameOf(t.furnace)
			for _, l in ipairs(t.leftOut or {}) do l[1] = E.nameOf(l[1]) end
			count.ideas += 1
			line("designs/ideas/" .. day() .. ".jsonl", t)
		end)
	end
	said.verdict = function(what, earns, should, before)
		local t = { t = now(), base = base and base.id, verdict = what, earned = lg(earns), shouldEarn = lg(should), before = lg(before) }
		job(function() line("designs/verdicts/" .. day() .. ".jsonl", t) end)
	end
	-- what was asked of the game and what came back: crafts, boxes, rerolls, upgrades... (odds can be counted from these)
	local QUIET = { PlaceItem = true, SellItem = true, ClientSettings = true, GetStatValue = true, GetChallengeBoard = true, WinterFish = true }
	said.request = function(what, args, worked, a, b)
		if QUIET[what] then return end
		local t = { t = now(), life = E.life(), what = what, worked = worked }
		job(function()
			t.with = plain({ table.unpack(args, 1, args.n) })
			local res = worked and (type(a) == "table" or b ~= nil) and plain({ a, b }) or nil
			if res and #show(res, "") < 6000 then t.got = res end
			line("activity/" .. day() .. ".jsonl", t)
		end)
	end
	said.fish = function(fish, tier, landed)
		local t = { t = now(), what = "fish", fish = fish, tier = tier, landed = landed }
		job(function() line("activity/" .. day() .. ".jsonl", t) end)
	end
	E.note = function(what, ...)
		if not alive or not GS.dataLog or not said[what] then return end
		local ok, err = pcall(said[what], ...)
		if not ok then complain(what, err) end
	end

	-- real ores ------------------------------------------------------------------------------------------------------------
	local function tally(s, key, x)                                -- least, most, average, last
		local q = type(s[key]) == "table" and s[key] or { n = 0, average = 0, least = x, most = x }
		q.n += 1
		q.average = round(q.average + (x - q.average) / q.n, 5)
		q.least, q.most, q.last = math.min(q.least, x), math.max(q.most, x), x
		s[key] = q
	end
	local function measured(id, l, expected)                        -- a real ore's value went x 10^l in this item
		local s = seenOf(id)
		if not s then return end
		local x = round(10 ^ l, 4)
		s.passes = (s.passes or 0) + 1
		tally(s, "multiplied", x)
		s.expected = round(10 ^ expected, 4)
		if math.abs(l - expected) > 0.02 then s.notAsExpected = (s.notAsExpected or 0) + 1 end
		-- for chances: how often each multiplier came
		s.times = type(s.times) == "table" and s.times or {}
		local key, n = "x" .. ("%.3g"):format(x), 0
		for _ in pairs(s.times) do n += 1 end
		if s.times[key] or n < 25 then s.times[key] = (s.times[key] or 0) + 1 end
		s.lastSeen = day()
		dirty[id] = true
	end
	-- Which item did what: the jumps in a real ore's value over time, laid beside the items the sums say it meets on this base and
	-- when. Both are lined up as a whole (time and size of each jump; boosts for the whole base come in between and stay over). A
	-- jump only counts for an item when no other item could have had a part in it.
	local function learn(o)
		local B = o.base
		if not B or #o.log == 0 then return nil end
		local key = tostring(o.from)
		local s = B.stories[key]
		if s == nil then
			if B.n >= 12 then return nil end
			B.n += 1
			B.P = B.P or E.planner(setmetatable({ judgeOnly = true, safe = 1, again = false, breathe = breathe }, { __index = B.X }))
			if slice < 1 then rest() end
			s = B.P.story(B.list, o.from) or false
			if s then
				local ev, v = {}, s.v
				for _, e in ipairs(s.events) do if e[3] == 1 and math.abs(e[4] - v) > 1e-4 then ev[#ev + 1] = { e[2], e[4] - v, e[1] } v = e[4] end end
				if s.sold and s.pay and s.last and math.abs(s.pay - s.last) > 1e-4 then ev[#ev + 1] = { s.sold, s.pay - s.last, s.t } end
				s.ev = ev
			end
			B.stories[key] = s
			if slice < 1 then rest() end
		end
		if not s or #s.ev == 0 then return nil end
		local ev, jumps, prev = s.ev, {}, s.v
		for _, e in ipairs(o.log) do
			if math.abs(e[2] - prev) > 1e-4 then jumps[#jumps + 1] = { e[1], e[2] - prev } end
			prev = e[2]
		end
		-- the cheapest way to pair them up, in order; either side may have some left over
		local cost, way = { [0] = {} }, {}
		for j = 0, #jumps do cost[0][j] = j == 0 and 0 or cost[0][j - 1] + 0.1 + math.min(math.abs(jumps[j][2]), 1) * 0.6 end
		for i = 1, #ev do
			local row, up, w, e, t = {}, cost[i - 1], {}, ev[i][2], ev[i][3]
			cost[i], way[i] = row, w
			row[0], w[0] = up[0] + 0.35, 1
			for j = 1, #jumps do
				local d, gap = jumps[j][2], math.abs(jumps[j][1] - t)
				local best, how = up[j] + 0.35, 1
				local over = row[j - 1] + 0.1 + math.min(math.abs(d), 1) * 0.6
				if over < best then best, how = over, 2 end
				if gap < 0.8 then
					local both = up[j - 1] + math.min(math.abs(d - e), 1.5) + gap
					if both < best then best, how = both, 3 end
				end
				row[j], w[j] = best, how
			end
		end
		local pair, n, i, j = {}, 0, #ev, #jumps
		while i > 0 do
			local how = way[i][j]
			if how == 3 then pair[i] = j n += 1 i -= 1 j -= 1 elseif how == 2 then j -= 1 else i -= 1 end
		end
		if n < 3 or n < #ev * 0.6 then return nil end                   -- another way round, a copy, or a base changed meanwhile: says nothing
		local steps = {}
		for k, e in ipairs(ev) do
			local at = pair[k]
			if at then
				local d = jumps[at][2]
				local function apart(m) return ev[m] == nil or pair[m] ~= nil or math.abs(ev[m][3] - e[3]) > 0.6 end
				if math.abs(d - e[2]) < 0.02 or apart(k - 1) and apart(k + 1) then steps[#steps + 1] = { jumps[at][1], e[1], d, e[2] } end
			end
		end
		for _, e in ipairs(steps) do measured(e[2], e[3], e[4]) end
		return steps
	end
	local function journey(o)
		local D = docs[o.kind]
		if not D then return end
		count.ores += 1
		local s = seenOf(o.kind)
		s.followed = (s.followed or 0) + 1
		local took = o.sold or o.gone
		local fate = o.sold and "sold" or o.early and "gone too soon, destroyed or cleared away" or o.due and "gone when it was due, so sold" or "gone"
		s.ended = type(s.ended) == "table" and s.ended or {}
		s.ended[fate] = (s.ended[fate] or 0) + 1
		tally(s, "seconds", took)
		local top = -math.huge
		for _, e in ipairs(o.log) do top = math.max(top, e[2]) end
		if top > -math.huge then
			tally(s, "highestValueLog10", top)
			s.highestValue = big(s.highestValueLog10.most)
		end
		-- effects on it: when each began and ended
		local open = {}
		for _, e in ipairs(o.fx) do
			local n = tostring(e[2])
			if e[3] == 1 then
				open[n] = open[n] or e[1]
				s.effects = type(s.effects) == "table" and s.effects or {}
				s.effects[n] = (s.effects[n] or 0) + 1
			elseif open[n] then
				local f = fxSeen[n] or {} fxSeen[n] = f
				tally(f, "seconds", round(e[1] - open[n], 2))
				f.takenOff = (f.takenOff or 0) + 1
				open[n], fxDirty[n] = nil, true
			end
		end
		for n, at in pairs(open) do
			local f = fxSeen[n] or {} fxSeen[n] = f
			tally(f, "seconds", round(took - at, 2))
			local k = o.early and "oreGoneTooSoon" or "oreReachedTheEnd"
			f[k] = (f[k] or 0) + 1
			fxDirty[n] = true
		end
		s.lastSeen = day()
		dirty[o.kind] = true
		local ok, steps = pcall(learn, o)
		if not ok then complain("matching an ore", steps) steps = nil end
		local named = {}
		for i, e in ipairs(steps or {}) do named[i] = { e[1], E.nameOf(e[2]), round(10 ^ e[3], 4) } end
		line(D.path .. " journeys.jsonl", { t = now(), base = base and base.id, ended = fate, seconds = took, values = o.log, effects = #o.fx > 0 and o.fx or nil, items = #named > 0 and named or nil })
	end

	-- now and then -----------------------------------------------------------------------------------------------------------
	local lifeAt, whole, topMoney = os.clock(), false, -math.huge
	table.insert(E.onNewLife, function(what)
		local t = { what = what, took = round(os.clock() - lifeAt, 1), seenFromItsStart = whole, mostMoney = lg(topMoney), lastBase = base and base.id, farming = GS.reinFarm == true }
		lifeAt, topMoney, whole = os.clock(), -math.huge, true
		if not GS.dataLog then return end
		closeBase(what)
		count.lives += 1
		t.t, t.life, t.ascension, t.priceNow = now(), E.life(), E.ascension(), lg(E.lg(E.price()))
		job(function() line("lives/" .. day() .. ".jsonl", t) end)
	end)
	local function minute()
		local out = { t = now(), life = E.life(), ascension = E.ascension(), money = lg(E.lg(E.money())), earns = lg(E.earned and E.earned(45)), should = base and lg(base.should), base = base and base.id,
			ores = E.oreCount and E.oreCount() or nil, oreLimit = E.oreLimit(), price = lg(E.lg(E.price())) }
		for c, v in pairs(E.group("Currencies")) do if c ~= "Money" then out.others = out.others or {} out.others[tostring(c)] = big(E.lg(v)) end end
		line("income/" .. day() .. ".jsonl", out)
	end
	local function look()                                          -- every 10 seconds: how the base that stands is doing
		topMoney = math.max(topMoney, E.lg(E.money()) or -math.huge)
		if not base then return end
		local r = E.earned and E.earned(20)
		if r and r > -math.huge and os.clock() - base.at > 20 then base.last, base.best = r, math.max(base.best or r, r) end
		local lost, why
		if E.oreLosses then lost, why = E.oreLosses() end
		if lost then base.lost, base.lostTo = round(lost), lost > 0.005 and why or nil end
	end
	local function keepSeen()                                      -- what was learned goes into the files
		for kind, n in pairs(tap.count) do
			local s = seenOf(kind)
			if s then s.dropped = (s.dropped or 0) + n dirty[kind] = true end
		end
		table.clear(tap.count)
		for n in pairs(fxDirty) do
			-- an effect no item is listed with still gets its file
			if not docs["fx:" .. n] then docs["fx:" .. n] = { path = "effects/" .. clean(n), facts = { name = n }, sum = "seen" } end
			local s = seenOf("fx:" .. n)
			for k, v in pairs(fxSeen[n]) do
				local q = s[k]
				if type(v) ~= "table" then s[k] = (q or 0) + v
				elseif type(q) ~= "table" then s[k] = v
				else
					q.average = round((q.average * q.n + v.average * v.n) / (q.n + v.n), 5)
					q.n, q.least, q.most, q.last = q.n + v.n, math.min(q.least, v.least), math.max(q.most, v.most), v.last
				end
			end
			dirty["fx:" .. n] = true
		end
		table.clear(fxSeen)
		table.clear(fxDirty)
		local todo = {}
		for id in pairs(dirty) do todo[#todo + 1] = id end
		table.clear(dirty)
		for _, id in ipairs(todo) do
			writeItem(id)
			if slice < 1 then
				task.wait(0.1)
				last = os.clock()
				if not alive then return end
			end
		end
	end
	local function keepIndex() put("index.json", HttpService:JSONEncode(index)) end
	GF.dataText = "starting"
	GF.dataLine = function()
		if not GS.dataLog then return "off" end
		if not ready then return count.total > 0 and ("looking at item %d of %d"):format(count.items, count.total) or GF.dataText end
		return ("%d items on file  ·  %.1f MB of history%s"):format(count.total, index.bytes / 1e6, index.bytes > MOST and ", full: move the data folder away to go on" or "")
	end
	GF.dataSession = function() return ("%d ores followed  ·  %d designs  ·  %d bases  ·  %d lives"):format(count.ores, count.ideas, count.bases, count.lives) end
	E.dataLog = { count = count, tap = tap, docs = docs, index = index, isReady = function() return ready end }

	task.spawn(function()
		local function try(what, f, ...)
			local ok, err = pcall(f, ...)
			if not ok then complain(what, err) end
			return ok
		end
		task.wait(12)                                               -- loading comes first
		if not (writefile and readfile and isfile) then GF.dataText = "your executor can't write files" return end
		try("index", function()
			local old = readBack("index.json")
			if old and old.v == 1 and type(old.files) == "table" then index.files, index.bytes = old.files, tonumber(old.bytes) or 0 end
		end)
		try("read me", function()
			put("READ ME.txt", table.concat({ "Everything Babel has seen of the game while you played. It stays on this computer.", "",
				"ores          one file per kind of ore (dropper), by tier: value, size, speed, effects; \"seen\" is what real ones did",
				"              \"... journeys.jsonl\" next to it: real ores followed to the furnace. values = [seconds, log10 of the value], items = [seconds, item, multiplier]",
				"components    one file per item, by type and tier: multipliers, limits, effects, prices; \"seen\" is what it really did to ores",
				"effects       one file per effect: what the game says, the items that have it, how long it stayed on real ores",
				"designs       ideas: every design worked out. bases: every base that stood. verdicts: new bases kept or undone. items = [id, x, z, quarter turns, setting]",
				"lives         one line per reincarnation or ascension", "income        one line a minute", "activity      crafts, boxes, upgrades, rerolls, fish: what was asked for and what came of it",
				"changes       items the game changed, before and after", "game          the game's own tables", "you           what you own", "",
				"The .jsonl files have one entry per line. shouldEarn, earns, earned, money and price are log10: 12.5 means 10^12.5 (a second)." }, "\r\n"))
		end)
		local due = { survey = 0, tables = 0, look = 0, minute = os.clock() + 60, own = 0, seen = os.clock() + 90, lines = 0, index = os.clock() + 60 }
		while alive do
			task.wait(0.25)
			last = os.clock()
			if E.oreWatch then E.oreWatch.tap = GS.dataLog and tap or nil end
			if not busy() then
				local t = os.clock()
				if not ready and t >= due.survey then
					due.survey = t + 5
					local X, why
					try("items", function() X, why = E.builderInput() end)
					if X then
						rest()
						if try("items", survey, X) and alive then ready = true try("index", keepIndex) end
					else GF.dataText = "waiting: " .. tostring(why) end
				end
				-- what happened, oldest first
				while first <= tail and alive do
					local f = jobs[first]
					jobs[first] = nil
					first += 1
					try("note", f)
					breathe()
				end
				if ready then while tap.done[1] and alive do try("ore", journey, table.remove(tap.done, 1)) breathe() end
				elseif #tap.done > 200 then table.clear(tap.done) end
				for id, o in pairs(tap.ores) do if os.clock() - o.at > 900 then tap.ores[id] = nil tap.live -= 1 end end
				t = os.clock()
				if not alive then break end
				if not base and E.standing and not E.baseBusy then try("base", said.base, table.unpack(E.standing)) end      -- switched on later
				if t >= due.look then due.look = t + 10 try("base", look)
				elseif t >= due.minute then due.minute = t + 60 try("income", minute)
				elseif t >= due.lines and order[1] then due.lines = t + (#order > 3 and 0.5 or 5) try("writing", flush, table.remove(order, 1))
				elseif ready and t >= due.seen then due.seen = t + 120 try("ores", keepSeen)
				elseif ready and t >= due.tables then due.tables = math.huge try("tables", tables)
				elseif ready and t >= due.own then due.own = t + 300 try("belongings", belongings)
				elseif ready and t >= due.index then due.index = t + 300 try("index", keepIndex) end
			end
		end
	end)
	root:add(function()
		if not alive then return end
		closeBase("Babel was closed")
		alive, slice = false, math.huge                           -- what's still waiting is written without any pause
		if E.oreWatch then E.oreWatch.tap = nil end
		pcall(function()
			while first <= tail do pcall(jobs[first]) first += 1 end
			if ready then pcall(keepSeen) end
			while order[1] do pcall(flush, table.remove(order, 1)) end
			if ready then keepIndex() end
		end)
	end)
end

------------------------------------------------------------------------------------------------ places, codes, your base
do
	GF.goText, GF.codeText = "-", "-"
	GS.place, GS.code = "Your Base", ""
	-- named spots: the map's markers (Game.Markers, Christmas World.Markers) and every claimed base
	E.places = function()
		local out = {}
		local function add(name, pos) if name and pos then out[#out + 1] = { name = name, pos = pos } end end
		local base = E.base()
		local bp = base and base:FindFirstChild("Base")
		if bp then add("Your Base", bp.Position) end
		local game_ = Workspace:FindFirstChild("Game")
		local bases = game_ and game_:FindFirstChild("Bases")
		for _, b in ipairs(bases and bases:GetChildren() or {}) do
			local owner, part = b:FindFirstChild("Owner"), b:FindFirstChild("Base")
			if owner and owner.Value and owner.Value ~= LocalPlayer and part then add(owner.Value.DisplayName .. "'s Base", part.Position) end
		end
		local function markers(folder)
			for _, m in ipairs(folder and folder:GetChildren() or {}) do
				local pos = m:GetAttribute("Position")
				if typeof(pos) == "Vector3" then add(tostring(m:GetAttribute("Label") or m.Name), pos) end
			end
		end
		markers(game_ and game_:FindFirstChild("Markers"))
		local xmas = Workspace:FindFirstChild("Christmas World")
		markers(xmas and xmas:FindFirstChild("Markers"))
		return out
	end
	GF.PLACES = {}
	pcall(function() for _, p in ipairs(E.places()) do GF.PLACES[#GF.PLACES + 1] = p.name end end)
	if #GF.PLACES == 0 then GF.PLACES = { "Your Base" } end
	GF.goPlace = function() GF.queue(function()
		local _, ch = E.root()
		for _, p in ipairs(E.places()) do
			if p.name == GS.place and ch then
				ch:PivotTo(CFrame.new(p.pos + Vector3.new(0, 5, 0)))
				GF.goText = "went to " .. p.name
				return
			end
		end
		GF.goText = GS.place .. " isn't here right now"
	end) end
	GF.redeem = function() GF.queue(function()
		local code = (tostring(GS.code):gsub("^%s+", ""):gsub("%s+$", ""))
		if code == "" then GF.codeText = "type a code first" return end
		local r = E.request("RedeemCode", code)
		GF.codeText = r == true and ("redeemed " .. code) or ("not redeemed (" .. tostring(r) .. ")")
	end) end
end

------------------------------------------------------------------------------------------------ you: speed, jump, noclip, fly
do
	GS.speedOn, GS.speed, GS.jumpOn, GS.jump, GS.infJump, GS.noclip, GS.fly, GS.flySpeed = false, 32, false, 75, false, false, false, 60
	local stock = setmetatable({}, { __mode = "k" })     -- humanoid -> { property -> { base, mine } }
	local function hold(hum, prop, on, value)
		local s = stock[hum]
		local rec = s and s[prop]
		if on then
			if not s then s = {}; stock[hum] = s end
			if not rec or (hum[prop] ~= value and hum[prop] ~= rec.mine) then rec = { base = hum[prop] }; s[prop] = rec end
			if hum[prop] ~= value then hum[prop] = value end
			rec.mine = value
		elseif rec then
			if hum[prop] == rec.mine then hum[prop] = rec.base end
			s[prop] = nil
		end
	end
	local collided = setmetatable({}, { __mode = "k" })  -- part -> true while noclip turned it off
	root:add(RunService.Heartbeat:Connect(function()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		hold(hum, "WalkSpeed", GS.speedOn and not GS.fly, GS.speed)
		if GS.jumpOn then pcall(function() hum.UseJumpPower = true end) end
		hold(hum, "JumpPower", GS.jumpOn, GS.jump)
		hold(hum, "PlatformStand", GS.fly, true)
		local rootPart = ch:FindFirstChild("HumanoidRootPart")
		if GS.fly and rootPart then
			local cam = Workspace.CurrentCamera
			local dir = Vector3.zero
			if not UIS:GetFocusedTextBox() then
				local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
				if UIS:IsKeyDown(Enum.KeyCode.W) then dir += look end
				if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= look end
				if UIS:IsKeyDown(Enum.KeyCode.D) then dir += right end
				if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= right end
				if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
			end
			rootPart.AssemblyLinearVelocity = dir.Magnitude > 0 and dir.Unit * GS.flySpeed or Vector3.zero
		end
	end))
	-- noclip: the body's parts stop colliding while it's on, and get their own setting back after
	root:add(RunService.Stepped:Connect(function()
		local ch = LocalPlayer.Character
		if GS.noclip and ch then
			for _, p in ipairs(ch:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then collided[p] = true; p.CanCollide = false end
			end
		elseif next(collided) then
			for p in pairs(collided) do pcall(function() p.CanCollide = true end) end
			table.clear(collided)
		end
	end))
	root:add(UIS.JumpRequest:Connect(function()
		if not GS.infJump then return end
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end))
	root:add(function()
		for hum, s in pairs(stock) do for prop, rec in pairs(s) do pcall(function() if hum[prop] == rec.mine then hum[prop] = rec.base end end) end end
		for p in pairs(collided) do pcall(function() p.CanCollide = true end) end
	end)
end

------------------------------------------------------------------------------------------------ light
do
	GS.fullbright, GS.noFog, GS.timeOn, GS.time = false, false, false, 12
	local held = {}                                       -- instance -> { property = the game's value }
	local function keep(on, o, prop, value)
		local h = held[o]
		if on then
			if not h then h = {}; held[o] = h end
			if h[prop] == nil then h[prop] = o[prop] end
			if o[prop] ~= value then o[prop] = value end
		elseif h and h[prop] ~= nil then
			o[prop] = h[prop]
			h[prop] = nil
		end
	end
	local function frame()
		keep(GS.fullbright, Lighting, "Ambient", Color3.fromRGB(150, 150, 150))
		keep(GS.fullbright, Lighting, "OutdoorAmbient", Color3.fromRGB(150, 150, 150))
		keep(GS.fullbright, Lighting, "GlobalShadows", false)
		keep(GS.timeOn, Lighting, "ClockTime", GS.time)
		for _, a in ipairs(Lighting:GetChildren()) do if a:IsA("Atmosphere") then
			keep(GS.noFog, a, "Density", 0)
			keep(GS.noFog, a, "Haze", 0)
		end end
	end
	local bind = "enos_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Babel listens for the FOV changing and puts its value on top straight away, and a render step animates
-- the zoom. With both off, the camera is left alone.
do
	GS.fovOn, GS.fov, GS.zoom, GS.zoomAmount, GS.zoomKey = false, 90, false, 3, "CapsLock"
	local zoomCur, base, set, writing = 1, nil, nil, false
	local function target()
		local b = GS.fovOn and GS.fov or base
		return b and math.clamp(b / zoomCur, 1, 120) or nil
	end
	local function apply(cam)
		local f = cam.FieldOfView
		if set and math.abs(f - set) < 0.01 then f = base else base = f end      -- the game's own value
		if GS.fovOn or zoomCur > 1.005 then
			set = target()
			if set and math.abs(cam.FieldOfView - set) > 0.01 then
				writing = true; cam.FieldOfView = set; writing = false
			end
		elseif set then
			writing = true; cam.FieldOfView = base; writing = false
			set = nil
		end
	end
	local camRef, camConn
	local function watch()
		local cam = Workspace.CurrentCamera
		if cam == camRef then return end
		if camConn then camConn:Disconnect() end
		camRef, set, base = cam, nil, nil
		if cam then
			camConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
				if writing or not (GS.fovOn or zoomCur > 1.005 or set) then return end
				apply(cam)
			end)
		end
	end
	watch()
	local camChanged = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	local bindName = "enos_cam_" .. randomName()
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value + 5, function(dt)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		if cam ~= camRef then watch() end
		local key = Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock
		local want = (GS.zoom and UIS:IsKeyDown(key) and not UIS:GetFocusedTextBox()) and GS.zoomAmount or 1
		zoomCur = zoomCur + (want - zoomCur) * math.clamp(dt * 14, 0, 1)
		if GS.fovOn or zoomCur > 1.005 or set then apply(cam) end
	end)
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bindName) end)
		if camConn then camConn:Disconnect() end
		camChanged:Disconnect()
		if set and Workspace.CurrentCamera and base then Workspace.CurrentCamera.FieldOfView = base end
	end)
end

------------------------------------------------------------------------------------------------ HUD, FPS
do
	GS.hideHud, GS.fpsCapOn, GS.fpsCap = false, false, 144
	local hudOff = setmetatable({}, { __mode = "k" })    -- ScreenGui -> true while we hid it
	local fpsSet = false
	local function step()
		-- hide the game's HUD (for screenshots or a clean view); every ScreenGui in PlayerGui
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if GS.hideHud and pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and g.Enabled then hudOff[g] = true; g.Enabled = false end
			end
		elseif next(hudOff) then
			for g in pairs(hudOff) do pcall(function() g.Enabled = true end) end
			table.clear(hudOff)
		end
		-- frame rate cap (the executor's setfpscap)
		if setfpscap then
			if GS.fpsCapOn then pcall(setfpscap, GS.fpsCap); fpsSet = true
			elseif fpsSet then pcall(setfpscap, 60); fpsSet = false end
		end
	end
	GF.applyMisc = function() pcall(step) end
	local alive = true
	task.spawn(function()
		while alive do pcall(step); task.wait(0.5) end
	end)
	root:add(function()
		alive = false
		GS.hideHud, GS.fpsCapOn = false, false
		pcall(step)
	end)
end

------------------------------------------------------------------------------------------------ misc
do
	GS.autoSave, GS.antiAfk, GS.autoRejoin, GS.reload = true, true, true, true
	-- Idle: Roblox kicks after 20 minutes without input, and the game's own Anti-Afk script reports you after 14.
	-- A fake click handles the first; telling that script's input handler "there was input" handles the second.
	local VirtualUser = ref(game:GetService("VirtualUser"))
	root:add(LocalPlayer.Idled:Connect(function()
		if GS.antiAfk then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end
	end))
	local awake, lastAwake = nil, -100
	table.insert(E.ticks, function(now)
		if not GS.antiAfk or not getconnections or now - lastAwake < 60 then return end
		lastAwake = now
		if not awake then
			for _, c in ipairs(getconnections(UIS.InputBegan)) do
				local ok, f = pcall(function() return c.Function end)
				if ok and type(f) == "function" and string.find(debug.info(f, "s") or "", "Anti-Afk", 1, true) then awake = f; break end
			end
		end
		if awake then pcall(awake) end
	end)
	local TeleportService = ref(game:GetService("TeleportService"))
	GF.rejoin = function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end
	-- dropped from the server: rejoin. Moved or rejoined for any reason: load Babel again on the other side.
	local queueTeleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	GF.canReload = queueTeleport ~= nil
	local queued = false
	root:add(LocalPlayer.OnTeleport:Connect(function()
		if GS.reload and queueTeleport and not queued then
			queued = true
			pcall(GF.saveConfig)
			pcall(queueTeleport, [[loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()]])
		end
	end))
	local rejoining = false
	root:add(game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
		if not GS.autoRejoin or rejoining or not msg or msg == "" then return end
		rejoining = true
		elog("disconnected: " .. tostring(msg))
		task.spawn(function()
			while GS.autoRejoin do
				task.wait(8)
				pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
				task.wait(20)
			end
			rejoining = false
		end)
	end))
	GF.serverHop = function()
		local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100"):format(game.PlaceId)
		local data = HttpService:JSONDecode(game:HttpGet(url))
		local options = {}
		for _, srv in ipairs(data.data or {}) do
			if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 0) then options[#options + 1] = srv.id end
		end
		if #options == 0 then error("no other server with a free slot") end
		TeleportService:TeleportToPlaceInstance(game.PlaceId, options[math.random(#options)], LocalPlayer)
	end

	-- settings: GardenOfEden/enos/config.json in the executor workspace, loaded on start, auto-saved
	local CONFIG_FILE = CACHE .. "/enos/config.json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/enos") then makefolder(CACHE .. "/enos") end
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(out))
	end
	GF.loadConfig = function(silent)
		if not (isfile and readfile and isfile(CONFIG_FILE)) then
			if silent then return false end
			error("no saved settings yet")
		end
		local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
		for k, v in pairs(data.game or {}) do
			if GS[k] ~= nil and type(GS[k]) == type(v) then GS[k] = v end
		end
		if GF.newToAutopilot then GF.newToAutopilot(data.game or {}) end
		local keys = data.keys or {}
		if keys.menu and Enum.KeyCode[keys.menu] then E.setMenuKey(Enum.KeyCode[keys.menu]) end
		if keys.esp and Enum.KeyCode[keys.esp] then E.setToggleKey(Enum.KeyCode[keys.esp]) end
		if GF.applyWorld then GF.applyWorld() end
		if GF.applyMisc then GF.applyMisc() end
		return true
	end
	local dirty = false
	GF.markDirty = function() dirty = true end
	local alive = true
	task.spawn(function()
		while alive do
			task.wait(2)
			if dirty and GS.autoSave then
				dirty = false
				pcall(GF.saveConfig)
			end
		end
	end)
	root:add(function() alive = false end)
	task.defer(function() pcall(GF.loadConfig, true) end)
end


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
-- Same tabs, sections and controls as the original ESP Suite panel.



-- rows that only store a value
local function Flag(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, GS[key], function(v) GS[key] = v end, key)
end
local function Num(card, order, first, def, key)
	return SliderRow(card, order, first, def, GS[key], function(v) GS[key] = v end, key)
end

-- Farm: reincarnating, blueprints, ascending
local function buildFarm(cols)
	local ap = Card(cols[1], "Autopilot", 0)
	ToggleRow(ap, 1, true, "Automate Everything", "Switches on everything that earns, on every tab", GS.autopilot, GF.setAutopilot, "autopilot")
	StatusRow(ap, 2, false, "Features", 1, GF.autoLine)
	StatusRow(ap, 3, false, "Doing", 0.5, GF.doingLine)
	SubLabel(ap, 4, "Left to you: ascending, salvage, rerolls, reigniting, spending Cosmite, wishes and minigames. Switching it off only switches off what it switched on.")

	local s = Card(cols[1], "Your Progress", 1)
	StatusRow(s, 1, true, "Life", 1, GF.lifeLine)
	StatusRow(s, 2, false, "Money", 1, GF.moneyLine)
	StatusRow(s, 3, false, "Reincarnation", 1, GF.priceLine)
	StatusRow(s, 4, false, "Ascension", 2, GF.ascendLine)
	StatusRow(s, 5, false, "Lives This Session", 1, GF.livesLine)
	StatusRow(s, 6, false, "Ores on Your Base", 1, GF.oreLine)
	StatusRow(s, 7, false, "Game Link", 5, GF.ready)

	local r = Card(cols[1], "Auto Reincarnate", 2)
	Flag(r, 1, true, "Auto Reincarnate", "Reincarnate on its own", "autoRein")
	Flag(r, 2, false, "Smart Timing", "Wait for another skip only while that wins more lives an hour", "reinSmart")
	Num(r, 3, false, { "Skips to Wait For (Smart off)", 0, 50, GS.minSkips, "", 0 }, "minSkips")
	StatusRow(r, 4, false, "Most You Can Skip", 5, GF.skipCapLine)
	StatusRow(r, 5, false, "Plan", 0.5, function() return GF.planText end)
	ButtonRow(r, 6, { { "Reincarnate Now", "rotate-ccw", true, GF.reincarnateNow } })
	StatusRow(r, 7, false, "Last", 0.5, function() return GF.reinText end)

	local fr = Card(cols[2], "Reincarnation Farming", 0)
	Flag(fr, 1, true, "Farm Reincarnations", "Builds the base that gets to the next reincarnation soonest, reincarnates, and starts again", "reinFarm")
	StatusRow(fr, 2, false, "This Life", 0.5, function() return GF.farmText end)
	StatusRow(fr, 3, false, "Lives", 1, function() return GF.farmRate end)
	StatusRow(fr, 4, false, "Base for the Next Life", 1, function() return GF.farmPlan end)
	SubLabel(fr, 5, "Takes over reincarnating, rebuilding and tuning while it's on, with the most ores the game allows. The base you have now is remembered: Builder, Put My Old Base Back.")

	local b = Card(cols[2], "Rebuild After", 1)
	Flag(b, 1, true, "Load a Blueprint", "Rebuild your base right after reincarnating", "loadBp")
	Flag(b, 2, false, "Buy What's Missing", "Buy the blueprint's missing shop items first", "bpBuy")
	Num(b, 3, false, { "First Blueprint (slot)", 1, 10, GS.bpSlot, "", 0 }, "bpSlot")
	InputRow(b, 4, false, "Then, Once Affordable", "Bigger layouts in order, e.g. 2, 3", GS.bpLater, "none", function(t) GS.bpLater = t end)
	StatusRow(b, 5, false, "First One Needs", 2, GF.needLine)
	StatusRow(b, 6, false, "Now", 0.5, function() return GF.buildText end)
	ButtonRow(b, 7, { { "Build Now", "undo-2", true, GF.loadBlueprintNow }, { "Buy Missing", "tag", false, GF.buyBlueprintNow } })
	ButtonRow(b, 8, { { "Withdraw Whole Base", "log-out", false, GF.withdrawBase } })
	SubLabel(b, 9, "Save your layouts in the game's Blueprints menu first. Babel places what you can afford, then fills in the rest as money comes in. Withdraw puts every placed item back in your inventory.")

	local a = Card(cols[2], "Ascend", 2)
	Flag(a, 1, true, "Auto Ascend", "Ascend once you have enough lives", "autoAscend")
	SubLabel(a, 2, "Ascending resets your lives and puts some items into escrow, like the game's own button.")

	local c = Card(cols[1], "Reincarnation Choices", 3)
	Flag(c, 1, true, "Auto Keep the Best", "Take the best card offered after reincarnating, or what the crafts you want need (Items tab)", "autoChoice")
	StatusRow(c, 2, false, "Offered", 1, GF.choiceLine)
	ButtonRow(c, 3, { { "Keep the Best Now", "check", false, GF.claimChoiceNow } })
	StatusRow(c, 4, false, "Last", 0.5, function() return GF.choiceText end)

	local ol = Card(cols[1], "Ore Limit", 4)
	Flag(ol, 1, true, "Automatic", "Raise it while your base is full, lower it if your frame rate drops", "oreAuto")
	Num(ol, 2, false, { "Keep FPS Above", 15, 120, GS.oreFps, "", 0 }, "oreFps")
	StatusRow(ol, 3, false, "Ores", 0.5, GF.oreLine)
	StatusRow(ol, 4, false, "Now", 0.5, function() return GF.oreText end)
	Num(ol, 5, false, { "Or Pick a Limit (or type it)", 100, 1000, GS.oreLimit, "", 0, onType = function() GF.setOreNow() end }, "oreLimit")
	ButtonRow(ol, 6, { { "Set This Limit", "check", true, GF.setOreNow } })
	SubLabel(ol, 7, "The game's own setting for your main base. Its menu stops at " .. GF.ORE.Max .. "; you can type more, but the server decides if it counts. A higher limit only earns more if your base is hitting it, and more ores mean more lag.")

	local st = Card(cols[1], "Stuck Ores", 5)
	Flag(st, 1, true, "Clear Stuck Ores", "Remove ores that stopped moving while your base is nearly full", "clearStuck")
	Num(st, 2, false, { "Stuck After (seconds)", 10, 180, GS.stuckAfter, "", 0 }, "stuckAfter")
	Flag(st, 3, false, "Even With Gates", "Also on a base with a gate or ore stopper", "stuckGates")
	StatusRow(st, 4, false, "Cleared", 1, function() return tostring(GF.stuckCount) end)
	StatusRow(st, 5, false, "Now", 0.5, function() return GF.stuckText end)
	SubLabel(st, 6, "Cleared ores aren't sold. The longest stuck go first, three at a time, so the rest of the line can move again.")

	local o = Card(cols[2], "Next Life's Rarest", 3)
	for i = 1, 4 do StatusRow(o, i, i == 1, "#" .. i, 3, GF.oddsLine(i)) end
	SubLabel(o, 5, "Your own reincarnation pool, reignited items included, rarest first.")
end

-- Upgrades: the upgrade tree
local function buildUpgrades(cols)
	local u = Card(cols[1], "Upgrade Tree", 1)
	Flag(u, 1, true, "Auto Buy Upgrades", "Cheapest first, with the currencies switched on below", "autoUpg")
	ButtonRow(u, 2, { { "Buy Everything I Can", "check", true, GF.buyUpgradesNow } })
	StatusRow(u, 3, false, "Upgrades", 1, GF.upgLine)
	StatusRow(u, 4, false, "Next Out of Reach", 2, GF.nextUpgLine)
	StatusRow(u, 5, false, "Last", 0.5, function() return GF.upgText end)

	local c = Card(cols[2], "Spend", 1)
	Flag(c, 1, true, "Money", "Upgrades paid in money", "upgMoney")
	Flag(c, 2, false, "Reincarnites", "Upgrades paid in reincarnites", "upgRein")
	Flag(c, 3, false, "Cosmite", "Upgrades paid in Cosmite (also buys boxes)", "upgCosmite")
	Flag(c, 4, false, "Everything Else", "Event currencies and the rest", "upgOther")
	SubLabel(c, 5, "Each upgrade only becomes buyable once the one it hangs off in the tree is, the same as in the game.")
end

-- Shop: items and boxes
local function buildShop(cols)
	local s = Card(cols[1], "Item Shop", 1)
	DropRow(s, 1, true, "Shop", GF.SHOP, GS.shopTier, function(v) GS.shopTier = v end, 160)
	Num(s, 2, false, { "How Many", 1, 100, GS.buyQty, "", 0 }, "buyQty")
	StatusRow(s, 3, false, "Best You Can Afford", 0.5, GF.bestLine)
	ButtonRow(s, 4, { { "Buy the Best", "tag", true, GF.buyBest } })
	InputRow(s, 5, false, "Buy by Name", "Any shop item, whole or part of its name", GS.buyName, "Item name", function(t) GS.buyName = t end)
	StatusRow(s, 6, false, "Found", 0.5, GF.matchLine)
	ButtonRow(s, 7, { { "Buy It", "tag", false, GF.buyNamed } })
	StatusRow(s, 8, false, "Last", 0.5, function() return GF.shopText end)

	local w = Card(cols[2], "Wallet", 1)
	local order = 1
	for _, c in ipairs(GF.currencies()) do
		StatusRow(w, order, order == 1, c, 1, GF.walletLine(c))
		order += 1
	end

	local x = Card(cols[2], "Box Shop", 2)
	DropRow(x, 1, true, "Box", #GF.BOXES > 0 and GF.BOXES or { "-" }, GS.boxPick, function(v) GS.boxPick = v end, 160)
	StatusRow(x, 2, false, "Price", 1, GF.boxCostLine)
	Num(x, 3, false, { "How Many", 1, 50, GS.boxQty, "", 0 }, "boxQty")
	ButtonRow(x, 4, { { "Buy Boxes", "tag", true, GF.buyBoxes } })
	Flag(x, 5, false, "Keep Buying", "Buy this box whenever Cosmite is above the reserve", "autoBuyBox")
	Num(x, 6, false, { "Cosmite to Keep", 0, 5000, GS.cosmiteKeep, "", 0 }, "cosmiteKeep")
	StatusRow(x, 7, false, "Last", 0.5, function() return GF.boxShopText end)
end

-- Items: boxes you own, crafting, salvage
local function buildItems(cols)
	local x = Card(cols[1], "Boxes", 1)
	Flag(x, 1, true, "Auto Open", "Open every box you own", "autoBoxes")
	ButtonRow(x, 2, { { "Open All Now", "check", true, GF.openAllNow } })
	StatusRow(x, 3, false, "Boxes Owned", 2, GF.boxLine)
	StatusRow(x, 4, false, "Last", 0.5, function() return GF.rewardText end)

	local c = Card(cols[1], "Crafting", 2)
	Flag(c, 1, true, "Auto Craft", "Crafts You Want first, then whatever your materials allow", "autoCraft")
	Flag(c, 2, false, "Only New Items", "Skip things you already own", "craftNewOnly")
	Flag(c, 3, false, "Keep One of Each", "Never use your last copy of a material", "craftKeep")
	ButtonRow(c, 4, { { "Craft All Now", "check", false, GF.craftNow } })
	StatusRow(c, 5, false, "Craftable", 2, GF.craftLine)
	StatusRow(c, 6, false, "Last", 0.5, function() return GF.craftText end)

	local w = Card(cols[2], "Crafts You Want", 2)
	SubLabel(w, 1, "Click what you want, the most important first. With Auto Craft on, these come before everything else: their parts are kept and crafted, and the item you keep after reincarnating is one they need, unless a shiny or a really rare one is offered.")
	local find = InputRow(w, 2, true, "Find", "Part of a name", "", "Item name", function() end)
	local box, none = building.list(w, 3)
	local rows = {}
	local function refresh()
		local ok, list = pcall(GF.craftList)
		list = ok and list or {}
		local filter, shown, seen = string.lower(find.Text), 0, {}
		for i, e in ipairs(list) do
			seen[e.id] = true
			local r = rows[e.id]
			if not r then
				r = building.item(box, function() E.toggleWanted(e.id) refresh() end)
				rows[e.id] = r
			end
			r.on = e.at ~= nil
			r.btn.LayoutOrder = i
			r.btn.Visible = filter == "" or string.find(string.lower(e.name), filter, 1, true) ~= nil
			if r.btn.Visible then shown += 1 end
			r.n.Text = r.on and tostring(e.at) or ""
			r.name.Text = e.name
			r.paint()
			r.have.Text = ("%d of %d"):format(e.have, e.of)
		end
		for id, r in pairs(rows) do if not seen[id] then r.btn:Destroy() rows[id] = nil end end
		none.Visible = shown == 0
		none.Text = #list == 0 and "The recipes aren't loaded yet" or "Nothing by that name"
	end
	find:GetPropertyChangedSignal("Text"):Connect(refresh)
	refresh()
	onClock(3, refresh, panelMaid)
	StatusRow(w, 4, false, "Still Needed", 1, GF.wantLine)
	Num(w, 5, false, { "Really Rare Is 1 In", 20, 10000, GS.craftRare, "", 0 }, "craftRare")
	ButtonRow(w, 6, { { "Clear List", "trash-2", false, function() GF.clearWanted() refresh() end } })

	local gi = Card(cols[1], "Gift Items", 4)
	Flag(gi, 1, true, "Auto Open", "Place each unopened gift item, open it, take it back", "openGifts")
	StatusRow(gi, 2, false, "Unopened", 2, GF.giftItemLine)
	ButtonRow(gi, 3, { { "Open Them Now", "check", false, GF.openGiftsNow } })
	StatusRow(gi, 4, false, "Last", 0.5, function() return GF.giftItemText end)

	local dp = Card(cols[2], "Duplicators", 4)
	SubLabel(dp, 1, "Items that copy ores. The ore limit only pauses droppers, so copies can take you past it. Put one last, after your upgraders and right before the furnace.")
	TextBlock(dp, 2, 3, GF.dupList)

	local bt = Card(cols[2], "Button Items", 3)
	Flag(bt, 1, true, "Keep Them Charged", "Every button on your base at once, as if you stood on it", "holdButtons")
	StatusRow(bt, 2, false, "Buttons", 0.5, function() return GF.buttonText end)

	local s = Card(cols[2], "Salvage", 1)
	Flag(s, 1, true, "Allow Salvage", "Switch on, then press the button; it switches off again", "salvageArmed")
	ButtonRow(s, 2, { { "Salvage Everything", "trash-2", false, GF.salvageAll } })
	Flag(s, 3, false, "Auto Salvage", "Salvage your spares every two minutes", "autoSalvage")
	StatusRow(s, 4, false, "Last", 0.5, function() return GF.salvageText end)
	SubLabel(s, 5, "The game's own salvage-all: one of each item and anything placed is kept, and ascension-proof items aren't touched.")

	local r = Card(cols[1], "Reroll Hunter", 3)
	InputRow(r, 1, true, "Reroll", "The held item to spend", GS.rerollFrom, "Item name", function(t) GS.rerollFrom = t end)
	InputRow(r, 2, false, "Until I Get", "Empty: keep the best of the first roll", GS.rerollWant, "Item name", function(t) GS.rerollWant = t end)
	Num(r, 3, false, { "Spend at Most (Reincarnites)", 0, 20000, GS.rerollBudget, "", 0 }, "rerollBudget")
	ToggleRow(r, 4, false, "Reroll", "Rolls once a second until it hits or the budget is used", GS.rerollOn, GF.rerollStart, "rerollOn")
	StatusRow(r, 5, false, "Cost", 1, GF.rerollCostLine)
	StatusRow(r, 6, false, "Now", 0.5, function() return GF.rerollText end)

	local g = Card(cols[2], "Reignite", 2)
	InputRow(g, 1, true, "Item", "A reignitable item, whole or part of its name", GS.reigName, "Item name", function(t) GS.reigName = t end)
	StatusRow(g, 2, false, "Cost & Odds", 1, GF.reigLine)
	ButtonRow(g, 3, { { "Reignite", "check", true, GF.reignite } })
	Flag(g, 4, false, "Keep It Reignited", "Again whenever its lives run out", "reigKeep")
	StatusRow(g, 5, false, "Last", 0.5, function() return GF.reigText end)
	SubLabel(g, 6, "Puts the item back in your reincarnation pool for some lives. Uses a reignition slot from the upgrade tree.")
end

-- Rewards: gift, milestones, crates, codes
local function buildRewards(cols)
	local g = Card(cols[1], "Daily Gift", 1)
	Flag(g, 1, true, "Auto Claim", "Claim it the moment a new day starts", "autoGift")
	ButtonRow(g, 2, { { "Claim Now", "check", true, GF.claimGiftNow } })
	StatusRow(g, 3, false, "Today", 2, GF.giftLine)

	local m = Card(cols[1], "Milestones", 2)
	Flag(m, 1, true, "Auto Claim", "Every milestone step as soon as you reach it", "autoMile")
	ButtonRow(m, 2, { { "Claim All Now", "check", false, GF.claimMilesNow } })
	StatusRow(m, 3, false, "Ready", 2, GF.mileLine)
	StatusRow(m, 4, false, "Last", 0.5, function() return GF.mileText end)

	local pl = Card(cols[2], "Architect Milestone", 3)
	Flag(pl, 1, true, "Place & Sell", "Places the cheapest item in batches and sells it again", "placer")
	Num(pl, 2, false, { "Items per Batch", 1, 50, GS.placeBatch, "", 0 }, "placeBatch")
	StatusRow(pl, 3, false, "Items Placed", 1, GF.placeLine)
	StatusRow(pl, 4, false, "Now", 0.5, function() return GF.placeText end)
	SubLabel(pl, 5, "Placed items count towards a milestone that pays boxes, Cosmite and an item of its own. It uses free squares, waits while your base is rebuilt and stops at the last step.")

	local c = Card(cols[2], "Crates", 1)
	Flag(c, 1, true, "Auto Collect", "Every crate and lucky block that drops, wherever it lands", "crates")
	StatusRow(c, 2, false, "Collected", 1, function() return tostring(GF.crateCount) end)
	SubLabel(c, 3, "Crates fall on your side and are yours when you touch them; Babel brings each one to you.")

	local k = Card(cols[2], "Codes", 2)
	InputRow(k, 1, true, "Code", "Type a code from the game's socials", GS.code, "CODE", function(t) GS.code = t end)
	ButtonRow(k, 2, { { "Redeem", "check", true, GF.redeem } })
	StatusRow(k, 3, false, "Last", 0.5, function() return GF.codeText end)
	SubLabel(k, 4, "The game only takes codes once you've liked it (its own Rewards menu checks that too).")

	local x = Card(cols[1], "More Rewards", 3)
	Flag(x, 1, true, "Auto Gifting Milestones", "Claim each gifting milestone you've reached", "autoGiftMile")
	Flag(x, 2, false, "Auto Group, Plus & Referral", "Try them now and every half hour", "autoExtras")
	ButtonRow(x, 3, { { "Claim Group, Plus & Referral", "check", false, GF.claimExtras } })
	StatusRow(x, 4, false, "Last", 0.5, function() return GF.claimText end)
	SubLabel(x, 5, "The server checks each one (group membership, Plus, referrals); anything you don't qualify for is just refused.")
end

-- Event: Christmas
local function buildEvent(cols)
	local m = Card(cols[1], "Markers", 1)
	Flag(m, 1, true, "Markers", "Labels through walls (" .. CFG.ToggleKey.Name .. ")", "markers")
	Flag(m, 2, false, "Crates", "Crates and lucky blocks", "markCrates")
	Flag(m, 3, false, "Lost Items", "The notebook's missing presents", "markLost")
	Flag(m, 4, false, "Wisps", "Notebook wisps", "markWisps")

	local s = Card(cols[1], "Gift Storm", 2)
	Flag(s, 1, true, "Collect Storm Gifts", "Open every gift of a storm, then go back", "stormGifts")
	StatusRow(s, 2, false, "Gifts Out", 1, GF.stormLine)

	local l = Card(cols[2], "Lost Items", 1)
	StatusRow(l, 1, true, "In This World", 1, GF.lostLine)
	Flag(l, 2, false, "Auto Pick Up", "Press Pick Up for you when one is in reach", "autoPickup")
	Flag(l, 3, false, "Auto Find", "Go to each one in this world, pick it up, come back", "autoLost")
	Flag(l, 4, false, "Auto Hand In", "Give found presents to the notebook", "autoHandIn")
	ButtonRow(l, 5, { { "Go to Nearest", "play", true, GF.goLost }, { "Hand In", "check", false, GF.handInNow } })
	StatusRow(l, 6, false, "Last", 0.5, function() return GF.lostText end)

	local f = Card(cols[1], "Ice Fishing", 3)
	Flag(f, 1, true, "Auto Fish", "Cast, hook and play every note on time, again and again", "autoFish")
	Flag(f, 2, false, "Go to the Hole", "Go back to the hole once you've stood still for 15 s", "fishGo")
	Flag(f, 3, false, "Sell After Each Catch", "Sell all fish for Ice Chips", "fishSell")
	Flag(f, 4, false, "Auto Bait", "Once every upgrade is bought: turn rare fish into bait. Always uses your best bait", "autoBait")
	StatusRow(f, 5, false, "Bait Held", 1, GF.baitLine)
	StatusRow(f, 6, false, "Rare Fish", 1, GF.baitPlan)
	StatusRow(f, 7, false, "This Session", 0.5, GF.fishLine)
	StatusRow(f, 8, false, "All Time", 1, GF.caughtLine)
	StatusRow(f, 9, false, "Now", 0.3, function() return GF.fishText end)

	local tk = Card(cols[2], "Tackle Shop", 3)
	Flag(tk, 1, true, "Auto Upgrades", "Buy fishing upgrades with Ice Chips", "fishUpg")
	Flag(tk, 2, false, "Auto Better Rod", "Buy the best rod you can afford", "fishRod")
	ButtonRow(tk, 3, { { "Sell All Fish", "tag", false, GF.sellFishNow } })
	StatusRow(tk, 4, false, "Rod", 1, GF.rodLine)
	SubLabel(tk, 5, "Go through the Christmas world portal first. You need the rod the tackle shop gives you.")

	local p = Card(cols[2], "Christmas World", 2)
	ButtonRow(p, 1, { { "Go There", "play", true, GF.portal(true) }, { "Come Back", "undo-2", false, GF.portal(false) } })
	ButtonRow(p, 2, { { "Claim Collection Trophy", "check", false, GF.claimTrophy } })
	StatusRow(p, 3, false, "Last", 0.5, function() return GF.eventText end)

	local t = Card(cols[1], "Tree & Workshop", 4)
	Flag(t, 1, true, "Auto Claim Ornaments", "Claim each tree quest once it's done", "autoTree")
	Flag(t, 2, false, "Auto Pick Workshop Gift", "Keep the best gift an appraisal offers", "autoPick")
	ButtonRow(t, 3, { { "Claim Ornaments Now", "check", false, GF.treeNow } })
	StatusRow(t, 4, false, "Tree", 2, GF.treeLine)
	StatusRow(t, 5, false, "Last", 0.5, function() return GF.treeText end)

	local g = Card(cols[2], "Minigames", 4)
	Flag(g, 1, true, "Auto Play", "Plays Shuffle, Sorting and Snowball for you when one is running", "miniPlay")
	DropRow(g, 2, false, "Game", GF.MINIGAMES, GS.miniGame, function(v) GS.miniGame = v end, 140)
	Flag(g, 3, false, "Play Again", "Press Play again after each ticketed run; off when the game refuses", "miniAgain")
	ButtonRow(g, 4, { { "Start", "play", true, function() GF.queue(GF.miniStart) end } })
	StatusRow(g, 5, false, "Now", 0.5, GF.miniLine)
	SubLabel(g, 6, "It plays through the game's own controls with a person's reaction times, so the run log is real and the server accepts it.")

	local w = Card(cols[1], "Workshop Appraisal", 5)
	Flag(w, 1, true, "Auto Appraise", "Have Santa's sack appraised as soon as it's full", "autoAppraise")
	Flag(w, 2, false, "Wait for Perfect", "Hold off until the upgrade-tag goal is met too", "appraisePerfect")
	Num(w, 3, false, { "Wait at Most (minutes)", 1, 60, GS.appraiseWait, "", 0 }, "appraiseWait")
	ButtonRow(w, 4, { { "Appraise Now", "check", true, GF.appraiseNow } })
	StatusRow(w, 5, false, "Sack", 1, GF.sackLine)
	StatusRow(w, 6, false, "Last", 0.5, function() return GF.worldText end)

	local fc = Card(cols[2], "Fish Caught", 6)
	TextBlock(fc, 1, 3, GF.caughtList)

	local c = Card(cols[2], "Cheer, Star & Wishes", 5)
	Flag(c, 1, true, "Auto Cheer Shop", "Buy each Cheer shop gift you don't have, cheapest first", "autoCheerShop")
	StatusRow(c, 2, false, "Cheer", 1, GF.cheerLine)
	ButtonRow(c, 3, { { "Get the North Star", "play", false, function() GF.queue(GF.northStar) end } })
	DropRow(c, 4, false, "Wish For", GF.WISH_FOR, GS.wishOn, function(v) GS.wishOn = v end, 150)
	InputRow(c, 5, false, "Item", "Only for An Item", GS.wishFor, "Item name", function(t) GS.wishFor = t end)
	StatusRow(c, 6, false, "Wishes", 1, GF.wishLine)
	ButtonRow(c, 7, { { "Make the Wishes", "check", true, GF.makeWishes } })
	SubLabel(c, 8, "The North Star needs you in the Christmas world; Babel stands you on the Ice Star and looks up for you. Wishes are spent all at once, as the game's own menu does.")
end

-- Builder: design and build the best base from what you own
local function buildBuilder(cols)
	local d = Card(cols[1], "Best Base", 1)
	StatusRow(d, 1, true, "Your Base Now", 1, function() return GF.nowText end)
	StatusRow(d, 2, false, "The Design", 1, function() return GF.gainText end)
	StatusRow(d, 3, false, "Real Ores Lost", 1, function() return GF.lossText end)
	ButtonRow(d, 4, { { "Design My Base", "gauge", true, GF.designNow }, { "Build It", "check", false, GF.buildNow } })
	StatusRow(d, 5, false, "Now", 0.3, function() return GF.builderText end)
	SubLabel(d, 6, "Designing changes nothing. Building takes your whole base back to your inventory and places the design. The figures are worked out with the game's own ore simulator; compare them with each other, not with your real income.")

	local t = Card(cols[1], "Keep It Growing", 2)
	Flag(t, 1, true, "Constant Tuning", "Small changes all the time that pay for themselves, then a big rebuild as soon as you can afford one", "buildTune")
	StatusRow(t, 2, false, "Last Change", 0.3, function() return GF.tuneText end)
	StatusRow(t, 3, false, "Next Big Jump", 0.3, function() return GF.jumpText end)
	StatusRow(t, 4, false, "Repairs", 0.5, function() return GF.doctorText end)
	Flag(t, 5, false, "Big Rebuilds Only", "Rebuild after reincarnating and whenever there's a base half as good again, without the small changes", "buildAuto")
	Flag(t, 6, false, "New Base After Rebirth", "When you reincarnate or ascend, work out a base and build it if it beats what's there, and go on improving it while the next price is far off, even with both switches above off", "buildRebirth")
	SubLabel(t, 7, "A change that loses ores or money is undone and not tried again. The same base in a good deal less space also counts as worth a rebuild.")

	local o = Card(cols[1], "Options", 3)
	Num(o, 1, true, { "Money It May Spend (%)", 0, 100, GS.buildSpend, "", 0 }, "buildSpend")
	Num(o, 2, false, { "Income to Give Up for Space (%)", 0, 50, GS.buildTrade, "", 0 }, "buildTrade")
	Flag(o, 3, false, "Undo If Worse", "Put your base back if the new one earns less, or nothing, once it's warmed up", "buildUndo")
	ButtonRow(o, 4, { { "Put My Old Base Back", "undo-2", false, GF.putBackNow }, { "Save to a Free Blueprint", "save", false, GF.saveDesign } })
	ButtonRow(o, 5, { { "Forget What It Learned", "undo-2", false, GF.forgetLearned }, { "Save Item Data", "save", false, GF.saveCatalogue } })
	StatusRow(o, 6, false, "Item Data", 1, function() return GF.catalogueText end)
	StatusRow(o, 7, false, "Real Ores vs Sums", 1, function() return GF.measureText end)
	ButtonRow(o, 8, { { "Measure Real Ores", "gauge", false, GF.measureNow } })
	SubLabel(o, 9, "Bases are always packed as tight as they go without losing income; giving up a few percent saves more room. If fire, poison or overload really destroys ores on a base it built, it puts the cure sooner and rebuilds; only an item that keeps burning ores with its cure right behind it is left out. It only buys items sold for money.")

	local cr = Card(cols[2], "Worth Crafting", 2)
	SubLabel(cr, 1, "Tries the best items your materials allow, or nearly allow, in a design of your base, one by one. It takes a few minutes and changes nothing.")
	ButtonRow(cr, 2, { { "What Should I Craft?", "gauge", true, GF.adviseCrafts }, { "Want These", "check", false, GF.wantAdvice } })
	TextBlock(cr, 3, 0.5, function() return GF.adviceText end)

	local w = Card(cols[2], "The Design", 1)
	TextBlock(w, 1, 1, function() return GF.designText end)

	local nw = Card(cols[2], "New in the Game", 3)
	SubLabel(nw, 1, "What the game added that this Babel wasn't written for. New effects are read from the game's own descriptions so the builder can use them straight away; one it can't make sense of is left out, never guessed at.")
	TextBlock(nw, 2, 2, GF.newsText)
end

-- Overlord: the challenge
local function buildOverlord(cols)
	local r = Card(cols[1], "The Run", 1)
	StatusRow(r, 1, true, "Now", 0.5, function() return GF.runText end)
	StatusRow(r, 2, false, "Money", 1, GF.moneyLine)
	StatusRow(r, 3, false, "Time Left", 1, function()
		if not (E.inRun and E.inRun()) then return "-" end
		local eta = E.eta(E.price())
		return eta and eta < 86400 and "about " .. E.duration(eta) .. " at this rate" or "measuring"
	end)
	StatusRow(r, 4, false, "Your Best", 2, function() return GF.runBest end)
	StatusRow(r, 5, false, "Money Needed to Win", 2, function() return E.inRun and E.inRun() and GF.goalText or "-" end)
	ButtonRow(r, 6, { { "Start", "play", true, GF.startRun }, { "Stop", "square", false, GF.stopRun } })
	SubLabel(r, 7, "Shop items only, from the starting money to $1e39. Starting resets your money and shop items for the run; the game's own Challenges menu does the same. Your base is remembered and put back afterwards.")

	local o = Card(cols[1], "Options", 2)
	Flag(o, 1, true, "Play It for Me", "Builds, rebuilds and reincarnates by itself while the challenge is on, also when you started it in the game's menu", "runPlay")
	Flag(o, 2, false, "Run Again After a Win", "Start the next run by itself, to beat your time", "runAgain")
	SubLabel(o, 3, "During a run Babel leaves blueprints, boxes, crafting, salvage, the placer, money upgrades and ascending alone, and never places an item that would cancel it. The ore limit goes to the game's maximum for the run and back to yours afterwards.")

	local b = Card(cols[2], "Leaderboard", 1)
	StatusRow(b, 1, true, "All Time", 1, function() return GF.runBoard end)
	ButtonRow(b, 2, { { "Look It Up", "gauge", false, GF.runBoardNow } })

	local d = Card(cols[2], "The Base It's Building", 2)
	StatusRow(d, 1, true, "Builder", 0.5, function() return GF.builderText end)
	StatusRow(d, 2, false, "Real Ores Lost", 1, function() return GF.lossText end)
	TextBlock(d, 3, 1, function() return E.inRun and E.inRun() and GF.designText or "Nothing yet: no run is on." end)
end

-- Travel: places
local function buildTravel(cols)
	local t = Card(cols[1], "Teleport", 1)
	DropRow(t, 1, true, "Place", GF.PLACES, GS.place, function(v) GS.place = v end, 200)
	ButtonRow(t, 2, { { "Go", "play", true, GF.goPlace } })
	StatusRow(t, 3, false, "Last", 0.5, function() return GF.goText end)
	SubLabel(t, 4, "Your base, other players' bases and every named spot on the map, as they were when Babel started.")
end

-- You: moving and the camera
local function buildYou(cols)
	local m = Card(cols[1], "Moving", 1)
	Flag(m, 1, true, "Walk Faster", "Your walking speed", "speedOn")
	Num(m, 2, false, { "Walk Speed", 16, 150, GS.speed, "", 0 }, "speed")
	Flag(m, 3, false, "Jump Higher", "Your jump power", "jumpOn")
	Num(m, 4, false, { "Jump Power", 50, 250, GS.jump, "", 0 }, "jump")
	Flag(m, 5, false, "Infinite Jump", "Jump again in mid-air", "infJump")
	Flag(m, 6, false, "Noclip", "Walk through walls and items", "noclip")
	Flag(m, 7, false, "Fly", "WASD, Space up, Ctrl down", "fly")
	Num(m, 8, false, { "Fly Speed", 20, 300, GS.flySpeed, "", 0 }, "flySpeed")

	local fv = Card(cols[2], "Field of View", 1)
	Flag(fv, 1, true, "Set Field of View", "Keep the camera at the angle below", "fovOn")
	Num(fv, 2, false, { "Field of View (degrees)", 40, 120, GS.fov, "", 0 }, "fov")

	local zm = Card(cols[2], "Zoom", 2)
	Flag(zm, 1, true, "Zoom", "Hold the zoom key to zoom in", "zoom")
	Num(zm, 2, false, { "Zoom Amount (x)", 1.5, 8, GS.zoomAmount, "", 1 }, "zoomAmount")
	KeyRow(zm, 3, false, "Zoom Key", "Hold to zoom", function() return Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock end,
		function(k) GS.zoomKey = k.Name end)
end

-- Misc: light, keys, session, server and settings
local function buildMisc(cols)
	local l = Card(cols[1], "Light", 1)
	Flag(l, 1, true, "Fullbright", "Bright everywhere, no shadows", "fullbright")
	Flag(l, 2, false, "No Fog", "Clear air", "noFog")
	Flag(l, 3, false, "Lock Time of Day", "Keep the clock at the time below", "timeOn")
	Num(l, 4, false, { "Clock Time (0 - 24h)", 0, 24, GS.time, "", 1 }, "time")

	StatusRow(l, 5, false, "Game Requests", 1, function() return GF.netText end)

	local ck = Card(cols[2], "Check Everything", 3)
	ButtonRow(ck, 1, { { "Check Everything", "check", true, GF.runCheck }, { "Test Connection", "activity", false, GF.testConnection } })
	StatusRow(ck, 2, false, "Result", 0.5, function() return GF.checkText end)
	local names = {}
	for i, c in ipairs(GF.checks) do names[i] = c.name end
	if #names == 0 then names = { "Game libraries", "Game requests", "Blueprint", "Your data", "Your base", "World", "Executor",
		"Fishing channel", "Fishing rod", "Ice hole", "Minigames", "Christmas event", "Item effects", "Requests sent" } end
	for i, name in ipairs(names) do StatusRow(ck, 2 + i, false, name, 1, GF.checkLine(i)) end
	StatusRow(ck, 3 + #names, false, "Connection", 0.5, function() return GF.connText end)
	SubLabel(ck, 4 + #names,"Check Everything runs by itself a few seconds after Babel loads. Test Connection sends one read-only request. Results also go to Babel's session log.")

	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 2)
	KeyRow(kb, 1, true, "Markers Key", "Turns the markers on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Babel stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)

	local sv = Card(cols[2], "Server", 2)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local af = Card(cols[1], "Away From Keyboard", 3)
	Flag(af, 1, true, "Anti-AFK", "Stops the idle kick and the game's own idle report", "antiAfk")
	Flag(af, 2, false, "Auto Rejoin", "Rejoin when you're disconnected", "autoRejoin")
	Flag(af, 3, false, "Reload Babel", GF.canReload and "Load Babel again after a rejoin or server move" or "Your executor can't run scripts after a teleport", "reload")
	Num(af, 4, false, { "Automatic Requests a Minute", 20, 300, GS.reqLimit, "", 0 }, "reqLimit")

	local dl = Card(cols[1], "Data Log", 4)
	Flag(dl, 1, true, "Record Everything", "Writes down every ore, item, effect, design, base and life Babel sees, a little at a time, so it doesn't slow the game", "dataLog")
	StatusRow(dl, 2, false, "On File", 1, GF.dataLine)
	StatusRow(dl, 3, false, "This Session", 1, GF.dataSession)
	SubLabel(dl, 4, "In your executor's workspace: GardenOfEden/enos/data, with folders for ores, components, effects, designs and more. READ ME.txt in it explains the files. It all stays on your computer.")

	local cf = Card(cols[2], "Settings", 3)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Saved settings load automatically every time Babel starts.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "activity", name = "Farm", desc = "Automate everything, or just reincarnating, rebuilding and ascending.", build = buildFarm },
	{ id = "builder", icon = "sliders-horizontal", name = "Builder", desc = "Works out the best base from everything you own, and builds it.", build = buildBuilder },
	{ id = "overlord", icon = "shield", name = "Overlord", desc = "Plays the Overlord challenge: shop items only, against the clock.", build = buildOverlord },
	{ id = "upgrades", icon = "gauge", name = "Upgrades", desc = "Buy the upgrade tree as fast as you can afford it.", build = buildUpgrades },
	{ id = "shop", icon = "tag", name = "Shop", desc = "Buy items and boxes, and see every currency you hold.", build = buildShop },
	{ id = "items", icon = "square", name = "Items", desc = "Boxes, gift items, crafting, salvage, buttons, reroll and reignite.", build = buildItems },
	{ id = "rewards", icon = "check", name = "Rewards", desc = "Daily gift, milestones, crates, codes and other claims.", build = buildRewards },
	{ id = "event", icon = "scan", name = "Event", desc = "The Christmas event: markers, gift storm, lost presents, ice fishing, minigames, ornaments, appraisal, Cheer shop, North Star and wishes.", build = buildEvent },
	{ id = "travel", icon = "play", name = "Travel", desc = "Teleport to any base or named spot.", build = buildTravel },
	{ id = "you", icon = "user", name = "You", desc = "Speed, jump, noclip, fly, field of view and zoom.", build = buildYou },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Light, keybinds, HUD, frame rate, server and saved settings.", build = buildMisc },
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
	if GF.lifeLine then more[2] = { block(4, "Progress", 1)[1], GF.lifeLine } end
	-- the same line, small, in the title bar of the pages
	local small = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -140, 0, 37), Size = UDim2.fromOffset(520, 20), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = bar })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = small })
	local dot = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.g1, LayoutOrder = 1, ZIndex = 11, Parent = small })
	corner(dot, 99)
	local line = text({ Text = "", TextSize = Z.note, FontFace = F(SEMI), TextColor3 = C.g2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 2, ZIndex = 11, Parent = small })
	local function short(s, n) return utf8.len(s) and utf8.len(s) > n and string.sub(s, 1, utf8.offset(s, n - 1) - 1) .. "…" or s end
	onClock(1, function()
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Babel is running"
		local d = short(doing, 52)
		if now[2].Text ~= d then now[2].Text = d end
		for _, m in pairs(more) do local v = short(tostring(m[2]() or "-"), 44) if m[1].Text ~= v then m[1].Text = v end end
		if GF.doingLine then
			local l = short(doing, 46) .. (GF.moneyLine and "    " .. short(tostring(GF.moneyLine() or "-"), 26) or "")
			if line.Text ~= l then
				line.Text = l
				css(dot, 0.4, { BackgroundColor3 = doing ~= "off" and doing ~= "starting in a moment" and C.ink or C.g1 })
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
