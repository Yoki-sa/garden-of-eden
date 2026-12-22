--!optimize 2
-- Garden of Eden / Kanagawa (surfing, GameId 10771388912, PlaceId 92990017669568)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Kanagawa's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/kanagawa/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/kanagawa/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/kanagawa") then makefolder(CACHE .. "/kanagawa") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Kanagawa started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "kanagawa/assets/painting.jpg",
	painting_dim = "kanagawa/assets/painting-dim.jpg",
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
-- the game's name for the home screen (its places are just called Lobby and Level)
local GAME_TITLE = "Surfing"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Kanagawa] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Kanagawa makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__kanagawa_unload", "__kanagawa_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__kanagawa_unload = unload
	root:add(function() if GENV.__kanagawa_unload == unload then GENV.__kanagawa_unload = nil end end)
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
	local AR = 1.8913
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
	local brand = new("TextButton", { Text = "Kanagawa.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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
	local b = new("TextButton", { Text = "Kanagawa is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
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
-- Kanagawa: a surfing game (GameId 10771388912, PlaceId 92990017669568), built from a dump of it (tools/dumper.lua).
-- What the game does that matters here:
--  * Waves are a pure sum of place and time (ReplicatedStorage.Surf.WaveField), the same for everyone. So the script knows
--    every wave, how high it gets and where it breaks, before it's there.
--  * Riding is worked out on your own PC. The board's lean goes through BalanceTutor.drive, keys through Pad.held, and
--    ReplayRecorder.feed is told the board's place every frame. Kanagawa stands in at those three and nowhere else, and
--    puts them back when it's closed.
--  * Scores come from riding the wave the way the game means it: height, speed, barrels and airs. Nothing is made up or sent.
local ContextActionService = ref(game:GetService("ContextActionService"))
local Lighting = ref(game:GetService("Lighting"))
local TeleportService = ref(game:GetService("TeleportService"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.F4,
	MenuAction = "kanagawa_menu_" .. randomName(), ActionName = "kanagawa_surf_" .. randomName() }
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
	local function handleFarmToggle(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then return Enum.ContextActionResult.Pass end
		GS.farm = not GS.farm
		if TOGGLES.farm then TOGGLES.farm.set(GS.farm) end
		if GF.markDirty then GF.markDirty() end
		notify("Auto Surf", GS.farm and "on" or "off")
		return Enum.ContextActionResult.Sink
	end
	E.setMenuKey = function(k) CFG.MenuKey = k; bindActionKey(CFG.MenuAction, k, handleMenuToggle) end
	E.setToggleKey = function(k) CFG.ToggleKey = k; bindActionKey(CFG.ActionName, k, handleFarmToggle) end
	E.setMenuKey(CFG.MenuKey)
	E.setToggleKey(CFG.ToggleKey)
	root:add(function()
		ContextActionService:UnbindAction(CFG.MenuAction)
		ContextActionService:UnbindAction(CFG.ActionName)
	end)
end

------------------------------------------------------------------------------------------------ the game: modules, remotes, you, worker
do
	local Surf = ReplicatedStorage:WaitForChild("Surf", 30)
	E.surf = Surf
	local got = {}
	E.mod = function(name)
		if got[name] == nil then
			local m = Surf and Surf:FindFirstChild(name)
			local ok, v = pcall(function() return require(m) end)
			got[name] = ok and type(v) == "table" and v or false
			if not got[name] then elog("module missing: " .. name .. " " .. (ok and "" or tostring(v))) end
		end
		return got[name] or nil
	end
	E.fire = function(name, ...)
		local r = Surf and Surf:FindFirstChild(name)
		if not (r and r:IsA("RemoteEvent")) then return false end
		r:FireServer(...)
		return true
	end
	-- a request with an answer, given up on after 12 seconds so nothing waits forever
	E.ask = function(name, ...)
		local r = Surf and Surf:FindFirstChild(name)
		if not (r and r:IsA("RemoteFunction")) then return nil end
		local args, done, res = table.pack(...), false, nil
		task.spawn(function()
			local ok, v = pcall(function() return r:InvokeServer(table.unpack(args, 1, args.n)) end)
			res = ok and v or nil
			done = true
		end)
		local t = os.clock()
		while not done and os.clock() - t < 12 do task.wait() end
		return res
	end
	E.attr = function(name, default)
		local v = LocalPlayer:GetAttribute(name)
		if v == nil then return default end
		return v
	end
	E.json = function(name)
		local v = LocalPlayer:GetAttribute(name)
		local ok, t = pcall(function() return HttpService:JSONDecode(v) end)
		return ok and type(t) == "table" and t or nil
	end
	E.me = function()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then return ch, hum, hrp end
		return nil
	end
	E.busy = function() return E.attr("SurfTravelBusy") or E.attr("SurfReplay") end
	E.onBoard = function()
		local ch = LocalPlayer.Character
		return ch ~= nil and (ch:FindFirstChild("SurfboardActive") ~= nil or ch:GetAttribute("SlopeRiding") == true)
	end
	-- the spot you're at: its number and the game's entry for it
	E.spot = function()
		local _, _, hrp = E.me()
		local Spots = E.mod("Spots")
		if not (hrp and Spots) then return nil end
		local ok, id = pcall(Spots.At, hrp.Position)
		if ok and id then return id, Spots.Get(id) end
		return nil
	end
	E.steering = function()
		if UIS:GetFocusedTextBox() then return false end
		for _, k in ipairs({ "W", "A", "S", "D", "Up", "Down", "Left", "Right" }) do if UIS:IsKeyDown(Enum.KeyCode[k]) then return true end end
		return false
	end
	E.short = function(n)
		n = tonumber(n) or 0
		for _, u in ipairs({ { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }) do
			if math.abs(n) >= u[1] then return (string.format("%.2f", n / u[1]):gsub("%.?0+$", "")) .. u[2] end
		end
		return tostring(math.floor(n + 0.5))
	end
	E.clock = function(s)
		s = math.max(0, math.floor(s))
		if s >= 3600 then return ("%dh %02dm"):format(s // 3600, s % 3600 // 60) end
		return ("%dm %02ds"):format(s // 60, s % 60)
	end
	-- one worker for everything that isn't riding: each job looks every `sec` seconds, one after the other
	local jobs, manual = {}, {}
	E.job = function(sec, fn) jobs[#jobs + 1] = { sec = sec, fn = fn, at = 0 } end
	GF.queue = function(fn) manual[#manual + 1] = fn end
	E.startedAt = os.clock()
	local alive = true
	E.alive = function() return alive end
	root:add(function() alive = false end)
	task.spawn(function()
		while alive do
			local m = table.remove(manual, 1)
			if m then
				local ok, err = pcall(m)
				if not ok then elog("button failed: " .. tostring(err)) end
			end
			for _, j in ipairs(jobs) do
				if alive and os.clock() - j.at >= j.sec and os.clock() - E.startedAt > 4 then
					local ok, err = pcall(j.fn)
					j.at = os.clock()
					if not ok and err ~= j.err then j.err = err; elog("job failed: " .. tostring(err)) end
				end
			end
			task.wait(0.2)
		end
	end)
end

------------------------------------------------------------------------------------------------ the pilot
-- Only sums: given the wave and the board it says where to lean, which keys to hold and which to press. It sends nothing
-- and touches nothing, so it can be tried outside the game with the game's own wave module.
--   angle   the board's direction off "straight to the beach", in radians, + towards Config.LATERAL
--   side    +1 / -1: the way the wave stays open
do
	local P = {}
	E.pilot = P
	local V2 = Vector2.new
	local WF, F, L, C
	P.init = function(waveField, config) WF, C, F, L = waveField, config, config.FORWARD, config.LATERAL end
	P.angle = function(h) return math.atan2(h:Dot(L), h:Dot(F)) end
	P.new = function() return { side = 1, mapAt = -1, lookAt = -1, planAt = -1, keys = {}, press = {} } end

	-- The whole wave looked at in advance. Every 40 studs along it and every 24 studs towards the beach the game's own
	-- module says how high it stands there and whether it's still whole, throwing a lip or broken; from the beach back out,
	-- each point then gets what the best line from there on is worth. That gives where to stand up and where to go next.
	local STEP, OUT, IN = 24, -780, -12
	local COLS = math.floor((IN - OUT) / STEP) + 1
	P.map = function(w, now, st, barrels)
		local id = w.field and w.field.id or WF.SpotAt(WF.Origin(1))
		local crest, c = WF.WaveCrest(w, now)
		local m = { w = w, at = now, v = {}, go = {}, top = {}, time = {}, stage = {}, H = {} }
		local turn = math.tan(math.rad(math.min(st.MAX_CARVE_ANGLE, 75) - 4))
		local reach = math.max(1, math.floor(STEP * turn / C.SEG_WIDTH + 0.35))
		local nextS, nextC = nil, c or 20
		for i = COLS, 1, -1 do
			local s = OUT + (i - 1) * STEP
			local v, go, top, time, stage, high = {}, {}, {}, {}, {}, {}
			for seg = 1, C.SEGMENTS do
				local deep = WF.DepthAt(seg, s)
				local p = deep > st.SHORE_DEPTH + 0.8 and WF.SegmentProfile(w, seg, s) or nil
				if p and p.H > 0.8 then
					local speed = math.max(p.c or math.sqrt(math.max(deep, 1)) * 5, 9)
					local pay = 10 * (p.H / 8) ^ 0.75 * math.sqrt(speed / 20)
					if p.stage >= 1.5 then pay *= 0.3 elseif p.stage >= 0.5 and (p.lip or 0) > 1 and barrels then pay *= 2 end
					local best, bv, bt, bh = seg, 0, 0, 0
					if nextS then
						for d = -reach, reach do
							local q = nextS.v[seg + d]
							if q and q - math.abs(d) * 0.05 > bv then best, bv, bt, bh = seg + d, q, nextS.time[seg + d], nextS.top[seg + d] end
						end
					end
					v[seg], go[seg], time[seg] = pay * STEP / speed + bv, best, STEP / speed + bt
					top[seg] = math.max(bh, p.stage < 1.5 and p.H or 0)
				else
					v[seg], go[seg], time[seg], top[seg] = 0, seg, 0, 0
				end
				stage[seg], high[seg] = p and p.stage or -1, p and p.H or 0
			end
			nextS = { v = v, time = time, top = top }
			m.v[i], m.go[i], m.top[i], m.time[i], m.stage[i], m.H[i] = v, go, top, time, stage, high
		end
		WF.WaveCrest(w, now)
		return m
	end
	local function segOf(l) return math.clamp(math.floor((l + C.SEGMENTS * C.SEG_WIDTH / 2) / C.SEG_WIDTH + 1), 1, C.SEGMENTS) end
	local function midOf(seg) return (seg - 0.5) * C.SEG_WIDTH - C.SEGMENTS * C.SEG_WIDTH / 2 end
	P.mapOf = function(r, w, now, st, o)
		r.maps = r.maps or setmetatable({}, { __mode = "k" })
		local m = r.maps[w]
		if not m or now - m.at > 25 or m.st ~= st then
			if r.mapAt == now then return m end                     -- one a frame
			r.mapAt = now
			m = P.map(w, now, st, o.barrels)
			m.st = st
			r.maps[w] = m
		end
		return m
	end

	-- the wave under the board: where the best line goes from here
	P.look = function(r, smp, pos, now, st, o)
		if now - r.lookAt < 0.08 and now >= r.lookAt then return end
		r.lookAt = now
		local w = smp.wave
		if not w or smp.c <= 0 then return end
		if r.wave ~= w then r.wave, r.waveAt = w, now end
		local rel = pos - WF.Origin(WF.SpotAt(pos))
		local s, l = rel:Dot(F), rel:Dot(L)
		local m = P.mapOf(r, w, now, st, o)
		r.line = nil
		if m then
			local i = math.clamp(math.floor((s - OUT) / STEP + 1), 1, COLS - 1)
			local seg = segOf(l)
			-- two or three steps ahead, starting from the better of the two columns next to the board
			local side = l > midOf(seg) and 1 or -1
			local at = seg
			local best, bv = seg, -1
			for _, q in ipairs({ seg, seg + side }) do
				local v = m.v[i + 1] and m.v[i + 1][q]
				if v and v - (q == seg and 0 or math.abs(midOf(q) - l) * 0.02) > bv then best, bv = q, v end
			end
			at = best
			local steps = 1
			for k = 1, 2 do
				if m.go[i + k] and m.v[i + k][at] > 0 then at = m.go[i + k][at] steps = k + 1 end
			end
			local ahead = OUT + (i + steps - 1) * STEP - s
			r.line = math.atan2(midOf(at) - l, math.max(ahead, 12))
			r.worth = bv
			-- far out a wave has only a third of its size: every trick pays less the more often it's done, so they're kept until it's grown
			local top = m.top[i + 1] and m.top[i + 1][best] or 0
			r.early = smp.H < top * (o.HOLD or 0.3)
			if math.abs(r.line) > 0.12 then r.side = r.line > 0 and 1 or -1 end
		end
		local ok, pace, open = pcall(WF.TubePace, w, pos, now)
		r.pace, r.open = ok and pace or nil, ok and open or nil
		-- how far back the breaking part is (nil: further than 60 studs)
		r.gap = nil
		for _, d in ipairs({ 0, 6, 12, 20, 30, 45, 60 }) do
			local q = WF.Sample(pos - L * (r.side * d), now)
			if q.stage >= 1 then r.gap = d break end
		end
	end

	-- a full turn in the air: how long until the board is back on the water
	P.airTime = function(H, speed, c, st, kind)
		local v = (st.AIR_POP or 0) * math.clamp(14 + H * 0.6 + math.max(0, speed - c) * 0.3, 14, 40) * (kind == "pump" and C.PUMP_AIR_POP or 1)
		return 2 * v / st.AIR_GRAVITY, v
	end

	-- a giant wave about: the server puts those in at any moment, and water that wasn't there a frame ago can end a turn half way.
	-- A jump without a turn lands on anything.
	P.wild = function(r, now)
		if not r.wildAt or now - r.wildAt > 0.25 or now < r.wildAt then
			r.wildAt, r.wild = now, false
			for _, w in ipairs(WF.GetActiveWaves(now)) do if w.giant then r.wild = true break end end
		end
		return r.wild
	end

	-- seconds until a board in the air is back on the water, flown ahead the way the game does it
	P.flight = function(pos, vel, vy, now, st, c, v0)
		local step, fwd = 1 / 24, vel:Dot(F)
		local along, y, s = vel:Dot(L), pos.Y, 0
		local flat = Vector3.new(pos.X, 0, pos.Z)
		for i = 1, 60 do
			local t = i * step
			vy -= st.AIR_GRAVITY * step
			fwd += (c * (1.04 - math.clamp(vy / math.max(v0, 1), -1, 1) * 0.3) - fwd) * math.min(1, step * 8)
			s += fwd * step
			y += vy * step
			local p = flat + F * s + L * (along * t)
			local q = WF.Sample(p, now + t)
			if q.c > 0 then c = q.c end
			if vy < 0 and y <= C.WaterAt(p) + q.h + st.RIDE_HEIGHT_STAND then return t - step end
		end
		return nil
	end

	-- seconds left to land the next trick of the chain (nil: none running). r.combo: { n, at }, told by the game
	P.left = function(r, now)
		local c = r.combo
		local left = c and c.n > 0 and c.at + C.COMBO_WINDOW - now
		return left and left > 0 and left or nil
	end

	-- standing on the wave. `o`: tricks, every (seconds between airs), barrels, cutbacks. Returns the lean to go to.
	P.ride = function(r, dt, smp, pos, vel, heading, st, def, now, o)
		P.look(r, smp, pos, now, st, o)
		local a = P.angle(heading)
		local rate = math.max(st.CARVE_RATE, 0.5)
		local most = math.rad(math.min(st.MAX_CARVE_ANGLE, 75) - 3)
		local onWave = smp.h > 0.3 and smp.c > 0
		local hn = math.clamp(smp.h / math.max(smp.H, 0.1), 0, 1)
		local tube = smp.stage == 1 and smp.lip > 1 and smp.onFace and smp.x < smp.lip
		local foam = smp.stage == 2
		local want, y = math.clamp(r.line or 0, -most, most), 0
		if onWave then
			if o.barrels and smp.stage == 1 and smp.lip > 1 and r.pace then
				-- in the barrel the game carries you along when you point down the line; leaning back holds you in it
				local way = r.pace >= 0 and 1 or -1
				if tube then
					want = way * most
					if r.open and r.open < 0.4 then y = 0.4 elseif r.open and r.open > 0.75 then y = -0.1 end
				elseif smp.x > smp.lip then y = 0.4 end
			elseif smp.x < 2 then y = -0.45                                    -- nearly over the back: down the face
			elseif hn < 0.45 and smp.onFace then y = 0.3 end                  -- out in front: let it catch up
		else
			y = -0.3
			if smp.incoming and smp.incoming < 40 then y = 0.3 end
		end
		-- the wave is gone and no other one is close: brake until the game has you paddling again. Where there's no beach the
		-- board would coast on for ever, and everywhere it's the shorter way back out.
		r.offAt = not onWave and (r.offAt or now) or nil
		local brake = r.offAt and now - r.offAt > (o.BR or 0.6) and not (smp.incoming and smp.incoming < 40) and not def.foil
		if brake then
			r.want, r.tube, r.onWave, r.chain, r.cut, r.carve = 0, false, false, nil, nil, nil
			return V2(0, 0.85)
		end

		-- swings: the game pays one for coming off a hard lean to one side and crossing over to the other (CUTBACK), or for
		-- whipping the board back high on the wave (SNAP). Each one is worth half of the last, but they keep the chain going
		-- while the next air isn't allowed yet.
		local q = r.ride
		if not q then q = { at = now, cb = 1, sn = 1 } r.ride = q end
		local pts = onWave and 10 * (smp.H / 8) ^ 0.75 * math.sqrt(smp.c / 20) * (def.prone and st.SCORE_MULT_PRONE or st.SCORE_MULT) or 0
		if tube then q.tube = (q.tube or 0) + dt elseif q.tube then q.out = (q.out or 0) + dt if q.out > 0.3 then q.tube, q.out = nil, nil end end
		local chain = o.combo and P.left(r, now)
		local sw = r.cut
		if sw then
			if not sw.back then
				want = sw.side * most
				if a * sw.side >= sw.from then sw.back = true end
			end
			if sw.back then want = -sw.side * (sw.snap and 0.1 or 0.62) end
			local done = sw.back and (sw.snap and a * sw.side < sw.from - 0.56 or not sw.snap and a * -sw.side > 0.38)
			if done then
				if sw.snap then q.sn, q.snAt = q.sn * 0.5, now else q.cb, q.cbAt = q.cb * 0.5, now end
			end
			if done or not onWave or foam or tube or now - sw.at > 1.9 then r.cut = nil r.cutAt = now end
		elseif not r.early and o.tricks and o.cutbacks and onWave and not tube and not foam and vel.Magnitude >= C.CUTBACK_SPEED and now - q.at > 0.35 and (not (o.C and o.airs and (st.AIR_POP or 0) > 0) or (r.airAt or 0) + 1.02 - now > o.C) and now - (r.cutAt or 0) > (o.combo and 0.15 or 2.2)
			and (math.abs(want) < 0.6 or o.combo and (not r.gap or r.gap >= 12)) then
			if now - (q.cbAt or now) > 3 then q.cb = math.min(1, q.cb + 0.1 * (now - math.max(q.cbAt + 3, q.cbUp or 0))) q.cbUp = now end
			if now - (q.snAt or now) > 3 then q.sn = math.min(1, q.sn + 0.1 * (now - math.max(q.snAt + 3, q.snUp or 0))) q.snUp = now end
			local side = math.abs(a) > 0.2 and (a > 0 and 1 or -1) or r.side
			if C.TRICK_CUTBACK * pts * q.cb >= 1.2 and now - (q.cbAt or 0) > 0.9 then r.cut = { at = now, side = side, from = 0.76 }
			elseif not def.prone and not def.punter and hn >= 0.66 and C.TRICK_SNAP * pts * q.sn >= 1.2 and now - (q.snAt or 0) > 1 then r.cut = { at = now, side = side, from = 0.72, snap = true } end
		end
		-- the big carve some boards have: leaned hard at the steepest angle for a moment, the board swings up over the wave and back.
		-- Paid at the top, 0.6 of the last one each time, and a jump can leave straight out of it.
		local cv = r.carve
		if cv then
			local steep = math.abs(a) > math.rad(st.MAX_CARVE_ANGLE + 19)
			if steep and not cv.up then cv.up = now end
			if cv.up and now - cv.up > st.CARVE_UP + 0.03 or cv.up and not steep then q.cv, q.cvAt, r.carve = (q.cv or 1) * st.CARVE_PTS_DECAY, now, nil
			elseif not cv.up and (now - cv.at > (o.CT or 1.1) or not onWave or foam or tube or vel.Magnitude < st.CARVE_SPEED * 0.9) or cv.up and not onWave then r.carve, q.cvNo = nil, now end
		elseif not r.early and o.tricks and o.cutbacks and st.CARVE_UP and st.CARVE_PTS and not def.prone and not def.punter and onWave and smp.onFace and not foam and not tube and not r.cut and not r.pierNear and vel.Magnitude > st.CARVE_SPEED + 2
			and smp.x > (o.CX or 12) and now - q.at > (o.CS or 0.3) and now - (q.cvAt or -9) > 0.95 and now - (q.cvNo or -9) > 0.6 and now - (r.airAt or -9) > (o.CA or 0.15) and now - (r.airAt or now) < (o.CB or 0.5) and smp.H >= (o.CH or 0)
			and not o.nocv and st.CARVE_PTS * pts * (q.cv or 1) >= math.max(1.2, pts * (o.CM or 0.4)) then
			r.carve = { at = now, side = math.abs(a) > 0.5 and (a > 0 and 1 or -1) or r.side }
			cv = r.carve
		end
		if r.carve then
			r.want, r.tube, r.onWave, r.chain = cv.side * most, tube, onWave, chain
			return V2(cv.side * 0.86, 0)
		end
		-- a barrel pays while you're in it and counts as a trick once you're out: out in time to save the chain
		if tube and chain and def.prone and q.tube > 0.65 and chain < 0.9 then want, y = 0, -0.45 end

		-- the pier: its posts throw you off while you stand, so the way never leads under it
		r.pierNear = false
		if o.pier then
			local half = o.pier.width / 2
			local l = (pos - WF.Origin(WF.SpotAt(pos))):Dot(L) - (o.pier.l or 0)
			local out = l >= 0 and 1 or -1
			local soon = l + vel:Dot(L) * 1.1
			if math.abs(l) < half + 45 and soon * out < half + 14 then
				r.pierNear, r.cut = true, nil
				want = out * (math.abs(l) < half + 6 and most or math.max(math.min(most, 0.7), want * out))
			end
		end

		local turn = math.clamp((want - a) * 5, -rate * 0.72, rate * 0.72)
		local x = turn / rate
		if def.prone or def.saucer then y = 0 end
		if x * x + y * y > 0.72 then local k = math.sqrt(0.72 / (x * x + y * y)) x, y = x * k, y * k end
		if def.foil then y = math.clamp(y, -0.3, 0.3) end
		-- hard leans: past 0.75 for a third of a second and back under 0.5 is a save, and from 0.92 a clutch save. You fall at 1,
		-- and the script sets the lean itself, so 0.935 is as safe as standing up straight. Each is worth 0.6 of the last.
		if not r.early and o.combo and o.saves and onWave and pts > 0 and not (def.foil or def.punter or def.lance or def.kite or def.windsurf or def.finless or def.saucer or def.sup) then
			local size = r.lean and r.lean.Magnitude or q.svAt or 0
			if q.ease then
				if size < 0.46 then q.ease = nil end
			elseif size > 0.76 then
				q.held = (q.held or 0) + math.min(dt, 1 / 15)
				if q.held > 0.385 then q.held, q.ease, q.sv, q.saves = 0, true, (q.sv or 1) * 0.6, (q.saves or 0) + 1 end
			else q.held = 0 end
			if q.ease then
				local m = math.sqrt(x * x + y * y)
				if m > 0.4 then x, y = x * 0.4 / m, y * 0.4 / m end
			elseif C.TRICK_SAVE * 1.5 * pts * (q.sv or 1) >= 1.3 then
				if def.prone then
					if math.abs(x) > 0.1 then q.way = x > 0 and 1 or -1 end
					x = (q.held or 0) > 0 and (r.lean and r.lean.X < 0 and -1 or 1) * 0.935 or (q.way or 1) * 0.935
				else
					x = math.clamp(x, -0.9, 0.9)
					local s = (q.held or 0) > 0 and r.lean and math.abs(r.lean.Y) > 0.1 and (r.lean.Y > 0 and 1 or -1) or tube and 1 or (q.saves or 0) % 2 == 0 and -1 or 1
					y = s * math.sqrt(0.935 * 0.935 - x * x)
				end
			end
			q.svAt = math.sqrt(x * x + y * y)
		end
		r.want, r.tube, r.onWave, r.chain = want, tube, onWave, chain
		return V2(x, y)
	end

	-- airs: Air with A or D starts one, the same keys turn in the air. Called every frame on the wave and in the air.
	-- `flying`: { spin } as the game has it. A landing is clean on whole turns, and backwards on half ones; in between you fall.
	local WORTH = { [0] = 50, 85, 120, 85, 180, 85, 210 }
	P.air = function(r, dt, smp, pos, vel, st, def, now, o, flying)
		local k = r.keys
		k.Air, k.A, k.D = nil, nil, nil
		if flying then
			local f = r.fly
			if not f then
				local kind = now - (r.pumpAt or -9) < C.PUMP_AIR_WINDOW and st.PUMP_IMPULSE > 0 and not def.prone and "pump" or nil
				local T, v = P.airTime(r.lastH or smp.H, vel.Magnitude, r.lastC or smp.c, st, kind)
				f = { t = 0, spin = 0, dir = r.airDir or 1, T = T, v = v, goal = 0 }
				r.fly = f
			end
			f.t += dt
			local was = f.spin
			if type(flying) == "table" and flying.spin then f.spin = flying.spin * f.dir end
			-- until the water: from how high the board is and how fast it rises or falls
			local vy = f.t < 0.12 and f.v - st.AIR_GRAVITY * f.t or vel.Y - st.AIR_GRAVITY * 0.035
			local high = math.max(pos.Y - (C.WaterAt(pos) + smp.h + st.RIDE_HEIGHT_STAND), 0)
			local left = (vy + math.sqrt(vy * vy + 2 * st.AIR_GRAVITY * high)) / st.AIR_GRAVITY
			if f.t < 0.12 then left = math.min(left, f.T - f.t) end
			-- and what the water does meanwhile: on big waves it can come up under you all at once. One of three tracks each frame
			-- (straight on, a bit to the left, a bit to the right), and the soonest landing of them counts.
			f.n = (f.n or 0) % 3 + 1
			f.land = f.land or {}
			local side = f.n == 1 and 0 or f.n == 2 and 3 or -3
			f.land[f.n] = now + (P.flight(pos + L * side, vel, vy, now, st, smp.c > 0 and smp.c or r.lastC or 20, f.v) or left)
			for _, at in pairs(f.land) do left = math.min(left, math.max(at - now, 0)) end
			f.left = left
			local rate, usable = st.AIR_SPIN, math.max(left * 0.92 - 0.04, 0)
			local best, bv
			local sure = P.wild(r, now) and (o.G or 0.85) or 1
			for n = 0, sure == 0 and 0 or 6 do
				if n % 2 == 0 or not def.prone then
					local way = math.abs(n * math.pi - f.spin)
					if n == 0 and f.spin < 0.15 or way - 0.15 * sure <= rate * usable * sure then
						local v = WORTH[n] - way * 0.5 + (n == f.goal and 6 or 0)
						if not best or v > bv then best, bv = n, v end
					end
				end
			end
			if not best then                                               -- too late for all of them: the nearest one
				local step = def.prone and 2 or 1
				best = math.max(0, math.floor(f.spin / (step * math.pi) + 0.5) * step)
			end
			f.goal = best
			local off = best * math.pi - f.spin
			local key = off > rate * dt * 0.6 and f.dir or off < -rate * dt * 0.6 and -f.dir or 0
			if key ~= 0 then k[key > 0 and "A" or "D"] = true end
			if not (type(flying) == "table" and flying.spin) then f.spin = was + key * f.dir * rate * dt end
			return true
		end
		if r.fly then r.fly, r.airAt = nil, now if r.ride then r.ride.airs = (r.ride.airs or 0) + 1 end end
		r.lastH, r.lastC = smp.H, smp.c
		if not o.tricks or not o.airs or (st.AIR_POP or 0) <= 0 or def.skim or def.finless or def.lance or def.punter or def.foil then return false end
		if smp.h <= 0.35 or smp.c <= 0 or not smp.onFace or smp.stage == 2 or r.pierNear then return false end
		local q, since = r.ride, now - (r.airAt or 0)
		if q and now - q.at < (o.F or 0.5) then return false end
		if r.tube and not def.prone and q and (q.airs or 0) < (o.JT or 5) and (q.tube or 0) >= (o.JW or 0.66) then
			-- out with a jump as soon as the barrel counts: the first few airs pay far more than more seconds in here
		elseif r.tube then
			-- out of the barrel with a jump: when the chain would end otherwise
			if def.prone or not o.combo or not r.chain or (q.tube or 0) < 0.65 or r.chain > P.airTime(smp.H, vel.Magnitude, smp.c, st) + 0.3 then return false end
		end
		-- a swing that's nearly through is finished first
		if r.cut and not (r.chain and r.chain < 0.95) and not (r.cut.at < now - 1.2) then return false end
		local pumps = st.PUMP_IMPULSE > 0 and not (def.foil or def.prop)
		local wait = o.combo and 1.02 or math.max(o.every, 1.05)
		if pumps and since > wait - 0.25 and now - (r.pumpAt or -9) > C.PUMP_AIR_WINDOW - 0.08 then r.pumpAt = now r.press.Pump = true end
		if r.carve and not (r.chain and r.chain < 0.5) then return false end
		if r.early or since < wait or pumps and now - r.pumpAt < 0.06 then return false end
		r.cut, r.carve = nil, nil
		r.airDir = r.side
		k.Air = true
		k[r.airDir > 0 and "A" or "D"] = true
		return true
	end

	-- the next wave worth taking and where to stand up on it: most points for the time waited, paddled and ridden
	P.arrive = function(w, s, now)
		local lo, hi = now, now + 80
		local at = WF.WaveCrest(w, hi)
		if at and at < s then return nil end
		for _ = 1, 13 do
			local mid = (lo + hi) / 2
			local x = WF.WaveCrest(w, mid)
			if x and x < s then lo = mid else hi = mid end
		end
		WF.WaveCrest(w, now)
		return hi
	end
	-- what a ride is worth: the points for riding, and the jumps that fit into it (each one pays 0.7 of the last)
	P.value = function(v, H, time, o)
		if v <= 0 then return v end
		local q = math.clamp((H / 8) ^ 0.75 * 1.2, 0.3, 2)
		return v * 2 * (o.B or 1) + (o.A or 0) * q * (1 - 0.7 ^ (math.max(time - 0.6, 0) / 2.1)) / 0.3
	end
	P.pick = function(r, pos, now, speed, st, o)
		local id = WF.SpotAt(pos)
		local rel = pos - WF.Origin(id)
		local ms, ml = rel:Dot(F), rel:Dot(L)
		local best, score, wait, waitH, out, outTop
		r.biggest = nil
		for _, w in ipairs(WF.WavesAt(id, now)) do
			local crest = WF.WaveCrest(w, now)
			local m = crest and P.mapOf(r, w, now, st, o)
			if m then
				for i = 1, COLS - 2, 1 do
					local s = OUT + (i - 1) * STEP
					if s > crest + 6 then
						local when
						for seg = 2, C.SEGMENTS - 1 do
							local v = m.v[i][seg]
							if v > 0 and m.stage[i][seg] < 0.5 and m.H[i][seg] >= math.max(st.POPUP_MIN_WAVE or 0, 1.2) then
								local l = midOf(seg)
								local far = math.sqrt((s - ms) ^ 2 + (l - ml) ^ 2)
								if o.pier and math.abs(l - (o.pier.l or 0)) < o.pier.width / 2 + 40 then v = 0 end
								-- the clock is only asked for places that could still win
								v = P.value(v, m.top[i][seg], m.time[i][seg], o)
								local top = v / (far / speed + m.time[i][seg] + (o.K or 10))
								-- too far for this one: still the place to be for the next
								local there = v / (m.time[i][seg] + (o.K or 10) + (60 - s) / speed)
								if v > 0 and m.top[i][seg] >= o.minWave and (not outTop or there > outTop) then out, outTop = { s = s, l = l, t = now, H = m.top[i][seg] }, there end
								if v > 0 and m.top[i][seg] >= o.minWave and (not best or top > score) or (not waitH or m.top[i][seg] > waitH) then
									when = when or P.arrive(w, s, now) or math.huge
									if when < math.huge and when - now > far / speed + 1 then
										local worth = v / (when - now + m.time[i][seg] + (o.K or 10))
										if r.plan and r.plan.w == w and math.abs(r.plan.s - s) < 30 and math.abs(r.plan.l - l) < 50 then worth *= 1.2 end
										local b = { w = w, s = s, l = l, t = when, H = m.top[i][seg], worth = worth }
										if b.H >= o.minWave and (not best or worth > score) then best, score = b, worth end
										if not waitH or b.H > waitH then wait, waitH = b, b.H end
									end
								end
							end
						end
					end
				end
			end
		end
		r.plan, r.wait = best, wait
		r.out = best and { s = best.s, l = best.l, t = now, H = best.H } or out or r.out
		return best
	end

	-- lying on the board: out to where the next wave breaks, through the ones in the way, then up
	P.paddle = function(r, dt, smp, pos, vel, heading, st, def, now, o, diving)
		local k, press = r.keys, r.press
		k.W, k.A, k.S, k.D, k.Air = nil, nil, nil, nil, nil
		r.fly, r.cut, r.tube, r.ride, r.chain, r.carve, r.offAt = nil, nil, nil, nil, nil, nil, nil
		local speed = o.paddleSpeed or 17
		if now - r.planAt > 0.7 or now < r.planAt then
			r.planAt = now
			P.pick(r, pos, now, speed, st, o)
		end
		local id = WF.SpotAt(pos)
		local rel = pos - WF.Origin(id)
		local ms, ml = rel:Dot(F), rel:Dot(L)
		local plan = r.plan or r.wait or r.out or { s = -140, l = math.clamp(ml, -400, 400), t = now, H = 0 }
		local a = P.angle(heading)
		-- what's under or in front of the board
		local tc, theirs, theirH = nil, nil, 0             -- seconds until the crest is here
		local near = smp.onFace and smp.c > 0 and smp.wave or smp.incomingWave          -- (the one you're on before the one behind it)
		if near then
			local crest, c = WF.WaveCrest(near, now)
			if crest and crest < ms then
				tc = (ms - crest) / math.max(c - vel:Dot(F), 4)
				theirs, theirH = near, math.max(smp.incomingH or 0, smp.wave == near and smp.H or 0)
			end
		end
		local mine = tc and r.plan and theirs == r.plan.w
		-- another wave that's as good from right here is taken as well
		if tc and not mine and tc < 3 and theirH >= 1.2 then
			local m = P.mapOf(r, theirs, now, st, o)
			local i = math.clamp(math.floor((ms - OUT) / STEP + 1), 1, COLS)
			local seg = segOf(ml)
			if m and m.stage[i][seg] < 0.5 and m.top[i][seg] >= o.minWave and (not plan or P.value(m.v[i][seg], m.top[i][seg], m.time[i][seg], o) / (m.time[i][seg] + (o.K or 10) + 2) > (plan.worth or 0) * (o.J or 0.8)) then mine = true end
		end
		local face, thrust = 0, false
		r.taking = mine and tc < math.max(1.4 + math.abs(a) / st.PADDLE_TURN * 0.9, 2.2)
		if r.taking then
			local m = P.mapOf(r, theirs, now, st, o)
			local i = math.clamp(math.floor((ms - OUT) / STEP + 1), 1, COLS)
			local to = m and m.go[i][segOf(ml)] or segOf(ml)
			face, thrust = to > segOf(ml) and 0.3 or to < segOf(ml) and -0.3 or 0, tc < 1.4 or def.prone or def.sup
			local fits = (st.POPUP_MIN_WAVE or 0) <= math.max(smp.H, smp.incomingH or 0)
			if o.pier and math.abs(ml - (o.pier.l or 0)) < o.pier.width / 2 + 16 then fits = false end
			if fits and smp.h > 0.4 and smp.x > -4 and smp.c > 0 and now - (r.upAt or -9) > 0.35 then
				r.upAt = now
				press.Stand = true
			end
			r.text = "taking a wave"
		else
			-- through the ones that aren't taken
			if tc and theirH >= 1.5 and not def.sup and tc < st.DIVE_TIME * 0.62 and tc > st.DIVE_TIME * 0.3 and not diving and now - (r.diveAt or -9) > st.DIVE_TIME + st.DIVE_COOLDOWN + 0.05 then
				r.diveAt = now
				press.Dive = true
			end
			if plan then
				local ds, dl = plan.s - 4 - ms, plan.l - ml
				local far = math.sqrt(ds * ds + dl * dl)
				if far > 9 then
					face, thrust = math.atan2(dl, ds), true
					r.text = ("paddling out, %d studs"):format(far)
				else
					face = 0
					if vel.Magnitude > 3 then k.S = true end
					r.text = r.plan and ("waiting for a wave, %d s"):format(math.max(plan.t - now, 0)) or "waiting for a bigger wave"
				end
			else
				r.text = "waiting for a wave"
			end
		end
		-- boards you stand on while paddling: white water throws you off after 0.3 s unless you brace (the dive key) or head for the beach
		if def.sup and not diving and heading:Dot(F) < 0.6 and now - (r.diveAt or -9) > st.DIVE_TIME + st.DIVE_COOLDOWN + 0.05 then
			-- (not earlier: a brace lasts a second, and what counts is the first 0.7 s in the white water)
			local soon, least = WF.Sample(pos + vel * 0.05, now + 0.05), (st.SUP_KNOCK_H or 3) - 0.1
			if smp.foam > 0.43 and smp.H >= least or soon.foam > 0.45 and soon.H >= least then r.diveAt = now press.Dive = true end
		end
		local off = (face - a + math.pi) % (2 * math.pi) - math.pi
		if off > 0.06 then k.D = true elseif off < -0.06 then k.A = true end        -- A turns the angle down, D up
		if thrust and math.abs(off) < 0.9 then k.W = true end
		if diving then k.W = thrust or nil end
	end
end

------------------------------------------------------------------------------------------------ on the water
-- Joins the pilot and the game. The game's own code calls the three stand-ins below every frame; they only keep numbers.
-- Pressing keys (stand up, dive, pump) happens outside, in a loop of Kanagawa's own.
do
	GS.farm, GS.combos, GS.airs, GS.cutbacks, GS.barrels, GS.airEvery, GS.minWave, GS.yieldKeys = false, true, true, true, true, 2, 4, true
	GS.balance, GS.autoDive, GS.cleanLand = false, false, false
	E.surfText = "off"
	local P = E.pilot
	local WF, Boards, Config, Keybinds = E.mod("WaveField"), E.mod("Boards"), E.mod("Config"), E.mod("Keybinds")
	local Recorder, Tutor, Pad = E.mod("ReplayRecorder"), E.mod("BalanceTutor"), E.mod("Pad")
	E.canSurf = WF ~= nil and Boards ~= nil and Config ~= nil and Recorder ~= nil and Tutor ~= nil and Pad ~= nil
	-- the game's own trick chain, read off the callouts it shows (same rule as the game: 2.5 s, some tricks don't count)
	E.chain = { n = 0, at = -9, best = 0, tricks = 0, tags = {} }
	local Callouts = E.mod("TrickCallouts")
	if E.canSurf and Callouts and type(Callouts.show) == "function" and type(Callouts.finish) == "function" then
		local ch, wrap = E.chain, newcclosure or function(f) return f end
		local function count(o)
			if type(o) ~= "table" or o.noCombo or not tonumber(o.points) or o.points < 1 or not E.riding() then return end
			local now = os.clock()
			if ch.n > 0 and now - ch.at <= (Config.COMBO_WINDOW or 2.5) then
				if o.comboTag and ch.tags[o.comboTag] then return end
				ch.n += 1
			else ch.n = 1 table.clear(ch.tags) end
			if o.comboTag then ch.tags[o.comboTag] = true end
			ch.at, ch.tricks, ch.best = now, ch.tricks + 1, math.max(ch.best, ch.n)
		end
		local oShow, oFinish = Callouts.show, Callouts.finish
		local nShow = wrap(function(id, o, ...)
			if type(o) == "table" and not o.live and id ~= "combo" then pcall(count, o) end
			return oShow(id, o, ...)
		end)
		local nFinish = wrap(function(id, o, ...) pcall(count, o) return oFinish(id, o, ...) end)
		Callouts.show, Callouts.finish = nShow, nFinish
		root:add(function()
			if Callouts.show == nShow then Callouts.show = oShow end
			if Callouts.finish == nFinish then Callouts.finish = oFinish end
		end)
	end
	local held, heldAt = {}, 0                               -- KeyCode -> true: what the game is told is held
	local CODES = { A = Enum.KeyCode.A, D = Enum.KeyCode.D, W = Enum.KeyCode.W, S = Enum.KeyCode.S, Air = Enum.KeyCode.LeftControl }
	E.hold = function(keys)
		table.clear(held)
		for k, code in pairs(CODES) do if keys[k] then held[code] = true end end
		heldAt = os.clock()
	end
	local presses = {}
	local live = { at = 0 }                                  -- the last frame the game told us about
	E.live = live
	E.riding = function() return os.clock() - live.at < 0.4 end
	local r, target, userAt, spot = E.canSurf and P.new() or { keys = {}, press = {} }, nil, -9, nil
	if E.canSurf then P.init(WF, Config) end

	local opts = {}
	local function options()
		opts.tricks = GS.airs or GS.cutbacks
		opts.combo, opts.saves = GS.combos, GS.combos
		opts.airs, opts.cutbacks, opts.barrels, opts.every, opts.minWave = GS.airs, GS.cutbacks, GS.barrels, GS.airEvery, GS.minWave
		if E.barrelsOnly then opts.tricks, opts.combo, opts.saves, opts.airs, opts.cutbacks, opts.barrels = false, false, false, false, false, true end
		return opts
	end
	local function auto() return GS.farm and not live.lava and not (GS.yieldKeys and os.clock() - userAt < 1.2) end

	-- helpers for steering yourself: duck under a wave that would hit you, finish a turn in the air
	local function assist(smp, st, def, air, now)
		local k = r.keys
		table.clear(k)
		if air and air.spin and GS.cleanLand and not E.steering() then
			local off = (air.spin + math.pi) % (2 * math.pi) - math.pi
			if off > 0.15 then k.D = true elseif off < -0.15 then k.A = true end
		end
		if GS.autoDive and live.mode == "Paddle" and not def.prone and smp.incomingWave and (smp.incomingH or 0) >= 1.5 then
			local crest, c = WF.WaveCrest(smp.incomingWave, now)
			if crest and now - (r.diveAt or -9) > st.DIVE_TIME + st.DIVE_COOLDOWN + 0.05 then
				local rel = live.pos - WF.Origin(WF.SpotAt(live.pos))
				local tc = (rel:Dot(Config.FORWARD) - crest) / math.max(c - live.vel:Dot(Config.FORWARD), 4)
				-- pointing at the beach means you want this one
				if tc > st.DIVE_TIME * 0.3 and tc < st.DIVE_TIME * 0.62 and live.heading:Dot(Config.FORWARD) < 0.2 then r.diveAt = now; r.press.Dive = true end
			end
		end
	end

	local function feed(t, cf, mode, lean, air)
		local dt = live.t and t - live.t or 0
		if dt <= 0 then if dt == 0 and live.t then return end dt = 1 / 60 end
		local pos = cf.Position
		if dt > 0.5 or not live.pos or (pos - live.pos).Magnitude > 60 or live.mode == nil then live.vel, dt = Vector3.zero, math.min(dt, 1 / 30)
		else live.vel = live.vel:Lerp((pos - live.pos) / dt, 0.35) end
		live.t, live.pos, live.mode, live.air, live.lean, live.at = t, pos, mode, air, lean, os.clock()
		if air and air.yaw then live.heading = Vector3.new(-math.sin(air.yaw), 0, -math.cos(air.yaw))
		else
			local v = cf.LookVector * Vector3.new(1, 0, 1)
			if v.Magnitude > 0.05 then live.heading = v.Unit end
		end
		live.heading = live.heading or Config.FORWARD
		if E.steering() then userAt = os.clock() end
		local id = WF.SpotAt(pos)
		if id ~= spot then
			spot, r = id, P.new()
			local place = E.mod("Spots").Get(id)
			live.lava = place.lavaSurf == true
			opts.pier = type(place.pier) == "table" and tonumber(place.pier.width) and place.pier or nil
		end
		local board = E.attr("BoardType", "Funboard")
		-- (a fresh table every time it's asked, and the pilot's wave maps go with the table)
		if live.board ~= board or os.clock() - (live.boardAt or 0) > 60 then live.board, live.boardAt, live.st, live.def = board, os.clock(), Boards.Stats(board), Boards.Get(board) end
		local st, def = live.st, live.def
		local smp = WF.Sample(pos, t)
		live.smp = smp
		r.press = {}
		r.lean = lean
		local ch = E.chain
		r.combo = r.combo or {}
		r.combo.n, r.combo.at = ch.n, t - (os.clock() - ch.at)
		target = nil
		if auto() and not def.skim then
			local o = options()
			if mode == "Stand" then
				target = P.ride(r, dt, smp, pos, live.vel, live.heading, st, def, t, o)
				for _, k in ipairs({ "W", "S" }) do r.keys[k] = nil end
				P.air(r, dt, smp, pos, live.vel, st, def, t, o, air)
				local n = os.clock() - ch.at < 2.5 and ch.n or 0
				E.surfText = (air and "in the air" or r.tube and "in the barrel" or r.onWave and ("riding, %d studs high"):format(smp.H) or "between waves") .. (n > 1 and (", combo x%d"):format(n) or "")
			else
				P.paddle(r, dt, smp, pos, live.vel, live.heading, st, def, t, o, r.diveAt ~= nil and t - r.diveAt < st.DIVE_TIME)
				E.surfText = r.text or "paddling"
			end
		else
			assist(smp, st, def, air, t)
			E.surfText = GS.farm and (live.lava and "steer yourself on the lava; it only keeps your balance" or def.skim and "the skimboard needs you; pick another board"
				or "you're steering") or "off"
		end
		E.hold(r.keys)
		for k in pairs(r.press) do presses[#presses + 1] = k end
	end

	-- the lean for this frame, or nothing: then the game does it as always
	local function drive(dt, lean, input)
		if target and auto() then
			local d, step = target - lean, (GS.combos and live.mode == "Stand" and 9 or 5) * dt
			return d.Magnitude > step and lean + d.Unit * step or target
		end
		if GS.balance or GS.farm then
			local d, step = (input or Vector2.zero) * 0.62 - lean, 3.2 * dt
			return d.Magnitude > step and lean + d.Unit * step or lean + d
		end
	end

	if E.canSurf then
		local wrap = newcclosure or function(f) return f end
		local oFeed, oDrive, oHeld = Recorder.feed, Tutor.drive, Pad.held
		local errs = 0
		local function failed(err)
			errs += 1
			if errs <= 5 then elog("riding: " .. tostring(err)) end
		end
		local nFeed = wrap(function(t, cf, mode, lean, pose, nose, paddling, air, act, ...)
			if E.alive() and type(t) == "number" and typeof(cf) == "CFrame" then
				local ok, err = pcall(feed, t, cf, mode, lean, air)
				if not ok then target = nil; table.clear(held); failed(err) end
			end
			return oFeed(t, cf, mode, lean, pose, nose, paddling, air, act, ...)
		end)
		local nDrive = wrap(function(dt, lean, speed, input, ...)
			if E.alive() then
				local ok, v = pcall(drive, dt, lean, input)
				if not ok then failed(v) elseif v then return v, Vector2.zero end
			end
			return oDrive(dt, lean, speed, input, ...)
		end)
		local nHeld = wrap(function(key, ...)
			if held[key] and os.clock() - heldAt < 0.3 then return true end
			return oHeld(key, ...)
		end)
		Recorder.feed, Tutor.drive, Pad.held = nFeed, nDrive, nHeld
		root:add(function()
			table.clear(held)
			if Recorder.feed == nFeed then Recorder.feed = oFeed end
			if Tutor.drive == nDrive then Tutor.drive = oDrive end
			if Pad.held == nHeld then Pad.held = oHeld end
		end)
	else
		E.surfText = "the game has changed; surfing doesn't work until Kanagawa is updated"
	end

	-- the keys that have to be pressed for real
	local VIM = ref(game:GetService("VirtualInputManager"))
	E.press = function(action)
		if UIS:GetFocusedTextBox() or not Keybinds then return false end
		local ok, key = pcall(Keybinds.key, action)
		if not ok or typeof(key) ~= "EnumItem" then return false end
		VIM:SendKeyEvent(true, key, false, game)
		task.delay(0.05, function() pcall(function() VIM:SendKeyEvent(false, key, false, game) end) end)
		return true
	end
	root:add(RunService.Heartbeat:Connect(function()
		while presses[1] do
			local a = table.remove(presses, 1)
			local ok, err = pcall(E.press, a)
			if not ok and not live.keyErr then live.keyErr = true; elog("key press: " .. tostring(err)) end
		end
	end))

	-- off the board: walk out until the game puts you on it again (in water about 3.5 deep)
	-- After a fall the board floats off and the game wants you to swim to it. Given up at once, a new one is under you as
	-- soon as the game allows it.
	GS.getBoard = true
	local gaveUp = -9
	local function lostBoard()
		for _, c in ipairs(Workspace:GetChildren()) do
			if c.Name == "LostSurfboard" and c:GetAttribute("Owner") == LocalPlayer.UserId and not c:GetAttribute("Orbiting") then return c end
		end
	end
	GS.tripBack = true
	local FAROUT = { [27] = -330, [2] = -220 }         -- Cortes Bank, Teahupo'o
	local from, since, stuck, inWater, tripAt = nil, 0, 0, 0, -99
	local function walk()
		if GS.getBoard and E.canSurf and not E.riding() and not E.onBoard() and os.clock() - gaveUp > 3 and lostBoard() then
			local _, hum = E.me()
			local s = hum and hum:GetState()
			if s and s ~= Enum.HumanoidStateType.FallingDown and s ~= Enum.HumanoidStateType.Physics then
				gaveUp = os.clock()
				E.fire("SurfRemote", "AbandonBoard")
			end
		end
		-- after a ride: where the boat drops you far outside, the trip back to the same spot is much quicker than paddling, and
		-- the next wave can be ridden from where it starts. Anywhere else only when washed far away (some spots have no beach).
		if auto() and E.riding() and live.mode == "Paddle" and live.pos and not E.busy() and os.clock() - tripAt > 10 then
			local id = WF.SpotAt(live.pos)
			local s = (live.pos - WF.Origin(id)):Dot(Config.FORWARD)
			if E.spot() == id and (s > 500 or GS.tripBack and FAROUT[id] and s > FAROUT[id]) then
				tripAt = os.clock()
				E.surfText = "travelling back out"
				E.goTo(id)
				return
			end
		end
		if not (GS.farm and E.canSurf) or E.busy() or E.onBoard() or E.riding() then from = nil return end
		local ch, hum, hrp = E.me()
		if not ch then E.surfText = "waiting to respawn" from = nil return end
		local id, s = E.spot()
		if not id or hrp.Anchored or (s.slope and not s.lavaSurf) then from = nil return end
		if s.lavaSurf then E.surfText = "jump onto the lava yourself; it only keeps your balance" return end
		if GS.yieldKeys and E.steering() then from = nil return end
		local def = Boards.Get(E.attr("BoardType", "Funboard"))
		if def.skim or def.walkOnly then E.surfText = "this board can't surf by itself; pick another one under Travel" return end
		local pos, now = hrp.Position, os.clock()
		if not from then from, since, stuck = pos, now, 0 end
		if ((pos - from) * Vector3.new(1, 0, 1)).Magnitude > 5 then from, since = pos, now if stuck > 0 then stuck -= 1 end end
		local l = (pos - WF.Origin(id)):Dot(Config.LATERAL)
		local side = Config.LATERAL * math.clamp(-l * 0.1, -8, 8)
		if now - since > 2.5 then
			stuck += 1
			since = now
			hum.Jump = true
		end
		if stuck >= 9 then
			stuck, from = 0, nil
			elog("stuck on the way to the water, respawning")
			E.fire("SurfRemote", "Respawn")
			task.wait(4)
			return
		end
		if stuck > 0 then side = Config.LATERAL * (stuck % 4 < 2 and 30 or -30) end      -- round whatever is in the way
		inWater = hum:GetState() == Enum.HumanoidStateType.Swimming and inWater + 0.25 or 0
		if inWater > 14 then inWater = 0; E.fire("SurfRemote", "AbandonBoard") end       -- the board is lying around somewhere
		E.surfText = inWater > 0 and "swimming out" or "walking to the water"
		hum:MoveTo(pos - Config.FORWARD * 40 + side)
	end
	task.spawn(function()
		while E.alive() do
			local ok, err = pcall(walk)
			if not ok and not live.walkErr then live.walkErr = true; elog("walking: " .. tostring(err)) end
			if not GS.farm and not E.riding() then E.surfText = E.canSurf and "off" or E.surfText end
			task.wait(0.25)
		end
	end)

	-- the next waves at this spot: height where it matters and when they reach you
	local waves, wavesAt = "-", 0
	GF.waveLine = function()
		if os.clock() - wavesAt < 1 then return waves end
		wavesAt = os.clock()
		waves = "-"
		local id, s = E.spot()
		if not id or s.slope or not E.canSurf then return waves end
		local now = WF.Now()
		local _, _, hrp = E.me()
		local mine = (hrp.Position - WF.Origin(id)):Dot(Config.FORWARD)
		local list = {}
		for _, w in ipairs(WF.WavesAt(id, now)) do
			local crest, c = WF.WaveCrest(w, now)
			if crest and crest < mine and tonumber(w.Hb) then list[#list + 1] = { t = (mine - crest) / math.max(c, 5), h = w.Hb, big = w.monster } end
		end
		table.sort(list, function(a, b) return a.t < b.t end)
		local out = {}
		for i = 1, math.min(#list, 3) do out[i] = ("%d studs in %d s%s"):format(list[i].h + 0.5, list[i].t, list[i].big and " (monster)" or "") end
		if #out > 0 then waves = table.concat(out, "\n") end
		return waves
	end
	GF.boardLine = function()
		local def = Boards and Boards.Get(E.attr("BoardType", "Funboard"))
		return def and def.name or "-"
	end
	GF.surfLine = function() return E.surfText end
end

------------------------------------------------------------------------------------------------ slopes
-- Snow and sand: steers down the middle, round rocks and trees, and keeps the board level. Same rule as the game's own test
-- pilot: lean against where you drift, one key at a time.
do
	GS.slopes, GS.slopeAgain = false, true
	E.slopeText = "off"
	local Spots = E.mod("Spots")
	local COURSE = { snow = E.mod("SlopeCourse"), sand = E.mod("DuneCourse") }
	local boxes = OverlapParams.new()
	boxes.FilterType = Enum.RaycastFilterType.Include
	local boxesAt, ray = 0, RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	local lean, was, speed, normal = Vector2.zero, Vector2.zero, Vector2.zero, Vector3.yAxis
	local keys, startedAt, stoodAt, stood = {}, 0, 0, nil
	local function ride(dt, C, hrp)
		local pos, v = hrp.Position, hrp.AssemblyLinearVelocity
		local flat = v * Vector3.new(1, 0, 1)
		local dir = flat.Magnitude > 4 and flat.Unit or C.DOWN
		if os.clock() - boxesAt > 2 then
			boxesAt = os.clock()
			local f = Workspace:FindFirstChild(C.FOLDER or "SnowPeak")
			f = f and f:FindFirstChild("Hitboxes")
			boxes.FilterDescendantsInstances = f and { f } or {}
			ray.FilterDescendantsInstances = { LocalPlayer.Character, f }
		end
		table.clear(keys)
		local hit = Workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -42, 0), ray)
		if not hit or pos.Y - hit.Position.Y > 9 then lean, was, speed = Vector2.zero, Vector2.zero, Vector2.zero return "in the air" end
		-- the lean as it shows in how your character is tilted against the ground
		normal = normal:Lerp(hit.Normal, math.min(1, dt * 12)).Unit
		local look = (dir - normal * dir:Dot(normal)).Unit
		local up = hrp.CFrame.UpVector
		local now = Vector2.new(math.asin(math.clamp(up:Dot(look:Cross(normal)), -1, 1)) / 0.45, math.asin(math.clamp(-up:Dot(look), -1, 1)) / 0.3)
		lean = lean:Lerp(now, 0.6)
		speed = speed:Lerp((lean - was) / math.max(dt, 1 / 240), 0.35)
		was = lean
		local fv, fu = C.ToLocal(pos)
		local to = C.CenterU(math.max(fv + 25, 0))
		for _, p in ipairs(Workspace:GetPartBoundsInRadius(pos + dir * 35, 32, boxes)) do
			local ov, ou = C.ToLocal(p.Position)
			if ov > fv + 4 and ov < fv + 70 and math.abs(ou - to) < 10 then to = ou + (ou <= to and 13 or -13) end
		end
		local drift = dir:Dot(C.ACROSS) - (C.CenterU(math.max(fv + 30, 0)) - C.CenterU(math.max(fv, 0))) / 30
		local want = Vector2.new(math.clamp(-((fu - to) * 0.012 + drift * 1.6), -0.35, 0.35), -0.06)
		local err = -((lean - want) * 3 + speed * 0.5)
		keys.D, keys.A = err.X > 0.1, err.X < -0.1
		keys.W, keys.S = err.Y > 0.1, err.Y < -0.1
		return ("riding, %d%% of the way"):format(math.clamp(fv / (C.FINISH_V or 2500), 0, 1) * 100)
	end
	local function step(dt)
		if not GS.slopes or not Spots then E.slopeText = "off" return end
		local ch, hum, hrp = E.me()
		local id, s = E.spot()
		local C = s and COURSE[s.slope]
		if not ch or not C then E.slopeText = ch and "not at a snow or sand spot" or "waiting to respawn" return end
		if C.Use then C.Use(id) end
		if GS.yieldKeys and E.steering() then E.slopeText = "you're steering" return end
		if ch:GetAttribute("SlopeRiding") then
			E.slopeText = ride(dt, C, hrp)
			E.hold(keys)
			stood = nil
			return
		end
		if E.busy() or hrp.Anchored then E.slopeText = "waiting" return end
		-- at the top: off the deck and onto the course
		local fv, fu = C.ToLocal(hrp.Position)
		if fv > -150 and fv < 60 and GS.slopeAgain then
			E.slopeText = "walking to the start"
			local at = C.ToWorld(math.max(fv, 0) + 14, C.CenterU(0), 0)
			hum:MoveTo(Vector3.new(at.X, hrp.Position.Y, at.Z))
			if not stood or (hrp.Position - stood).Magnitude > 4 then stood, stoodAt = hrp.Position, os.clock()
			elseif os.clock() - stoodAt > 2.5 then hum.Jump = true stoodAt = os.clock() end
		elseif GS.slopeAgain then
			-- crashed or at the bottom: the game takes you up by itself; asked for when it doesn't
			E.slopeText = "going back to the top"
			if os.clock() - startedAt > 8 then startedAt = os.clock() E.fire("SlopeRemote", "Top") end
		else E.slopeText = "waiting for you to start" end
		if fv > -150 and fv < 60 then startedAt = os.clock() end
	end
	root:add(RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok and not E.slopeErr then E.slopeErr = true; elog("slope: " .. tostring(err)) end
	end))
	GF.slopeLine = function() return E.slopeText end
	GF.slopeOpenLine = function()
		local ok, line = pcall(function()
			local ride = Spots.ActiveRide()
			local at = tonumber(E.surf:GetAttribute("SlopeRotateAt"))
			local left = at and at - Workspace:GetServerTimeNow()
			return Spots.RideName(ride) .. (left and left > 0 and (", changes in " .. E.clock(left)) or "")
		end)
		return ok and line or "-"
	end
end

------------------------------------------------------------------------------------------------ travel and boards
do
	GS.spotName, GS.boardName = "", ""
	local Spots, Boards, Levels = E.mod("Spots"), E.mod("Boards"), E.mod("Levels")
	GF.SPOTS, GF.BOARDS = {}, {}
	local spotOf, boardOf = {}, {}
	if Spots then
		for _, s in ipairs(Spots.List) do
			if s.name and not s.hidden then
				spotOf[s.name] = s
				GF.SPOTS[#GF.SPOTS + 1] = s.name
			end
		end
		GS.spotName = GF.SPOTS[1] or ""
	end
	local function mine(id)
		local d = Boards.Defs[id]
		if not d or d.hidden or d.walkOnly then return false end
		-- the rule of the game's own board menu
		if d.prize then return E.attr(d.prize) == true end
		if d.level then return Levels ~= nil and Levels.Unlocked(id, E.attr("XP", 0)) end
		return not d.shop or E.attr("OwnsAllBoards") == true
	end
	if Boards then
		for _, id in ipairs(Boards.Order) do
			local ok, yes = pcall(mine, id)
			if ok and yes and Boards.Defs[id].name then boardOf[Boards.Defs[id].name] = id; GF.BOARDS[#GF.BOARDS + 1] = Boards.Defs[id].name end
		end
		local d = Boards.Defs[E.attr("BoardType", "Funboard")]
		GS.boardName = d and boardOf[d.name] and d.name or GF.BOARDS[1] or ""
	end
	local function off() if E.onBoard() then LocalPlayer:SetAttribute("SurfEndRequest", os.clock()) end end
	E.goTo = function(id)
		if E.busy() then notify("Travel", "Already on the way.") return false end
		if Spots.Get(id).slope and Spots.IsOpen and not Spots.IsOpen(id) then notify("Travel", Spots.Get(id).name .. " is closed right now.") return false end
		off()
		E.sentTo = id
		E.fire("SurfRemote", "GoToSpot", id)
	end
	GF.travel = function()
		local s = spotOf[GS.spotName]
		if not s then return false end
		if GF.stayHere then GF.stayHere() end
		return E.goTo(s.id)
	end
	GF.travelSlope = function()
		for _, s in ipairs(Spots and Spots.List or {}) do
			if (s.slope == "snow" or s.slope == "sand") and Spots.IsOpen(s.id) then return E.goTo(s.id) end
		end
		notify("Travel", "No snow or sand is open right now.")
		return false
	end
	local function equip(id, quiet)
		if E.attr("BoardType") == id then return end
		off()
		E.fire("SurfRemote", "EquipBoard", id)
		task.wait(1.5)
		if E.attr("BoardType") ~= id then if quiet then return false end notify("Board", "The game didn't hand it out. Is it unlocked?") return false end
	end
	GF.equip = function() local id = boardOf[GS.boardName] if not id then return false end if GF.stayHere then GF.stayHere() end return equip(id) end
	-- What a board and a spot pay, worked out while it runs: from the numbers the game gives each board and each spot, today's
	-- weather there, and most of all your own rides. Nothing here is a fixed order, so changed or new boards sort themselves in.
	-- The weights come from hundreds of made-up boards ridden at every spot in Kanagawa's simulator. A column each for: always,
	-- bigger waves, longer barrels, more monster waves.
	local BOARD = {
		{ 0.6725, -0.4858, 0.08305, -0.3046 }, -- can jump
		{ -0.376, 0.5397, 0.1004, 0.1371 }, -- jump height
		{ -0.003751, -0.2577, -0.1805, 0.008546 }, -- jump height squared
		{ -0.03397, 0.03012, -0.01708, 0.02849 }, -- spin
		{ 0.124, 0.004093, 0.02361, -0.05651 }, -- jump height x spin
		{ 0.1106, -0.1602, 0.03518, 0.06775 }, -- carving
		{ -0.0164, 0.03797, -0.00778, -0.01114 }, -- carving squared
		{ 0.1085, -0.02342, -0.0115, 0.03002 }, -- barrel pay
		{ 0.1098, -0.009514, 0.05802, -0.006837 }, -- lean angle
		{ -0.1147, -0.1493, 0.07959, 0.1177 }, -- speed from height
		{ -0.06137, 0.06588, -0.07381, -0.08997 }, -- cutback boost
		{ -0.03288, 0.01553, -0.02968, 0.01548 }, -- carve drive
		{ 0.1214, 0.01333, -0.0699, 0.07736 }, -- drag on the flat
		{ 0.09974, 0.08939, -0.1119, 0.171 }, -- paddling
		{ 0.3026, -0.1736, -0.1635, 0.2936 }, -- pocket push
		{ 0.04868, 0.01991, -0.02037, -0.06457 }, -- drag
		{ -0.06146, -0.0429, 0.03036, -0.01864 }, -- drag off the wave
		{ 0.04719, 0.02455, -0.02989, -0.01256 }, -- carves up the face
		{ 0.03924, 0.1478, -0.01841, -0.117 }, -- pumping
		{ -0.5887, -0.1341, 0.07504, 0.1709 }, -- speed from the slope
		{ -0.003682, 0.0007177, -0.002582, 0.0006803 }, -- popping up
		{ 0.09522, -0.005437, -0.02934, -0.0239 }, -- turning while paddling
	}
	local SPOT = { 5.623, 1.197, 0.2575, -0.4474, 0.9651, 0.2236 }
	-- what a spot's numbers don't show: how its sea floor makes the waves break
	local FLOOR = { [1] = 1.54, [2] = 1.01, [3] = 0.77, [4] = 1.32, [5] = 0.70, [6] = 1.09, [10] = 0.77, [11] = 1.08, [13] = 0.99, [14] = 1.25, [15] = 0.72, [16] = 0.76, [17] = 1.02, [18] = 1.04, [19] = 0.88, [20] = 1.15, [21] = 1.14, [22] = 0.82, [23] = 1.09, [24] = 1.16, [25] = 0.84, [26] = 0.91, [27] = 1.42, [28] = 1.01, [29] = 0.94, [30] = 1.46, [31] = 1.15, [32] = 0.60, [33] = 0.96, [34] = 1.21, [35] = 1.15, [36] = 1.12, [37] = 1.19, [38] = 1.14, [39] = 1.28, [40] = 0.90, [41] = 0.79, [42] = 0.65, [43] = 0.70, [44] = 1.34, [45] = 0.73, [46] = 1.06, [48] = 1.11, [49] = 1.59 }
	local PRONE = 0.34                                       -- lying-down boards against the same numbers standing
	local CANT = { "kite", "foil", "prop", "shark", "sup", "kayak", "canoe", "jetski", "raft", "skim", "handplane", "lance", "finless", "saucer", "punter", "windsurf" }
	local function MODEL(s, st)
		local function n(v, d) return type(v) == "number" and v or d or 0 end
		local P = Spots.Params(s.id)
		local u = { 1, math.log((n(P.BIG_MIN) + n(P.BIG_MAX)) / 2) - 3, math.min(n(P.BARREL_HOLD), 6) / 3, n(P.MONSTER_CHANCE) * 4, math.log(n(P.SCORE_K, 1)), n(P.WIDTH_MAX, 600) / 500 }
		local v = math.log(n(st.SCORE_MULT, 1)) + math.log(FLOOR[s.id] or 1)
		for i = 1, 6 do v += SPOT[i] * u[i] end
		local pop, spin, rate = n(st.AIR_POP), n(st.AIR_SPIN), n(st.CARVE_RATE)
		local fly = pop > 0 and 1 or 0
		local f = { fly, pop, pop * pop, fly * spin, pop * spin, rate, rate * rate, n(st.BARREL_PAY, 1), n(st.MAX_CARVE_ANGLE) / 60, n(st.CARRY_PER_HEIGHT), n(st.CUTBACK_BOOST) / 20, n(st.CARVE_DRIVE) / 10, n(st.FLAT_STAND_DRAG), n(st.PADDLE_THRUST) / 15, n(st.POCKET_STRENGTH) / 10, math.log(math.max(n(st.STAND_DRAG), 0.02)), math.log(math.max(n(st.FLAT_STAND_DRAG), 0.05)), st.CARVE_UP and 1 or 0, math.min(n(st.PUMP_IMPULSE), 25) / 20, n(st.SLOPE_GRAVITY_STAND) / 100, n(st.POPUP_LEAD), n(st.PADDLE_TURN) }
		for k, row in ipairs(BOARD) do for i = 1, 4 do v += f[k] * row[i] * u[i] end end
		return math.exp(v)
	end
	-- today's weather, measured the same way: offshore wind keeps barrels open, a swell lifts small beaches and overdoes big ones.
	-- Glassy, rips, backwash and fog change next to nothing.
	local function WEATHER(kind, id)
		if kind == "OFFSHORE" then return 1.04 end
		if kind ~= "SWELL" and kind ~= "SUPERSWELL" then return 1 end
		local P = Spots.Params(id)
		return math.clamp(math.exp(0.864 - 0.286 * math.log((P.BIG_MIN + P.BIG_MAX) / 2)), 0.9, 1.35)
	end
	GS.rideLog = ""                                          -- "spot:board:points:seconds;...", kept with the settings
	local Conditions, Recorder = E.mod("Conditions"), E.mod("ReplayRecorder")
	local logText, rode = nil, {}
	local function rides()
		if GS.rideLog ~= logText then
			logText = GS.rideLog
			table.clear(rode)
			for id, b, pts, secs in logText:gmatch("(%d+):([%w_]+):([%d%.]+):([%d%.]+)") do
				rode[id .. ":" .. b] = { id = tonumber(id), b = b, pts = tonumber(pts), secs = tonumber(secs) }
			end
		end
		return rode
	end
	local function today(id)
		local ok, k = pcall(function() return Conditions.Now(id) end)
		k = ok and k or nil
		return k and WEATHER(k, id) or 1, k
	end
	local stats, statsAt = {}, 0                             -- board -> spot -> points a minute
	local function expect(id, b)                             -- from the numbers alone, points a minute on a day without weather
		if os.clock() - statsAt > 900 then statsAt = os.clock() table.clear(stats) end
		local of = stats[b]
		if not of then of = {} stats[b] = of end
		if of[id] then return of[id] end
		local ok, v = pcall(MODEL, Spots.Get(id), Boards.Stats(b))
		if ok and Boards.Defs[b].prone then v *= PRONE end
		of[id] = ok and v == v and v or 0
		return of[id]
	end
	-- your own rides count for more the longer you have ridden that pair; how you do compared to the numbers counts everywhere
	local scale, scaleOf = 1, nil
	local function worth(id, b)
		local all = rides()
		if scaleOf ~= logText then
			scaleOf = logText
			local a, e = 600, 600
			for _, r in pairs(all) do
				local x = Boards.Defs[r.b] and expect(r.id, r.b) or 0
				if x > 0 then a += r.pts / x * 60 e += r.secs end
			end
			scale = a / e
		end
		local guess, r = expect(id, b) * scale, all[id .. ":" .. b]
		if r then guess = (guess * 10 + r.pts) / (10 + r.secs / 60) end
		return guess * today(id)
	end
	local function rideable(b)
		local d = Boards.Defs[b]
		if not d then return false end
		for _, k in ipairs(CANT) do if d[k] then return false end end
		local ok, yes = pcall(mine, b)
		return ok and yes
	end
	local refused = {}
	local function boardFor(id)
		local best, most = nil, 0
		for _, b in ipairs(Boards.Order) do
			if os.clock() > (refused[b] or 0) and rideable(b) then
				local v = worth(id, b)
				if v > most then best, most = b, v end
			end
		end
		return best, most
	end
	local function spotFor()
		local best, most, with = nil, 0, nil
		for _, s in ipairs(Spots.List) do
			if s.name and not s.hidden and not s.slope and not s.lavaSurf and s.waves then
				local b, v = boardFor(s.id)
				if b and v > most then best, most, with = s.id, v, b end
			end
		end
		return best, most, with
	end
	-- every finished ride: its points, and the time since the one before (paddling out and waiting count too)
	if Recorder and type(Recorder.rideEnd) == "function" then
		local last
		local function rideDone(score)
			local id, b, now = E.spot(), E.attr("BoardType"), os.clock()
			local l = last
			last = { id = id, b = b, at = now, farm = GS.farm }
			if not (l and id and b and GS.farm and l.farm and l.id == id and l.b == b and tonumber(score)) or E.barrelsOnly then return end
			local secs = now - l.at
			if secs < 2 or secs > 150 then return end
			local all, key = rides(), id .. ":" .. b
			local r = all[key] or { id = id, b = b, pts = 0, secs = 0 }
			all[key] = r
			r.pts, r.secs = r.pts + score / today(id), r.secs + secs
			if r.secs > 3600 then r.pts, r.secs = r.pts * 3600 / r.secs, 3600 end      -- about the last hour
			local out = {}
			for k, v in pairs(all) do out[#out + 1] = ("%s:%.0f:%.0f"):format(k, v.pts, v.secs) end
			table.sort(out)
			logText = table.concat(out, ";")
			GS.rideLog = logText
			GF.markDirty()
		end
		local old = Recorder.rideEnd
		local new = (newcclosure or function(f) return f end)(function(score, ...)
			if E.alive() then
				local ok, err = pcall(rideDone, score)
				if not ok and not E.rideErr then E.rideErr = true; elog("ride figures: " .. tostring(err)) end
			end
			return old(score, ...)
		end)
		Recorder.rideEnd = new
		root:add(function() if Recorder.rideEnd == new then Recorder.rideEnd = old end end)
	end
	GF.forgetRides = function() GS.rideLog = "" GF.markDirty() end
	GF.equipBest = function(id)
		id = type(id) == "number" and id or E.spot() or 1
		for _ = 1, 3 do                                      -- the next one down if the game won't hand one out
			local b = boardFor(id)
			if not b then return false end
			if equip(b, true) ~= false then return end
			refused[b] = os.clock() + 600
		end
		return false
	end
	GF.toBest = function()
		if not (Spots and Boards) then return false end
		local id = spotFor()
		if not id then return false end
		GF.equipBest(id)
		if E.spot() == id then return end
		return E.goTo(id)
	end
	local lineAt, line = -99, "-"
	GF.bestLine = function()
		if os.clock() - lineAt > 10 and Spots and Boards then
			lineAt = os.clock()
			local ok, text = pcall(function()
				local id, most, b = spotFor()
				local _, k = today(id)
				return ("%s with the %s, about %d points a minute%s"):format(Spots.Get(id).name, Boards.Defs[b].name, most, k and " (" .. k:lower() .. " today)" or "")
			end)
			line = ok and text or "-"
		end
		return line .. (GF.staying() and ". Staying where you went; switch Auto Surf off and on to go there" or "")
	end

	-- contests: whoever has the best single ride at that beach before time runs out wins. Being there and riding is all it takes.
	GS.contests, GS.mega, GS.battles, GS.megaMinutes = true, true, false, 30
	GS.megaWeek, GS.megaSpent = 0, 0
	local Mega = E.mod("MegaContest")
	local function at(name) return tonumber(E.surf:GetAttribute(name)) or 0 end
	local function surfable(id) local s = id > 0 and Spots.Get(id) return s and s.id == id and not s.slope and not s.lavaSurf end
	local function contest(here)
		local now = Workspace:GetServerTimeNow()
		local function on(kind, id, ends)
			local left = ends - now
			if surfable(id) and left > (here == id and 0 or 45) then return { kind = kind, id = id, left = left } end
		end
		local c = GS.contests and on("contest", at("ContestSpot"), at("ContestEnds"))
		if c then return c end
		if GS.mega and E.surf:GetAttribute("MegaState") == "live" then
			local week = at("MegaWeek")
			if GS.megaWeek ~= week then GS.megaWeek, GS.megaSpent = week, 0 end
			c = GS.megaSpent < GS.megaMinutes * 60 and on("mega contest", at("MegaSpot"), at("MegaEnd"))
			if c then
				-- some weeks only barrels count there
				local ok, kinds = pcall(function() return Mega.kindsOf(week) end)
				c.barrels = ok and type(kinds) == "table" and type(kinds.count) == "table" and not kinds.count.air
				return c
			end
		end
		return GS.battles and at("HeatId") ~= 0 and on("battle", at("HeatSpot"), at("HeatEnds")) or nil
	end
	GF.contestLine = function()
		if not (Spots and E.surf) then return "-" end
		local here = E.spot()
		local c = contest(here)
		if c then return ("%s at %s, %s left"):format(c.kind, Spots.Get(c.id).name, E.clock(c.left)) .. (c.id == here and "" or ", not there yet") end
		return "none right now"
	end

	-- where to be, looked at every second while Auto Surf is on: a contest first, then the spot that pays most
	GS.bestSpot = true
	local since, checked, tried, waiting, back, stay, was, ready, skip = 0, -9999, -99, nil, nil, false, nil, nil, 0
	GF.stayHere = function() stay = true end
	GF.staying = function() return stay and GS.farm and GS.bestSpot or false end
	E.job(1, function()
		if not (GS.farm and Spots and Boards) then since, checked, back, stay, was, ready, skip, E.barrelsOnly = os.clock(), -9999, nil, false, nil, nil, 0, false return end
		local now = os.clock()
		if now - since < 3 or E.busy() then return end
		local here = E.spot()
		if not here then return end
		local c = contest(here)
		-- you went somewhere yourself: it stays with you, and leaves out the contest you walked away from
		if was and here ~= was and E.sentTo ~= here then
			if c and c.id == here then back = back or was    -- to the contest: fine, it goes on from there
			else
				stay, back = true, nil
				if c and c.id == was then skip = now + c.left end
			end
		end
		was = here
		if c and c.id ~= here and now < skip then c = nil end
		E.barrelsOnly = c ~= nil and c.id == here and c.barrels == true
		if c and c.kind == "mega contest" and c.id == here then GS.megaSpent += 1 if GS.megaSpent % 30 == 0 then GF.markDirty() end end
		-- never in the middle of a ride (they are over within a minute)
		if E.riding() and E.live.mode == "Stand" then
			waiting = waiting or now
			if now - waiting < 60 then return end
		end
		waiting = nil
		if now - tried < 15 then return end
		if c then
			if c.id ~= here then
				tried = now
				back = back or here
				ready = c.id
				if GS.bestSpot then GF.equipBest(c.id) end
				notify("Contest", ("Off to the %s at %s."):format(c.kind, Spots.Get(c.id).name))
				E.goTo(c.id)
			elseif GS.bestSpot and ready ~= here then
				ready = here
				GF.equipBest(here)
			end
			return
		end
		ready = nil
		if back then
			local home = back
			back, tried = nil, now
			if not GS.bestSpot or stay then
				if home ~= here then E.goTo(home) end
				return
			end
			checked = -9999
		end
		if not GS.bestSpot or stay or now - checked < 300 then return end
		-- a change has to be worth the way
		local first = checked < 0
		checked = now
		local id, most, b = spotFor()
		if not id then return end
		local with = E.attr("BoardType")
		local have = Boards.Defs[with] and rideable(with) and worth(here, with) or 0
		if (id ~= here or b ~= with) and most > have * (first and 1.01 or 1.05) then
			tried = now
			GF.toBest()
		end
	end)
	GF.respawn = function() E.fire("SurfRemote", "Respawn") end
	GF.spotLine = function() local _, s = E.spot() return s and s.name or "-" end
	GF.nextBoardLine = function()
		local ok, line = pcall(function()
			local b = Levels.NextBoard(E.attr("XP", 0))
			return b and ("%s at level %d"):format(b.name or b.id, b.level) or "You have them all"
		end)
		return ok and line or "-"
	end
end

------------------------------------------------------------------------------------------------ rewards
do
	GS.autoDaily, GS.autoPass, GS.autoSpin, GS.autoFreeWave, GS.autoFreeHurricane = true, true, true, true, false
	local Quests, Pass, Config = E.mod("Quests"), E.mod("SeasonPass"), E.mod("Config")
	GF.claimDaily = function()
		if not E.attr("LoginCan") then return false end
		E.ask("DailyLoginClaim")
	end
	GF.claimPass = function()
		local p = E.json("Pass")
		if not (p and Pass and Pass.claimCount(p) > 0) then return false end
		E.fire("PassRemote", "ClaimAll")
	end
	GF.spin = function()
		if E.attr("WrapSpins", 0) <= 0 then return false end
		E.ask("WrapSpin")
	end
	local function atSea() local id, s = E.spot() return id ~= nil and not s.slope end
	GF.freeWave = function()
		if not atSea() then return false end
		if E.attr("FreeWave", 0) > 0 then E.fire("ShopRemote", "FreeGiantWave") return end
		local at = E.attr("PlayWaveAt")
		if type(at) == "number" and at > 0 and at <= Workspace:GetServerTimeNow() and E.attr("PlayWaveLeft", 0) > 0 then E.fire("ShopRemote", "PlayGiantWave") return end
		return false
	end
	GF.freeHurricane = function()
		if not atSea() or E.attr("FreeHurricane", 0) <= 0 then return false end
		E.fire("ShopRemote", "FreeHurricane")
	end
	-- asked for once; if the game didn't react (what it says is still the same), again only after ten minutes
	local asked = {}
	local function once(fn, state)
		local a = asked[fn]
		if a and a.state == state and os.clock() - a.at < 600 then return end
		if fn() ~= false then asked[fn] = { state = state, at = os.clock() } end
	end
	E.job(20, function() if GS.autoDaily and E.attr("LoginCan") then once(GF.claimDaily, E.attr("LoginSlot")) end end)
	E.job(20, function() if GS.autoPass then once(GF.claimPass, E.attr("Pass")) end end)
	E.job(15, function() if GS.autoSpin and not E.riding() then once(GF.spin, E.attr("WrapSpins", 0)) end end)
	-- a free wave is only worth it while something rides it
	E.job(30, function() if GS.autoFreeWave and GS.farm and E.riding() then once(GF.freeWave, E.attr("FreeWave", 0) .. "/" .. E.attr("PlayWaveLeft", 0)) end end)
	E.job(60, function() if GS.autoFreeHurricane and GS.farm and E.riding() then once(GF.freeHurricane, E.attr("FreeHurricane", 0)) end end)

	GF.dailyLine = function() return (E.attr("LoginCan") and "ready" or "taken for today") .. (", day %d in a row"):format(E.attr("LoginStreak", 0)) end
	GF.passLine = function()
		local ok, line = pcall(function()
			local p = E.json("Pass")
			local n = Pass.claimCount(p)
			return ("Tier %d, %s"):format(Pass.tierOf(p.x), n > 0 and n .. " to collect" or "all collected")
		end)
		return ok and line or "-"
	end
	GF.spinLine = function() return tostring(E.attr("WrapSpins", 0)) end
	GF.freeLine = function() return ("%d giant waves, %d hurricanes"):format(E.attr("FreeWave", 0), E.attr("FreeHurricane", 0)) end
	local function quests()
		local d = E.json("DailyQuests")
		return Quests and d and type(d.q) == "table" and d.q or {}
	end
	GF.questLines = function()
		local out = {}
		for _, q in ipairs(quests()) do
			local ok, line = pcall(function()
				local def = Quests.ById[q.id]
				local done = q.done == true or q.done == 1
				return (done and "Done: " or "") .. tostring(Quests.Text(def, q)) .. (done and "" or ("  (%s)"):format(tostring(Quests.ProgressText(def, q.p or 0, Quests.Target(def, q)))))
			end)
			if ok then out[#out + 1] = line end
		end
		return #out > 0 and table.concat(out, "\n") or "No quests yet."
	end
	GF.questSpot = function()
		for _, q in ipairs(quests()) do
			if not (q.done == true or q.done == 1) then
				local ok, id = pcall(function() return Quests.Spot(Quests.ById[q.id], q) end)
				if ok and type(id) == "number" and id ~= E.spot() then GF.stayHere() return E.goTo(id) end
			end
		end
		notify("Quests", "None of your open quests needs another spot.")
		return false
	end
end

------------------------------------------------------------------------------------------------ session figures
do
	local Levels = E.mod("Levels")
	local s
	GF.resetSession = function() s = { at = os.clock(), xp = 0, rides = 0, airs = 0, falls = 0 } if E.chain then E.chain.best, E.chain.tricks = 0, 0 end end
	GF.resetSession()
	GF.comboLine = function() return E.chain.best > 0 and ("x%d, %d tricks"):format(E.chain.best, E.chain.tricks) or "none yet" end
	local last = { xp = E.attr("XP", 0), airs = E.attr("SurfAirs", 0), falls = E.attr("SurfWipeouts", 0), stop = E.attr("SurfLastEnd", "") }
	local function more(key, now) if type(now) == "number" then if now > last[key] then s[key] += now - last[key] end last[key] = now end end
	E.job(1, function()
		more("xp", E.attr("XP", 0)) more("airs", E.attr("SurfAirs", 0)) more("falls", E.attr("SurfWipeouts", 0))
		local e = E.attr("SurfLastEnd", "")
		if e ~= last.stop then last.stop = e; s.rides += 1 end
	end)
	GF.xpLine = function() return ("%s (%s an hour)"):format(E.short(s.xp), E.short(s.xp / math.max((os.clock() - s.at) / 3600, 1 / 60))) end
	GF.rideLine = function() return ("%d, %d airs, %d falls"):format(s.rides, s.airs, s.falls) end
	GF.lastedLine = function() return E.clock(os.clock() - s.at) end
	GF.moneyLine = function() return E.short(E.attr("XP", 0)) .. " XP" end
	GF.lifeLine = function()
		local ok, line = pcall(function()
			local lv, into, need = Levels.Of(E.attr("XP", 0))
			if type(into) == "number" and type(need) == "number" and need > 0 then return ("%d, %d%% to the next"):format(lv, math.clamp(into / need, 0, 1) * 100) end
			return tostring(lv)
		end)
		return ok and line or "-"
	end
	GF.doingLine = function() return GS.slopes and E.slopeText ~= "off" and E.slopeText ~= "not at a snow or sand spot" and E.slopeText or E.surfText end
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
	local bind = "kanagawa_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Kanagawa listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	local bindName = "kanagawa_cam_" .. randomName()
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
	GS.autoSave, GS.antiAfk, GS.autoRejoin = true, true, true
	-- Roblox kicks after 20 minutes without input; a fake click counts as input.
	local VirtualUser = ref(game:GetService("VirtualUser"))
	root:add(LocalPlayer.Idled:Connect(function()
		if GS.antiAfk then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end
	end))
	-- after a rejoin Kanagawa loads again by itself
	local queueTeleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	GF.canReload = queueTeleport ~= nil
	local queued = false
	local function comeBack()
		if not queued and queueTeleport then
			queued = true
			pcall(queueTeleport, [[if game.GameId == 10771388912 then loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))() end]])
		end
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end
	GF.rejoin = function() pcall(GF.saveConfig) comeBack() end
	local rejoining = false
	root:add(game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
		if not GS.autoRejoin or rejoining or not msg or msg == "" then return end
		rejoining = true
		elog("disconnected: " .. tostring(msg))
		task.spawn(function()
			while GS.autoRejoin do
				task.wait(8)
				pcall(comeBack)
				task.wait(20)
			end
			rejoining = false
		end)
	end))

	-- settings: GardenOfEden/kanagawa/config_<your user id>.json in the executor workspace, one for each account, loaded on
	-- start, auto-saved.
	local CONFIG_FILE = CACHE .. "/kanagawa/config_" .. tostring(LocalPlayer.UserId) .. ".json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/kanagawa") then makefolder(CACHE .. "/kanagawa") end
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(out))
	end
	GF.loadConfig = function(silent)
		local from = isfile and readfile and isfile(CONFIG_FILE) and CONFIG_FILE
		if not from then
			if silent then return false end
			error("no saved settings yet")
		end
		local data = HttpService:JSONDecode(readfile(from))
		for k, v in pairs(data.game or {}) do
			if GS[k] ~= nil and type(GS[k]) == type(v) then GS[k] = v end
		end
		local keys = data.keys or {}
		if keys.menu and Enum.KeyCode[keys.menu] then E.setMenuKey(Enum.KeyCode[keys.menu]) end
		if keys.esp and Enum.KeyCode[keys.esp] then E.setToggleKey(Enum.KeyCode[keys.esp]) end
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
-- rows that only store a value
local function Flag(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, GS[key], function(v) GS[key] = v end, key)
end
local function Num(card, order, first, def, key)
	return SliderRow(card, order, first, def, GS[key], function(v) GS[key] = v end, key)
end
local function Pick(card, order, first, label, options, key, width)
	return DropRow(card, order, first, label, options, GS[key], function(v) GS[key] = v end, width, key)
end

-- Surf: riding waves by itself, or helping you ride
local function buildSurf(cols)
	local a = Card(cols[1], "Auto Surf", 1)
	TOGGLES.farm = Flag(a, 1, true, "Surf by Itself", "Walks to the water, picks the best wave, rides it and paddles back out", "farm")
	StatusRow(a, 2, false, "Doing", 0.3, GF.surfLine)
	StatusRow(a, 3, false, "Next Waves", 1, GF.waveLine)
	Flag(a, 7, false, "Travel Back Out", "At Cortes Bank and Teahupo'o: after a ride it travels back outside instead of paddling", "tripBack")
	Flag(a, 6, false, "Go Where It Pays Most", "Every spot counts: its waves, today's weather and your own rides there, with the board of yours that suits it", "bestSpot")
	StatusRow(a, 8, false, "Best Right Now", 5, GF.bestLine)
	ButtonRow(a, 9, { { "Forget My Rides", "rotate-ccw", false, GF.forgetRides } })

	local c = Card(cols[2], "Contests", 0)
	StatusRow(c, 1, true, "Contest", 1, GF.contestLine)
	Flag(c, 2, false, "Enter Contests", "Travels there when one starts, rides for the best score and comes back after", "contests")
	Flag(c, 3, false, "Mega Contest", "Does the same on contest day, for as long as you set below", "mega")
	Num(c, 4, false, { "Time at the Mega Contest (min)", 5, 240, GS.megaMinutes, "", 0 }, "megaMinutes")
	Flag(c, 5, false, "Battles Too", "The short ones that run all the time at one beach. It stays there, mostly away from the best waves", "battles")
	Num(a, 4, false, { "Smallest Wave (studs high)", 0, 20, GS.minWave, "", 0 }, "minWave")
	Flag(a, 5, false, "Let Me Steer", "Pauses while you hold W, A, S or D. It still keeps your balance", "yieldKeys")

	local t = Card(cols[1], "Tricks", 2)
	Flag(t, 0, true, "Best Combos", "Lands the next trick before the chain runs out. From the sixth on everything pays double", "combos")
	Flag(t, 1, false, "Airs", "Jumps with half and full turns, and only what it can land", "airs")
	Num(t, 2, false, { "Time Between Airs Without Combos (s)", 1.1, 10, GS.airEvery, "", 1 }, "airEvery")
	Flag(t, 3, false, "Barrels", "Stays inside the barrel when there is one", "barrels")
	Flag(t, 4, false, "Cutbacks", "Swings back towards the breaking part when there's room", "cutbacks")

	local h = Card(cols[2], "Help While You Steer", 1)
	Flag(h, 1, true, "Never Lose Balance", "You lean, it stops you from falling over", "balance")
	Flag(h, 2, false, "Clean Landings", "Finishes your turn in the air when you let go of A and D", "cleanLand")
	Flag(h, 4, false, "Get My Board Back", "Hands you a new board right after a fall, so you don't have to swim for it", "getBoard")
	Flag(h, 3, false, "Auto Dive", "Ducks under waves on the way out", "autoDive")

	local s = Card(cols[2], "This Session", 2)
	StatusRow(s, 1, true, "XP", 1, GF.xpLine)
	StatusRow(s, 2, false, "Rides", 1, GF.rideLine)
	StatusRow(s, 7, false, "Best Combo", 0.5, GF.comboLine)
	StatusRow(s, 3, false, "Level", 1, GF.lifeLine)
	StatusRow(s, 4, false, "Next Board", 2, GF.nextBoardLine)
	StatusRow(s, 5, false, "Running For", 1, GF.lastedLine)
	ButtonRow(s, 8, { { "Start Over", "rotate-ccw", false, GF.resetSession } })
end

-- Slopes: snow and sand
local function buildSlopes(cols)
	local a = Card(cols[1], "Auto Slope", 1)
	Flag(a, 1, true, "Ride by Itself", "Steers down snow and sand, round rocks and trees", "slopes")
	Flag(a, 2, false, "Again and Again", "Walks off the deck for the next run by itself", "slopeAgain")
	StatusRow(a, 3, false, "Doing", 0.3, GF.slopeLine)
	SubLabel(a, 4, "Let Me Steer under Surf works here too.")

	local o = Card(cols[2], "Open Now", 1)
	StatusRow(o, 1, true, "Slope", 1, GF.slopeOpenLine)
	ButtonRow(o, 2, { { "Go There", "play", true, GF.travelSlope } })
	SubLabel(o, 3, "On the lava at Kilauea you ride waves, not a slope. There it keeps your balance while you steer.")
end

-- Travel: spots and boards
local function buildTravel(cols)
	local s = Card(cols[1], "Spots", 1)
	StatusRow(s, 1, true, "You're At", 1, GF.spotLine)
	Pick(s, 2, false, "Go To", GF.SPOTS, "spotName", 220)
	ButtonRow(s, 3, { { "Travel", "play", true, GF.travel }, { "Respawn", "rotate-ccw", false, GF.respawn } })
	ButtonRow(s, 4, { { "Go Where It Pays Most", "gauge", false, GF.toBest } })

	local b = Card(cols[2], "Boards", 1)
	StatusRow(b, 1, true, "Riding", 1, GF.boardLine)
	Pick(b, 2, false, "Board", GF.BOARDS, "boardName", 220)
	ButtonRow(b, 3, { { "Use It", "check", true, GF.equip }, { "Use the Best", "gauge", false, GF.equipBest } })
	SubLabel(b, 4, "The best is worked out for the spot you're at, from each board's own numbers and your rides. After you pick one yourself it keeps that one until Auto Surf goes on again.")
end

-- Rewards: what the game gives for free
local function buildRewards(cols)
	local d = Card(cols[1], "Collect by Itself", 1)
	Flag(d, 1, true, "Daily Reward", "As soon as it's ready", "autoDaily")
	Flag(d, 2, false, "Season Pass", "Every tier you've reached", "autoPass")
	Flag(d, 3, false, "Wrap Spins", "Uses the spins you have", "autoSpin")
	StatusRow(d, 4, false, "Daily", 2, GF.dailyLine)
	StatusRow(d, 5, false, "Pass", 2, GF.passLine)
	StatusRow(d, 6, false, "Spins Left", 2, GF.spinLine)
	ButtonRow(d, 7, { { "Daily", "check", true, GF.claimDaily }, { "Pass", "check", false, GF.claimPass }, { "Spin", "rotate-ccw", false, GF.spin } })

	local w = Card(cols[2], "Free Waves", 1)
	Flag(w, 1, true, "Giant Waves", "Calls the free ones you have while Auto Surf rides", "autoFreeWave")
	Flag(w, 2, false, "Hurricanes", "The same with free hurricanes", "autoFreeHurricane")
	StatusRow(w, 3, false, "You Have", 2, GF.freeLine)
	ButtonRow(w, 4, { { "Giant Wave", "play", true, GF.freeWave }, { "Hurricane", "play", false, GF.freeHurricane } })
	SubLabel(w, 5, "Only free ones. It never buys anything.")

	local q = Card(cols[2], "Daily Quests", 2)
	TextBlock(q, 1, 2, GF.questLines)
	ButtonRow(q, 2, { { "Go to a Quest's Spot", "play", true, GF.questSpot } })
end

-- Display: light, field of view, zoom
local function buildView(cols)
	local l = Card(cols[1], "Light", 1)
	Flag(l, 1, true, "Fullbright", "Bright everywhere, no shadows", "fullbright")
	Flag(l, 2, false, "No Fog", "Clear air", "noFog")
	Flag(l, 3, false, "Lock Time of Day", "Keep the clock at the time below", "timeOn")
	Num(l, 4, false, { "Clock Time (0 - 24h)", 0, 24, GS.time, "", 1 }, "time")

	local fv = Card(cols[2], "Field of View", 1)
	Flag(fv, 1, true, "Set Field of View", "Keep the camera at the angle below", "fovOn")
	Num(fv, 2, false, { "Field of View (degrees)", 40, 120, GS.fov, "", 0 }, "fov")

	local zm = Card(cols[2], "Zoom", 2)
	Flag(zm, 1, true, "Zoom", "Hold the zoom key to zoom in", "zoom")
	Num(zm, 2, false, { "Zoom Amount (x)", 1.5, 8, GS.zoomAmount, "", 1 }, "zoomAmount")
	KeyRow(zm, 3, false, "Zoom Key", "Hold to zoom", function() return Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock end,
		function(k) GS.zoomKey = k.Name end)
end

-- Misc: keys, session and settings
local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "Surf Key", "Turns Surf by Itself on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local af = Card(cols[1], "Away From Keyboard", 2)
	Flag(af, 1, true, "Anti-AFK", "Stops the 20 minute idle kick", "antiAfk")
	Flag(af, 2, false, "Auto Rejoin", GF.canReload and "Comes back when you're disconnected, and loads Kanagawa again" or "Comes back when you're disconnected", "autoRejoin")

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Kanagawa stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end, "hideHud")
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end, "fpsCapOn")
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end, "fpsCap")
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)
	ButtonRow(se, 5, { { "Rejoin", "rotate-ccw", false, GF.rejoin, true } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "surf", icon = "activity", name = "Surf", desc = "Rides waves by itself, or helps while you do.", build = buildSurf },
	{ id = "slopes", icon = "gauge", name = "Slopes", desc = "Snow and sand, down the middle and back to the top.", build = buildSlopes },
	{ id = "travel", icon = "search", name = "Travel", desc = "Every spot, and the boards you own.", build = buildTravel },
	{ id = "rewards", icon = "check", name = "Rewards", desc = "Daily reward, season pass, spins, free waves and quests.", build = buildRewards },
	{ id = "view", icon = "monitor", name = "Display", desc = "Light, field of view and zoom.", build = buildView },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, idle kick, HUD, frame rate and saved settings.", build = buildMisc },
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
	if GF.moneyLine then more[1] = { block(3, "XP", 1)[1], GF.moneyLine } end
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
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Kanagawa is running"
		local d = short(doing, 52)
		if now[2].Text ~= d then now[2].Text = d end
		for _, m in pairs(more) do local v = short(tostring(m[2]() or "-"), 44) if m[1].Text ~= v then m[1].Text = v end end
		if GF.doingLine then
			local l = short(doing, 46) .. (GF.moneyLine and "    " .. short(tostring(GF.moneyLine() or "-"), 26) or "")
			if line.Text ~= l then
				line.Text = l
				css(dot, 0.4, { BackgroundColor3 = doing ~= "off" and C.ink or C.g1 })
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
