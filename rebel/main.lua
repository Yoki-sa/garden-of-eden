--!optimize 2
-- Garden of Eden / Rebel (Balanced Craftwars Overhaul, GameId 3339078226, island 8811271345)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Rebel's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/rebel/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/rebel/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/rebel") then makefolder(CACHE .. "/rebel") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Rebel started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "rebel/assets/painting.jpg",
	painting_dim = "rebel/assets/painting-dim.jpg",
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
-- the game's name for the home screen
local GAME_TITLE = "Balanced Craftwars Overhaul"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Rebel] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Rebel makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__rebel_unload", "__rebel_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__rebel_unload = unload
	root:add(function() if GENV.__rebel_unload == unload then GENV.__rebel_unload = nil end end)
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
	local AR = 1.8853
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
	local brand = new("TextButton", { Text = "Rebel.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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
	local b = new("TextButton", { Text = "Rebel is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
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
-- Rebel: Balanced Craftwars Overhaul (GameId 3339078226), built from a dump of it (tools/dumper.lua) and its wiki.
-- What the game does that matters here:
--  * The inventory window is run by the server: it hears the clicks on its own buttons. So equipping and crafting happen by
--    pressing those buttons, page by page, and what's owned is read from realstats (item numbers; the names come from the window).
--  * Weapons aim along the mouse and do their own hitting. Rebel turns the camera so the mouse lies on the target, then uses the
--    weapon the way you would. No damage is made up and nothing of the game is hooked.
--  * Bosses come with biomes, biomes come by chance, and most good things need parts from several of them. The planner below knows
--    where everything comes from and works out the order.
local ContextActionService = ref(game:GetService("ContextActionService"))
local Lighting = ref(game:GetService("Lighting"))
local TeleportService = ref(game:GetService("TeleportService"))
local CollectionService = ref(game:GetService("CollectionService"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.F4,
	MenuAction = "rebel_menu_" .. randomName(), ActionName = "rebel_auto_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state
local MAIN = 8811271345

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
		notify("Autopilot", GS.farm and "on" or "off")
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

------------------------------------------------------------------------------------------------ what's in the game
-- Items, recipes, drops, bosses and biomes, put together from the game's official Fandom wiki (bcwo-roblox.fandom.com, CC BY-SA)
-- and checked against a dump of the game. Left out: everything you can't get any more, event items and secrets.
-- k = kind (w weapon, a accessory, b armour, h helmet, m material, o ore, p pickaxe, t portal), c = class, d = damage per second,
-- r = { cash, item, amount, ... }, s = { { foe, chance, amount } ... }, b = bonuses, tn = how strong a pickaxe it takes, hm = Hardmode
local DATA = {
	items = {
		["@AuroraGlacier"] = {k="t",r={500,"Corroded Energy Core",1,"Ice Essence",3,"Cobalt",5,"Viridis",5}},
		["@BlueSea"] = {k="t",r={500,"Corroded Energy Core",1,"Water Essence",5,"Nature Essence",5,"Viridis",5}},
		["@Caverns"] = {k="t",r={100}},
		["@CreusArena"] = {k="t",r={5000,"Starfarer's Experience",1,"Star Fragment",12,"Aurium",6,"Gold",16,"Oureclasium",4}},
		["@EyeOfTheStorm"] = {k="t",r={500,"Corroded Energy Core",1,"Thunder Essence",5,"Wind Essence",5,"Viridis",5}},
		["@KhrysosTemple"] = {k="t",r={2000,"Synodic Energy Core",1,"Holy Core",1,"Unholy Core",1,"Gold",20}},
		["@OmensOfWar"] = {k="t",r={1000,"Corroded Energy Core",1,"Fotia",1,"Cheimonas",1,"Okeanos",1,"Fysi",1,"Vronti",1,"Anemos",1,"Fos",1,"Skia",1}},
		["@RingOfFire"] = {k="t",r={500,"Corroded Energy Core",1,"Flame Essence",3,"Oureclasium",5,"Viridis",5}},
		["A.R.E.S. Energy Fragments"] = {k="m",hm=1,s={{"A.R.E.S.",1,5}}},
		["A.R.E.S. Missile Pod"] = {k="w",c="Ra",d=1000,rt=1,hm=1,s={{"A.R.E.S.",.33333,1}}},
		["A.R.E.S. Plasma Cannon"] = {k="w",c="Ra",d=6000,rt=1,hm=1,s={{"A.R.E.S.",.33333,1}}},
		["Abode of the Damned"] = {k="w",c="Me",d=16000,ab="zx",rt=.5,hm=1,s={{"Belial, Envoy of Hell",.02,1},{"@shop",40000,.2}}},
		["Abyssal Bulwark"] = {k="s",hm=1,r={9000,"Almighty Orb of Darkness",1,"Titanstone Shield",1,"Forbidden Crystal",5}},
		["Acorn Necklace"] = {k="a",c="Ga",b={gambler=2},r={100,"Nature Essence",1,"String",1}},
		["Adamantine"] = {k="o",tn=4,s={{"@ore","Caverns",.002},{"@ore","Beneath",.05}}},
		["Adamantine Armour"] = {k="b",b={hp=300,speed=7},r={1500,"Adamantine",3,"Mithril Armour",1}},
		["Adamantine Blade"] = {k="w",c="Me",d=712,rt=.4,r={1500,"Adamantine",3}},
		["Adamantine Bow"] = {k="w",c="Ra",d=212,rt=.4,r={1500,"Adamantine",3,"Tungsten Bow",1}},
		["Adamantine Devastator"] = {k="w",c="Ra",d=475,rt=.8,r={1500,"Mithril Devastator",1,"Adamantine",3}},
		["Adamantine Gauntlets"] = {k="w",c="Me",d=960,rt=.25,r={1500,"Adamantine",3,"Mithril Gauntlets",1}},
		["Adamantine Helmet"] = {k="h",b={hp=80},r={1500,"Adamantine",2,"Mithril Helmet",1}},
		["Adamantine Minigun"] = {k="w",c="Ra",d=580,rt=.05,r={1500,"Adamantine",3,"Mithril Minigun",1}},
		["Aim Assist Scouter"] = {k="a",c="Ra",b={ranger=7,crit=10},hm=1,r={5000,"Unknown Schematics",1,"The Target",1,"Eagle's Eye",1,"Rifle Scope",1,"Devorator's Eye",1,"Unknown Blueprint",1}},
		["All Void"] = {k="w",c="Me",d=37163,ab="zx",rt=.4,hm=1,r={9500,"Clarent",1,"Pitch Black Orb",1,"Null Fabric",1,"Null Reactor",1,"Forbidden Crystal",5}},
		["Almighty Orb of Darkness"] = {k="m",hm=1,r={1000,"Pitch Black Orb",1,"Essence of the Void",1,"Evil Essence",1,"Corrupted Essence",1,"Void Orb",3,"Forbidden Crystal",2}},
		["Almighty Orb of Light"] = {k="m",hm=1,r={1000,"Blinding Light Orb",1,"Heavenly Essence",1,"Essence of Divinity",1,"Blessed Essence",1,"Angelic Orb",3,"Moonstone",2}},
		["Anemos"] = {k="m",s={{"Eye of the Storm",1,1}}},
		["Angelic Armour"] = {k="b",b={hp=800,speed=10,jump=15},hm=1,r={7500,"Holy Armour",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Angelic Cannon"] = {k="w",c="Ra",d=4000,rt=3,hm=1,r={7500,"Holy Blaster",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Angelic Cross"] = {k="w",c="Su",d=10400,hm=1,s={{"Angel",.01,1},{"@shop",22500,.2}}},
		["Angelic Greatbow"] = {k="w",c="Ra",d=16000,ch=2,rt=.25,hm=1,r={7500,"Holy Bow",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Angelic Helmet"] = {k="h",b={hp=130,speed=10,jump=5},hm=1,r={7500,"Holy Helmet",1,"Heavenly Essence",1,"Angelic Orb",2,"Essence of Divinity",1,"Holy Core",2,"Purite",2,"Gemstone of Purity",2}},
		["Angelic Katars"] = {k="w",c="Me",d=31800,ab="zxc",rt=.25,hm=1,r={7500,"Holy Katars",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Angelic Orb"] = {k="m",hm=1,s={{"Angel",.025,1},{"Fat Heavenly Spirit",.025,1},{"Heavenly Spirit",.025,1},{"Uriel",.5,1}}},
		["Angelic Scythe"] = {k="w",c="Me",d=8270,ab="zx",rt=.5,hm=1,r={7500,"Holy Scythe",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Angelic Sword"] = {k="w",c="Me",d=19667,ab="zxc",rt=.5,hm=1,r={7500,"Holy Sword",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Apollo Theory"] = {k="w",c="Ma",d=230,ab="zc",rt=1,hm=1,s={{"@shop",175000,.2}}},
		["Aqua Sprite"] = {k="w",c="Su",d=240,s={{"Ocean Devorator",.2,1}}},
		["Arbitration"] = {k="w",c="Su",d=638,ab="zx",rt=5,hm=1,s={{"Alrasid, Archbishop of the Equinox",.002,1},{"@shop",275000,.0002}}},
		["Arcane Cloak"] = {k="a",c="Ma",b={mage=6},hm=1,r={4000,"Mana Scarf",1,"Stardust",5,"Pure Orb",2,"Holy Orb",2,"Gemstone of Purity",1,"Purite",1,"Elemental Essence",1}},
		["Arcane Reactor"] = {k="a",c="Ma",b={mage=5,cast=7,effect=10},hm=1,r={4000,"Corroded Energy Reactor",1,"Stardust",5,"Pure Orb",2,"Holy Orb",2,"Gemstone of Purity",1,"Purite",1,"Elemental Essence",1}},
		["Archmage Cloak"] = {k="a",c="Ma",b={mage=3,cast=3},s={{"Archmage",.33333,1}}},
		["Armageddon"] = {k="w",c="Ra",d=1440,rt=.3,hm=1,r={2000,"Titanstone",3,"Adamantine Devastator",1,"Atlas Core",1}},
		["Armour Capsule"] = {k="m",r={2,"Metal Plate",5}},
		["Artemis' Blessing"] = {k="a",c="Ra",b={ranger=15,crit=10},hm=1,s={{"Gilgamesh",.2,1}}},
		["Artifact of Creation"] = {k="a",c="Su",b={summoner=15,shp=15,scount=3},hm=1,s={{"Gilgamesh",.2,1}}},
		["Astral Armour"] = {k="b",b={hp=475,speed=5},hm=1,r={2600,"Titanstone Armour",1,"Astral Silver",12,"Star Fragment",24,"Mithril",5,"Stardust",5,"Elemental Essence",3}},
		["Astral Blade"] = {k="w",c="Me",d=6885,ab="x",rt=.4,hm=1,r={2600,"Titanstone Blade",1,"Astral Silver",5,"Mithril",3,"Stardust",5,"Elemental Essence",3}},
		["Astral Greatbow"] = {k="w",c="Ra",d=407,ab="x",rt=.5,hm=1,r={2600,"Gaia",1,"Astral Silver",5,"Mithril",3,"Stardust",5,"Elemental Essence",3}},
		["Astral Helmet"] = {k="h",b={hp=90,speed=3},hm=1,r={2600,"Atlas Mask",1,"Astral Silver",12,"Star Fragment",8,"Mithril",3,"Stardust",5,"Elemental Essence",3}},
		["Astral Powder"] = {k="w",c="Su",d=200,hm=1,r={2600,"Titanstone Spellbook",1,"Astral Silver",5,"Mithril",3,"Stardust",5,"Elemental Essence",3}},
		["Astral Silver"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.016667}}},
		["Atlas Core"] = {k="m",hm=1,s={{"Atlas",1,1}}},
		["Atlas Mask"] = {k="h",b={hp=100,speed=2},hm=1,r={2000,"Titanstone",2,"Atlas Core",1,"Adamantine Helmet",1},s={{"Atlas",.05,1}}},
		["Atrocitus' Rage"] = {k="e",hm=1,s={{"Atrocitus, the Corrupted",.2,1}}},
		["Aurium"] = {k="o",tn=4,g="Aurium Ore",hm=1,s={{"@ore","Beneath",.014286}}},
		["Aurium Absorber"] = {k="e",hm=1,s={{"Creus",.25,1},{"Exalted Creus",.2,1}}},
		["Aurium Armour"] = {k="b",b={hp=550,speed=8,jump=8},hm=1,r={3900,"Astral Armour",1,"Solar Singularity",1,"Aurium",16,"Gold",26,"Oureclasium",10}},
		["Aurium Blade"] = {k="w",c="Me",d=2132,ab="x",rt=.5,hm=1,r={3900,"Gold",14,"Oureclasium",6,"Aurium",6,"Solar Singularity",2,"Astral Blade",1}},
		["Aurium Greatbow"] = {k="w",c="Ra",d=1093,ab="x",rt=1,hm=1,r={3900,"Solar Singularity",1,"Aurium",8,"Gold",18,"Oureclasium",4}},
		["Aurium Helmet"] = {k="h",b={hp=100,speed=6,jump=10},hm=1,r={3900,"Astral Helmet",1,"Solar Singularity",1,"Aurium",12,"Gold",16,"Oureclasium",8}},
		["Aurium Splash"] = {k="w",c="Me",d=733,rt=3,hm=1,r={3900,"Solar Singularity",1,"Aurium",15,"Gold",30,"Oureclasium",20}},
		["Aurora Blast"] = {k="w",c="Ma",d=480,rt=.25,s={{"Aurora Twins",.2,1}}},
		["Aurora Ring"] = {k="a",c="Ma",b={mage=5,cast=5,effect=5},s={{"Aurora Twins",.2,1}}},
		["Aurora Spellbook"] = {k="w",c="Ma",d=50,rt=.5,s={{"Aurora Twins",.2,1}}},
		["Avarice's Curse"] = {k="a",c="Ga",b={cash=50,proj=2},hm=1,s={{"Avatar of Avarice",.5,1},{"Alghar, the Avatar of Avarice",.5,1}}},
		["Basic Hood"] = {k="h",r={10,"Silk",2,"String",2}},
		["Basilisk Eye"] = {k="w",d=0,hm=1,s={{"Basilisk",.5,1}}},
		["Basilisk Scale"] = {k="m",hm=1,s={{"Basilisk",1,5}}},
		["Basilisk Scale Scarf"] = {k="a",c="Me",b={melee=5,hp=150,speed=5},hm=1,r={2600,"Basilisk Scale",3,"Silk",6}},
		["Battery"] = {k="m",r={0,"Iron",1,"Crystal",1},s={{"Abandoned Scavenger",.5,5},{"Scavenger",.02,5}}},
		["Blessed Essence"] = {k="m",hm=1,s={{"Katharos the Pure",1,1}}},
		["Blinding Light Orb"] = {k="m",hm=1,s={{"Benedictus, the Avatar of Luminosity",1,1}}},
		["Blizzard Shard"] = {k="a",c="Ma",b={mage=4},s={{"Glacies",.33333,1}}},
		["Blizzard Striker"] = {k="w",c="Me",d=364,ab="x",rt=.6,s={{"Glacies",.5,1}}},
		["Blob of Flesh"] = {k="w",c="Su",d=2000,hm=1,r={5000,"Ripper Glyph",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Bone"] = {k="m",s={{"Skeleton",.33333,1}}},
		["Bone Blade"] = {k="w",c="Me",d=600,rt=.5,r={500,"Bone",5,"Ectoplasm",2,"Viridis Sword",1}},
		["Bone Launcher"] = {k="w",c="Ra",d=200,rt=.25,r={500,"Bone",12,"Ectoplasm",2}},
		["Bone Scythe"] = {k="w",c="Me",d=546,rt=.33,r={500,"Bone",12,"Ectoplasm",2}},
		["Broken Reality Shard of Consumption"] = {k="m",hm=1,s={{"Gilgamesh",1,1}}},
		["Broken Ring of Light"] = {k="e",s={{"Archmage",.33333,1}}},
		["Burning Heart"] = {k="a",c="Me",b={melee=3,swing=3},s={{"Burning Embrace",.33333,1}}},
		["Carpcalibur"] = {k="w",c="Me",d=422,ab="zx",rt=.5,s={{"@shop",17500,.2}}},
		["Cat's Eye Gem"] = {k="a",c="Ga",b={gambler=15},hm=1,r={10,"Maneki Neko",1,"Moonstone",3,"Forbidden Crystal",3}},
		["Chaos Buster"] = {k="w",c="Ma",d=2000,rt=3,hm=1,s={{"@shop",17500,.2}}},
		["Cheimonas"] = {k="m",s={{"Aurora Twins",1,1}}},
		["Chemical Thrower"] = {k="w",c="Ra",d=3200,rt=.25,hm=1,s={{"Basilisk",.33333,1}}},
		["Clarent"] = {k="w",c="Me",d=920,ab="x",rt=.4,r={1750,"Adamantine",3,"Fallen Excalibur",1,"Shadow Spellbook",1}},
		["Cobalt"] = {k="o",tn=2,g="Cobalt Ore",s={{"@ore","Caverns",.02}}},
		["Cobalt Armour"] = {k="b",b={hp=60,speed=5},r={350,"Cobalt",2,"Armour Capsule",1}},
		["Cobalt Gauntlets"] = {k="w",c="Me",d=600,rt=.25,r={300,"Cobalt",3,"Iron Gauntlets",1}},
		["Cobalt Minigun"] = {k="w",c="Ra",d=257,rt=.07,r={300,"Cobalt",4}},
		["Cobalt Pickaxe"] = {k="p",p=3,rt=1,r={300,"Cobalt",3}},
		["Cobalt Shotgun"] = {k="w",c="Ra",d=208,rt=.75,r={300,"Shotgun",1,"Cobalt",4}},
		["Cobalt Sword"] = {k="w",c="Me",d=195,rt=1,r={300,"Cobalt",3,"Sword",1}},
		["Coin Gun"] = {k="w",c="Ga",d=5000,rt=.1,hm=1,s={{"Aristocrat (Standard)",.004,1},{"Aristocrat (Torment)",.004,1},{"Aurelia, the Gilded Trickster",.004,1},{"Gilded Griffin",.004,1},{"Giga Wealth",.004,1},{"Golden Fox",.004,1},{"Griffin (Standard)",.004,1},{"Griffin (Torment)",.004,1},{"Tax Collector (Standard)",.004,1},{"Temple Guard (Standard)",.004,1},{"Temple Guard (Torment)",.004,1},{"Tax Collector (Torment)",.004,1},{"Treasure Elemental (Standard)",.004,1},{"Treasure Storm",.004,1},{"Treasure Golem",.004,1},{"Treasure Elemental (Torment)",.004,1},{"Treasure Elemental Piece",.004,1}}},
		["Conjuror's Fist"] = {k="w",c="Ma",d=625,rt=.8,r={2000,"Titanstone",3,"Meteor Staff",1}},
		["Consumer Cannon"] = {k="w",c="Ra",d=3000,rt=.1,hm=1,s={{"Gilgamesh",.2,1}}},
		["Consumer Fangs"] = {k="a",c="Me",b={melee=15,swing=15},hm=1,s={{"Gilgamesh",.2,1}}},
		["Consumer Staff"] = {k="w",c="Ma",d=23100,ab="x",rt=.5,hm=1,s={{"Gilgamesh",.2,1}}},
		["Cooling Cell"] = {k="m",r={500,"Lead",2,"Titanium",1,"Ice Essence",4}},
		["Corroded Energy Core"] = {k="m",s={{"Unknown Machine",1,1}}},
		["Corroded Energy Reactor"] = {k="a",c="Ma",b={cast=4,effect=-4},s={{"Unknown Machine",.33333,1}}},
		["Corrupt Armour"] = {k="b",b={hp=500,speed=8,jump=8},hm=1,r={3000,"Titanstone Armour",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1,"Armour Capsule",1}},
		["Corrupt Blaster"] = {k="w",c="Ra",d=1791,rt=.067,hm=1,r={3000,"Titanstone",3,"Atlas Core",1,"Uzi",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Corrupt Bow"] = {k="w",c="Ra",d=7200,ch=2,rt=.25,hm=1,r={3000,"Gaia",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Corrupt Katars"] = {k="w",c="Me",d=2400,ab="x",rt=.25,hm=1,r={3000,"Titanstone Gauntlets",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Corrupt Orb"] = {k="m",hm=1,s={{"Corrupt Warrior",.028571,1},{"Corrupt Ranger",.028571,1},{"The Ripper",1,1}}},
		["Corrupt Scythe"] = {k="w",c="Me",d=1308,ab="x",rt=.5,hm=1,r={3000,"Titanstone Scythe",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Corrupt Sword"] = {k="w",c="Me",d=3023,ab="x",rt=.33,hm=1,r={3000,"Titanstone Blade",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Corrupted Essence"] = {k="m",hm=1,s={{"Atrocitus, the Corrupted",1,1}}},
		["Corrupted Hood"] = {k="h",b={hp=110,speed=6,jump=10},hm=1,r={3000,"Basic Hood",1,"Atlas Mask",1,"Gemstone of Hatred",2,"Corrupt Orb",2,"Essence of Hatred",1,"Corrupted Essence",1}},
		["Crab Staff"] = {k="w",c="Su",d=250,hm=1,s={{"Azure Crab",.1,1}}},
		["Crazy Slots"] = {k="w",c="Ga",d=1375,hm=1,s={{"Alghar, the Avatar of Avarice",.01,1},{"Avatar of Avarice",.002,1}}},
		["Crescendo"] = {k="w",c="Me",d=520,ab="x",rt=.5,r={500,"Oureclasium Blade",1,"Firebrand",1,"Flame Essence",3,"Shadow Fragment",1}},
		["Crystal"] = {k="o",tn=1,s={{"@ore","Caverns",.028571}}},
		["Cultist's Cloak"] = {k="a",c="Ma",b={mage=7,crit=8,effect=10},hm=1,r={8500,"Arcane Cloak",1,"Arcane Reactor",1,"Synodic Energy Core",3,"Synodic Alloy",15,"Moonstone",2}},
		["Cursed Soul"] = {k="a",c="Su",b={summoner=4,shp=-50},r={250,"Spirit Core",1,"Ectoplasm",5,"Shadow Fragment",1}},
		["Cyclone"] = {k="w",c="Ra",d=102,ab="x",rt=.5,r={1750,"Sky Bow",1,"Tempest Staff",1,"Wind Essence",3,"Shadow Fragment",1,"Glimmer Fragment",1}},
		["D20"] = {k="e",c="Ga",hm=1,r={5000,"Regular Dice",3,"Golden Dice",1,"Lucky Coin",1,"Avarice's Curse",1,"Gold",15}},
		["Darkflame Spellbook"] = {k="w",c="Ma",d=900,rt=.2,hm=1,r={3000,"Elemental Fury",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Devastator"] = {k="w",c="Ra",d=300,rt=1,r={500,"RPG",1,"Metal Plate",5,"Gold",5,"Crystal",4,"Corroded Energy Core",1}},
		["Devorator's Eye"] = {k="a",c="Ra",b={ranger=3},s={{"Ocean Devorator",.33333,1}}},
		["Diamond"] = {k="o",tn=1,s={{"@ore","Caverns",.05}}},
		["Diamond Armour"] = {k="b",b={hp=40,speed=5},r={250,"Diamond",2,"Armour Capsule",1}},
		["Diamond Gauntlets"] = {k="w",c="Me",d=480,rt=.25,r={200,"Diamond",3,"Iron Gauntlets",1}},
		["Diamond Minigun"] = {k="w",c="Ra",d=229,rt=.07,r={200,"Diamond",4}},
		["Diamond Pickaxe"] = {k="p",p=2,rt=1.25,r={200,"Diamond",3}},
		["Diamond Sword"] = {k="w",c="Me",d=225,rt=.8,r={200,"Diamond",3,"Sword",1}},
		["Divine Gemstone of Conflict"] = {k="m",hm=1,s={{"Alrasid, Archbishop of the Equinox",1,1}}},
		["Duelist's Badge"] = {k="a",c="Me",b={melee=10,swing=10},hm=1,r={5000,"Praetor's Cape",1,"Parry Manual",1}},
		["Duranite"] = {k="o",tn=4,g="Duranite Ore",hm=1,s={{"@ore","Beneath",.014286}}},
		["Duranite Armour"] = {k="b",b={hp=550,speed=8,jump=8},hm=1,r={3900,"Irradium Armour",1,"Titanium",15,"Duranite",10,"A.R.E.S. Energy Fragments",8,"Cooling Cell",5,"Energy Power Cell",5}},
		["Duranite Gatling Gun"] = {k="w",c="Ra",d=4000,rt=.05,hm=1,r={3900,"Irradium Minigun",1,"Titanium",8,"Duranite",6,"Energy Power Cell",3,"Cooling Cell",3}},
		["Duranite Helmet"] = {k="h",b={hp=100,speed=6,jump=10},hm=1,r={3900,"Irradium Helmet",1,"A.R.E.S. Energy Fragments",6,"Titanium",10,"Duranite",6,"Energy Power Cell",5,"Cooling Cell",5}},
		["Duranite Photon Saber"] = {k="w",c="Me",d=4127,ab="x",rt=.267,hm=1,r={3900,"Irradium Photon Saber",1,"Duranite",6,"Titanium",8,"Energy Power Cell",3,"Cooling Cell",3}},
		["Duranite Railgun"] = {k="w",c="Ra",d=7000,rt=.5,hm=1,r={3900,"Titanium",8,"Duranite",6,"Energy Power Cell",3,"Cooling Cell",3,"Irradium Railgun",1}},
		["Duranite Turret MK2"] = {k="w",c="Su",d=10,hm=1,s={{"A.R.E.S.",.33333,1}}},
		["Eagle's Eye"] = {k="a",c="Ra",b={ranger=6,crit=5},hm=1,s={{"Gilded Griffin",.022222,1},{"Griffin (Standard)",.022222,1},{"Griffin (Torment)",.022222,1}}},
		["Ectoplasm"] = {k="m",s={{"Gary the Ghost",.02,5},{"Trapped Soul",.05,1}}},
		["Eldritch Armour"] = {k="b",b={hp=1200,speed=15,jump=20},hm=1,r={10000,"Void Armour",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Eldritch Greatbow"] = {k="w",c="Ra",d=22400,ch=2,rt=.25,hm=1,r={10000,"Void Greatbow",1,"Cyclone",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Eldritch Hood"] = {k="h",b={hp=220,speed=15,jump=10},hm=1,r={10000,"Void Hood",1,"Almighty Orb of Darkness",1,"Hellite",3,"Forbidden Crystal",1}},
		["Eldritch Rifle"] = {k="w",c="Ra",d=15000,ab="c",rt=.5,hm=1,r={10000,"Void Greatbow",1,"Void Cannon",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Eldritch Slicer"] = {k="w",c="Me",d=14732,ab="zc",rt=.5,hm=1,r={10000,"Void Sword",1,"Void Scythe",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Eldritch Tentacles"] = {k="w",c="Su",d=6000,hm=1,r={10000,"Blob of Flesh",1,"Almighty Orb of Darkness",2,"Void Watcher's Relic",1,"Hellite",6,"Forbidden Crystal",3}},
		["Electro Blast"] = {k="w",c="Ma",d=75,rt=4,r={500,"Thunder Essence",3,"Viridis",2}},
		["Elemental Essence"] = {k="m",r={250,"Shadow Fragment",1,"Glimmer Fragment",1,"Thunder Essence",1,"Nature Essence",1,"Flame Essence",1,"Water Essence",1,"Wind Essence",1,"Ice Essence",1}},
		["Elemental Fury"] = {k="w",c="Ma",d=250,rt=.2,hm=1,r={2000,"Titanstone",3,"Atlas Core",1,"Frost Fury",1,"Fire Staff",1,"Electro Blast",1,"Ocean Spellbook",1,"Nature's Staff",1,"Sky Burst",1,"Elemental Essence",5}},
		["Empty Bottle"] = {k="m",r={10,"Crystal",1}},
		["Empty Herb Bag"] = {k="m",r={1,"Nature Essence",1}},
		["Energy Power Cell"] = {k="m",hm=1,r={500,"Lead",4,"Titanium",2,"Uranium",3,"Plutonium",1,"Irradium",2,"Irradiated Essence",2}},
		["Engineer's Inspiration"] = {k="a",c="Su",b={summoner=5},hm=1,s={{"A.R.E.S.",.33333,1},{"@shop",8000,.2}}},
		["Engulfing Abyss"] = {k="w",c="Ma",d=400,rt=5,hm=1,r={10000,"Extinction Ray",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Equinox Armour"] = {k="b",b={hp=1800,speed=20,jump=30,regen=50},hm=1,r={15000,"Seraph Armour",1,"Eldritch Armour",1,"Synodic Armour",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Equinox Ballista"] = {k="w",c="Su",d=0,hm=1,r={100000,"Lava Turret",1,"Almighty Orb of Light",1,"Almighty Orb of Darkness",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Essence of Conflict",5,"Heavenly Essence",6,"Essence of the Void",6,"Shard of the Void",5,"Angelic Orb",15,"Void Orb",15,"Essence of Divinity",7,"Evil Essence",7,"Holy Core",10,"Unholy Core",10,"Blessed Essence",10,"Corrupted Essence",10,"Synodic Alloy",25,"Moonstone",3,"Forbidden Crystal",3,"Atlas Core",1}},
		["Equinox Blade"] = {k="w",c="Me",d=29745,ab="xc",rt=.4,hm=1,r={15000,"Seraph Blade",1,"Eldritch Slicer",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Equinox Cannon"] = {k="w",c="Ra",d=45000,ch=1.6,ab="x",rt=.5,hm=1,r={15000,"Seraphim Greatbow",1,"Eldritch Rifle",1,"Synodic Rifle",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Equinox Crossbow"] = {k="w",c="Ra",d=4000,rt=.4,hm=1,r={15000,"Seraphim Greatbow",1,"Eldritch Greatbow",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Equinox Downfall"] = {k="w",c="Ma",d=57875,ab="x",rt=.1,hm=1,r={15000,"Shining Brilliance",1,"Engulfing Abyss",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Equinox Headgear"] = {k="h",b={hp=400,speed=30,jump=25,regen=50,ranger=8},c="Ra",hm=1,r={15000,"Seraph Helmet",1,"Eldritch Hood",1,"Synodic Helmet",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",1,"Shard of the Void",2,"Essence of the Void",1,"Heavenly Essence",1,"Holy Core",2,"Unholy Core",2,"Essence of Conflict",2,"Synodic Energy Core",1,"Synodic Alloy",5,"Ranger's Insignia",1}},
		["Equinox Helmet"] = {k="h",b={hp=500,speed=26,jump=25,regen=50,melee=5},c="Me",hm=1,r={15000,"Seraph Helmet",1,"Eldritch Hood",1,"Synodic Helmet",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",1,"Shard of the Void",2,"Essence of the Void",1,"Heavenly Essence",1,"Holy Core",2,"Unholy Core",2,"Essence of Conflict",2,"Synodic Energy Core",1,"Synodic Alloy",5,"Warrior's Insignia",1}},
		["Equinox Hood"] = {k="h",b={hp=400,speed=30,jump=25,regen=50,mage=8},c="Ma",hm=1,r={15000,"Seraph Helmet",1,"Eldritch Hood",1,"Synodic Helmet",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",1,"Shard of the Void",2,"Essence of the Void",1,"Heavenly Essence",1,"Holy Core",2,"Unholy Core",2,"Essence of Conflict",2,"Synodic Energy Core",1,"Synodic Alloy",5,"Mage's Insignia",1}},
		["Equinox Mask"] = {k="h",b={hp=400,speed=30,jump=25,regen=50,summoner=8},c="Su",hm=1,r={15000,"Seraph Helmet",1,"Eldritch Hood",1,"Synodic Helmet",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",1,"Shard of the Void",2,"Essence of the Void",1,"Heavenly Essence",1,"Holy Core",2,"Unholy Core",2,"Essence of Conflict",2,"Synodic Energy Core",1,"Synodic Alloy",5,"Summoner's Insignia",1}},
		["Equinox Seal"] = {k="w",c="Su",d=40000,hm=1,r={15000,"Seraphim Ring",1,"Eldritch Tentacles",1,"Synodic Energy Reactor",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",5,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",5,"Synodic Alloy",20}},
		["Equinox Slicer"] = {k="w",c="Me",d=32351,ab="zxc",rt=.4,hm=1,r={15000,"Seraph Blade",1,"Eldritch Slicer",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Essence of Conflict"] = {k="m",hm=1,s={{"Alrasid, Archbishop of the Equinox",1,1},{"Cultist",.02,1},{"Cultist Mage",.02,1},{"Cultist Assassin",.02,1},{"Cultist Rider",.02,1},{"Cultist Musketeer",.02,1},{"Equinox Praetor",.02,1},{"Equinox Construct",.02,1},{"Equinox Guardian",.02,1},{"Cultist Knight",.02,1}}},
		["Essence of Divinity"] = {k="m",hm=1,s={{"Virtue, Disciple of Heaven",1,1}}},
		["Essence of Hatred"] = {k="m",hm=1,s={{"Corrupt Warrior",.02,1},{"Corrupt Ranger",.02,1}}},
		["Essence of Purity"] = {k="m",hm=1,s={{"Pure Warrior",.02,1},{"Pure Ranger",.02,1}}},
		["Essence of the Void"] = {k="m",hm=1,s={{"Beelzebub",1,1}}},
		["Eternal Winter"] = {k="a",c="Ma",b={mage=15,effect=10},hm=1,r={500000,"Fractured Monolith Crystal",1,"Everfrost Amulet",1,"Blinding Light Orb",2,"Moonlight Medallion",1,"Blizzard Shard",1,"Ice Essence",250,"Glimmer Fragment",100}},
		["Everfrost Amulet"] = {k="a",c="Ma",b={mage=10},s={{"Aurora Twins",.01,1},{"Aurora Twins (Torment)",.02,1}}},
		["Evil Essence"] = {k="m",hm=1,s={{"Belial, Envoy of Hell",1,1}}},
		["Excalibur"] = {k="w",c="Me",d=923,ab="x",rt=.4,r={1750,"Glimmer Energy",1,"Fallen Excalibur",1,"Adamantine",3}},
		["Exotic Herb Bag"] = {k="m",hm=1,s={{"Rain",1,1},{"@shop",40000,1}}},
		["Explosive Puppet"] = {k="w",c="Su",d=13,rt=15,r={500,"Training Dummy",1,"Flame Essence",2,"Oureclasium",5,"Glimmer Fragment",1}},
		["Explosive Rounds"] = {k="a",c="Ra",b={ranger=4},r={2000,"Oureclasium Rounds",1,"Titanstone",2,"Flame Essence",3}},
		["Extinction Ray"] = {k="w",c="Ma",d=113,rt=1.5,hm=1,r={7500,"Raging Flames",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Fallen Excalibur"] = {k="w",c="Me",d=264,ab="x",rt=1.5,s={{"The Fallen",.5,1}}},
		["Fallen's Bindings"] = {k="a",c="Ma",b={mage=3,effect=2,speed=-5},s={{"The Fallen",.33333,1}}},
		["Fang of Gilgamesh"] = {k="w",c="Me",d=25103,ab="zxc",rt=.4,hm=1,s={{"Gilgamesh",.013333,1}}},
		["Fighter's Headband"] = {k="a",c="Me",b={melee=2,crit=5},r={10,"Silk",5,"Flame Essence",3}},
		["Fimbulvetr"] = {k="w",c="Ma",d=13,rt=6,r={1750,"Adamantine",3,"Frost Fury",1,"Popsicle",1,"Ice Essence",3,"Glimmer Fragment",2}},
		["Fire Crown"] = {k="h",b={hp=25,speed=6},s={{"Magma Lord",.5,1}}},
		["Fire Staff"] = {k="w",c="Ma",d=100,rt=.3,s={{"Burning Embrace",.5,1}}},
		["Fire's Grace"] = {k="w",c="Me",d=500,rt=.5,hm=1,s={{"@shop",50000,.2}}},
		["Firebrand"] = {k="w",c="Me",d=321,rt=.7,s={{"Burning Embrace",.5,1}}},
		["Five Leaf Clover"] = {k="a",b={luck=7},s={{"Nympha",.001287,1}}},
		["Flame Essence"] = {k="m",s={{"Flare Slime",.04,1},{"Flare Spirit",.05,1}}},
		["Flamethrower"] = {k="w",c="Ra",d=80,rt=.1,r={750,"Oureclasium",4,"Flame Essence",3}},
		["Flaming Halberd"] = {k="w",c="Me",d=336,ab="x",rt=.75,s={{"Magma Lord",.5,1}}},
		["Flammo"] = {k="w",c="Me",d=1101,ab="x",rt=.33,r={2000,"Infernal Edge",1,"Titanstone",2}},
		["Flare Sprite"] = {k="w",c="Su",d=240,s={{"Burning Embrace",.2,1}}},
		["Flower Saber"] = {k="w",c="Me",d=396,rt=.53,r={100,"Nature Essence",3,"Cobalt Sword",1}},
		["Foolish Determination"] = {k="a",b={hp=750,all=-50,crit=-100},hm=1,s={{"@shop",22500,.2}}},
		["Forbidden Crystal"] = {k="o",tn=5,hm=1,s={{"Cultist",.0125,1},{"Cultist Mage",.0125,1},{"Cultist Assassin",.0125,1},{"Cultist Knight",.0125,1},{"Cultist Musketeer",.0125,1},{"@ore","Beneath",.004},{"Cultist Rider",.0125,1}}},
		["Fos"] = {k="m",s={{"Aurora Twins",1,1}}},
		["Fotia"] = {k="m",s={{"Hydra",1,1}}},
		["Foxflame Scroll"] = {k="w",c="Ma",d=1000,rt=.25,hm=1,s={{"Rain",.2,1},{"@shop",1000,.2}}},
		["Fractured Monolith Crystal"] = {k="m",hm=1,s={{"Aurora Twins (Torment)",1,1}}},
		["Fragment of Knowledge"] = {k="a",c="Ma",b={mage=15,cast=10,effect=15},hm=1,s={{"Gilgamesh",.2,1}}},
		["Frigid Sickle"] = {k="w",c="Me",d=338,ab="x",rt=.6,s={{"The White Death",.5,1}}},
		["Frost Fury"] = {k="w",c="Ma",d=80,rt=.25,s={{"Glacies",.33333,1}}},
		["Frost Sprite"] = {k="w",c="Su",d=240,s={{"The White Death",.2,1}}},
		["Frostbringer"] = {k="w",c="Me",d=758,rt=.33,hm=1,s={{"@shop",1000,.2}}},
		["Fulgur"] = {k="w",c="Ma",d=2,rt=2,s={{"Eye of the Storm",.33333,1}}},
		["Fysi"] = {k="m",s={{"Leviathan",1,1}}},
		["Gaia"] = {k="w",c="Ra",d=120,rt=.5,hm=1,r={2000,"Titanstone",3,"Atlas Core",1,"Tsunami",1,"Nature's Staff",1}},
		["Galactic Rotary Cannon"] = {k="w",c="Ra",d=3750,rt=.2,hm=1,s={{"Zoog Mothership",.33333,1}}},
		["Gale Sprite"] = {k="w",c="Su",d=240,s={{"Nympha",.2,1}}},
		["Gambler's Insignia"] = {k="a",c="Ga",b={gambler=5},hm=1,s={{"Atlas",.2,1}}},
		["Gemstone of Hatred"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.016667}}},
		["Gemstone of Purity"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.016667}}},
		["Geolocator"] = {k="e",s={{"Abandoned Scavenger",.2,1},{"Scavenger",.02,1}}},
		["Ghost Elixir"] = {k="e",s={{"Gary the Ghost",1,1}}},
		["Glacier Greatsword"] = {k="w",c="Me",d=900,ab="x",rt=.5,s={{"Aurora Twins",.2,1}}},
		["Glass Spirit"] = {k="a",b={melee=50,ranger=50,mage=50,gambler=50,vul=300},hm=1,s={{"@shop",22500,.2}}},
		["Glimmer Energy"] = {k="w",c="Ma",d=74,rt=.35,s={{"Archmage",.5,1}}},
		["Glimmer Fragment"] = {k="m",s={{"Archmage",1,1},{"The Paladin",1,1}}},
		["Glimmer Striker"] = {k="w",c="Me",d=2000,rt=.25,hm=1,s={{"@shop",1000,.2}}},
		["Glyph of Life"] = {k="a",c="Su",hm=1,r={3500,"Nature's Garland",1,"Spirit Core",1,"Titanstone",5,"Pure Orb",2,"Holy Orb",2,"Gemstone of Purity",1,"Purite",1,"Nature Essence",5}},
		["Gold"] = {k="o",tn=1,g="Gold Ore",s={{"@ore","Caverns",.066667}}},
		["Gold Armour"] = {k="b",b={hp=20,speed=5},r={150,"Gold",2,"Armour Capsule",1}},
		["Gold Gauntlets"] = {k="w",c="Me",d=384,rt=.25,r={100,"Gold",3,"Iron Gauntlets",1}},
		["Gold Katana"] = {k="w",c="Me",d=188,rt=.8,r={100,"Gold",3,"Katana",1}},
		["Gold Minigun"] = {k="w",c="Ra",d=171,rt=.07,r={100,"Gold",4}},
		["Gold Pickaxe"] = {k="p",p=1,rt=1.25,r={50,"Gold",3}},
		["Gold Revolver"] = {k="w",c="Ra",d=133,rt=.75,r={100,"Gold",3}},
		["Gold Sword"] = {k="w",c="Me",d=206,rt=.8,r={100,"Gold",3,"Sword",1}},
		["Golden Dice"] = {k="e",c="Ga",hm=1,s={{"Aurelia, the Gilded Trickster",.33333,1},{"Golden Fox",.2,1}}},
		["Golden Scarab"] = {k="a",c="Ga",b={gambler=4,regen=50,proj=1},hm=1,s={{"Aurelia, the Gilded Trickster",.33333,1},{"Golden Fox",.2,1}}},
		["Grindstone"] = {k="a",c="Me",b={melee=2,crit=5},r={10,"Iron",3}},
		["Growthmaker"] = {k="w",c="Me",d=240,rt=.5,hm=1,s={{"@shop",1000,.2}}},
		["Gust Cannon"] = {k="w",c="Ra",d=64,rt=1,r={500,"Wind Essence",3,"Cobalt",3,"Unknown Blueprint",1}},
		["Haste Boots"] = {k="a",b={speed=30},r={750,"Woven Fabric",12,"Viridis",12,"Thunder Essence",24}},
		["Hatrite"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.0125}}},
		["Heaven's Rebel"] = {k="w",c="Ma",d=60,rt=15,hm=1,r={7500,"Virtuous Glory",1,"Heavenly Essence",1,"Angelic Orb",3,"Essence of Divinity",2,"Holy Core",3,"Purite",3,"Gemstone of Purity",3}},
		["Heavenly Essence"] = {k="m",s={{"Uriel",1,1}}},
		["Hellite"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.01}}},
		["Herb Bag"] = {k="m",r={0,"Nature Essence",1,"Empty Herb Bag",1}},
		["Hevenite"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.01}}},
		["Holy Armour"] = {k="b",b={hp=600,speed=8,jump=8},hm=1,r={5000,"Pure Armour",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holy Blaster"] = {k="w",c="Ra",d=3000,rt=.06,hm=1,r={5000,"Pure Blaster",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holy Bow"] = {k="w",c="Ra",d=8000,ch=2,rt=.25,hm=1,r={5000,"Pure Bow",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holy Core"] = {k="m",s={{"Holy Knight",.02,1},{"Holy Archer",.02,1}}},
		["Holy Crystal"] = {k="w",c="Su",d=2880,hm=1,r={5000,"Pure Cross",1,"Purite",6,"Holy Orb",3,"Blessed Essence",2,"Holy Core",2,"Essence of Divinity",1}},
		["Holy Eruption"] = {k="w",c="Me",d=3031,ab="zx",rt=.4,hm=1,s={{"Uriel",.013333,1},{"@shop",75000,.2}}},
		["Holy Helmet"] = {k="h",b={hp=120,speed=11,jump=20},hm=1,r={5000,"Pure Helmet",1,"Essence of Divinity",1,"Blessed Essence",1,"Holy Orb",2,"Holy Core",2,"Purite",3}},
		["Holy Katars"] = {k="w",c="Me",d=6400,ab="zx",rt=.25,hm=1,r={5000,"Pure Katars",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holy Orb"] = {k="m",hm=1,s={{"Holy Knight",.025,1},{"Holy Archer",.025,1}}},
		["Holy Scythe"] = {k="w",c="Me",d=5850,ab="zx",rt=.5,hm=1,r={5000,"Pure Scythe",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holy Sword"] = {k="w",c="Me",d=8500,ab="zx",rt=.5,hm=1,r={5000,"Pure Sword",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Holyflame Spellbook"] = {k="w",c="Ma",d=900,rt=.2,hm=1,r={3000,"Elemental Fury",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Hunter's Gloves"] = {k="a",c="Ra",b={ranger=2,crit=1},r={250,"Woven Fabric",1,"Water Essence",1,"Wind Essence",1}},
		["Hunter's Scarf"] = {k="a",c="Ra",b={ranger=3},r={250,"Silk",5,"Water Essence",2,"Wind Essence",2}},
		["Huntsman Queen Staff"] = {k="w",c="Su",d=0,hm=1,s={{"@shop",2500,.2}}},
		["Hurricane"] = {k="w",c="Me",d=388,ab="x",rt=.5,hm=1,s={{"@shop",1000,.2}}},
		["Hydra Claws"] = {k="a",c="Me",b={swing=15},s={{"Hydra",.2,1}}},
		["Hydra Jr."] = {k="e",s={{"Hydra",.01,1},{"@shop",12500,.2}}},
		["Hydra's Breath"] = {k="w",c="Ra",d=100,rt=.2,s={{"Hydra",.2,1}}},
		["Hydro Cutter"] = {k="w",c="Ra",d=120,rt=.5,r={500,"Water Essence",3,"Cobalt",3,"Unknown Blueprint",1}},
		["Ice Breaker"] = {k="w",c="Me",d=1509,ab="x",rt=.6,r={500,"Ice Essence",2,"Cobalt",3,"Diamond",3,"Cobalt Sword",1}},
		["Ice Essence"] = {k="m",s={{"Frigid Spirit",.04,1},{"Frigid Slime",.04,1}}},
		["Ice Hammer"] = {k="w",c="Me",d=120,rt=1,r={500,"Ice Essence",2,"Cobalt",3}},
		["Illuminating Prism"] = {k="e",hm=1,s={{"Benedictus, the Avatar of Luminosity",.02,1}}},
		["Illuminator's Core"] = {k="m",hm=1,s={{"Illuminator of the World",1,1}}},
		["Infernal Edge"] = {k="w",c="Me",d=770,ab="x",rt=.4,r={1750,"Adamantine",3,"Firebrand",1,"Flame Essence",3,"Glimmer Fragment",2}},
		["Inferno Band"] = {k="a",c="Ma",b={mage=5,effect=5},r={250,"Viridis Ring",1,"Flame Essence",5}},
		["Inglaciator"] = {k="w",c="Ra",d=80,rt=.1,s={{"The White Death",.33333,1}}},
		["Iron"] = {k="o",tn=1,g="Iron Ore",s={{"@ore","Caverns",.2}}},
		["Iron Gauntlets"] = {k="w",c="Me",d=300,rt=.25,r={5,"Metal Plate",2}},
		["Iron Pickaxe"] = {k="p",p=1,rt=1.5,r={5,"Metal Plate",4}},
		["Irradiated Essence"] = {k="m",s={{"Basilisk",1,1},{"Bacteriophage",.05,1},{"Irradiated Sludge",.05,1}}},
		["Irradium"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.016667}}},
		["Irradium Armour"] = {k="b",b={hp=475,speed=5},hm=1,r={2600,"Basilisk Scale",24,"Irradium",12,"Irradiated Essence",5,"Uranium",3,"Silicon Board",3,"Titanstone Armour",1}},
		["Irradium Helmet"] = {k="h",b={hp=90,speed=3},hm=1,r={2600,"Atlas Mask",1,"Irradium",12,"Basilisk Scale",8,"Uranium",3,"Irradiated Essence",5,"Silicon Board",3}},
		["Irradium Minigun"] = {k="w",c="Ra",d=2400,rt=.05,hm=1,r={2600,"Adamantine Minigun",1,"Irradium",5,"Uranium",3,"Irradiated Essence",5,"Silicon Board",3}},
		["Irradium Photon Saber"] = {k="w",c="Me",d=2098,ab="x",rt=.267,hm=1,r={2600,"Titanstone Blade",1,"Irradium",5,"Uranium",3,"Irradiated Essence",5,"Silicon Board",3}},
		["Irradium Railgun"] = {k="w",c="Ra",d=2000,rt=1,hm=1,r={2600,"Irradium",5,"Irradiated Essence",5,"Uranium",3,"Silicon Board",3,"Titanium Rifle",1}},
		["Jade Band"] = {k="a",c="Ga",b={gambler=4,hp=50},s={{"Nympha",.33333,1}}},
		["Katana"] = {k="w",c="Me",d=135,rt=1,r={10,"Metal Plate",4}},
		["Kiln of the Holy Flame"] = {k="w",c="Me",d=14500,ab="x",rt=.25,hm=1,s={{"Virtue, Disciple of Heaven",.02,1},{"@shop",40000,.2}}},
		["Kitsune's Charm"] = {k="a",c="Ma",b={mage=6,cast=5},hm=1,s={{"Rain",.2,1},{"@shop",3000,.2}}},
		["Lanite"] = {k="o",tn=4,g="Lanite Ore",hm=1,s={{"@ore","Beneath",.011111}}},
		["Lanite Bulletstorm"] = {k="w",c="Ra",d=2500,rt=.015,hm=1,r={4200,"Duranite Gatling Gun",1,"Lanite Type-He Plating",3,"Lanite",6,"Titanium",8,"Energy Power Cell",3}},
		["Lanite Dematerializer"] = {k="w",c="Me",d=17775,ab="zxc",rt=.25,hm=1,r={4200,"Duranite Photon Saber",1,"Lanite Type-He Plating",3,"Lanite",6,"Titanium",8,"Energy Power Cell",3}},
		["Lanite Railgun"] = {k="w",c="Ra",d=15152,rt=.33,hm=1,r={4200,"Duranite Railgun",1,"Lanite Type-He Plating",3,"Lanite",6,"Titanium",8,"Energy Power Cell",3}},
		["Lanite Type-He Plating"] = {k="m",s={{"Zoog Mothership",1,3}}},
		["Lantern"] = {k="e",r={10,"Metal Plate",2,"Crystal",1,"Battery",1}},
		["Lava Launcher"] = {k="w",c="Ra",d=20,rt=2,s={{"Magma Lord",.5,1}}},
		["Lava Turret"] = {k="w",c="Su",d=0,r={500,"Lava Launcher",1,"Flame Essence",2,"Unknown Blueprint",1,"Oureclasium",5}},
		["Lead"] = {k="o",tn=0,g="Lead Ore",s={{"@ore","Caverns",.066667}}},
		["Leviathan Cloak"] = {k="a",c="Ra",b={ranger=4},s={{"Leviathan",.16667,1}}},
		["Lightning Blade"] = {k="w",c="Me",d=200,rt=.15,r={500,"Thunder Essence",3,"Cobalt Sword",1}},
		["Lightning Blitzer"] = {k="w",c="Me",d=1000,rt=.1,hm=1,s={{"@shop",1000,.2}}},
		["Lightning Staff"] = {k="w",c="Ma",d=60,rt=5,s={{"Ocean Devorator",.5,1}}},
		["Lucky Coin"] = {k="a",b={cash=100},hm=1,s={{"@shop",50000,.2}}},
		["Lucky Horseshoe"] = {k="a",c="Ga",b={gambler=2,speed=5},r={100,"Viridis",1,"Gold",5}},
		["Lumen"] = {k="w",d=12,rt=2,s={{"Archmage",.5,1}}},
		["Mage's Insignia"] = {k="a",c="Ma",b={mage=5},hm=1,s={{"Atlas",.2,1}}},
		["Magic Quiver"] = {k="a",c="Ra",b={ranger=3,proj=2},hm=1,r={3500,"Regular Quiver",1,"Pure Orb",3,"Holy Orb",3,"Gemstone of Purity",2,"Purite",2}},
		["Mana Scarf"] = {k="a",c="Ma",b={mage=3},r={100,"Silk",5,"Glimmer Fragment",1,"Shadow Fragment",1}},
		["Maneki Neko"] = {k="a",c="Ga",b={gambler=9,luck=1,other=-10},hm=1,s={{"Aurelia, the Gilded Trickster",.33333,1},{"Golden Fox",.2,1}}},
		["Marksman Revolver"] = {k="w",c="Ra",d=8750,rt=.5,hm=1,s={{"@shop",175000,.2}}},
		["Mask of Frost"] = {k="b",s={{"Glacies",.5,1}}},
		["Matrix Accelerator"] = {k="w",c="Me",d=7350,ab="xc",rt=.25,hm=1,s={{"Zoog Mothership",.33333,1}}},
		["Maw of the Void"] = {k="w",c="Su",d=677,ab="zxc",rt=3,hm=1,s={{"Beelzebub",.013333,1}}},
		["Metal Plate"] = {k="m",r={1,"Iron",2}},
		["Meteor Staff"] = {k="w",c="Ma",d=250,rt=.2,r={500,"Fire Staff",1,"Flame Essence",2,"Oureclasium",5}},
		["Miniaturized Teleporter"] = {k="e",hm=1,r={3000,"Mysterious Teleporter",1,"A.R.E.S. Energy Fragments",12,"Lanite",3,"Titanium",3}},
		["Minigun"] = {k="w",c="Ra",d=257,rt=.07,r={200,"Metal Plate",4}},
		["Mining Helmet"] = {k="h",b={hp=20},r={10,"Gold",2,"Crystal",1,"Battery",1}},
		["Miracle Wish Orb"] = {k="a",c="Ga",b={gambler=15,proj=3,luck=5,other=-10},hm=1,s={{"Gilgamesh",.2,1}}},
		["Mithril"] = {k="o",tn=4,s={{"@ore","Caverns",.0033333},{"@ore","Beneath",.066667}}},
		["Mithril Armour"] = {k="b",b={hp=200,speed=7},r={1250,"Mithril",3,"Armour Capsule",1}},
		["Mithril Blade"] = {k="w",c="Me",d=600,rt=.45,r={1250,"Mithril",3}},
		["Mithril Devastator"] = {k="w",c="Ra",d=380,rt=1,r={1250,"Titanium Devastator",1,"Mithril",3}},
		["Mithril Gauntlets"] = {k="w",c="Me",d=840,rt=.25,r={1250,"Mithril",3,"Titanium Gauntlets",1}},
		["Mithril Helmet"] = {k="h",b={hp=70},r={1250,"Mithril",2,"Titanium Helmet",1}},
		["Mithril Minigun"] = {k="w",c="Ra",d=386,rt=.07,r={1250,"Mithril",3,"Tungsten Minigun",1}},
		["Moonlight Medallion"] = {k="a",c="Su",b={shp=5,scount=1},s={{"Gary the Ghost",1,1},{"Nightseer",.022222,1},{"Trapped Soul",.022222,1}}},
		["Moonstone"] = {k="o",tn=5,hm=1,s={{"Cultist",.0125,1},{"Cultist Mage",.0125,1},{"Cultist Assassin",.0125,1},{"Cultist Knight",.0125,1},{"Cultist Musketeer",.0125,1},{"@ore","Beneath",.004},{"Cultist Rider",.0125,1}}},
		["Mysterious Artifact"] = {k="f",hm=1,s={{"Equinox Praetor",1,1}}},
		["Mysterious Teleporter"] = {k="e",r={3000,"Basilisk Scale",3,"Duranite",2,"Titanium",3,"Energy Power Cell",1,"Cooling Cell",1}},
		["Mystic Eyes"] = {k="a",c="Ma",b={mage=6,crit=6},hm=1,r={2600,"Viridis",10,"Stardust",5,"Elemental Essence",2}},
		["Nature Essence"] = {k="m",s={{"Man Eater",.02,1},{"Woodland Hunter",.02,1}}},
		["Nature Sprite"] = {k="w",c="Su",d=480,s={{"Nympha",.2,1}}},
		["Nature's Brew"] = {k="e",r={500,"Nature Essence",3,"Herb Bag",1,"Empty Bottle",1}},
		["Nature's Garland"] = {k="a",c="Su",b={shp=5,scount=1},s={{"Nympha",.33333,1}}},
		["Nature's Harp"] = {k="w",c="Ma",d=0,rt=100,r={500,"Nature Essence",3,"Crystal",3,"Viridis",1}},
		["Nature's Staff"] = {k="w",c="Ma",d=6,rt=10,s={{"Nympha",.5,1}}},
		["Nazar"] = {k="a",c="Ga",b={gambler=5,proj=1},r={700,"Lucky Horseshoe",1,"Red Silk Scarf",1,"Acorn Necklace",1,"Elemental Essence",3,"Titanstone",3}},
		["Necromancer Staff"] = {k="w",c="Su",d=40,r={500,"Bone",5,"Ectoplasm",3,"Skull",1}},
		["Nightseer Scepter"] = {k="w",c="Su",d=160,s={{"Nightseer",.022222,1}}},
		["Nuclear Rounds"] = {k="a",c="Ra",b={ranger=5},hm=1,r={2600,"Unknown Schematics",1,"Explosive Rounds",1,"Oureclasium Rounds",1,"Lead",5,"Uranium",2,"Plutonium",2,"Irradiated Essence",5,"Energy Power Cell",3,"Unknown Blueprint",1}},
		["Null Fabric"] = {k="e",hm=1,s={{"Astaroth, the Monarch of Darkness",.02,1}}},
		["Null Reactor"] = {k="m",hm=1,s={{"@place","Null"}}},
		["Ocean Blade"] = {k="w",c="Me",d=371,ab="x",rt=.6,r={500,"Water Essence",3,"Cobalt",5}},
		["Ocean Spellbook"] = {k="w",c="Ma",d=4,rt=5,s={{"Ocean Devorator",1,1}}},
		["Okeanos"] = {k="m",s={{"Leviathan",1,1}}},
		["Old Construct Gauntlet"] = {k="w",c="Me",d=80,rt=1,s={{"Unknown Machine",.5,1}}},
		["Old Construct Rifle"] = {k="w",c="Ra",d=150,rt=.1,s={{"Unknown Machine",.5,1}}},
		["Orbital Bombardment"] = {k="w",c="Ma",d=10500,rt=5,hm=1,r={4200,"The Fat Man",1,"Lanite Type-He Plating",5,"Lanite",12,"Titanium",8,"Energy Power Cell",5}},
		["Oureclasium"] = {k="o",tn=2,g="Oureclasium Ore",s={{"@ore","Caverns",.013333}}},
		["Oureclasium Blade"] = {k="w",c="Me",d=150,rt=1.5,r={750,"Oureclasium",3,"Viridis Sword",1}},
		["Oureclasium Minigun"] = {k="w",c="Ra",d=343,rt=.07,r={750,"Oureclasium",4}},
		["Oureclasium Rounds"] = {k="a",c="Ra",b={ranger=3},r={250,"Oureclasium",3,"Lead",2,"Wind Essence",1}},
		["Oureclasium Shotgun"] = {k="w",c="Ra",d=37,rt=.75,r={750,"Oureclasium",5}},
		["Paladin's Hammer"] = {k="w",c="Me",d=500,rt=.5,hm=1,s={{"The Paladin",.2,1}}},
		["Parry Manual"] = {k="a",hm=1,s={{"Equinox Praetor",.006667,1},{"@shop",200000,.2}}},
		["Passion For War"] = {k="a",c="Me",b={melee=6,swing=5,hp=25},hm=1,s={{"Belial, Envoy of Hell",.33333,1},{"Virtue, Disciple of Heaven",.33333,1}}},
		["Pickaxe of Balance"] = {k="p",p=5,rt=.4,hm=1,r={2500,"Shadow Fragment",5,"Glimmer Fragment",5,"Iron Pickaxe",1,"Gold Pickaxe",1,"Diamond Pickaxe",1,"Cobalt Pickaxe",1,"Viridis Pickaxe",1,"Pure Orb",1,"Corrupt Orb",1,"Holy Orb",1,"Unholy Orb",1,"Angelic Orb",1,"Void Orb",1}},
		["Pitch Black Orb"] = {k="m",s={{"Astaroth, the Monarch of Darkness",1,1}}},
		["Planet Buster"] = {k="w",c="Ma",d=833,rt=150,hm=1,s={{"Zoog Mothership",.01,1}}},
		["Playing Cards: Bladeworks"] = {k="w",c="Ga",d=1500,rt=.5,hm=1,r={10000,"Playing Cards: Metallurgy",1,"Almighty Orb of Light",1,"Almighty Orb of Darkness",1,"Essence of Conflict",12,"Moonstone",3,"Forbidden Crystal",3}},
		["Playing Cards: Elemental"] = {k="w",c="Ga",d=750,rt=1,hm=1,r={2000,"Atlas Core",1,"Titanstone",6,"Playing Cards: Explosives",1,"Playing Cards: Winter",1,"Playing Cards: Ocean",1,"Playing Cards: Flora",1,"Playing Cards: Storm",1,"Playing Cards: Sky",1,"Elemental Essence",3}},
		["Playing Cards: Enchantment"] = {k="w",c="Ga",d=1867,rt=.75,hm=1,r={3000,"Playing Cards: Elemental",1,"Pure Orb",3,"Corrupt Orb",3,"Stardust",5}},
		["Playing Cards: Erratic"] = {k="w",c="Ga",d=200,rt=.75,hm=1,r={5000,"Playing Cards: Enchantment",1,"Essence of Divinity",1,"Blessed Essence",2,"Pure Orb",3,"Corrupt Orb",3,"Purite",3,"Hatrite",3}},
		["Playing Cards: Explosives"] = {k="w",c="Ga",d=150,rt=1,r={250,"Playing Cards: Regular",1,"Flame Essence",3,"Crystal",2,"Viridis",1}},
		["Playing Cards: Flora"] = {k="w",c="Ga",d=225,rt=1,r={250,"Playing Cards: Regular",1,"Nature Essence",3,"Crystal",2,"Viridis",1}},
		["Playing Cards: Metallurgy"] = {k="w",c="Ga",d=3000,rt=.5,hm=1,r={7500,"Playing Cards: Erratic",1,"Essence of Divinity",1,"Evil Essence",1,"Angelic Orb",3,"Void Orb",3,"Hevenite",3,"Hellite",3,"Synodic Energy Core",1,"Synodic Alloy",30}},
		["Playing Cards: Ocean"] = {k="w",c="Ga",d=250,rt=1,r={250,"Playing Cards: Regular",1,"Water Essence",3,"Crystal",2,"Viridis",1}},
		["Playing Cards: Regular"] = {k="w",c="Ga",d=25,rt=1,r={10,"Gold",4,"Crystal",4,"Viridis",1}},
		["Playing Cards: Royal Flush"] = {k="w",c="Ga",d=35000,rt=1,hm=1,r={15000,"Playing Cards: Bladeworks",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",1,"Shard of the Void",2,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",2,"Unholy Core",2,"Essence of Conflict",2,"Synodic Energy Core",4,"Synodic Alloy",30}},
		["Playing Cards: Sky"] = {k="w",c="Ga",d=75,rt=1,r={250,"Playing Cards: Regular",1,"Wind Essence",3,"Crystal",2,"Viridis",1}},
		["Playing Cards: Storm"] = {k="w",c="Ga",d=75,rt=1,r={250,"Playing Cards: Regular",1,"Thunder Essence",3,"Crystal",2,"Viridis",1}},
		["Playing Cards: Winter"] = {k="w",c="Ga",d=50,rt=1,r={250,"Playing Cards: Regular",1,"Ice Essence",3,"Crystal",2,"Viridis",1}},
		["Plutonium"] = {k="o",tn=4,g="Plutonium Ore",hm=1,s={{"Scavenger",.02,1},{"@ore","Beneath",.011765}}},
		["Pocket Sun"] = {k="w",c="Su",d=1000,hm=1,r={3900,"Astral Powder",1,"Solar Singularity",1,"Aurium",4,"Gold",20,"Oureclasium",8}},
		["Popsicle"] = {k="e",s={{"Frigid Spirit",.033333,1},{"Frigid Slime",.033333,1}}},
		["Portable Boombox"] = {k="e",s={{"Smooth Criminal",.2,1}}},
		["Praetor's Cape"] = {k="a",c="Me",b={melee=6,crit=10},hm=1,s={{"Equinox Praetor",.33333,1}}},
		["Protection Charm"] = {k="a",hm=1,s={{"Rain",.2,1},{"@shop",1000,.2}}},
		["Puppo (Fumo)"] = {k="e",hm=1,s={{"@shop",50000,.2}}},
		["Pure Armour"] = {k="b",b={hp=500,speed=8,jump=8},hm=1,r={3000,"Titanstone Armour",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1,"Armour Capsule",1}},
		["Pure Blaster"] = {k="w",c="Ra",d=1791,rt=.067,hm=1,r={3000,"Titanstone",3,"Atlas Core",1,"Uzi",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Pure Bow"] = {k="w",c="Ra",d=7200,ch=2,rt=.25,hm=1,r={3000,"Gaia",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Pure Cross"] = {k="w",c="Su",d=0,hm=1,r={3000,"Spirit of the Elements",1,"Blessed Essence",1,"Essence of Purity",2,"Pure Orb",3,"Gemstone of Purity",3}},
		["Pure Helmet"] = {k="h",b={hp=110,speed=6,jump=10},hm=1,r={3000,"Atlas Mask",1,"Gemstone of Purity",2,"Pure Orb",2,"Essence of Purity",1,"Blessed Essence",1}},
		["Pure Katars"] = {k="w",c="Me",d=2400,ab="x",rt=.25,hm=1,r={3000,"Titanstone Gauntlets",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Pure Orb"] = {k="m",hm=1,s={{"Pure Warrior",.028571,1},{"Pure Ranger",.028571,1},{"The Paladin",1,1}}},
		["Pure Scythe"] = {k="w",c="Me",d=1308,ab="x",rt=.5,hm=1,r={3000,"Titanstone Scythe",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Pure Sword"] = {k="w",c="Me",d=2250,ab="x",rt=.5,hm=1,r={3000,"Titanstone Blade",1,"Gemstone of Purity",3,"Pure Orb",3,"Essence of Purity",2,"Blessed Essence",1}},
		["Purifying Cross"] = {k="e",hm=1,s={{"Katharos the Pure",.2,1}}},
		["Purite"] = {k="o",tn=4,hm=1,s={{"@ore","Beneath",.0125}}},
		["Quantum Destabilizer"] = {k="w",c="Ra",d=5000,rt=.1,hm=1,s={{"A.R.E.S.",.02,1},{"@shop",40000,.2}}},
		["RPG"] = {k="w",c="Ra",d=120,rt=1.25,r={200,"Metal Plate",4}},
		["Rabbit's Foot"] = {k="a",c="Ga",b={gambler=5,luck=2,jump=7,other=-10},hm=1,s={{"@shop",8000,.2}}},
		["Raging Flames"] = {k="w",c="Ma",d=400,rt=.5,hm=1,r={5000,"Darkflame Spellbook",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Ranger's Insignia"] = {k="a",c="Ra",b={ranger=5},hm=1,s={{"Atlas",.2,1}}},
		["Red Silk Scarf"] = {k="a",c="Ga",b={gambler=4},r={250,"Viridis",1,"Silk",3}},
		["Regular Dice"] = {k="e",c="Ga",r={250,"Corroded Energy Core",1,"Crystal",4,"Viridis",1}},
		["Regular Quiver"] = {k="a",c="Ra",b={proj=1},r={250,"Silk",2,"Woven Fabric",3,"Nature Essence",3}},
		["Reimu (Fumo)"] = {k="e",hm=1,s={{"@shop",50000,.2}}},
		["Rifle Scope"] = {k="a",c="Ra",b={ranger=2,crit=4},r={10,"Iron",3,"Crystal",2}},
		["Ring of Light"] = {k="e",r={750,"Thunder Ring",1,"Broken Ring of Light",1}},
		["Ripper Claws"] = {k="w",c="Me",d=500,rt=.25,hm=1,s={{"The Ripper",.2,1}}},
		["Ripper Glyph"] = {k="w",c="Su",d=1133,hm=1,r={3000,"Spirit of the Elements",1,"Gemstone of Hatred",3,"Corrupt Orb",3,"Essence of Hatred",2,"Corrupted Essence",1}},
		["Rubyhorde Chest"] = {k="w",d=0,rt=5,r={100,"Gold",5}},
		["Sailor's Rest"] = {k="w",c="Ma",d=250,rt=1,s={{"Leviathan",.33333,1}}},
		["Scrap Armour"] = {k="b",b={hp=10,speed=5},r={20,"Metal Plate",2,"Armour Capsule",1}},
		["Scroll of Sevenless"] = {k="w",c="Ma",d=25,rt=1,s={{"Steve",.33333,1}}},
		["Sea's Revenge"] = {k="e",s={{"Ocean Devorator",.5,1}}},
		["Sea's Searing"] = {k="w",c="Ra",d=0,rt=.15,s={{"Leviathan",.02,1},{"@shop",12500,.2}}},
		["Second Wind"] = {k="a",hm=1,s={{"@shop",7500,.2}}},
		["Seraph Aegis"] = {k="s",hm=1,r={9000,"Almighty Orb of Light",1,"Titanstone Shield",1,"Moonstone",5}},
		["Seraph Armour"] = {k="b",b={hp=1200,speed=15,jump=20},hm=1,r={10000,"Angelic Armour",1,"Almighty Orb of Light",2,"Hevenite",6,"Moonstone",3}},
		["Seraph Blade"] = {k="w",c="Me",d=21300,ab="zxc",rt=.5,hm=1,r={10000,"Angelic Sword",1,"Angelic Scythe",1,"Almighty Orb of Light",2,"Hevenite",6,"Moonstone",3}},
		["Seraph Helmet"] = {k="h",b={hp=220,speed=15,jump=10},hm=1,r={10000,"Angelic Helmet",1,"Almighty Orb of Light",1,"Hevenite",3,"Moonstone",1}},
		["Seraphim Greatbow"] = {k="w",c="Ra",d=35200,ch=2,rt=.25,hm=1,r={10000,"Angelic Greatbow",1,"Cyclone",1,"Almighty Orb of Light",1,"Hevenite",6,"Moonstone",2}},
		["Seraphim Ring"] = {k="w",c="Su",d=33000,hm=1,r={10000,"Holy Crystal",1,"Almighty Orb of Light",2,"Angelic Cross",1,"Hevenite",6,"Moonstone",3}},
		["Seraphim's Judgement"] = {k="w",c="Me",d=10961,ab="zxc",rt=.25,hm=1,r={10000,"Angelic Katars",1,"Almighty Orb of Light",2,"Hevenite",6,"Moonstone",3}},
		["Shadow Fragment"] = {k="m",s={{"The Fallen",.5,1},{"The Ripper",1,1}}},
		["Shadow Spellbook"] = {k="w",c="Ma",d=140,rt=.3,s={{"The Fallen",.5,1}}},
		["Shadow Step"] = {k="e",hm=1,s={{"@shop",25000,.2}}},
		["Shadowstrike Staff"] = {k="w",c="Ma",d=250,rt=1,s={{"Hydra",.2,1}}},
		["Shard of the Void"] = {k="m",s={{"Beelzebub",1,1}}},
		["Shining Brilliance"] = {k="w",c="Ma",d=19200,rt=1,hm=1,r={10000,"Heaven's Rebel",1,"Almighty Orb of Light",2,"Hevenite",6,"Moonstone",3}},
		["Shotgun"] = {k="w",c="Ra",d=32,rt=.75,r={50,"Metal Plate",4}},
		["Sigil of Evocation"] = {k="a",c="Su",b={summoner=8,shp=12},hm=1,r={4000,"Glyph of Life",1,"Tome of Summoning",1,"Soulstone Pendant",1}},
		["Silicon Board"] = {k="m",s={{"Abandoned Scavenger",.5,1},{"Scavenger",.02,1}}},
		["Silk"] = {k="m",r={0,"String",2}},
		["Skia"] = {k="m",s={{"Hydra",1,1}}},
		["Skull"] = {k="m",s={{"Skeleton",.2,1}}},
		["Sky Blade"] = {k="w",c="Me",d=825,rt=.4,r={500,"Viridis Sword",1,"Windforce",3,"Wind Essence",3}},
		["Sky Bow"] = {k="w",c="Ra",d=61,rt=.33,r={500,"Wind Essence",3,"Tungsten Bow",1,"Viridis",2}},
		["Sky Burst"] = {k="w",c="Ma",d=40,rt=.5,s={{"Nympha",.5,1}}},
		["Sniper"] = {k="w",c="Ra",d=23,rt=3.25,r={50,"Metal Plate",4}},
		["Solar Knight's Crest"] = {k="a",c="Me",b={melee=9,swing=8,hp=50},hm=1,s={{"Creus",.25,1},{"Exalted Creus",.25,1}}},
		["Solar Singularity"] = {k="m",hm=1,s={{"Creus",1,1},{"Exalted Creus",1,1}}},
		["Soldier's Brace"] = {k="a",c="Me",b={swing=4,melee=3},r={250,"Woven Fabric",3,"Flame Essence",2}},
		["Soldier's Warbanner"] = {k="a",c="Me",b={melee=2},r={250,"Woven Fabric",5,"Flame Essence",3}},
		["Solstice"] = {k="w",c="Ra",d=40000,ch=1.1,ab="x",rt=5,hm=1,r={15000,"Seraphim Greatbow",1,"Eldritch Greatbow",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
		["Soulstone Pendant"] = {k="a",c="Su",b={shp=4},r={2000,"Moonlight Medallion",1,"Cursed Soul",1,"Nature's Garland",1,"Titanstone",5,"Nature Essence",5}},
		["Special Herb Bag"] = {k="m",s={{"Steve",.5,1}}},
		["Special Steak"] = {k="w",d=0,hm=1,s={{"Gilded Griffin",.022222,1},{"Griffin (Standard)",.02,1},{"Griffin (Torment)",.022222,1}}},
		["Speedy Potion"] = {k="x",r={500,"Herb Bag",3,"Special Herb Bag",1,"Empty Bottle",1}},
		["Spider Blade"] = {k="w",c="Me",d=375,rt=.4,r={500,"Spider Fang",5,"Silk",2,"Viridis",3}},
		["Spider Fang"] = {k="m",s={{"Huntsman",.02,1}}},
		["Spider Staff"] = {k="w",c="Su",d=182,r={500,"Spider Fang",7,"String",3,"Silk",2,"Viridis",3}},
		["Spirit Core"] = {k="a",c="Su",b={summoner=5},r={100,"Ectoplasm",5,"Crystal",5}},
		["Spirit of the Elements"] = {k="w",c="Su",d=1200,r={2000,"Titanstone Spellbook",1,"Flare Sprite",1,"Frost Sprite",1,"Aqua Sprite",1,"Thunder Sprite",1,"Nature Sprite",1,"Gale Sprite",1,"Elemental Essence",5}},
		["Spray Paint"] = {k="e",hm=1,s={{"@shop",2500,.2}}},
		["Spriggan"] = {k="w",c="Ma",d=160,rt=.125,r={1750,"Adamantine",3,"Nature's Staff",1,"Nature Essence",3,"Shadow Fragment",2}},
		["Staff of Conflict"] = {k="w",c="Ma",d=6000,rt=.5,hm=1,s={{"Alrasid, Archbishop of the Equinox",.013333,1}}},
		["Staff of Frost"] = {k="w",c="Ma",d=350,rt=.2,s={{"Glacies",.02,1}}},
		["Staff of Life"] = {k="w",d=30,rt=2.5,r={2000,"Titanstone",3,"Spriggan",1,"Lumen",1}},
		["Star Fragment"] = {k="m",s={{"Starfarer",1,5}}},
		["Stardust"] = {k="m",hm=1,s={{"Glitterman",.025,1},{"Starfarer",.02,3},{"Starry Slime",.025,1},{"Starry",.025,1}}},
		["Stardust Repulsor Cannon"] = {k="w",c="Ma",d=18182,rt=.33,hm=1,s={{"Starfarer",.02,1},{"@shop",30000,.2}}},
		["Starfall Blade"] = {k="w",c="Me",d=2504,ab="zx",rt=.267,hm=1,s={{"Starfarer",.5,1}}},
		["Starfarer's Experience"] = {k="a",hm=1,s={{"Starfarer",.33333,1}}},
		["Stave of Flames"] = {k="w",c="Ma",d=17,rt=3,s={{"Burning Embrace",.5,1}}},
		["Storm's Gaze"] = {k="a",c="Su",b={summoner=4,shp=-10},s={{"Eye of the Storm",.2,1}}},
		["Strange Potion"] = {k="e",hm=1,r={2500,"Exotic Herb Bag",1,"Shadow Fragment",5,"Glimmer Fragment",5,"Speedy Potion",1,"Pure Orb",1,"Corrupt Orb",1,"Holy Orb",1,"Unholy Orb",1,"Angelic Orb",1,"Void Orb",1}},
		["Strider Scale Cloak"] = {k="a",c="Ga",b={gambler=3,hp=30},s={{"Strider",.14286,1}}},
		["String"] = {k="m",s={{"Huntsman",1,1}}},
		["Summer Sundae"] = {k="e",hm=1,s={{"@shop",15000,.2}}},
		["Summoner's Insignia"] = {k="a",c="Su",b={summoner=5},hm=1,s={{"Atlas",.2,1}}},
		["Sunfury, Celestial Greatspear"] = {k="w",c="Me",d=25265,ab="zxc",rt=.5,hm=1,s={{"Creus",.01,1},{"Exalted Creus",.01,1}}},
		["Sunlight Spellblades"] = {k="w",c="Ma",d=3100,rt=1,hm=1,r={3900,"The Comet",1,"Solar Singularity",3,"Aurium",8,"Gold",16,"Oureclasium",6}},
		["Supersonic Tracers"] = {k="a",b={speed=60},hm=1,r={5000,"Moonstone",3,"Forbidden Crystal",3,"Divine Gemstone of Conflict",2,"Vronti",2,"Anemos",2,"Thunder Essence",2,"Haste Boots",1}},
		["Swallow Feather"] = {k="a",c="Ga",b={speed=5},s={{"Glacies",.2,1}}},
		["Sword"] = {k="w",c="Me",d=100,rt=.8,r={5,"Metal Plate",2}},
		["Swordsman's Sheathe"] = {k="a",c="Me",b={swing=2,crit=5},r={250,"Tungsten",3,"Cobalt",3,"Flame Essence",3}},
		["Synodic Alloy"] = {k="m",s={{"The Controller",1,1}}},
		["Synodic Armour"] = {k="b",b={hp=950,speed=15,jump=20},hm=1,r={8500,"Titanstone Armour",1,"Synodic Alloy",24,"Synodic Energy Core",1,"Essence of Conflict",1,"Moonstone",3,"Forbidden Crystal",3,"Angelic Orb",3,"Void Orb",3,"Shard of the Void",3,"Heavenly Essence",3,"Blinding Light Orb",1,"Pitch Black Orb",1}},
		["Synodic Energy Core"] = {k="m",hm=1,s={{"The Controller",.5,1}}},
		["Synodic Energy Reactor"] = {k="w",c="Su",d=8335,hm=1,r={8500,"Moonstone",4,"Forbidden Crystal",4,"Synodic Alloy",20,"Synodic Energy Core",5,"Divine Gemstone of Conflict",1,"Arcane Reactor",1}},
		["Synodic Gauntlet"] = {k="w",c="Me",d=6100,ab="x",rt=2.5,hm=1,r={8500,"Synodic Alloy",12,"Synodic Energy Core",1,"Angelic Orb",3,"Void Orb",3,"Heavenly Essence",3,"Shard of the Void",2,"Essence of the Void",2,"Titanstone",3,"Old Construct Gauntlet",1,"Atlas Core",1,"Essence of Conflict",1}},
		["Synodic Helmet"] = {k="h",b={hp=150,speed=15,jump=20},hm=1,r={8500,"Atlas Mask",1,"Synodic Alloy",10,"Synodic Energy Core",1,"Essence of Conflict",1,"Moonstone",1,"Forbidden Crystal",1,"Angelic Orb",1,"Void Orb",1,"Shard of the Void",2,"Heavenly Essence",2,"Blinding Light Orb",1,"Pitch Black Orb",1}},
		["Synodic Protector"] = {k="a",c="Su",b={summoner=10,shp=10},hm=1,r={8500,"Synodic Transfigurator",1,"Sigil of Evocation",1,"Glyph of Life",1,"Synodic Energy Core",4,"Synodic Alloy",32}},
		["Synodic Rifle"] = {k="w",c="Ra",d=8000,rt=.1,hm=1,r={0,"Synodic Alloy",12,"Synodic Energy Core",1,"Angelic Orb",3,"Void Orb",3,"Heavenly Essence",2,"Shard of the Void",2,"Titanstone",3,"Atlas Core",1,"Essence of Conflict",1,"Old Construct Rifle",1}},
		["Synodic Shell Framing"] = {k="a",b={hp=100},hm=1,r={8500,"Synodic Alloy",12,"Moonstone",1,"Forbidden Crystal",1,"Angelic Orb",1,"Void Orb",1,"Shard of the Void",1,"Heavenly Essence",1,"Synodic Energy Core",1}},
		["Synodic Transfigurator"] = {k="w",c="Su",d=30,hm=1,s={{"The Controller",.05,1}}},
		["Tempest Staff"] = {k="w",c="Ma",d=1,rt=15,r={1000,"Wind Essence",3,"Sky Burst",1,"Viridis",2}},
		["Tether Gauntlet"] = {k="e",r={1750,"Titanium",10,"Mithril",5,"Crystal",5,"Unknown Blueprint",1}},
		["Texas (Fumo)"] = {k="e",hm=1,s={{"@shop",50000,.2}}},
		["The Avalanche"] = {k="w",c="Ra",d=50,rt=.1,r={500,"Ice Essence",2,"Cobalt",3}},
		["The Bioweapon"] = {k="w",c="Ra",d=10000,rt=.05,hm=1,s={{"Basilisk",.02,1},{"@shop",30000,.2}}},
		["The Comet"] = {k="w",c="Ma",d=1500,rt=1,hm=1,r={2600,"Conjuror's Fist",1,"Astral Silver",5,"Mithril",3,"Stardust",5,"Elemental Essence",3}},
		["The Empyrean"] = {k="w",c="Ma",d=1675,ab="x",rt=.2,hm=1,s={{"Benedictus, the Avatar of Luminosity",.004,1},{"@shop",250000,.2}}},
		["The Fat Man"] = {k="w",c="Ra",d=300,rt=20,hm=1,r={3500,"Irradium",12,"Irradiated Essence",5,"Uranium",3,"Silicon Board",3,"Armageddon",1}},
		["The Leviathan"] = {k="w",c="Ra",d=425,rt=.2,s={{"Leviathan",.33333,1}}},
		["The Light Illuminating the World"] = {k="w",c="Me",d=38917,ab="zx",rt=.4,hm=1,r={9500,"Excalibur",1,"Blinding Light Orb",1,"Illuminating Prism",1,"Illuminator's Core",1,"Moonstone",5}},
		["The Petridish"] = {k="w",d=0,hm=1,s={{"Bacteriophage",.02,1},{"@shop",2500,.2}}},
		["The Shadowdancer"] = {k="w",c="Me",d=310,ab="zx",rt=.5,hm=1,s={{"Astaroth, the Monarch of Darkness",.004,1},{"@shop",250000,.2}}},
		["The Target"] = {k="a",c="Ra",b={ranger=5,crit=7},hm=1,s={{"A.R.E.S.",.16667,1}}},
		["Thunder Essence"] = {k="m",s={{"Ocean Devorator",.5,1},{"Sunken Priest",.05,1}}},
		["Thunder Ring"] = {k="e",r={500,"Thunder Essence",3,"Viridis",3,"Corroded Energy Core",1}},
		["Thunder Spear"] = {k="w",c="Me",d=246,ab="x",rt=.33,s={{"Ocean Devorator",1,1}}},
		["Thunder Sprite"] = {k="w",c="Su",d=200,s={{"Ocean Devorator",.2,1}}},
		["Tidal Piercer"] = {k="w",c="Me",d=1400,rt=.25,s={{"Leviathan",.33333,1}}},
		["Time Piercer"] = {k="w",c="Me",d=19017,ab="zxc",rt=.4,s={{"@shop",350000,.0002}}},
		["Titan Shield"] = {k="s",s={{"Steve",1,1}}},
		["Titanium"] = {k="o",tn=4,g="Titanium Ore",s={{"@ore","Caverns",.0066667},{"@ore","Beneath",.1}}},
		["Titanium Armour"] = {k="b",b={hp=150,speed=7},r={1000,"Titanium",3,"Armour Capsule",1}},
		["Titanium Blade"] = {k="w",c="Me",d=671,rt=.38,r={750,"Titanium",3}},
		["Titanium Devastator"] = {k="w",c="Ra",d=360,rt=1,r={1000,"Tungsten Devastator",1,"Titanium",3}},
		["Titanium Gauntlets"] = {k="w",c="Me",d=660,rt=.25,r={1000,"Titanium",3,"Tungsten Gauntlets",1}},
		["Titanium Hammer"] = {k="w",c="Me",d=140,rt=.5,r={1000,"Titanium",7}},
		["Titanium Helmet"] = {k="h",b={hp=60},r={1000,"Titanium",2,"Tungsten Helmet",1}},
		["Titanium Rifle"] = {k="w",c="Ra",d=125,rt=2,r={1000,"Titanium",3,"Sniper",1}},
		["Titanstone"] = {k="o",tn=4,hm=1,s={{"Atlas",1,5},{"@ore","Beneath",.02}}},
		["Titanstone Armour"] = {k="b",b={hp=400,speed=8,jump=8},hm=1,r={2000,"Titanstone",3,"Atlas Core",1,"Adamantine Armour",1}},
		["Titanstone Blade"] = {k="w",c="Me",d=1059,ab="x",rt=.33,hm=1,r={2000,"Sky Blade",1,"Adamantine Blade",1,"Atlas Core",1,"Titanstone",3}},
		["Titanstone Gauntlets"] = {k="w",c="Me",d=1250,ab="x",rt=.25,hm=1,r={2000,"Adamantine Gauntlets",1,"Atlas Core",1,"Titanstone",3}},
		["Titanstone Potion"] = {k="e",r={2000,"Titanstone",1,"Nature's Brew",1}},
		["Titanstone Scythe"] = {k="w",c="Me",d=750,rt=.4,hm=1,r={2000,"Bone Scythe",1,"Frigid Sickle",1,"Umbra Triscythe",1,"Atlas Core",1,"Titanstone",3}},
		["Titanstone Shield"] = {k="s",r={2000,"Titanstone",2,"Titan Shield",1}},
		["Titanstone Spellbook"] = {k="w",c="Su",d=1200,r={2000,"Explosive Puppet",1,"Titanstone",3}},
		["Tome of Summoning"] = {k="a",c="Su",b={summoner=7},hm=1,r={3500,"Woodland's Mask",1,"Spirit Core",1,"Ectoplasm",5,"Pure Orb",2,"Holy Orb",2,"Gemstone of Purity",1,"Purite",1,"Nature Essence",5}},
		["Tonitru"] = {k="w",c="Me",d=717,ab="x",rt=.15,r={1750,"Adamantine",3,"Thunder Spear",1,"Thunder Essence",3,"Glimmer Fragment",2}},
		["Tornado Force"] = {k="a",c="Ra",b={ranger=3},s={{"Nympha",.33333,1}}},
		["Toxico"] = {k="w",c="Me",d=1100,ab="x",rt=.33,r={2000,"Titanstone",2,"Venomshank",3}},
		["Training Dummy"] = {k="e",r={150,"Woven Fabric",10,"Nature Essence",5,"Corroded Energy Core",1}},
		["Tree"] = {k="w",c="Me",d=200,rt=1,s={{"Man Eater",.00025,1},{"Nympha",.00025,1},{"Wind Spirit",.00025,1},{"Woodland Hunter",.00025,1},{"@shop",1000,.2}}},
		["Tsunami"] = {k="w",c="Ra",d=100,rt=.5,r={1750,"Adamantine",3,"Ocean Spellbook",1,"Water Essence",3,"Shadow Fragment",2}},
		["Tungsten"] = {k="o",tn=4,g="Tungsten Ore",s={{"@ore","Caverns",.008},{"@ore","Beneath",.2}}},
		["Tungsten Armour"] = {k="b",b={hp=100,speed=7},r={750,"Tungsten",3,"Armour Capsule",1}},
		["Tungsten Blade"] = {k="w",c="Me",d=480,rt=.5,r={750,"Tungsten",3}},
		["Tungsten Bow"] = {k="w",c="Ra",d=200,rt=.4,r={750,"Tungsten",3,"Woodland Bow",1}},
		["Tungsten Devastator"] = {k="w",c="Ra",d=320,rt=1,r={750,"Tungsten",3,"Devastator",1}},
		["Tungsten Gauntlets"] = {k="w",c="Me",d=600,rt=.25,r={750,"Tungsten",3,"Viridis Gauntlets",1}},
		["Tungsten Helmet"] = {k="h",b={hp=50},r={1000,"Tungsten",5}},
		["Tungsten Minigun"] = {k="w",c="Ra",d=343,rt=.07,r={750,"Tungsten",3,"Minigun",1}},
		["Tungsten Shotgun"] = {k="w",c="Ra",d=40,rt=.75,r={750,"Tungsten",3,"Cobalt Shotgun",1}},
		["Typhoon"] = {k="a",b={dr=10},hm=1,s={{"@shop",12500,.2}}},
		["Umbra Triscythe"] = {k="w",c="Me",d=999,ab="x",rt=.4,s={{"Hydra",.2,1}}},
		["Unholy Armour"] = {k="b",b={hp=600,speed=8,jump=8},hm=1,r={5000,"Corrupt Armour",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Blaster"] = {k="w",c="Ra",d=3000,rt=.06,hm=1,r={5000,"Corrupt Blaster",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Bow"] = {k="w",c="Ra",d=6667,ch=2,rt=.3,hm=1,r={5000,"Corrupt Bow",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Core"] = {k="m",hm=1,s={{"Unholy Warrior",.02,1},{"Unholy Archer",.02,1}}},
		["Unholy Helmet"] = {k="h",hm=1,r={5000,"Corrupt Armour",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Hood"] = {k="h",b={hp=120,speed=11,jump=20},hm=1,r={5000,"Corrupt Armour",1,"Hatrite",3,"Unholy Orb",2,"Corrupted Essence",1,"Unholy Core",1,"Evil Essence",1}},
		["Unholy Katars"] = {k="w",c="Me",d=6400,ab="zx",rt=.25,hm=1,r={5000,"Corrupt Katars",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Orb"] = {k="m",hm=1,s={{"Unholy Warrior",.025,1},{"Unholy Archer",.025,1}}},
		["Unholy Scythe"] = {k="w",c="Me",d=2109,ab="zx",rt=.5,hm=1,r={5000,"Corrupt Scythe",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unholy Sword"] = {k="w",c="Me",d=7357,ab="zx",rt=.5,hm=1,r={5000,"Corrupt Sword",1,"Evil Essence",1,"Corrupted Essence",2,"Unholy Orb",3,"Unholy Core",2,"Hatrite",6}},
		["Unknown Blueprint"] = {k="m",s={{"Abandoned Scavenger",.5,1},{"Scavenger",.02,1}}},
		["Unknown Schematics"] = {k="m",hm=1,s={{"@shop",1000,.2}}},
		["Uranium"] = {k="o",tn=4,g="Uranium Ore",hm=1,s={{"Scavenger",.02,1},{"@ore","Beneath",.014286}}},
		["Uzi"] = {k="w",c="Ra",d=80,rt=.125,r={50,"Metal Plate",4}},
		["Vantablack"] = {k="w",c="Me",d=25600,ab="zxc",rt=.25,hm=1,r={10000,"Void Katars",1,"Almighty Orb of Darkness",2,"Hellite",6,"Forbidden Crystal",3}},
		["Venomshank"] = {k="w",c="Me",d=321,rt=.7,s={{"Nympha",.5,1}}},
		["Viridis"] = {k="o",tn=3,g="Viridis Crystal",s={{"@ore","Caverns",.008}}},
		["Viridis Armour"] = {k="b",b={hp=80,speed=5},r={750,"Viridis",2,"Armour Capsule",1}},
		["Viridis Gauntlets"] = {k="w",c="Me",d=540,rt=.25,r={500,"Viridis",3,"Iron Gauntlets",1}},
		["Viridis Katana"] = {k="w",c="Me",d=195,rt=1,r={500,"Viridis",3,"Katana",1}},
		["Viridis Minigun"] = {k="w",c="Ra",d=314,rt=.07,r={400,"Viridis",4}},
		["Viridis Pickaxe"] = {k="p",p=4,rt=.5,r={500,"Viridis",3}},
		["Viridis Ring"] = {k="a",c="Ma",b={cast=5},r={100,"Viridis",5}},
		["Viridis Sword"] = {k="w",c="Me",d=210,rt=1,r={500,"Sword",1,"Viridis",3}},
		["Virtuous Glory"] = {k="w",c="Ma",d=700,rt=.5,hm=1,r={5000,"Holyflame Spellbook",1,"Essence of Divinity",1,"Blessed Essence",2,"Holy Orb",3,"Holy Core",2,"Purite",6}},
		["Void Armour"] = {k="b",b={hp=800,speed=10,jump=15},hm=1,r={7500,"Unholy Armour",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Cannon"] = {k="w",c="Ra",d=4000,rt=3,hm=1,r={7500,"Unholy Blaster",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Greatbow"] = {k="w",c="Ra",d=11200,ch=2,rt=.25,hm=1,r={7500,"Unholy Bow",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Hood"] = {k="h",b={hp=130,speed=16,jump=25},hm=1,r={7500,"Unholy Helmet",1,"Essence of the Void",1,"Void Orb",2,"Evil Essence",1,"Unholy Core",2,"Hatrite",2,"Gemstone of Hatred",2}},
		["Void Katars"] = {k="w",c="Me",d=30733,ab="zxc",rt=.25,hm=1,r={7500,"Unholy Katars",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Orb"] = {k="m",hm=1,s={{"Beelzebub",.5,1},{"Void Dweller",.025,1},{"Voidmite",.025,1},{"Void Watcher",.025,1}}},
		["Void Scythe"] = {k="w",c="Me",d=8073,ab="zx",rt=.5,hm=1,r={7500,"Unholy Scythe",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Star"] = {k="w",c="Ma",d=11111,ch=3,ab="x",rt=3,hm=1,s={{"Beelzebub",.006667,1},{"@shop",75000,.2}}},
		["Void Sword"] = {k="w",c="Me",d=19083,ab="zxc",rt=.5,hm=1,r={7500,"Unholy Sword",1,"Essence of the Void",1,"Void Orb",3,"Evil Essence",2,"Unholy Core",3,"Hatrite",3,"Gemstone of Hatred",3}},
		["Void Watcher's Relic"] = {k="w",c="Su",d=12000,hm=1,s={{"Void Watcher",.01,1},{"@shop",22500,.2}}},
		["Voidmite Fang"] = {k="a",c="Me",b={melee=5,swing=7,hp=20},hm=1,s={{"Voidmite",.01,1}}},
		["Vronti"] = {k="m",s={{"Eye of the Storm",1,1}}},
		["Warrior's Insignia"] = {k="a",c="Me",b={melee=5},hm=1,s={{"Atlas",.2,1}}},
		["Watchful Storm"] = {k="a",c="Su",b={summoner=3,jump=10,speed=5},r={750,"Storm's Gaze",1,"Spirit Core",1,"Wind Essence",5}},
		["Water Essence"] = {k="m",s={{"Azure Crab",.2,1},{"Naga",.2,1},{"Sunken Priest",.05,1},{"Mature Demergat",.2,1}}},
		["Wind Dancer"] = {k="w",c="Me",d=240,rt=.5,s={{"Eye of the Storm",.013333,1},{"@shop",12500,.2}}},
		["Wind Essence"] = {k="m",s={{"Nympha",.5,1},{"Wind Spirit",.05,1}}},
		["Wind Horn"] = {k="w",c="Ma",d=21,rt=12,s={{"Steve",.5,1}}},
		["Windforce"] = {k="w",c="Me",d=111,rt=.45,s={{"Nympha",.5,1}}},
		["Winter Fairy Staff"] = {k="w",d=0,s={{"Glacies",.5,1}}},
		["Winter Rose"] = {k="e",s={{"The White Death",.2,1}}},
		["Woodland Bow"] = {k="w",c="Ra",d=60,rt=1,r={100,"Nature Essence",3}},
		["Woodland Horns"] = {k="a",c="Ga",b={gambler=3,proj=1},s={{"Woodland Hunter",.02,1}}},
		["Woodland's Mask"] = {k="a",c="Su",b={summoner=3},s={{"Woodland Hunter",.02,1}}},
		["Woven Fabric"] = {k="m",r={1,"String",8}},
		["Yin Yang"] = {k="w",c="Me",d=43325,ab="zc",rt=.25,hm=1,r={15000,"Seraphim's Judgement",1,"Vantablack",1,"Synodic Gauntlet",1,"Broken Reality Shard of Consumption",1,"Divine Gemstone of Conflict",2,"Shard of the Void",3,"Essence of the Void",2,"Heavenly Essence",2,"Holy Core",3,"Unholy Core",3,"Essence of Conflict",3,"Synodic Energy Core",1,"Synodic Alloy",10}},
	},
	foes = {
		["A.R.E.S."] = {hp=600000,x=240000,boss=1,at={"MachinaBase"}},
		["Abandoned Scavenger"] = {hp=200,at={"Caverns","Grasslands","Night"},sp={Grasslands={200},Night={200}}},
		["Alghar, the Avatar of Avarice"] = {hp=5000000,x=2500000,boss=1,cash=15000,at={"KhrysosTemple"}},
		["Alrasid, Archbishop of the Equinox"] = {hp=5000000,x=3000000,boss=1,cash=250,at={"Stronghold"}},
		["Angel"] = {hp=5000,cash=5,at={"Angel's Descent"},sp={["Angel's Descent"]={5}}},
		["Archmage"] = {hp=5000,x=5000,boss=1,at={"Grasslands","Night"},sp={Grasslands={150,2},Night={125}}},
		["Aristocrat (Standard)"] = {hp=500,cash=5,at={"KhrysosTemple"}},
		["Aristocrat (Torment)"] = {hp=18000,cash=50,at={"KhrysosTemple"}},
		["Astaroth, the Monarch of Darkness"] = {hp=3500000,x=2500000,boss=1,at={"Shrouding Darkness"}},
		["Atlas"] = {hp=400000,x=50000,boss=1,cash=250,at={"OmensOfWar"}},
		["Atrocitus, the Corrupted"] = {hp=130000,x=90000,boss=1,cash=50,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={300}}},
		["Aurelia, the Gilded Trickster"] = {hp=1000000,x=250000,boss=1,cash=250,at={"KhrysosTemple"}},
		["Aurora Twins"] = {hp=32000,x=2000,boss=1,cash=150,at={"AuroraGlacier"}},
		["Aurora Twins (Torment)"] = {hp=5400000,x=750000,boss=1,cash=4000,at={"AuroraGlacier"}},
		["Avatar of Avarice"] = {hp=400000,x=50000,boss=1,cash=300,at={"KhrysosTemple"}},
		["Azure Crab"] = {hp=3500,cash=1,at={"Stormsurge"},sp={Stormsurge={2,1}}},
		["Bacteriophage"] = {hp=700,cash=2,at={"Irradiated Biome"},sp={["Irradiated Biome"]={6}}},
		["Basilisk"] = {hp=80000,x=30000,boss=1,at={"Irradiated Biome"},sp={["Irradiated Biome"]={250}}},
		["Beelzebub"] = {hp=250000,x=200000,boss=1,at={"Void Infiltration"},sp={["Void Infiltration"]={450}}},
		["Belial, Envoy of Hell"] = {hp=150000,x=120000,boss=1,cash=500,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={300}}},
		["Benedictus, the Avatar of Luminosity"] = {hp=3500000,x=2500000,boss=1,at={"Blinding Light"}},
		["Black Consumermite"] = {hp=40000,x=20000,at={"Stronghold"}},
		["Burning Embrace"] = {hp=7000,x=7000,boss=1,at={"Flare Biome"},sp={["Flare Biome"]={100}}},
		["Corrupt Ranger"] = {hp=800,cash=1,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={5}}},
		["Corrupt Warrior"] = {hp=1000,cash=1,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={5}}},
		["Creepy"] = {hp=75000,at={"Beneath","Null"}},
		["Creus"] = {hp=600000,x=240000,boss=1,at={"CreusArena"}},
		["Cultist"] = {hp=5000,cash=1,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={1}}},
		["Cultist Assassin"] = {hp=7500,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={5}}},
		["Cultist Knight"] = {hp=10000,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={3}}},
		["Cultist Mage"] = {hp=5000,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={5}}},
		["Cultist Musketeer"] = {hp=5000,cash=2,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={5}}},
		["Cultist Rider"] = {hp=10000,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={5}}},
		["Demergat"] = {hp=153,cash=5,at={"Stormsurge"},sp={Stormsurge={2}}},
		["Dice Crusher"] = {hp=100000,at={"KhrysosTemple"}},
		["Disfigured"] = {hp=150,at={"Beneath"}},
		["Eldritch Abomination"] = {hp=200000,boss=1,at={"Null"}},
		["Equinox Construct"] = {hp=200000,at={"Stronghold"}},
		["Equinox Guardian"] = {hp=130000,at={"Stronghold"}},
		["Equinox Praetor"] = {hp=350000,x=50000,boss=1,at={"Cultist Legion","Stronghold"},sp={["Cultist Legion"]={500}}},
		["Exalted Creus"] = {hp=37000000,at={"CreusArena"}},
		["Eye of the Storm"] = {hp=205000,x=5000,boss=1,cash=300,at={"EyeOfTheStorm"}},
		["Fat Heavenly Spirit"] = {hp=6000,cash=5,at={"Angel's Descent"},sp={["Angel's Descent"]={40}}},
		["Feeder"] = {hp=7500,at={"Void Infiltration"}},
		["Flare Slime"] = {hp=100,at={"Flare Biome"},sp={["Flare Biome"]={1}}},
		["Flare Spirit"] = {hp=250,at={"Flare Biome"},sp={["Flare Biome"]={2}}},
		["Frigid Slime"] = {hp=100,cash=2,at={"Blizzard"},sp={Blizzard={1}}},
		["Frigid Spirit"] = {hp=250,cash=2,at={"Blizzard"},sp={Blizzard={2}}},
		["Gary the Ghost"] = {hp=500,cash=100,at={"Caverns"}},
		["Giga Wealth"] = {hp=5,cash=500,at={"KhrysosTemple"}},
		["Gilded Griffin"] = {hp=75000,cash=1,at={"KhrysosTemple"}},
		["Gilgamesh"] = {hp=7000000,x=3000000,boss=1,cash=2500,at={"GilgameshArena"}},
		["Glacies"] = {hp=10000,x=5000,boss=1,at={"Blizzard"},sp={Blizzard={100}}},
		["Glitterman"] = {hp=3000,at={"Starry Night"},sp={["Starry Night"]={3}}},
		["Golden Fox"] = {hp=18000,x=3000,cash=250,at={"KhrysosTemple"}},
		["Griffin (Standard)"] = {hp=7500,cash=100,at={"KhrysosTemple"}},
		["Griffin (Torment)"] = {hp=35000,cash=100,at={"KhrysosTemple"}},
		["Heavenly Spirit"] = {hp=3000,cash=5,at={"Angel's Descent"},sp={["Angel's Descent"]={5}}},
		["Hollow"] = {hp=75,cash=2,at={"Grasslands","Night"},sp={Grasslands={2},Night={2}}},
		["Hollow (Irradiated)"] = {hp=500,cash=2,at={"Irradiated Biome"},sp={["Irradiated Biome"]={1}}},
		["Holy Archer"] = {hp=1500,cash=2,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={5}}},
		["Holy Knight"] = {hp=2000,cash=2,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={5}}},
		["Huntsman"] = {hp=100,cash=1,at={"Caverns","Night"},sp={Night={5}}},
		["Hydra"] = {hp=125000,boss=1,cash=300,at={"RingOfFire"}},
		["Illuminator of the World"] = {hp=1650000,boss=1,at={"IlluminatorTrial"}},
		["Illusion of the Supreme Uber Brightness"] = {hp=53300,x=33300,at={"Stronghold"}},
		["Incomplete Beast"] = {hp=500000,boss=1,at={"Null"}},
		["Irradiated Sludge"] = {hp=1000,cash=2,at={"Irradiated Biome"},sp={["Irradiated Biome"]={2}}},
		["Katharos the Pure"] = {hp=130000,x=90000,boss=1,cash=50,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={300}}},
		["Large Slime"] = {hp=1000,cash=2,at={"Grasslands"},sp={Grasslands={10,1}}},
		["Leviathan"] = {hp=205000,x=20000,boss=1,cash=300,at={"BlueSea"}},
		["Magma Lord"] = {hp=5000,x=1000,boss=1,at={"Flare Biome"},sp={["Flare Biome"]={80}}},
		["Man Eater"] = {hp=500,at={"Nature Biome"},sp={["Nature Biome"]={5}}},
		["Mature Demergat"] = {hp=500,cash=5,at={"Stormsurge"},sp={Stormsurge={2,1}}},
		["Mineral Crab"] = {hp=200,at={"Beneath","Caverns"}},
		["Naga"] = {hp=2000,at={"Stormsurge"},sp={Stormsurge={2,1}}},
		["Nature Construct"] = {hp=1000,cash=1,at={"OmensOfWar"}},
		["Nightseer"] = {hp=100,at={"Night"},sp={Night={5}}},
		["Nuclear Slime"] = {hp=1000,cash=25,at={"Irradiated Biome"},sp={["Irradiated Biome"]={450}}},
		["Null Formed Dweller"] = {hp=50000,at={"Null"}},
		["Null Formed Watcher"] = {hp=25000,at={"Null"}},
		["Nympha"] = {hp=10000,x=5000,boss=1,at={"Nature Biome"},sp={["Nature Biome"]={100}}},
		["Ocean Devorator"] = {hp=7500,x=7500,boss=1,at={"Stormsurge"},sp={Stormsurge={100}}},
		["Party Zombie"] = {hp=1000,at={"Night"}},
		["Poisonous Slime"] = {hp=100,cash=2,at={"Grasslands","Night"},sp={Grasslands={2}}},
		["Pure Ranger"] = {hp=800,cash=1,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={5}}},
		["Pure Warrior"] = {hp=1000,cash=1,at={"Pure vs Corrupt War"},sp={["Pure vs Corrupt War"]={5}}},
		["Rain"] = {hp=55000,x=5000,boss=1,at={"Grasslands","Night"},sp={Grasslands={400,1},Night={400,1}}},
		["Scavenger"] = {hp=1200,cash=2,at={"Irradiated Biome"},sp={["Irradiated Biome"]={6}}},
		["Security Bot"] = {hp=2000,cash=1,at={"MachinaBase"}},
		["Security Probe"] = {hp=3000,cash=1,at={"MachinaBase"}},
		["Security Turret"] = {hp=10000,at={"MachinaBase"}},
		["Servant of the Void"] = {hp=8000,at={"Void Infiltration"}},
		["Shield Amplifier"] = {hp=500,cash=10,at={"MachinaBase"}},
		["Shocktrooper"] = {hp=10000,cash=1,at={"MachinaBase"}},
		["Skeleton"] = {hp=100,cash=2,at={"Caverns"}},
		["Smooth Criminal"] = {hp=2500,cash=10,at={"Night"},sp={Night={125}}},
		["Starfarer"] = {hp=60000,x=30000,boss=1,at={"Starry Night"},sp={["Starry Night"]={250}}},
		["Starry"] = {hp=600,at={"Starry Night"},sp={["Starry Night"]={6}}},
		["Starry Slime"] = {hp=1000,at={"Starry Night"},sp={["Starry Night"]={2}}},
		["Steve"] = {hp=7000,x=5000,boss=1,cash=100,at={"Grasslands","Night"},sp={Grasslands={500,2},Night={400}}},
		["Strider"] = {hp=500,cash=5,at={"Stormsurge"},sp={Stormsurge={5}}},
		["Sunken Priest"] = {hp=250,at={"Stormsurge"},sp={Stormsurge={4}}},
		["Tax Collector (Standard)"] = {hp=1000,cash=5,at={"KhrysosTemple"}},
		["Tax Collector (Torment)"] = {hp=15000,cash=1,at={"KhrysosTemple"}},
		["Temple Guard (Standard)"] = {hp=1000,cash=5,at={"KhrysosTemple"}},
		["Temple Guard (Torment)"] = {hp=20000,cash=50,at={"KhrysosTemple"}},
		["Temple Guardian"] = {hp=50000,cash=25,at={"KhrysosTemple"}},
		["The Arbiter"] = {hp=1700000,x=50000,boss=1,at={"Stronghold"}},
		["The Controller"] = {hp=30000,x=5000,boss=1,cash=125,at={"Grasslands","Night"},sp={Grasslands={150,1},Night={125,1}}},
		["The Fallen"] = {hp=5000,x=2000,boss=1,at={"Grasslands","Night"},sp={Grasslands={150,2},Night={150}}},
		["The Juggernaut"] = {hp=30000,boss=1,cash=100,at={"MachinaBase"}},
		["The Paladin"] = {hp=30000,x=5000,boss=1,at={"Grasslands","Night"},sp={Grasslands={150,1},Night={125,1}}},
		["The Ripper"] = {hp=30000,x=5000,boss=1,cash=125,at={"Grasslands","Night"},sp={Grasslands={150,1},Night={150,1}}},
		["The Thing"] = {hp=100000,at={"Null"}},
		["The White Death"] = {hp=5000,x=5000,boss=1,at={"Blizzard"},sp={Blizzard={80}}},
		["Trapped Soul"] = {hp=100,cash=1,at={"Caverns","Night"},sp={Night={5}}},
		["Treasure Elemental (Standard)"] = {hp=10000,cash=10,at={"KhrysosTemple"}},
		["Treasure Elemental (Torment)"] = {hp=75000,cash=100,at={"KhrysosTemple"}},
		["Treasure Elemental Piece"] = {hp=7500,cash=50,at={"KhrysosTemple"}},
		["Treasure Golem"] = {hp=300000,x=150000,boss=1,cash=500,at={"KhrysosTemple"}},
		["Treasure Storm"] = {hp=500000,cash=1,at={"KhrysosTemple"}},
		["Tutorial Boss"] = {hp=1000,boss=1,at={"Tutorial"}},
		["Unholy Archer"] = {hp=1500,cash=2,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={5}}},
		["Unholy Warrior"] = {hp=2000,cash=2,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={5}}},
		["Unknown Machine"] = {hp=5000,x=1000,boss=1,at={"Grasslands","Night"},sp={Grasslands={150,2},Night={125}}},
		["Uriel"] = {hp=250000,x=200000,boss=1,at={"Angel's Descent"},sp={["Angel's Descent"]={450}}},
		["Virtue, Disciple of Heaven"] = {hp=150000,x=120000,boss=1,cash=500,at={"Holy vs Unholy War"},sp={["Holy vs Unholy War"]={300}}},
		["Void Dweller"] = {hp=4500,cash=5,at={"Void Infiltration"},sp={["Void Infiltration"]={5}}},
		["Void Watcher"] = {hp=3500,cash=5,at={"Void Infiltration"},sp={["Void Infiltration"]={5}}},
		["Voidmite"] = {hp=1500,at={"Void Infiltration"},sp={["Void Infiltration"]={5}}},
		["Wealth"] = {hp=5,cash=75,at={"KhrysosTemple"}},
		["White Consumermite"] = {hp=40000,x=20000,at={"Stronghold"}},
		["Wind Spirit"] = {hp=200,at={"Nature Biome"},sp={["Nature Biome"]={4}}},
		["Woodland Hunter"] = {hp=120,cash=2,at={"Nature Biome"},sp={["Nature Biome"]={2}}},
		["Xeno Parasite"] = {hp=100,at={"MachinaBase"}},
		["Zoog"] = {hp=1500,cash=10,at={"StarfallCanyon"}},
		["Zoog Gunship"] = {hp=8000,cash=10,at={"StarfallCanyon"}},
		["Zoog Marine"] = {hp=3500,cash=1,at={"StarfallCanyon"}},
		["Zoog Mechanic"] = {hp=2500,cash=10,at={"StarfallCanyon"}},
		["Zoog Mothership"] = {hp=9000000,boss=1,cash=1000,at={"StarfallCanyon"}},
	},
	biomes = {
		["Angel's Descent"] = {wait=2500,hm=1},
		["Blinding Light"] = {wait=5000,hm=1},
		["Blizzard"] = {wait=180},
		["Cultist Legion"] = {wait=7500,hm=1},
		["Flare Biome"] = {wait=180},
		["Grasslands"] = {wait=0},
		["Holy vs Unholy War"] = {wait=1125,hm=1},
		["Irradiated Biome"] = {wait=600,hm=1},
		["Nature Biome"] = {wait=180},
		["Night"] = {wait=125},
		["Pure vs Corrupt War"] = {wait=750,hm=1},
		["Shrouding Darkness"] = {wait=5000,hm=1},
		["Starry Night"] = {wait=600,hm=1},
		["Void Infiltration"] = {wait=2500,hm=1},
		["Stormsurge"] = {wait=180},
	},
}

------------------------------------------------------------------------------------------------ the game: you, worker, saved progress
do
	E.me = function()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then return ch, hum, hrp end
		return nil
	end
	E.short = function(n)
		n = tonumber(n) or 0
		for _, u in ipairs({ { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }) do
			if math.abs(n) >= u[1] then return (string.format("%.2f", n / u[1]):gsub("%.?0+$", "")) .. u[2] end
		end
		return tostring(math.floor(n + 0.5))
	end
	E.clock = function(s)
		if s ~= s or s == math.huge then return "a very long time" end
		s = math.max(0, math.floor(s))
		if s >= 3600 then return ("%dh %02dm"):format(s // 3600, s % 3600 // 60) end
		return ("%dm %02ds"):format(s // 60, s % 60)
	end
	E.wait = function(sec, check)
		local t = os.clock()
		while os.clock() - t < sec do
			local v = check and check()
			if v then return v end
			task.wait(0.05)
		end
		return check and check() or nil
	end
	-- one worker for everything that isn't fighting: each job looks every `sec` seconds, one after the other
	local jobs, manual = {}, {}
	E.job = function(sec, fn) jobs[#jobs + 1] = { sec = sec, fn = fn, at = 0 } end
	GF.queue = function(fn) manual[#manual + 1] = fn end
	E.startedAt = os.clock()
	local alive = true
	E.alive = function() return alive end
	root:add(function() alive = false end)
	E.loop = function(sec, name, fn)
		task.spawn(function()
			local last
			while alive do
				local ok, err = pcall(fn)
				if not ok and err ~= last then last = err elog(name .. " failed: " .. tostring(err)) end
				task.wait(sec)
			end
		end)
	end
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
			task.wait(0.1)
		end
	end)

	-- progress: bosses beaten, measured damage, what was refused. One file per account; item numbers are the same for everyone
	local DIR = CACHE .. "/rebel"
	local MINE, IDS = DIR .. "/progress_" .. tostring(LocalPlayer.UserId) .. ".json", DIR .. "/items.json"
	local function read(path)
		local ok, v = pcall(function() return isfile(path) and HttpService:JSONDecode(readfile(path)) end)
		return ok and type(v) == "table" and v or nil
	end
	E.prog = read(MINE) or {}
	for _, k in ipairs({ "beat", "measured", "way", "recipe", "codes" }) do E.prog[k] = type(E.prog[k]) == "table" and E.prog[k] or {} end
	-- item number -> name: these were in the dump, the rest is read from the game's own window
	E.ids = { ["1"] = "AUG", ["3"] = "Corroded Energy Core", ["6"] = "Old Construct Rifle", ["21"] = "Sword", ["40"] = "Metal Plate", ["45"] = "Firebrand", ["46"] = "Fire Staff",
		["49"] = "Stave of Flames", ["85"] = "Iron Pickaxe", ["99"] = "Viridis Pickaxe", ["322"] = "Eldritch Slicer", ["329"] = "Oblivion Pearl", ["350"] = "Pickaxe of Balance",
		["695"] = "Viridis Ring", ["696"] = "Mana Scarf", ["736"] = "Aqua Sprite", ["745"] = "Equinox Seal", ["761"] = "Miniaturized Teleporter" }
	for k, v in pairs(read(IDS) or {}) do if type(v) == "string" then E.ids[k] = v end end
	local dirtyMine, dirtyIds = false, false
	E.saveSoon = function(ids) if ids then dirtyIds = true else dirtyMine = true end end
	E.saveNow = function()
		pcall(function()
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(DIR) then makefolder(DIR) end
			if dirtyMine then dirtyMine = false writefile(MINE, HttpService:JSONEncode(E.prog)) end
			if dirtyIds then dirtyIds = false writefile(IDS, HttpService:JSONEncode(E.ids)) end
		end)
	end
	E.job(5, E.saveNow)
	root:add(E.saveNow)

	-------- where you are
	local PLACES = { [MAIN] = "Main", [87037279088519] = "Caverns" }
	E.place = function()
		local sub = Workspace:GetAttribute("CurrentSubplace")
		if type(sub) == "string" and sub ~= "" then return sub end
		return PLACES[game.PlaceId] or "?"
	end
	E.stat = function(name)
		local f = LocalPlayer:FindFirstChild("realstats")
		return f and f:FindFirstChild(name)
	end
	E.cash = function() local v = E.stat("Cash") return v and v.Value or 0 end
	E.rank = function()
		local l = LocalPlayer:FindFirstChild("leaderstats")
		local r = l and l:FindFirstChild("Rank")
		return r and tonumber(r.Value) or 0
	end
	E.loading = function()
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return not Workspace:GetAttribute("MapLoaded") or not pg or pg:FindFirstChild("LoadingScreen") ~= nil
	end
end

------------------------------------------------------------------------------------------------ the planner: best build, and the way there
-- Pure arithmetic, no game calls. A state goes in (what you own, rank, bosses beaten, damage), a loadout and a list of small steps come out.
do
	local P = {}
	E.plan = P
	local ITEMS, FOES, BIOMES = DATA.items, DATA.foes, DATA.biomes
	local ATLAS, INF = "Atlas", math.huge
	P.CLASSES = { Me = "Melee", Ra = "Ranger", Ma = "Mage", Su = "Summoner", Ga = "Gambler" }
	-- places with a door: rank, bosses to beat first, the teleporter to own. `hp` = everything with a health bar in one run
	local BENE, ASTA = "Benedictus, the Avatar of Luminosity", "Astaroth, the Monarch of Darkness"
	local DOORS = {
		Caverns = { name = "The Caverns", rank = 0, item = "@Caverns" },
		Beneath = { name = "The Beneath", rank = 0, item = "@Caverns", pick = 4, hm = true },
		RingOfFire = { name = "Ring of Fire", rank = 25, item = "@RingOfFire", hp = 200000, boss = "Hydra" },
		BlueSea = { name = "The Blue Sea", rank = 25, item = "@BlueSea", hp = 225000, boss = "Leviathan" },
		AuroraGlacier = { name = "Aurora Glacier", rank = 25, item = "@AuroraGlacier", hp = 70000, boss = "Aurora Twins" },
		EyeOfTheStorm = { name = "Eye of the Storm", rank = 25, item = "@EyeOfTheStorm", hp = 210000, boss = "Eye of the Storm" },
		OmensOfWar = { name = "Omens of War", rank = 50, item = "@OmensOfWar", hp = 450000, boss = ATLAS, beat = { "Hydra", "Leviathan", "Aurora Twins", "Eye of the Storm" } },
		KhrysosTemple = { name = "Khrysos Temple", rank = 100, item = "@KhrysosTemple", hp = 1400000, boss = "Avatar of Avarice", beat = { ATLAS } },
		CreusArena = { name = "Helio Vasilias", rank = 75, item = "@CreusArena", hp = 900000, boss = "Creus", beat = { "Starfarer" } },
		MachinaBase = { name = "Machina's Research Base", rank = 75, item = "Mysterious Teleporter", hp = 1100000, boss = "A.R.E.S.", beat = { "Basilisk" } },
		StarfallCanyon = { name = "Starfall Canyon", rank = 100, item = "Miniaturized Teleporter", hp = 9500000, boss = "Zoog Mothership", beat = { "A.R.E.S." } },
		IlluminatorTrial = { name = "The Trial", rank = 100, item = "Illuminating Prism", hp = 1700000, boss = "Illuminator of the World", beat = { BENE }, limit = 420, byHand = "shrine in Aurora Glacier" },
		Null = { name = "Null", rank = 100, item = "Null Fabric", hp = 0, secs = 420, beat = { ASTA }, byHand = "hidden wall in The Beneath" },
		Stronghold = { name = "Stronghold of the Equinox", rank = 125, item = "Mysterious Artifact", hp = 26000000, boss = "Alrasid, Archbishop of the Equinox", beat = { BENE }, used = true },
		GilgameshArena = { name = "Gilgamesh's arena", rank = 125, hp = 34000000, boss = "Gilgamesh", beat = { "Alrasid, Archbishop of the Equinox" } },
	}
	P.DOORS = DOORS
	-- what the portals are called in the furniture list
	P.PORTALS = { Caverns = "The Caverns", AuroraGlacier = "Aurora Glacier", RingOfFire = "Ring of Fire", BlueSea = "The Blue Sea", EyeOfTheStorm = "Eye of the Storm",
		OmensOfWar = "Atlas Awakener", KhrysosTemple = "Khrysos Temple", CreusArena = "Helio Vasilias" }
	P.LIMIT = 540                                            -- a boss should fall within nine minutes, or it isn't worth trying yet

	-- names: the game says "Cobalt Ore" and "Viridis Crystal" where the list says "Cobalt" and "Viridis"
	local byLower = {}
	for n, i in pairs(ITEMS) do byLower[n:lower()] = n if i.g then byLower[i.g:lower()] = n end end
	P.canon = function(name)
		if type(name) ~= "string" then return nil end
		local n = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
		if byLower[n] then return byLower[n] end
		n = n:gsub("armor", "armour")
		if byLower[n] then return byLower[n] end
		local s = n:gsub(" ore$", ""):gsub(" crystal$", ""):gsub(" ingot$", "")
		return byLower[s] or byLower[(n:gsub("s$", ""))]
	end
	P.shown = function(n)
		if n:sub(1, 1) == "@" then return (DOORS[n:sub(2)] or { name = n }).name .. " Portal" end
		return ITEMS[n] and ITEMS[n].g or n
	end
	-- a foe by the name its model has: exact, or the part before the comma
	local foeKeys = {}
	local function plain(s) return (s:lower():gsub("%b()", ""):gsub("[^%w]", "")) end
	for f in pairs(FOES) do
		foeKeys[plain(f)] = foeKeys[plain(f)] or f
		local short = f:match("^(.-),")
		if short then foeKeys[plain(short)] = foeKeys[plain(short)] or f end
	end
	P.foeOf = function(name) return foeKeys[plain(name)] end

	-------- what a loadout is worth
	local function n0(v) return v or 0 end
	local function accScore(c, b, opts)
		if not b then return 0 end
		local s = n0(b.all) + n0(b.crit) * 0.9 + n0(b.critdmg) * 0.3 + n0(b.hp) / 25 + n0(b.speed) / 25 + n0(b.dr) * 0.6 + n0(b.regen) * 0.04 - n0(b.vul) * 0.25
		if c == "Me" then s += n0(b.melee) + n0(b.swing) * 0.9
		elseif c == "Ra" then s += n0(b.ranger) + n0(b.proj) * 8
		elseif c == "Ma" then s += n0(b.mage) + n0(b.cast) * 0.9 + n0(b.effect) * 0.25
		elseif c == "Su" then s += n0(b.summoner) + n0(b.shp) * 0.15 + n0(b.scount) * 7
		else s += n0(b.gambler) + n0(b.proj) * 6 end
		if c ~= "Ga" and b.other then s += b.other end
		if opts and opts.luck then s += n0(b.luck) * 40 + n0(b.cash) * 0.3 end
		return s
	end
	P.accScore = accScore
	local function damage(c, base, accs)
		local dmg, speed, crit, cd, extra = 0, 0, 1, 100, 0
		for _, n in ipairs(accs) do
			local b = ITEMS[n].b
			if b then
				dmg += n0(b.all) + n0(c == "Me" and b.melee or c == "Ra" and b.ranger or c == "Ma" and b.mage or c == "Su" and b.summoner or c == "Ga" and b.gambler or 0)
				if c ~= "Ga" then dmg += n0(b.other) end
				speed += n0(c == "Me" and b.swing or c == "Ma" and b.cast or 0)
				crit += n0(b.crit)
				cd += n0(b.critdmg)
				extra += c == "Su" and n0(b.scount) * 8 or (c == "Ra" or c == "Ga") and n0(b.proj) * 8 or 0
			end
		end
		return base * math.max(0.1, 1 + (dmg + extra) / 100) * math.max(0.3, 1 + speed / 100) * (1 + math.clamp(crit, 0, 100) / 100 * cd / 100)
	end
	P.mult = function(c, worn) return damage(c, 1, worn) end
	-- close fighting costs time and health, so a sword has to beat a bow by a bit
	local HANDY = { Me = 0.85, Ra = 1, Ma = 1, Su = 0.95, Ga = 0.9 }
	local SLOTS = 5
	P.loadout = function(owned, opts)
		opts = opts or {}
		local best = nil
		local by = { Me = {}, Ra = {}, Ma = {}, Su = {}, Ga = {} }
		local accs, arm, helm = {}, {}, {}
		for n, q in pairs(owned) do
			local i = q > 0 and ITEMS[n]
			if i then
				if i.k == "w" and by[i.c or ""] then by[i.c][#by[i.c] + 1] = n
				elseif i.k == "a" then accs[#accs + 1] = n
				elseif i.k == "b" then arm[#arm + 1] = n
				elseif i.k == "h" then helm[#helm + 1] = n end
			end
		end
		local function top(list, c)
			local bn, bs = nil, -INF
			for _, n in ipairs(list) do
				local i = ITEMS[n]
				local s = accScore(c, i.b) + ((i.c and i.c ~= c) and -10 or 0)
				if s > bs or (s == bs and n < bn) then bn, bs = n, s end
			end
			return bn
		end
		for c, list in pairs(by) do
			if #list > 0 and (not opts.class or opts.class == c) then
				local w, wd = nil, -1
				for _, n in ipairs(list) do
					local d = opts.measured and opts.measured[n] or ITEMS[n].d or 0
					if d > wd or (d == wd and n < w) then w, wd = n, d end
				end
				local sc = {}
				for _, n in ipairs(accs) do sc[#sc + 1] = { n, accScore(c, ITEMS[n].b, opts) } end
				table.sort(sc, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
				local pick = {}
				for k = 1, math.min(SLOTS, #sc) do if sc[k][2] > 0 then pick[#pick + 1] = sc[k][1] end end
				local a, h = top(arm, c), top(helm, c)
				local hp = 100
				for _, n in ipairs({ a or false, h or false, table.unpack(pick) }) do
					local b = n and ITEMS[n].b
					if b then hp += n0(b.hp) hp *= 1 + n0(b.dr) / 200 end
				end
				local worn = table.clone(pick)
				if a then worn[#worn + 1] = a end
				if h then worn[#worn + 1] = h end
				local d = damage(c, math.max(wd, 1), worn)
				local power = math.log(math.max(d * HANDY[c], 1)) + 0.3 * math.log(math.max(hp, 50))
				if not best or power > best.power then best = { class = c, weapon = w, armour = a, helmet = h, accs = pick, dps = d, hp = hp, power = power } end
			end
		end
		return best or { class = opts.class or "Ma", accs = {}, dps = 5, hp = 100, power = math.log(5) + 0.3 * math.log(100) }
	end

	-------- how long things take. Seconds, rough on purpose: they only have to put things in the right order
	local function foeHp(f) local v = FOES[f] return v.hp + (v.x or 0) end
	local function pickPower(st)
		local p, rt = 0, 1.5
		for n, q in pairs(st.inv) do
			local i = q > 0 and ITEMS[n]
			if i and i.k == "p" and i.p >= p then p, rt = i.p, i.rt end
		end
		return p, rt
	end
	P.pickPower = pickPower
	local hard = function(st) return st.beat[ATLAS] == true end
	P.hard = hard
	-- where a foe can be met: every place with the seconds between two of them and the door in front of it, quickest first
	local function foeAt(st, f, C)
		local v = FOES[f]
		local list = {}
		local kill = foeHp(f) / math.max(st.dps, 1)
		if kill > P.LIMIT * 1.35 or st.dps < (st.lost and st.lost[f] or 0) * 1.3 then return list end
		for _, p in ipairs(v.at) do
			local d, b = DOORS[p], BIOMES[p]
			if d then
				local fight = (d.hp or 0) / math.max(st.dps, 1)
				-- lost there before: not again without a good deal more damage
				if fight <= (d.limit or P.LIMIT * 4) and st.dps >= (st.lost and st.lost[p] or 0) * 1.3 then
					local run = (d.secs or 100) + fight
					list[#list + 1] = { p, v.boss and run or run / 6, p }
				end
			elseif b then
				local sp = v.sp and v.sp[p]
				local mode = sp and sp[2] or 0
				if not (mode == 2 and hard(st)) then
					local every = sp and sp[1] or (v.boss and 200 or 6)
					if b.wait > 1000 and v.boss then every = 30 end        -- the rare biomes bring their boss along
					-- a biome lasts about five minutes; the wait for it is shared by everything you get done in there
					local t = math.max(v.boss and every or math.max(every, 2) * 1.5, 1) * (1 + b.wait / 300) + kill + 3
					list[#list + 1] = { p, t, (b.hm or mode == 1) and "hard" or false }
				end
			end
		end
		table.sort(list, function(a, b) return a[2] < b[2] end)
		return list
	end
	P.foeAt = foeAt

	-- bosses you have to have beaten before a door opens, all the way down
	local function beats(st, g, seen)
		seen = seen or {}
		if not g or seen[g] then return seen end
		seen[g] = true
		if g == "hard" then if not hard(st) then beats(st, "beat:" .. ATLAS, seen) end
		elseif g:sub(1, 5) == "beat:" then
			local f = g:sub(6)
			if not st.beat[f] then
				for _, p in ipairs(FOES[f].at) do
					if DOORS[p] then beats(st, p, seen) elseif BIOMES[p] and BIOMES[p].hm then beats(st, "hard", seen) end
				end
			end
		elseif DOORS[g] then
			if DOORS[g].hm then beats(st, "hard", seen) end
			for _, f in ipairs(DOORS[g].beat or {}) do beats(st, "beat:" .. f, seen) end
		end
		return seen
	end

	-- Every item's ways to get it with the seconds one piece takes, and every door's seconds until it's open. They need each
	-- other (a portal takes items, items lie behind portals), so it goes round until nothing gets cheaper any more.
	local NAMES = {}
	for n in pairs(ITEMS) do NAMES[#NAMES + 1] = n end
	table.sort(NAMES)
	local GATES = { "hard" }
	do
		local seen = {}
		local function beat(f) if not seen[f] then seen[f] = true GATES[#GATES + 1] = "beat:" .. f end end
		beat(ATLAS)
		for g, d in pairs(DOORS) do GATES[#GATES + 1] = g for _, f in ipairs(d.beat or {}) do beat(f) end end
		for p = 1, 5 do GATES[#GATES + 1] = "pick" .. p end
	end
	P.solve = function(st)
		local C = { t = {}, o = {}, r = {}, need = {}, cash = hard(st) and 0.12 or 0.5 }
		local T, R = C.t, C.r
		local power, rt = pickPower(st)
		local at = {}
		for f in pairs(FOES) do at[f] = foeAt(st, f, C) end
		C.at = at
		for _, n in ipairs(NAMES) do T[n] = INF end
		for _, g in ipairs(GATES) do R[g] = INF end
		local function gate(g)
			if g == "hard" then return hard(st) and 0 or R["beat:" .. ATLAS] end
			if g:sub(1, 5) == "beat:" then
				local f = g:sub(6)
				if st.beat[f] then return 0 end
				local t = INF
				for _, a in ipairs(at[f]) do t = math.min(t, a[2] + (a[3] and R[a[3]] or 0)) end
				return t
			end
			if g:sub(1, 4) == "pick" then
				local want = tonumber(g:sub(5))
				if power >= want then return 0 end
				local t = INF
				for _, n in ipairs(NAMES) do local i = ITEMS[n] if i.k == "p" and i.p >= want and T[n] < t then t = T[n] end end
				return t
			end
			local d, t = DOORS[g], 0
			if st.shut and st.shut[g] then return INF end
			if d.rank and (st.rank or 0) < d.rank then t += (d.rank - st.rank) * 45 end
			if d.hm then t += R.hard end
			if d.pick then t += R["pick" .. d.pick] end
			for _, f in ipairs(d.beat or {}) do t += R["beat:" .. f] end
			if d.item and (st.inv[d.item] or 0) < 1 and not (st.placed and st.placed[g]) then t += T[d.item] end
			return t
		end
		for pass = 1, 30 do
			local moved = false
			for _, g in ipairs(GATES) do
				local t = gate(g)
				if t < R[g] * 0.99 then R[g] = t moved = true end
			end
			for _, n in ipairs(NAMES) do
				local i = ITEMS[n]
				local list, low = {}, INF
				local function try(t, g, o)
					local open = g and R[g] or 0
					if t == INF or open == INF then return end
					o.t, o.g, o.w = t, g, t + open * 0.25
					list[#list + 1] = o
					if t < low then low = t end
				end
				for _, s in ipairs(i.s or {}) do
					local kind = s[1]
					if kind == "@ore" then
						local tn = i.tn or 0
						local pk = tn > power and math.ceil(tn) or nil
						if not pk or R["pick" .. pk] < INF then
							try(math.min(1 / math.max(s[3], 0.002), 500) * 2.2 + 6 * (pk and 0.6 or rt) + 2, s[2], { src = s, pick = pk })
						end
					elseif kind == "@shop" then try(14000 + s[2] * C.cash, "hard", { src = s })
					elseif kind == "@code" then try(5, nil, { src = s })
					elseif kind == "@place" then try(DOORS[s[2]].secs or 400, s[2], { src = s })
					elseif at[kind] then
						for _, a in ipairs(at[kind]) do try(a[2] / math.max(math.min(s[2], 1), 0.0005) / math.max(s[3], 1), a[3] or nil, { src = s, place = a[1] }) end
					end
				end
				if i.r then
					local t = i.r[1] * C.cash + 4
					for k = 2, #i.r, 2 do t += T[i.r[k]] * i.r[k + 1] end
					try(t, nil, { craft = true })
				end
				if low < T[n] * 0.99 then T[n] = low moved = true end
				table.sort(list, function(a, b) return a.w < b.w end)
				C.o[n] = list
			end
			if not moved then break end
		end
		return C
	end

	-- everything still to do for `n`, using up what's in `inv`; adds to `out` in the order it has to happen
	local expand
	local function strong(st, f, out)
		local d = DOORS[FOES[f].at[1]]
		local need = math.max(foeHp(f) / P.LIMIT, d and d.hp and d.hp / (P.LIMIT * 4) or 0)
		if not out.short or need > out.short then out.short, out.wall = need, f end
		out.t = INF
	end
	local function door(st, g, inv, C, out)
		if not g or out.doors[g] ~= nil then return end
		out.doors[g] = false                                   -- on the way: whatever opens this can't come from behind it
		if g == "hard" then if not hard(st) then door(st, "beat:" .. ATLAS, inv, C, out) end
		elseif g:sub(1, 5) == "beat:" then
			local f = g:sub(6)
			if not st.beat[f] then
				local a, low = nil, INF
				for _, o in ipairs(C.at[f]) do
					local t, free = o[2] + (o[3] and C.r[o[3]] or 0), true
					if o[3] and out.doors[o[3]] ~= true then for x in pairs(beats(st, o[3])) do if out.doors[x] == false and x ~= g then free = false end end end
					if free and t < low then a, low = o, t end
				end
				if not a then strong(st, f, out)
				else
					door(st, a[3] or nil, inv, C, out)
					out.t += a[2]
					out[#out + 1] = { act = "beat", foe = f, place = a[1], n = 1 }
				end
			end
		elseif g:sub(1, 4) == "pick" then
			local want = tonumber(g:sub(5))
			if pickPower(st) < want then
				local bn, bt = nil, INF
				for _, n in ipairs(NAMES) do local i = ITEMS[n] if i.k == "p" and i.p >= want and C.t[n] < bt then bn, bt = n, C.t[n] end end
				if bn then expand(st, bn, 1, inv, C, out) inv[bn] = (inv[bn] or 0) + 1 else out.t = INF end
			end
		else
			local d = DOORS[g]
			if d.hm then door(st, "hard", inv, C, out) end
			if d.pick then door(st, "pick" .. d.pick, inv, C, out) end
			for _, f in ipairs(d.beat or {}) do door(st, "beat:" .. f, inv, C, out) end
			if d.rank and (st.rank or 0) < d.rank then
				out.t += (d.rank - st.rank) * 45
				out[#out + 1] = { act = "rank", n = d.rank, place = "Grasslands" }
			end
			if d.item and not (st.placed and st.placed[g]) and (inv[d.item] or 0) < 1 then
				expand(st, d.item, 1, inv, C, out)
				inv[d.item] = (inv[d.item] or 0) + 1
			end
		end
		out.doors[g] = true
	end
	expand = function(st, n, q, inv, C, out, depth)
		depth = depth or 0
		local have = math.min(inv[n] or 0, q)
		if have > 0 then inv[n] -= have q -= have end
		if q <= 0 then return out end
		-- the best way whose door isn't the one being opened right now
		local m = nil
		for _, o in ipairs(C.o[n] or {}) do
			local free = true
			if o.g and out.doors[o.g] ~= true then for g in pairs(beats(st, o.g)) do if out.doors[g] == false then free = false break end end end
			if o.pick and out.doors["pick" .. o.pick] == false then free = false end
			if free then m = o break end
		end
		if not m or depth > 40 then
			local w = P.shortOf(st, n, C)
			if w.foe and (not out.short or w.dps > out.short) then out.short, out.wall = w.dps, w.foe end
			out.t = INF
			return out
		end
		if m.pick then door(st, "pick" .. m.pick, inv, C, out) end
		if m.craft then
			local r = ITEMS[n].r
			for k = 2, #r, 2 do expand(st, r[k], r[k + 1] * q, inv, C, out, depth + 1) end
			out.cash += r[1] * q
			out.t += 4 * q
			out[#out + 1] = { act = "craft", item = n, n = q }
		else
			door(st, m.g, inv, C, out)
			out.t += m.t * q
			local s = m.src
			local kind = s[1]
			-- the same thing from the same place is one line
			for _, o in ipairs(out) do if o.act == "get" and o.item == n then o.n += q return out end end
			out[#out + 1] = { act = "get", item = n, n = q, src = s, ways = C.o[n],
				place = m.place or (kind == "@ore" or kind == "@place") and s[2] or nil,
				foe = FOES[kind] and kind or nil }
		end
		return out
	end
	-- the first boss that's still too strong on the way to an item, and the damage it takes
	P.shortOf = function(st, n, C, seen)
		seen = seen or {}
		local i = ITEMS[n]
		if seen[n] or not i then return { dps = 0 } end
		seen[n] = true
		local best = nil
		local function way(o) if o.foe and (not best or o.dps < best.dps) then best = o end end
		for _, s in ipairs(i.s or {}) do
			local w = { dps = 0 }
			local function hit(f)
				local p = FOES[f].at[1]
				local d = math.max(foeHp(f) / P.LIMIT, DOORS[p] and (DOORS[p].hp or 0) / (P.LIMIT * 4) or 0)
				if d > w.dps then w = { dps = d, foe = f } end
			end
			local gates = {}
			if FOES[s[1]] then
				hit(s[1])
				local p = FOES[s[1]].at[1]
				if DOORS[p] then beats(st, p, gates) elseif BIOMES[p] and BIOMES[p].hm then beats(st, "hard", gates) end
			elseif s[1] == "@ore" or s[1] == "@place" then beats(st, s[2], gates) end
			for g in pairs(gates) do if g:sub(1, 5) == "beat:" and not st.beat[g:sub(6)] then hit(g:sub(6)) end end
			way(w)
		end
		if i.r then
			local w = { dps = 0 }
			for k = 2, #i.r, 2 do
				if C.t[i.r[k]] == INF then local o = P.shortOf(st, i.r[k], C, seen) if o.dps > w.dps then w = o end end
			end
			way(w)
		end
		return best or { dps = 0 }
	end
	local function blank() return { t = 0, cash = 0, doors = {} } end
	P.todo = function(st, n, q, inv, C)
		C = C or P.solve(st)
		local out = expand(st, n, q or 1, inv or table.clone(st.inv), C, blank())
		if out.cash > (st.cash or 0) then out.t += (out.cash - st.cash) * C.cash end
		return out
	end

	-------- the best build there is, and the way to it
	P.all = {}
	for n, i in pairs(ITEMS) do if (i.k == "w" and (i.d or 0) > 0) or i.k == "a" or i.k == "b" or i.k == "h" then P.all[n] = 1 end end
	P.final = function(opts) return P.loadout(P.all, { class = opts and opts.class }) end
	local function copy(st)
		local s = table.clone(st)
		s.inv, s.beat, s.placed = table.clone(st.inv), table.clone(st.beat), table.clone(st.placed or {})
		return s
	end
	-- which gear to go for next: the most strength for the time it costs. Repeats until nothing is better any more.
	P.route = function(st0, opts, breathe)
		opts = opts or {}
		breathe = breathe or function() end
		local st = copy(st0)
		local lo = P.loadout(st.inv, opts)
		local eff = opts.eff or 1
		st.dps = math.max(st0.dps or 0, lo.dps * eff)
		local steps, total = {}, 0
		local goal = P.final(opts)
		local parts = {}
		for _, n in ipairs({ goal.weapon, goal.armour, goal.helmet, table.unpack(goal.accs) }) do if n then parts[n] = true end end
		local names = {}
		for n in pairs(P.all) do names[#names + 1] = n end
		table.sort(names)
		local tried = {}
		for turn = 1, opts.max or 70 do
			local C = P.solve(st)
			local bn, bv, bo, bg = nil, 0, nil, 0
			local near = nil
			for _, n in ipairs(names) do
				local i = ITEMS[n]
				if (st.inv[n] or 0) < 1 and not tried[n] and not (i.k == "w" and opts.class and i.c ~= opts.class) then
					st.inv[n] = 1
					local with = P.loadout(st.inv, opts)
					st.inv[n] = nil
					local gain = with.power - lo.power
					if opts.want == n then gain += 100 end
					if gain > 0.004 or parts[n] and gain > -0.001 then
						local t = C.t[n]
						if t < INF then
							local out = expand(st, n, 1, table.clone(st.inv), C, blank())
							if out.t < INF then
								out.t += math.max(0, out.cash - (st.cash or 0)) * C.cash
								-- the parts of the final build are worth a little more than their numbers
								local v = (gain + (parts[n] and 0.03 or 0)) / (out.t + 150)
								if v > bv then bn, bv, bo, bg = n, v, out, gain end
							elseif out.short and (not near or out.short < near.dps) then near = { dps = out.short, foe = out.wall, item = n } end
						elseif gain > 0.004 then
							local s = P.shortOf(st, n, C)
							if s.dps > 0 and (not near or s.dps < near.dps) then near = { dps = s.dps, foe = s.foe, item = n } end
						end
					end
				end
			end
			breathe()
			if not bn then steps.wall = near break end
			tried[bn] = true
			-- use up what it takes
			local before = lo
			local inv = table.clone(st.inv)
			local out = expand(st, bn, 1, inv, C, blank())
			out.t = bo.t
			st.inv = inv
			st.inv[bn] = (st.inv[bn] or 0) + 1
			for _, o in ipairs(out) do
				if o.act == "beat" then st.beat[o.foe] = true end
				if o.act == "get" and o.foe and FOES[o.foe].boss then st.beat[o.foe] = true end
				if o.act == "rank" then st.rank = math.max(st.rank, o.n) end
			end
			for g in pairs(out.doors) do if DOORS[g] and DOORS[g].item and not DOORS[g].used then st.placed[g] = true end end
			st.rank += out.t / 120
			st.cash = math.max(0, (st.cash or 0) - out.cash)
			lo = P.loadout(st.inv, opts)
			st.dps = math.max(lo.dps * eff, 1)
			total += out.t
			steps[#steps + 1] = { item = bn, t = out.t, cash = out.cash, todo = out, dps0 = before.dps, dps = lo.dps, hp0 = before.hp, hp = lo.hp, part = parts[bn] or nil }
			if opts.want == bn then break end
		end
		steps.total, steps.goal, steps.reached = total, goal, lo
		return steps
	end

	-------- words
	local function plural(n, s) return n > 1 and (n .. "x " .. s) or s end
	local PLACE = { Grasslands = "Grasslands" }
	P.place = function(p) return DOORS[p] and DOORS[p].name or PLACE[p] or p end
	P.say = function(o)
		if o.act == "craft" then return "Craft " .. plural(o.n, P.shown(o.item)) end
		if o.act == "beat" then return "Beat " .. o.foe .. " (" .. P.place(o.place) .. ")" end
		if o.act == "rank" then return "Reach rank " .. o.n end
		if o.act == "get" then
			local k = o.src[1]
			local what = plural(math.ceil(o.n), P.shown(o.item))
			if k == "@ore" then return "Mine " .. what .. " (" .. P.place(o.src[2]) .. ")" end
			if k == "@code" then return "Redeem a code for " .. what end
			if k == "@shop" then return "Buy " .. what .. " from the Travelling Merchant" end
			if k == "@place" then return "Survive five minutes in " .. P.place(o.src[2]) .. " for " .. what end
			local ch = o.src[2]
			return ("%s from %s (%s%s)"):format(what, o.foe, P.place(o.place), ch < 1 and (", 1 in " .. math.floor(1 / ch + 0.5)) or "")
		end
		return "?"
	end
end

------------------------------------------------------------------------------------------------ what you own, and the game's own window
do
	local P = E.plan
	local ITEMS = DATA.items
	-- the list in realstats, read again only when it changed: { id, n, on, name (may be nil) }
	local raw, list, learnt = nil, {}, 0
	E.inventory = function()
		local v = E.stat("Inventory")
		if not v then return list end
		if v.Value ~= raw or learnt ~= E.idsAt then
			local ok, t = pcall(function() return HttpService:JSONDecode(v.Value) end)
			if ok and type(t) == "table" then
				raw, learnt, list = v.Value, E.idsAt, {}
				for _, o in ipairs(t) do
					list[#list + 1] = { id = tostring(o.itemid), n = tonumber(o.amount) or 1, on = o.equipped == true, name = E.ids[tostring(o.itemid)] }
				end
				E.invAt = (E.invAt or 0) + 1
			end
		end
		return list
	end
	E.idsAt, E.invAt = 0, 0
	-- portals for the house are "@Place" here, everything else goes by the planner's name
	local PORTAL = {}
	for p, n in pairs(P.PORTALS) do PORTAL[n:lower()] = "@" .. p end
	PORTAL["helios vasilias"] = "@CreusArena"
	E.nameOf = function(name) return PORTAL[name:lower()] or P.canon(name) or name end
	-- owned by the planner's names, and how many aren't known yet
	E.owned = function()
		local own, blank = {}, 0
		for _, o in ipairs(E.inventory()) do
			if o.name then
				local n = E.nameOf(o.name)
				own[n] = (own[n] or 0) + o.n
			else blank += 1 end
		end
		return own, blank
	end
	E.have = function(n) return E.owned()[n] or 0 end
	local function learn(id, name)
		id = tostring(id)
		if type(name) ~= "string" or name == "" or E.ids[id] == name then return end
		E.ids[id] = name
		E.idsAt += 1
		E.saveSoon(true)
	end
	-- every tool in sight carries its number
	E.job(6, function()
		for _, p in ipairs(Players:GetPlayers()) do
			for _, at in ipairs({ p:FindFirstChildOfClass("Backpack") or false, p.Character or false }) do
				if at then for _, t in ipairs(at:GetChildren()) do
					local id = t:IsA("Tool") and t:GetAttribute("ItemID")
					if id then learn(id, t.Name) end
				end end
			end
		end
	end)

	-------- pressing the window's buttons. The server listens to them, so the click has to be a real one: replicatesignal sends it as
	-------- the game would, and if that doesn't do anything the mouse does it for a moment
	local VIM = nil
	pcall(function() VIM = ref(game:GetService("VirtualInputManager")) end)
	E.vim = VIM
	local function gui() local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") return pg and pg:FindFirstChild("Inventory") end
	local function at(path)
		local o = gui()
		for part in path:gmatch("[^/]+") do o = o and o:FindFirstChild(part) end
		return o
	end
	E.window = at
	local function middle(b) return b.AbsolutePosition + b.AbsoluteSize / 2 end
	local WAYS = {
		sent = function(b)
			if not replicatesignal then return false end
			local m = middle(b)
			for _, e in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click" }) do
				pcall(function()
					if e == "MouseButton1Click" then replicatesignal(b[e]) else replicatesignal(b[e], m.X, m.Y) end
				end)
			end
			return true
		end,
		mouse = function(b)
			if not VIM or UIS:GetFocusedTextBox() then return false end
			-- shown for as long as the click takes
			local back, o = {}, b
			while o and not o:IsA("ScreenGui") do
				if not o.Visible then back[#back + 1] = o o.Visible = true end
				o = o.Parent
			end
			task.wait(0.05)
			local m = middle(b)
			if o and not o.IgnoreGuiInset then m += game:GetService("GuiService"):GetGuiInset() end
			pcall(function()
				VIM:SendMouseMoveEvent(m.X, m.Y, game)
				task.wait(0.03)
				VIM:SendMouseButtonEvent(m.X, m.Y, 0, true, game, 1)
				task.wait(0.05)
				VIM:SendMouseButtonEvent(m.X, m.Y, 0, false, game, 1)
			end)
			task.wait(0.05)
			for _, x in ipairs(back) do x.Visible = false end
			return true
		end,
	}
	-- press until `check` says it worked. What worked last time goes first
	E.press = function(b, check, sec)
		if not b then return false end
		local order = E.prog.press == "mouse" and { "mouse", "sent" } or { "sent", "mouse" }
		for _, way in ipairs(order) do
			if WAYS[way](b) and E.wait(sec or 1.5, check) then
				if E.prog.press ~= way then E.prog.press = way E.saveSoon() elog("the window hears " .. way) end
				return true
			end
		end
		return false
	end
	-- only one thing at a time may use the window
	local busy = false
	E.usingWindow = function() return busy end
	local function alone(fn)
		return function(...)
			if not E.wait(20, function() return not busy end) then return false, "the window is in use" end
			busy = true
			local ok, a, b = pcall(fn, ...)
			busy = false
			if not ok then elog("window: " .. tostring(a)) return false, "something went wrong" end
			return a, b
		end
	end
	local function send(...) local r = at("GuiControl") if r then r:FireServer(...) end end
	local function showPage(which)
		local main = at("Frame/INVFrame/" .. which .. "Main")
		if not main then return nil end
		if main.Visible then return main end
		return E.press(at("Frame/INVFrame/SideBar/" .. which), function() return main.Visible end) and main or nil
	end
	local function rows(main)
		local out = {}
		local nav = main:FindFirstChild("Navigation")
		for k = 1, 10 do
			local b = nav and nav:FindFirstChild("Item" .. k)
			local t = b and b:FindFirstChildWhichIsA("TextLabel", true)
			local txt = t and t.Text or ""
			local name, n = txt:match("^(.-) x([%d,]+)$")
			out[k] = { b = b, text = txt, name = name or txt, n = n and tonumber((n:gsub(",", ""))) or 1 }
		end
		return out
	end
	-- the inventory page an item is on: ten a page, in the same order as the list
	local function turnTo(main, page)
		local l = E.inventory()
		local function right()
			local r = rows(main)
			local any = false
			for k = 1, 10 do
				local o = l[(page - 1) * 10 + k]
				if o then
					if r[k].n ~= o.n or r[k].text == "" then return false end
					if o.name and r[k].name ~= o.name then return false end
					any = true
				end
			end
			return any and r
		end
		if right() then return right() end
		send("invsearch", { "" })
		task.wait(0.2)
		send("invpage", { tostring(page) })
		local r = E.wait(2, right)
		if r then return r end
		-- a name learnt wrong is put right here
		if truth(main, page) and right() then return right() end
		-- the arrows as a second way
		local box = at("Frame/INVFrame/InventoryMain/PageFrame/TextBox")
		local now = box and tonumber(box.Text) or 1
		for _ = 1, math.min(math.abs(page - now), 40) do
			WAYS[E.prog.press == "mouse" and "mouse" or "sent"](at("Frame/INVFrame/InventoryMain/PageFrame/" .. (page > now and "Up" or "Down")))
			task.wait(0.25)
			if right() then break end
		end
		return right()
	end
	-- what the window really shows for a page: asked for anew, and read twice, because an old page would teach wrong names
	local function truth(main, page)
		local v = E.stat("Inventory").Value
		send("invsearch", { "" })
		task.wait(0.3)
		send("invpage", { tostring(page) })
		task.wait(0.6)
		local l, a = E.inventory(), rows(main)
		task.wait(0.25)
		local b = rows(main)
		if E.stat("Inventory").Value ~= v then return nil end
		for k = 1, 10 do
			local o = l[(page - 1) * 10 + k]
			if a[k].text ~= b[k].text or (o ~= nil) ~= (b[k].text ~= "") or o and o.n ~= b[k].n then return nil end
		end
		for k = 1, 10 do local o = l[(page - 1) * 10 + k] if o and o.name ~= b[k].name then learn(o.id, b[k].name) end end
		return b
	end
	-- names for the numbers that aren't known yet
	E.learnNames = alone(function()
		local l, pages = E.inventory(), {}
		for i, o in ipairs(l) do if not o.name then pages[(i - 1) // 10 + 1] = true end end
		if not next(pages) then return true end
		local main = showPage("Inventory")
		if not main then return false, "the inventory didn't open" end
		local got = 0
		for page in pairs(pages) do
			if truth(main, page) or truth(main, page) then got += 1 end
		end
		elog("learnt the names on " .. got .. " pages")
		return got > 0
	end)
	-- on: rather the one that still has to go on or come off
	local function indexOf(name, on)
		local fi, fo
		for i, o in ipairs(E.inventory()) do
			if o.name and (o.name == name or E.nameOf(o.name) == name) then
				if on == nil or o.on ~= on then return i, o end
				if not fi then fi, fo = i, o end
			end
		end
		return fi, fo
	end
	E.indexOf = indexOf
	-- how many of a kind may be worn at once, as the game has it: 4 weapons, 5 accessories, 5 pieces of furniture, one of the rest
	local LIMIT = { w = 4, a = 5, b = 1, h = 1, p = 1 }
	local function kindOf(n) local x = n and ITEMS[E.nameOf(n)] return x and LIMIT[x.k] and x.k or "f" end
	local put
	E.equip = alone(function(name, on)
		local _, o = indexOf(name)
		if on and o and not o.on and o.name then
			-- make room first: the weakest of the same kind that isn't wanted comes off
			local kind, worn = kindOf(o.name), {}
			for _, x in ipairs(E.inventory()) do if x.on and x.name and kindOf(x.name) == kind then worn[#worn + 1] = E.nameOf(x.name) end end
			if #worn >= (LIMIT[kind] or 5) then
				local bn, bs = nil, math.huge
				for _, n in ipairs(worn) do
					local x = ITEMS[n]
					local s = (E.keep and E.keep[n] and 1e9 or 0) + (x and (x.d or x.p) or 0)
					if s < bs then bn, bs = n, s end
				end
				if bn then put(bn, false) end
			end
		end
		return put(name, on)
	end)
	put = function(name, on)
		local i, o = indexOf(name, on)
		if not i then return false, "not owned" end
		if o.on == on then return true end
		local main = showPage("Inventory")
		if not main then return false, "the inventory didn't open" end
		local r = turnTo(main, (i - 1) // 10 + 1)
		if not r then return false, "the page didn't turn" end
		local frame = main:FindFirstChild("ItemFrame")
		local label = frame and frame:FindFirstChild("NameLabel")
		if not E.press(r[(i - 1) % 10 + 1].b, function() return frame.Visible and label.Text == o.name end) then return false, "the item didn't open" end
		local done = E.press(frame:FindFirstChild("Equip"), function()
			local _
			local x = E.inventory()[i]
			if not x or x.id ~= o.id then _, x = indexOf(name, on) end
			return x and x.on == on
		end, 2)
		return done, not done and "it wouldn't " .. (on and "go on" or "come off") or nil
	end
	-- the recipe as the window shows it beats the wiki's
	local function readRecipe(name, frame)
		local d = frame:FindFirstChild("Description")
		local txt = d and d.Text or ""
		local r, cash = {}, nil
		for line in (txt:gsub("<[^>]+>", "") .. "\n"):gmatch("([^\n,]*)[\n,]") do
			line = line:gsub("^[%s%-•*]+", ""):gsub("%s+$", "")
			local c = line:match("^%$?([%d,]+)%s*[Cc]ash$") or line:match("^[Cc]ash:?%s*%$?([%d,]+)$") or line:match("^%$([%d,]+)$")
			if c then cash = tonumber((c:gsub(",", "")))
			elseif line ~= "" then
				local n, what = line:match("^(%d+)x?%s+(.+)$")
				if not n then what, n = line:match("^(.-)%s+x(%d+)$") end
				if not n then what, n = line:match("^(.-):%s*(%d+)$") end
				local c2 = what and P.canon(what)
				if c2 then r[#r + 1] = c2 r[#r + 1] = tonumber(n) end
			end
		end
		if #r >= 2 then
			local i = ITEMS[name]
			local was = i.r and i.r[1] or 0
			i.r = { cash or was, table.unpack(r) }
			E.prog.recipe[name] = i.r
			E.saveSoon()
			return true
		end
	end
	for n, r in pairs(E.prog.recipe) do if ITEMS[n] and type(r) == "table" and #r >= 3 then ITEMS[n].r = r end end
	E.craft = alone(function(name)
		local want = name:sub(1, 1) == "@" and P.PORTALS[name:sub(2)] or P.shown(name)
		local portal = not ITEMS[name] or ITEMS[name].k == "t"
		local main = showPage("Crafting")
		if not main then return false, "the crafting page didn't open" end
		local function find()
			for _, r in ipairs(rows(main)) do
				if r.name == want or r.name ~= "" and E.nameOf(r.name) == name or portal and r.name:lower():find(want:lower(), 1, true) then return r end
			end
		end
		local function search() send("craftsearch", { want }) return E.wait(2, find) end
		local r = search()
		if not r then
			-- portals and other things for the house are on their own list
			local tab = main:FindFirstChild("TypeFrame") and main.TypeFrame:FindFirstChild("FurnitureButton")
			tab = tab and tab:FindFirstChildWhichIsA("TextButton", true)
			if tab then WAYS[E.prog.press == "mouse" and "mouse" or "sent"](tab) task.wait(0.4) r = search() end
			local side = not r and at("Frame/INVFrame/SideBar/Crafting")
			if side then WAYS[E.prog.press == "mouse" and "mouse" or "sent"](side) task.wait(0.4) r = search() end
		end
		if not r then return false, "not on the crafting list" end
		local frame = main:FindFirstChild("ItemFrame")
		local label = frame and frame:FindFirstChild("NameLabel")
		local opened = r.name
		if not E.press(r.b, function() return frame.Visible and label.Text == opened end) then return false, "the item didn't open" end
		local before, cash = E.stat("Inventory").Value, E.cash()
		local had = E.have(name)
		local ok = E.press(frame:FindFirstChild("Craft"), function() return E.stat("Inventory").Value ~= before or E.cash() < cash end, 2.5)
		if ok then
			task.wait(0.3)
			if E.have(name) <= had and not portal then E.idsAt += 1 end
			return true
		end
		-- it wouldn't: look at what it really takes
		if ITEMS[name] and not portal and frame:FindFirstChild("Recipe") then
			WAYS[E.prog.press == "mouse" and "mouse" or "sent"](frame.Recipe)
			task.wait(0.5)
			if readRecipe(name, frame) then return false, "the recipe is different, planning again" end
		end
		return false, "the game wouldn't craft it"
	end)
	E.redeem = function(code)
		local before = E.stat("Inventory") and E.stat("Inventory").Value
		send("code", { code })
		return E.wait(3, function() return E.stat("Inventory").Value ~= before end) == true
	end
	-- each of the working codes once
	E.CODES = { { "SL1M3", "Slime Staff" }, { "Fumo", "Fumo" }, { "Honk", "Annoying Goose" }, { "1AM@", "Hollow Body" }, { "C1RCUSCL0WN", "Hollow Head" } }
	GF.redeemAll = function()
		local n = 0
		for _, c in ipairs(E.CODES) do
			if E.have(c[2]) < 1 then
				if E.redeem(c[1]) then n += 1 end
				task.wait(1)
			end
			E.prog.codes[c[1]] = true
		end
		E.saveSoon()
		notify("Codes", n > 0 and n .. " redeemed" or "Nothing new")
	end
	-- what came in since the start
	local first = nil
	E.gained = function()
		local own = E.owned()
		if not first and next(own) then first = own end
		local out = {}
		for n, q in pairs(own) do local d = q - (first and first[n] or 0) if d > 0 then out[#out + 1] = { n, d } end end
		table.sort(out, function(a, b) return a[1] < b[1] end)
		return out
	end
	GF.lootLines = function()
		local t = {}
		for _, g in ipairs(E.gained()) do t[#t + 1] = g[2] .. "x " .. P.shown(g[1]) if #t >= 14 then t[#t + 1] = "and more" break end end
		return #t > 0 and table.concat(t, "\n") or "Nothing yet"
	end
end

------------------------------------------------------------------------------------------------ moving
do
	GS.glide = 90
	-- Straight through the air at a set speed, a small step every frame. Collisions stay as they are: the game counts changes to them.
	local goal, face, on = nil, nil, false
	E.goal = function(pos, look) goal, face, on = pos, look, true end
	E.stop = function() goal, face, on = nil, nil, false end
	E.moving = function() return on end
	root:add(RunService.Heartbeat:Connect(function(dt)
		if not on or not goal then return end
		local _, hum, hrp = E.me()
		if not hrp or hum.SeatPart then return end
		local pos = hrp.Position
		local d = goal - pos
		local step = GS.glide * math.min(dt, 0.1)
		local to = d.Magnitude <= step and goal or pos + d.Unit * step
		local look = face and Vector3.new(face.X, to.Y, face.Z) or to + hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
		if (look - to).Magnitude < 0.1 then look = to + Vector3.zAxis end
		hrp.CFrame = CFrame.lookAt(to, look)
		hrp.AssemblyLinearVelocity, hrp.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end))
	E.near = function(pos, r)
		local _, _, hrp = E.me()
		return hrp and (hrp.Position - pos).Magnitude <= r
	end
end

------------------------------------------------------------------------------------------------ who's around
do
	local P = E.plan
	local FOES = DATA.foes
	local SKIP = { "OwnerTag", "AlliedSummon", "SummonedMinion", "SummonedCompanion" }
	local function read(m)
		if not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then return nil end
		local hum = m:FindFirstChildOfClass("Humanoid")
		local hrp = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m.PrimaryPart
		if not hum or not hrp or hum.Health <= 0 or not m:FindFirstChild("EnemyMain") then return nil end
		for _, k in ipairs(SKIP) do if m:FindFirstChild(k) or m:GetAttribute(k) ~= nil then return nil end end
		local foe = P.foeOf(m.Name)
		return { m = m, hum = hum, hrp = hrp, name = m.Name, foe = foe, hp = hum.Health, max = hum.MaxHealth,
			boss = m:FindFirstChild("MainBossTag") ~= nil or m:FindFirstChild("Boss") ~= nil or m:FindFirstChild("2ndBossForm") ~= nil or (foe and FOES[foe].boss) or false,
			safe = m:FindFirstChildOfClass("ForceField") ~= nil }
	end
	E.skip = setmetatable({}, { __mode = "k" })              -- left alone until then
	local list, atT = {}, -1
	E.foes = function()
		if os.clock() - atT < 0.2 then return list end
		atT, list = os.clock(), {}
		for _, m in ipairs(Workspace:GetChildren()) do
			local ok, f = pcall(read, m)
			if ok and f then list[#list + 1] = f end
		end
		return list
	end
	-- the biome: the one all the known foes have in common. Grasslands foes also turn up in others, so rarer ones count
	local BIO = DATA.biomes
	local seen, seenAt = "Grasslands", 0
	E.biome = function()
		if E.place() ~= "Main" then return nil end
		if os.clock() - seenAt < 1 then return seen end
		seenAt = os.clock()
		local score, any = {}, false
		for _, f in ipairs(E.foes()) do
			local v = f.foe and FOES[f.foe]
			if v then
				local n = 0
				for _, p in ipairs(v.at) do if BIO[p] then n += 1 end end
				for _, p in ipairs(v.at) do if BIO[p] then score[p] = (score[p] or 0) + 1 / n any = true end end
			end
		end
		if not any then return seen end
		local b, s = seen, (score[seen] or 0) + 0.2
		for p, v in pairs(score) do if v > s then b, s = p, v end end
		if b ~= seen then seen = b E.biomeAt = os.clock() elog("biome: " .. b) if GS.tellBiome and b ~= "Grasslands" then notify("Biome", b) end end
		return seen
	end
	E.biomeAt = os.clock()
	GS.tellBiome, GS.tellBoss, GS.tellMerchant = true, true, true
	-- bosses and the merchant, once each
	local told = setmetatable({}, { __mode = "k" })
	E.loop(2, "alerts", function()
		for _, f in ipairs(E.foes()) do
			if f.boss and not told[f.m] then told[f.m] = true if GS.tellBoss then notify("Boss", f.name .. " is here") end elog("boss: " .. f.name) end
		end
		E.merchant = nil
		for _, m in ipairs(Workspace:GetChildren()) do
			if m:IsA("Model") and m.Name:lower():find("merchant", 1, true) and not Players:GetPlayerFromCharacter(m) then
				E.merchant = m
				if not told[m] then told[m] = true if GS.tellMerchant then notify("Travelling Merchant", "Here for five minutes. Buying is up to you.") end end
			end
		end
	end)

	-- bosses beaten: the game's badges, and what fell while you were at it
	local BADGE = { Atlas = 2125763066, Hydra = 2125762160, Leviathan = 2125762196, ["Aurora Twins"] = 2125762445, ["Eye of the Storm"] = 2125763049,
		["Benedictus, the Avatar of Luminosity"] = 2125900093, ["Astaroth, the Monarch of Darkness"] = 2125900107, ["Alrasid, Archbishop of the Equinox"] = 2125902603,
		Gilgamesh = 2125902618, Basilisk = 2127964537, Starfarer = 2127971899, ["A.R.E.S."] = 2127971911, Creus = 2127971999, ["Zoog Mothership"] = 2143597120 }
	E.beaten = function(f)
		if FOES[f] and FOES[f].boss and not E.prog.beat[f] then E.prog.beat[f] = true E.saveSoon() elog("beaten: " .. f) E.replan = true end
	end
	task.spawn(function()
		local BS = game:GetService("BadgeService")
		for f, id in pairs(BADGE) do
			if FOES[f] and not E.prog.beat[f] then
				local ok, has = pcall(function() return BS:UserHasBadgeAsync(LocalPlayer.UserId, id) end)
				if ok and has then E.beaten(f) end
				task.wait(0.4)
			end
		end
		E.badges = true
	end)
end

------------------------------------------------------------------------------------------------ fighting
do
	GS.weaponMode, GS.dist, GS.height, GS.closeDist, GS.abilities, GS.accKeys, GS.camera, GS.retreat, GS.retreatAt, GS.backAt = "Learn", 28, 10, 5, true, true, true, true, 35, 80
	local P = E.plan
	local ITEMS = DATA.items
	local Mouse = LocalPlayer:GetMouse()
	local target, aimAt = nil, nil
	E.target = function() return target end

	-- the camera stands close to the target and is turned until the spot under the mouse is the target
	local STEP = "rebel_" .. randomName()
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local pos = aimAt
		if type(pos) == "function" then pos = pos() end
		local cam = Workspace.CurrentCamera
		local _, _, hrp = E.me()
		if not pos or not cam or not hrp or not GS.camera then return end
		local back = hrp.Position - pos
		local flat = back * Vector3.new(1, 0, 1)
		local dir = (flat.Magnitude > 0.5 and flat.Unit or Vector3.zAxis) * 0.8 + Vector3.new(0, 0.6, 0)
		local from = pos + dir.Unit * 12
		local m = UIS:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		local own = cam.CFrame:VectorToObjectSpace(ray.Direction).Unit
		local f = -Vector3.zAxis
		local axis, dot = f:Cross(own), math.clamp(f:Dot(own), -1, 1)
		local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(dot)) or CFrame.new()
		cam.CFrame = CFrame.lookAt(from, pos) * turn:Inverse()
	end)
	root:add(function() pcall(function() RunService:UnbindFromRenderStep(STEP) end) end)
	E.aim = function(v) aimAt = v end

	-- a weapon listens to the mouse object, or to the input service. Only the weapon's own listeners are called
	local FAKE_ON = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.Begin, KeyCode = Enum.KeyCode.Unknown }
	local FAKE_OFF = { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.End, KeyCode = Enum.KeyCode.Unknown }
	local cache = setmetatable({}, { __mode = "k" })
	local function listeners(tool)
		local c = cache[tool]
		if c and os.clock() - c.t < 10 then return c end
		c = { t = os.clock(), on = {}, off = {} }
		cache[tool] = c
		if not getconnections then return c end
		for k, sig in pairs({ on = UIS.InputBegan, off = UIS.InputEnded }) do
			local ok, list = pcall(getconnections, sig)
			for _, x in ipairs(ok and list or {}) do
				local ok2, src = pcall(function() return debug.info(x.Function, "s") end)
				if ok2 and type(src) == "string" and src:find("." .. tool.Name .. ".", 1, true) then c[k][#c[k] + 1] = x.Function end
			end
		end
		return c
	end
	local function call(list, input) for _, fn in ipairs(list) do task.spawn(pcall, fn, input, false) end end
	local function fire(sig, ...) if firesignal then pcall(firesignal, sig, ...) end end
	E.mouse = function(tool, down)
		local l = listeners(tool)
		if down then fire(Mouse.Button1Down) call(l.on, FAKE_ON) else fire(Mouse.Button1Up) call(l.off, FAKE_OFF) end
	end
	E.key = function(tool, k)
		fire(Mouse.KeyDown, k:lower())
		local code = Enum.KeyCode[k:upper()]
		local l = listeners(tool)
		call(l.on, { UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin, KeyCode = code })
		task.wait(0.1)
		fire(Mouse.KeyUp, k:lower())
		call(l.off, { UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.End, KeyCode = code })
	end
	-- hold the right tool
	E.hold = function(name)
		local ch, hum = E.me()
		if not ch then return nil end
		local function match(t) return t:IsA("Tool") and (t.Name == name or P.canon(t.Name) == name) end
		local now = ch:FindFirstChildOfClass("Tool")
		if now and match(now) then return now end
		for _, t in ipairs(LocalPlayer:FindFirstChildOfClass("Backpack"):GetChildren()) do
			if match(t) then
				hum:EquipTool(t)
				task.wait(0.55)
				return t.Parent == ch and t or nil
			end
		end
		return nil
	end
	-- the best weapon in the backpack
	E.bestWeapon = function()
		local bn, bd = nil, -1
		for _, at in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack") or false, LocalPlayer.Character or false }) do
			if at then for _, t in ipairs(at:GetChildren()) do
				local n = t:IsA("Tool") and P.canon(t.Name)
				local i = n and ITEMS[n]
				if i and i.k == "w" and not (GS.class ~= "Best Overall" and P.CLASSES[i.c] ~= GS.class) then
					local d = E.prog.measured[n] or i.d or 0
					if d > bd then bn, bd = n, d end
				end
			end end
		end
		if not bn and GS.class ~= "Best Overall" then local c = GS.class GS.class = "Best Overall" bn = E.bestWeapon() GS.class = c end
		return bn
	end

	-- Clicking fast suits some weapons, holding the button suits others. Both are tried for a while on something that lasts, and the
	-- better one is kept. The same figures tell the planner what a weapon really does
	local trial = { name = nil }
	local function mode(name)
		if GS.weaponMode == "Click" then return "tap" elseif GS.weaponMode == "Hold" then return "hold" end
		local w = E.prog.way[name]
		if w and w.tap and w.hold then return w.hold > w.tap * 1.05 and "hold" or "tap" end
		return w and w.tap and "hold" or "tap"
	end
	local function measure(name, how, dealt, sec)
		if trial.name ~= name or trial.how ~= how then trial = { name = name, how = how, d = 0, s = 0 } end
		trial.d += dealt trial.s += sec
		if trial.s < 12 or trial.d <= 0 then if trial.s < 25 then return end end
		local v = trial.d / trial.s
		local w = E.prog.way[name] or {}
		w[how] = w[how] and w[how] * 0.7 + v * 0.3 or v
		E.prog.way[name] = w
		-- what the weapon does by itself, without what's worn. Compared with the wiki's figure it also says how well it's going at all
		local i, worn = ITEMS[name], {}
		for _, o in ipairs(E.inventory()) do
			local n = o.on and o.name and P.canon(o.name)
			if n and ITEMS[n] and (ITEMS[n].k == "a" or ITEMS[n].k == "b" or ITEMS[n].k == "h") then worn[#worn + 1] = n end
		end
		if w.tap and w.hold and i and (i.d or 0) > 0 then
			local real = math.max(w.tap, w.hold) / P.mult(i.c, worn) / i.d
			-- does nothing in Rebel's hands, though others do: another weapon then. If none has hit anything yet, it's not the weapon
			if real < 0.01 then
				if E.prog.eff then E.prog.measured[name] = i.d * 0.1 E.replan = true else E.prog.way[name] = nil end
				trial = { name = nil }
				return
			end
			E.prog.eff = math.clamp((E.prog.eff or real) * 0.7 + real * 0.3, 0.15, 1.5)
			E.prog.measured[name] = i.d * math.clamp(real / E.prog.eff, 0.5, 2)
			E.replan = true
		end
		trial = { name = nil }
		E.saveSoon()
	end
	E.dps = function(name)
		local w = E.prog.way[name]
		return w and math.max(w.tap or 0, w.hold or 0) or nil
	end

	-- keys the worn things listen to: their scripts are called after them, e.g. "Mana ScarfEAbilityMain"
	local accAt = 0
	local function accessories(ch)
		if not GS.accKeys or not E.vim or os.clock() - accAt < 6 or UIS:GetFocusedTextBox() then return end
		accAt = os.clock()
		local done = {}
		for _, s in ipairs(ch:GetChildren()) do
			local k = s.Name:match("(%u)AbilityMain$")
			if k and not done[k] then
				done[k] = true
				pcall(function()
					E.vim:SendKeyEvent(true, Enum.KeyCode[k], false, game)
					task.wait(0.05)
					E.vim:SendKeyEvent(false, Enum.KeyCode[k], false, game)
				end)
			end
		end
	end

	-- stand where the weapon reaches, out of most foes' reach
	local function spot(f, i, hrp)
		local pos = f.hrp.Position
		local size = f.hrp.Size.Magnitude
		local flat = (hrp.Position - pos) * Vector3.new(1, 0, 1)
		flat = flat.Magnitude > 1 and flat.Unit or Vector3.zAxis
		if i and i.c == "Me" then return pos + flat * (GS.closeDist + size * 0.3) + Vector3.new(0, 1, 0) end
		return pos + flat * GS.dist + Vector3.new(0, GS.height, 0)
	end
	E.hurt = function()
		local _, hum = E.me()
		return hum and hum.Health / math.max(hum.MaxHealth, 1) * 100 or 0
	end
	local resting = false
	-- one foe, until it's gone, you are, or `stop` says so
	E.fight = function(f, stop)
		target = f
		local name, down, downAt = nil, false, 0
		local lastHp, lastT, keyAt = f.hum.Health, os.clock(), 0
		local began, best, hitAt = os.clock(), f.hum.Health, os.clock()
		local why = "left"
		aimAt = function() return f.hrp.Parent and f.hrp.Position or nil end
		while E.alive() do
			local ch, hum, hrp = E.me()
			if not ch then why = "you fell" break end
			if f.hum.Health <= 0 or not f.m.Parent then why = "gone" break end
			if stop and stop() then break end
			local hurt = E.hurt()
			if GS.retreat and hurt < GS.retreatAt then resting = true elseif hurt >= GS.backAt then resting = false end
			if resting then
				E.goal(f.hrp.Position + Vector3.new(0, 140, 0), f.hrp.Position)
				E.doing = "Healing up, then back to " .. f.name
				lastT = os.clock()
				hitAt = os.clock()
				if down then local t = ch:FindFirstChildOfClass("Tool") if t then E.mouse(t, false) end down = false end
				task.wait(0.1)
			else
				name = name or E.bestWeapon()
				if not name then why = "no weapon" break end
				local tool = E.hold(name)
				local i = ITEMS[name]
				if tool then
					E.goal(spot(f, i, hrp), f.hrp.Position)
					local range = i.c == "Me" and GS.closeDist + 14 or GS.dist + GS.height + 25
					local now = os.clock()
					if E.near(f.hrp.Position, range) then
						local how = mode(name)
						local len = how == "hold" and math.max(1.2, (i.ch or 0) + 0.15) or i.ch and i.ch + 0.15 or 0.08
						if not down then E.mouse(tool, true) down, downAt = true, now
						elseif now - downAt >= len then E.mouse(tool, false) down = false end
						if GS.abilities and i.ab and now - keyAt > 1.5 and not down then
							keyAt = now
							for k in i.ab:gmatch(".") do E.key(tool, k) end
						end
						accessories(ch)
						local hp = f.hum.Health
						if now > lastT then measure(name, how, math.clamp(lastHp - hp, 0, f.max), now - lastT) end
						lastHp, lastT = hp, now
						if hp < best - 0.5 then best, hitAt = hp, now end
						-- 25 seconds without a scratch: something is in the way
						if now - hitAt > 25 and not f.m:FindFirstChildOfClass("ForceField") then why = "no effect" break end
					else lastHp, lastT = f.hum.Health, now end
				end
				E.doing = "Fighting " .. f.name .. " (" .. E.short(f.hum.Health) .. " left)"
				task.wait(0.03)
			end
			if os.clock() - began > 1500 then why = "too long" break end
		end
		local ch = LocalPlayer.Character
		local t = ch and ch:FindFirstChildOfClass("Tool")
		if down and t then E.mouse(t, false) end
		target, aimAt = nil, nil
		if why == "gone" then
			E.kills = (E.kills or 0) + 1
			if f.boss and f.foe and f.hum.Health <= 0 then E.beaten(f.foe) end
		end
		if why == "no effect" then E.skip[f.m] = os.clock() + 60 end
		return why
	end
end

------------------------------------------------------------------------------------------------ mining
do
	GS.minePick = "What the Plan Needs"
	local P = E.plan
	local ITEMS = DATA.items
	GF.ORES = { "What the Plan Needs", "Everything" }
	do
		local l = {}
		for n, i in pairs(ITEMS) do for _, s in ipairs(i.s or {}) do if s[1] == "@ore" then l[#l + 1] = n break end end end
		table.sort(l)
		for _, n in ipairs(l) do GF.ORES[#GF.ORES + 1] = n end
	end
	local function read(m)
		if not m:IsA("Model") or not m:FindFirstChild("MineralMain") then return nil end
		local p = m:FindFirstChild("Properties")
		local hp, tough = p and p:FindFirstChild("Hitpoint"), p and p:FindFirstChild("Toughness")
		local part = m:FindFirstChild("Mineral") or m:FindFirstChild("Rock") or m.PrimaryPart
		if not hp or not part or hp.Value <= 0 then return nil end
		return { m = m, hp = hp, tough = tough and tough.Value or 0, part = part, name = P.canon(m.Name) or m.Name }
	end
	E.ores = function()
		local out = {}
		for _, m in ipairs(Workspace:GetChildren()) do
			local ok, o = pcall(read, m)
			if ok and o then out[#out + 1] = o end
		end
		return out
	end
	E.bestPick = function()
		local bn, bp = nil, -1
		for n, q in pairs(E.owned()) do local i = q > 0 and ITEMS[n] if i and i.k == "p" and i.p > bp then bn, bp = n, i.p end end
		return bn, bp
	end
	-- the nearest ore that's wanted (or any), as long as the pickaxe is strong enough
	E.pickOre = function(want)
		local _, power = E.bestPick()
		local _, _, hrp = E.me()
		if not hrp then return nil end
		local bo, bs = nil, math.huge
		for _, o in ipairs(E.ores()) do
			if o.tough <= power and (E.skip[o.m] or 0) < os.clock() and (not want or want[o.name]) then
				local s = (o.part.Position - hrp.Position).Magnitude + o.hp.Value * 4
				if s < bs then bo, bs = o, s end
			end
		end
		return bo
	end
	E.mine = function(o, stop)
		local name = E.bestPick()
		if not name then return "no pickaxe" end
		local _, x = E.indexOf(name)
		if x and not x.on then
			E.doing = "Putting on the " .. name
			E.equip(name, true)
			task.wait(0.5)
		end
		local began, last, hitAt = os.clock(), o.hp.Value, os.clock()
		local why = "left"
		E.aim(function() return o.part.Parent and o.part.Position or nil end)
		while E.alive() do
			local ch, _, hrp = E.me()
			if not ch then why = "you fell" break end
			if not o.m.Parent or o.hp.Value <= 0 then why = "gone" break end
			if stop and stop() then break end
			local tool = E.hold(name)
			if not tool then why = "no pickaxe" break end
			local pos = o.part.Position
			local flat = (hrp.Position - pos) * Vector3.new(1, 0, 1)
			flat = flat.Magnitude > 1 and flat.Unit or Vector3.zAxis
			-- the swing hits what's right in front
			E.goal(pos + flat * (math.max(o.part.Size.X, o.part.Size.Z) / 2 + 2) + Vector3.new(0, 1.5, 0), pos)
			if E.near(pos, 12) then E.mouse(tool, true) task.wait(0.06) E.mouse(tool, false) else hitAt = os.clock() end
			if o.hp.Value < last then last, hitAt = o.hp.Value, os.clock() end
			if os.clock() - hitAt > 10 then why = "no effect" E.skip[o.m] = os.clock() + 180 break end
			if os.clock() - began > 90 then break end
			E.doing = "Mining " .. P.shown(o.name)
			task.wait(0.05)
		end
		E.aim(nil)
		if why == "gone" then E.mined = (E.mined or 0) + 1 end
		return why
	end
end

------------------------------------------------------------------------------------------------ getting around
do
	GS.friendsOnly = true
	local P = E.plan
	local PUBLIC = { Main = true, Caverns = true, Beneath = true }
	local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local Party = Remotes and Remotes:FindFirstChild("PartySystem")
	local Ask = Party and Party:FindFirstChild("PartyFunction")
	local Told = Party and Party:FindFirstChild("PartyEvent")
	-- a place that said no is left alone for a while; the planner goes round it
	E.shut = {}
	E.isShut = function(p) return (E.shut[p] or 0) > os.clock() end
	local said, offered = nil, nil
	if Told then
		root:add(Told.OnClientEvent:Connect(function(kind, data)
			if kind == "createPrompt" then offered = type(data) == "table" and data.subplace or true end
			if kind == "error" or kind == "teleportFail" then said = type(data) == "table" and tostring(data.msg or "") or "refused" elog("party: " .. said) end
		end))
	end
	-- given up on after 12 seconds, so nothing waits forever
	local function ask(...)
		if not Ask then return nil end
		local args, done, res = table.pack(...), false, nil
		task.spawn(function()
			local ok, v = pcall(function() return Ask:InvokeServer(table.unpack(args, 1, args.n)) end)
			res, done = ok and v or nil, true
		end)
		E.wait(12, function() return done end)
		return res
	end
	-- the pad of a place: yours, or anyone's
	local function pad(place)
		for _, m in ipairs(CollectionService:GetTagged("TeleporterPad")) do
			if m:GetAttribute("SubplaceName") == place and m:IsDescendantOf(Workspace) then return m end
		end
	end
	E.pad = pad
	local function go(place)
		said = nil
		if PUBLIC[place] then
			local r = ask("joinPublicServer", { subplace = place })
			return r and r ~= 0 and not said
		end
		local old = ask("createParty", { subplace = place, settings = { FriendsOnly = GS.friendsOnly, Visual = true } })
		if not old or old == 0 or said then return false end
		task.wait(1)
		local r = ask("joinSubplace", {})
		if not r or r == 0 then ask("leaveParty", {}) return false end
		return not said
	end
	-- a portal you own but haven't put up: furniture is put down by holding it and clicking a spot in your house
	E.home = function()
		local b = Workspace:FindFirstChild("Bases")
		for _, m in ipairs(b and b:GetChildren() or {}) do
			local o = m:FindFirstChild("owner")
			if o and o.Value == LocalPlayer then return m end
		end
	end
	E.putUp = function(place)
		local id, home = "@" .. place, E.home()
		local base = E.stat("Base")
		local _, o = E.indexOf(id)
		if not o or not home or not base or E.place() ~= "Main" then return false end
		E.doing = "Putting up the portal to " .. P.place(place)
		if not o.on and not E.equip(id, true) then return false end
		local tool = nil
		E.wait(3, function() tool = E.hold(o.name) return tool end)
		local mid = home:FindFirstChild("objects") and home.objects:FindFirstChild("center")
		if not tool or not mid then return false end
		local before = base.Value
		local mouse = LocalPlayer:GetMouse()
		-- free spots, from the middle outwards
		for ring = 0, 3 do
			for k = 0, ring == 0 and 0 or 7 do
				local a = k * math.pi / 4
				local p = mid.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * ring * 6
				E.goal(p + Vector3.new(5, 3, 5), p)
				E.aim(p)
				E.wait(12, function() return E.near(p, 9) end)
				task.wait(0.25)
				if firesignal then pcall(firesignal, mouse.Button1Down) task.wait(0.05) pcall(firesignal, mouse.Button1Up) end
				pcall(function() tool:Activate() end)
				if E.wait(0.7, function() return base.Value ~= before end) then E.aim(nil) E.stop() E.replan = true return true end
				if not E.alive() then return false end
			end
		end
		E.aim(nil)
		E.stop()
		return false
	end
	-- some places open from something you hold: use it, and the game offers the party
	local HELD = { ["Mysterious Teleporter"] = true, ["Miniaturized Teleporter"] = true, ["Mysterious Artifact"] = true }
	local function useHeld(place)
		local n = P.DOORS[place] and P.DOORS[place].item
		if not HELD[n] or E.have(n) < 1 then return false end
		local _, o = E.indexOf(n)
		if o and not o.on then E.equip(n, true) end
		local tool = nil
		E.wait(3, function() tool = E.hold(n) return tool end)
		if not tool then return false end
		offered = nil
		E.mouse(tool, true) task.wait(0.05) E.mouse(tool, false)
		pcall(function() tool:Activate() end)
		return E.wait(3, function() return offered end) ~= nil
	end
	local function toPad(m)
		E.goal(m:GetPivot().Position + Vector3.new(0, 3, 0))
		E.wait(25, function() return E.near(m:GetPivot().Position, 6) end)
		task.wait(1.5)
		E.stop()
	end
	E.travel = function(place)
		if E.place() == place then return true end
		E.doing = "On the way to " .. P.place(place)
		elog("travel: " .. place)
		if GF.handOver then GF.handOver() end
		pcall(GF.saveConfig)
		E.saveSoon()
		E.saveNow()
		local here = E.place()
		-- dungeons start from the main island, The Beneath from The Caverns or the island
		if here ~= "Main" and not PUBLIC[place] then place = "Main" end
		local m = pad(place)
		if not PUBLIC[place] then
			if not m and E.have("@" .. place) > 0 and E.putUp(place) then E.wait(3, function() m = pad(place) return m end) end
			if m then toPad(m) else useHeld(place) end
		end
		local ok = go(place)
		if not ok and PUBLIC[place] and m then toPad(m) ok = go(place) end
		if not ok and place == "Main" then
			ok = pcall(function() TeleportService:Teleport(MAIN, LocalPlayer) end)
		end
		if ok then
			-- the move itself: this script ends with the server
			local t = os.clock()
			while E.alive() and os.clock() - t < 45 do task.wait(0.5) end
			said = said or "nothing happened"
		end
		E.shut[place] = os.clock() + 900
		E.replan = true
		if not m and E.have("@" .. place) > 0 then notify(P.place(place), "You have the portal, but it couldn't be put up. Place it in your house yourself, then it goes on.")
		else notify(P.place(place), "Couldn't get in" .. (said and said ~= "" and ": " .. said or "") .. ". Trying again in 15 minutes.") end
		return false
	end
	GF.goMain = function() E.travel("Main") end
	GF.goCaverns = function() E.travel("Caverns") end
	GF.goBeneath = function() E.travel("Beneath") end
end

------------------------------------------------------------------------------------------------ the plan
-- Works out the best build, the next step towards it, and what's still missing for that step, from what you own right now.
do
	GS.class, GS.goal = "Best Overall", ""
	local P = E.plan
	local ITEMS, FOES = DATA.items, DATA.foes
	GF.CLASSES = { "Best Overall", "Melee", "Ranger", "Mage", "Summoner", "Gambler" }
	local CODE = {}
	for k, v in pairs(P.CLASSES) do CODE[v] = k end
	local BASE = { cavernsteleporter = "Caverns", khrysosteleporter = "KhrysosTemple", solarteleporter = "CreusArena", ringoffireteleporter = "RingOfFire", eosteleporter = "EyeOfTheStorm",
		blueseateleporter = "BlueSea", atlasteleporter = "OmensOfWar", auroraglacierteleporter = "AuroraGlacier" }
	E.prog.lost = E.prog.lost or {}
	E.state = function()
		local placed, shut = { Caverns = true, Beneath = true }, {}
		local b = E.stat("Base")
		if b then for n, p in pairs(BASE) do if b.Value:find('"' .. n .. '"', 1, true) then placed[p] = true end end end
		-- someone else's open portal is as good as your own, until it says no
		for p in pairs(P.DOORS) do
			if E.pad(p) then placed[p] = true end
			if E.isShut(p) then shut[p] = true end
		end
		return { inv = (E.owned()), beat = table.clone(E.prog.beat), rank = E.rank(), cash = E.cash(), placed = placed, shut = shut, lost = E.prog.lost, dps = 0 }
	end
	E.opts = function() return { class = CODE[GS.class], measured = E.prog.measured, eff = E.prog.eff or 0.6, want = GS.goal ~= "" and GS.goal or nil } end
	E.best = function()
		local own, o = E.owned(), E.opts()
		local lo = P.loadout(own, o)
		-- nothing of your class yet: then the best there is
		if not lo.weapon and o.class then o.class = nil lo = P.loadout(own, o) end
		return lo
	end
	E.power = function() local lo = E.best() return math.max(lo.dps * (E.prog.eff or 0.6), 1) end

	local plan, todo, keyWas, todoKey, todoAt = nil, nil, nil, nil, 0
	E.route = function() return plan end
	E.now = function() return plan and plan[1], todo end
	-- something was made: what's left has to be looked at again before the next move
	E.stale = function() todo, todoKey = nil, nil end
	local function key()
		local t = {}
		for n in pairs(E.owned()) do local i = ITEMS[n] if i and (i.k == "w" or i.k == "a" or i.k == "b" or i.k == "h" or i.k == "p") then t[#t + 1] = n end end
		table.sort(t)
		return table.concat(t, ",") .. "|" .. GS.class .. "|" .. GS.goal
	end
	E.loop(1, "plan", function()
		if E.loading() or #E.inventory() == 0 then return end
		local _, blank = E.owned()
		if blank > (E.blankSeen or 0) then return end
		local k = key()
		if not plan or k ~= keyWas or E.replan or os.clock() - plan.at > 900 then
			keyWas, E.replan = k, false
			E.planning = true
			local ok, r = pcall(P.route, E.state(), E.opts(), task.wait)
			E.planning = false
			if not ok then error(r, 0) end
			r.at = os.clock()
			plan, todoKey = r, nil
			E.planAt = (E.planAt or 0) + 1
		end
		-- what's missing for the step in hand
		local tk = tostring(E.invAt) .. "|" .. tostring(E.planAt)
		if plan[1] and (tk ~= todoKey or os.clock() - todoAt > 20) then
			todoKey, todoAt = tk, os.clock()
			local st = E.state()
			st.dps = E.power()
			if (st.inv[plan[1].item] or 0) > 0 then E.replan = true return end
			local t = P.todo(st, plan[1].item)
			todo = t.t < math.huge and t or nil
			if not todo then E.replan = true end
			-- a few steps ahead, so that nothing useful is passed by
			local want = {}
			for s = math.min(#plan, 6), 1, -1 do
				for _, o in ipairs(s == 1 and todo or plan[s].todo) do
					if o.foe then want[o.foe] = s == 1 and 10 or math.max(want[o.foe] or 0, 3)  end
				end
			end
			E.wanted = want
		end
	end)
	E.wanted = {}

	-------- in words
	local function mark(b) return b and "✓ " or "·  " end
	local function dress(lo, owned)
		local t = {}
		local function line(what, n) if n then t[#t + 1] = (owned and mark((owned[n] or 0) > 0) or "") .. what .. P.shown(n) end end
		line("Weapon: ", lo.weapon) line("Armour: ", lo.armour) line("Helmet: ", lo.helmet)
		for _, n in ipairs(lo.accs) do line("Accessory: ", n) end
		return table.concat(t, "\n")
	end
	GF.goalLines = function()
		local lo = P.final(E.opts())
		return P.CLASSES[lo.class] .. "\n" .. dress(lo, (E.owned()))
	end
	GF.goalLine = function()
		local lo, own, n, all = P.final(E.opts()), E.owned(), 0, 0
		for _, x in ipairs({ lo.weapon, lo.armour or false, lo.helmet or false, table.unpack(lo.accs) }) do if x then all += 1 if (own[x] or 0) > 0 then n += 1 end end end
		return n .. " of " .. all .. " parts, " .. E.short(lo.dps) .. " damage a second"
	end
	GF.wearLines = function() return dress(E.best()) end
	GF.powerLine = function() return "about " .. E.short(E.power()) .. " a second" end
	GF.stepLine = function()
		if E.planning and not plan then return "Working it out" end
		if not plan then return "Waiting for your inventory" end
		local s = plan[1]
		if not s then return plan.wall and "Nothing in reach" or "Nothing left to improve" end
		return P.shown(s.item) .. ", about " .. E.clock(todo and todo.t or s.t)
	end
	GF.whyLine = function()
		local s = plan and plan[1]
		if not s then return "-" end
		if GS.goal == s.item then return "You asked for it" end
		if s.dps > s.dps0 * 1.005 then return ("Damage %s to %s"):format(E.short(s.dps0), E.short(s.dps)) end
		if s.hp > s.hp0 + 1 then return ("Health %d to %d"):format(s.hp0, s.hp) end
		return "Part of the final build"
	end
	GF.todoLines = function()
		if not todo or #todo == 0 then return "-" end
		local t = {}
		for i, o in ipairs(todo) do
			t[#t + 1] = i .. ". " .. P.say(o)
			if #t >= 14 and #todo > 15 then t[#t + 1] = "and " .. #todo - i .. " more" break end
		end
		if todo.cash > E.cash() then t[#t + 1] = "Cash still needed: " .. E.short(todo.cash - E.cash()) end
		return table.concat(t, "\n")
	end
	GF.routeLines = function()
		if not plan then return "Working it out" end
		local t = {}
		for i, s in ipairs(plan) do
			t[#t + 1] = ("%d. %s%s  (%s%s)"):format(i, P.shown(s.item), s.part and " ★" or "", E.clock(s.t), s.dps > s.dps0 * 1.005 and ", damage " .. E.short(s.dps) or "")
			if #t >= 40 then t[#t + 1] = "and " .. #plan - i .. " more" break end
		end
		if plan.wall then t[#t + 1] = ("After that %s is too strong: it takes about %s damage a second (for %s)"):format(tostring(plan.wall.foe), E.short(plan.wall.dps), P.shown(plan.wall.item)) end
		return #t > 0 and table.concat(t, "\n") or "Nothing left to improve"
	end
	GF.routeLine = function() return plan and (#plan .. " steps, about " .. E.clock(plan.total)) or "Working it out" end
	GF.replan = function() E.replan = true end

	-------- looking something up
	GS.look = ""
	local function find(txt)
		txt = tostring(txt or "")
		if txt == "" then return nil end
		local c = P.canon(txt)
		if c then return c end
		local l, best = txt:lower(), nil
		for n in pairs(ITEMS) do
			local s = P.shown(n)
			if s:lower():find(l, 1, true) and (not best or #s < #P.shown(best) or #s == #P.shown(best) and n < best) then best = n end
		end
		return best
	end
	E.find = find
	local lookKey, lookText = nil, "-"
	GF.lookLines = function()
		local n = find(GS.look)
		if GS.look == "" then return "Type a name above." end
		if not n then return "Nothing by that name that can still be had." end
		local k = n .. "|" .. tostring(E.invAt) .. "|" .. tostring(E.planAt)
		if k == lookKey then return lookText end
		lookKey = k
		local i, t = ITEMS[n], { P.shown(n) .. ", you have " .. E.have(n) }
		for _, s in ipairs(i.s or {}) do t[#t + 1] = "· " .. P.say({ act = "get", item = n, n = 1, src = s, foe = FOES[s[1]] and s[1], place = FOES[s[1]] and FOES[s[1]].at[1] or s[2] }) end
		if i.r then
			local r = { E.short(i.r[1]) .. " cash" }
			for x = 2, #i.r, 2 do r[#r + 1] = i.r[x + 1] .. "x " .. P.shown(i.r[x]) .. " (" .. math.min(E.have(i.r[x]), i.r[x + 1]) .. ")" end
			t[#t + 1] = "· Craft: " .. table.concat(r, ", ")
		end
		local st = E.state()
		st.dps = E.power()
		local inv = table.clone(st.inv)
		inv[n] = nil
		local C = P.solve(st)
		local o = P.todo(st, n, 1, inv, C)
		if o.t < math.huge then
			t[#t + 1] = "From here, about " .. E.clock(o.t) .. ":"
			for x, e in ipairs(o) do t[#t + 1] = x .. ". " .. P.say(e) if x >= 16 then t[#t + 1] = "and " .. #o - x .. " more" break end end
		else
			local w = P.shortOf(st, n, C)
			t[#t + 1] = w.foe and ("Not yet: %s takes about %s damage a second."):format(w.foe, E.short(w.dps)) or "No way there from here yet."
		end
		lookText = table.concat(t, "\n")
		return lookText
	end
	GF.goalWish = function() return GS.goal == "" and "The best build" or P.shown(GS.goal) end
	GF.setGoal = function()
		local n = find(GS.look)
		if not n then notify("Goal", "Type an item's name first") return end
		if not P.all[n] then notify("Goal", "That isn't something to wear or fight with") return end
		GS.goal = n
		if GF.markDirty then GF.markDirty() end
		notify("Goal", P.shown(n))
	end
	GF.dropGoal = function() GS.goal = "" if GF.markDirty then GF.markDirty() end notify("Goal", "The best build") end
	GF.craftLook = function()
		local n = find(GS.look)
		if not n or not ITEMS[n].r then notify("Craft", "That can't be crafted") return end
		local ok, why = E.craft(n)
		notify("Craft", ok and P.shown(n) .. " crafted" or tostring(why))
	end
end

------------------------------------------------------------------------------------------------ wearing and crafting
do
	GS.autoEquip, GS.autoCraft, GS.autoCodes = true, true, true
	local P = E.plan
	local ITEMS = DATA.items
	-- put on the best of what you own; what's worn instead comes off first
	local failed = {}
	E.wear = function()
		local lo = E.best()
		local pick = E.bestPick()
		local should = {}
		for _, n in ipairs({ lo.weapon or false, lo.armour or false, lo.helmet or false, pick or false, table.unpack(lo.accs) }) do if n then should[n] = true end end
		E.keep = should
		local on, off = {}, {}
		for _, o in ipairs(E.inventory()) do
			local n = o.name and E.nameOf(o.name)
			local i = n and ITEMS[n]
			if i and (failed[n] or 0) < os.clock() then
				if should[n] and not o.on then on[n] = true
				elseif not should[n] and o.on and (i.k == "a" or i.k == "b" or i.k == "h") then off[#off + 1] = n
				elseif should[n] and o.on then on[n] = nil end
			end
		end
		-- worn things only come off for something better of the same kind
		local kinds = {}
		for n in pairs(on) do kinds[ITEMS[n].k] = true end
		local did = 0
		for _, n in ipairs(off) do if kinds[ITEMS[n].k] then E.doing = "Taking off " .. P.shown(n) if E.equip(n, false) then did += 1 else failed[n] = os.clock() + 120 end end end
		for n in pairs(on) do
			E.doing = "Putting on " .. P.shown(n)
			local ok, why = E.equip(n, true)
			if ok then did += 1 else failed[n] = os.clock() + 120 elog("equip " .. n .. ": " .. tostring(why)) end
		end
		return did
	end
	E.needsWear = function()
		local lo = E.best()
		local worn = {}
		for _, o in ipairs(E.inventory()) do if o.on and o.name then worn[P.canon(o.name) or o.name] = true end end
		for _, n in ipairs({ lo.weapon or false, lo.armour or false, lo.helmet or false, E.bestPick() or false, table.unpack(lo.accs) }) do
			if n and not worn[n] and (failed[n] or 0) < os.clock() then return true end
		end
		return false
	end
	GF.wearNow = function() table.clear(failed) local n = E.wear() notify("Best Gear", n > 0 and n .. " changes" or "Already on") end

	-- the first thing of the plan that can be made right now
	local refused = {}
	E.craftable = function()
		local _, todo = E.now()
		local own, cash = E.owned(), E.cash()
		for _, o in ipairs(todo or {}) do
			local r = o.act == "craft" and ITEMS[o.item].r
			if r and cash >= r[1] and (refused[o.item] or 0) < os.clock() then
				local ok = true
				for k = 2, #r, 2 do if (own[r[k]] or 0) < r[k + 1] then ok = false break end end
				if ok then return o.item end
			end
		end
	end
	E.make = function(n)
		E.doing = "Crafting " .. P.shown(n)
		local ok, why = true, nil
		-- every portal is made from an empty one, 10 cash, from the same list
		if n:sub(1, 1) == "@" and E.have("Inactive Teleporter") < 1 then ok, why = E.craft("Inactive Teleporter") task.wait(0.5) E.learnNames() end
		if ok then ok, why = E.craft(n) end
		elog("craft " .. n .. ": " .. (ok and "done" or tostring(why)))
		if ok then
			E.stale()
			-- something new without a name yet would be made again and again
			local _, blank = E.owned()
			if blank > (E.blankSeen or 0) then E.learnNames() end
			if n:sub(1, 1) == "@" then E.learnNames() E.replan = true end
			notify("Crafted", P.shown(n))
		else
			refused[n] = os.clock() + 120
			E.replan = true
			notify("Craft " .. P.shown(n), tostring(why))
		end
		return ok
	end
end

------------------------------------------------------------------------------------------------ autopilot
do
	GS.farm, GS.fightHere, GS.fightWhat, GS.mineHere, GS.runs, GS.dungeon, GS.skipTalk, GS.tooStrong = false, false, "Everything", false, false, "Aurora Glacier", true, false
	local P = E.plan
	local FOES, BIO, ITEMS = DATA.foes, DATA.biomes, DATA.items
	GF.FIGHT = { "Everything", "Only Bosses", "What the Plan Needs" }
	GF.DUNGEONS = {}
	local BYNAME = {}
	for id, d in pairs(P.DOORS) do if id ~= "Caverns" and id ~= "Beneath" then GF.DUNGEONS[#GF.DUNGEONS + 1] = d.name BYNAME[d.name] = id end end
	table.sort(GF.DUNGEONS)
	E.doing = nil
	local function active() return GS.farm or GS.runs or GS.mineHere or GS.fightHere end
	E.active = active

	-- the foe worth most right now: what the plan needs, then bosses that can fall, then whatever is close
	local function pick(what, limit)
		local _, _, hrp = E.me()
		if not hrp then return nil end
		local dps = E.power()
		local bf, bs = nil, -math.huge
		for _, f in ipairs(E.foes()) do
			local want = f.foe and E.wanted[f.foe] or 0
			local long = f.hp / dps
			local ok = (E.skip[f.m] or 0) < os.clock() and (GS.tooStrong or limit == false or long < P.LIMIT * 1.6)
			if what == "Only Bosses" and not f.boss or what == "What the Plan Needs" and want == 0 then ok = false end
			if ok then
				local s = want * 100 + (f.boss and 250 or 0) - (f.hrp.Position - hrp.Position).Magnitude / 4 - math.min(long, 600) / 4 - (f.safe and 2000 or 0)
				if s > bs then bf, bs = f, s end
			end
		end
		return bf
	end
	local falls = { n = 0, at = 0 }
	-- one fight; a better target or being told otherwise ends it
	local function fight(f, still)
		local since = os.clock()
		local why = E.fight(f, function()
			if not still() then return true end
			if os.clock() - since > 4 and not f.boss then
				since = os.clock()
				local b = pick(GS.farm and "Everything" or GS.fightWhat)
				if b and b.m ~= f.m and b.boss then return true end
			end
			return false
		end)
		if why == "you fell" then
			falls.n += 1
			E.falls = (E.falls or 0) + 1
			elog("fell to " .. f.name)
			-- three times against the same: it waits until there's a good deal more damage
			E.fellTo = E.fellTo or {}
			local k = f.foe or f.name
			E.fellTo[k] = (E.fellTo[k] or 0) + 1
			if f.boss and f.foe and E.fellTo[k] >= 3 then
				E.fellTo[k] = 0
				E.prog.lost[f.foe] = E.power()
				E.skip[f.m] = os.clock() + 1200
				E.saveSoon()
				E.replan = true
				notify(f.name, "Too strong for now. Getting stronger first.")
			end
			E.stop()
			E.wait(15, E.me)
			task.wait(1)
		end
		return why
	end

	-- the island: fight what's there, wanted things first
	local function roam(what, still, idle)
		local f = pick(what)
		if f then fight(f, still) return true end
		E.stop()
		E.doing = idle or "Waiting for enemies"
		task.wait(0.5)
		return false
	end

	-- a dungeon from the first wave to the last boss, then home
	local run = nil
	local function say(txt)
		pcall(function()
			local ch = game:GetService("TextChatService"):FindFirstChild("TextChannels")
			local g = ch and ch:FindFirstChild("RBXGeneral")
			if g then g:SendAsync(txt) end
		end)
	end
	local function dungeon(place, still)
		if not run or run.place ~= place then run = { place = place, at = os.clock(), quiet = os.clock(), boss = P.DOORS[place] and P.DOORS[place].boss, falls = 0 } end
		local f = pick("Everything", false)
		if f then
			run.fought = true
			run.quiet = os.clock()
			if fight(f, still) == "you fell" then run.falls += 1 end
			run.quiet = os.clock()
			if f.foe and f.foe == run.boss and f.hum.Health <= 0 then run.won = true end
			if run.falls >= 3 then
				E.prog.lost[place] = E.power()
				E.saveSoon()
				notify(P.place(place), "Fell three times. Back when there's more damage.")
				run = nil
				E.travel("Main")
			end
			return
		end
		E.stop()
		local still_ = os.clock() - run.quiet
		if place == "Null" then
			E.doing = "Staying alive in Null, " .. E.clock(os.clock() - run.at)
			if os.clock() - run.at > 330 then run = nil E.travel("Main") end
			task.wait(1)
			return
		end
		E.doing = run.won and "Done here, going home" or "Waiting for the next wave"
		if GS.skipTalk and still_ > 3 and os.clock() - (run.said or 0) > 20 then run.said = os.clock() say("/skipall") end
		if run.won and still_ > 15 or still_ > (run.fought and 90 or 150) then
			E.runsDone = (E.runsDone or 0) + (run.won and 1 or 0)
			run = nil
			E.travel("Main")
		end
		task.wait(0.5)
	end

	-- mining in the caverns; `want` is a list of ores, or nothing for all of them
	local function mine(want, still)
		local function hurt() return GS.retreat and E.hurt() < GS.retreatAt end
		if hurt() then
			-- something bites: it goes first, or, if it's too strong, you wait out of its reach
			local f = pick("Everything")
			if f and E.near(f.hrp.Position, 90) then fight(f, still) return true end
			local _, _, hrp = E.me()
			local up = hrp and hrp.Position + Vector3.new(0, 100, 0)
			E.doing = "Healing up"
			E.wait(60, function() if up then E.goal(up) end return E.hurt() >= GS.backAt or not still() end)
			return true
		end
		-- the spots stay taken until somebody mines them, so without a wanted one the others make room for it
		local o = E.pickOre(want) or want and E.pickOre(nil)
		if o then E.dryFrom = nil E.mine(o, function() return not still() or hurt() end) return true end
		-- only ore that's too hard, or none at all: something else first, and another try later (often on another server)
		E.dryFrom = E.dryFrom or os.clock()
		if os.clock() - E.dryFrom > 45 then E.dryFrom, E.dryTill = nil, os.clock() + 240 end
		-- none in sight: have a look round the places where they grow
		local spots = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("OreSpots")
		local l, full = {}, {}
		for _, s in ipairs(spots and spots:GetChildren() or {}) do
			if s:IsA("BasePart") then
				l[#l + 1] = s
				local o = s:FindFirstChild("Occupied")
				if o and o.Value then full[#full + 1] = s end
			end
		end
		if #full > 0 then l = full end
		if #l > 0 then
			E.lookAt = (E.lookAt or 0) % #l + 1
			local pos = l[E.lookAt].Position
			E.doing = "Looking for ore"
			E.goal(pos + Vector3.new(0, 6, 0))
			E.wait(6, function() return E.near(pos, 14) or not still() end)
			return false
		end
		E.stop()
		E.doing = "Waiting for ore to come back"
		task.wait(1)
		return false
	end

	local function on() return GS.farm end
	local cameAt = os.clock()
	local function follow()
		local step, todo = E.now()
		local place = E.place()
		if P.DOORS[place] and place ~= "Caverns" and place ~= "Beneath" then return dungeon(place, on) end
		if not step or not todo then
			-- just arrived, or something changed: the plan takes a moment
			if not E.route() or step and os.clock() - (E.noTodo or os.clock()) < 30 then
				E.noTodo = E.noTodo or os.clock()
				E.doing = "Working out what's next"
				E.stop()
				task.wait(0.2)
				return
			end
			if place ~= "Main" then E.travel("Main") return end
			return roam("Everything", on, GF.stepLine())
		end
		E.noTodo = nil
		-- what can be made is made, what's better is put on
		if GS.autoCraft and not E.usingWindow() then
			local n = E.craftable()
			if n then E.stop() E.make(n) return end
		end
		local ore, oreAt, away, wait, waitFor = {}, nil, nil, nil, nil
		local _, power = E.bestPick()
		local here = false                                    -- something of the plan lives in the biome that's on now
		local bio = E.biome()
		for _, o in ipairs(todo) do
			local src = o.src and o.src[1]
			if src == "@ore" then
				-- too hard for the pickaxe you have: the better one comes first
				if (ITEMS[o.item].tn or 0) <= power and (E.dryTill or 0) < os.clock() then
					ore[o.item] = true
					-- all that grows here is taken along before the next trip
					if not oreAt or o.src[2] == place then oreAt = o.src[2] end
				end
			elseif o.foe or src == "@place" then
				local p = o.place
				if P.DOORS[p] then
					if not away and not E.isShut(p) and #E.missing(p, E.state(), math.huge) == 0 then away = p end
				elseif BIO[p] then
					if p == bio then here = true end
					if not wait then wait, waitFor = p, o.foe end
				end
			elseif src == "@shop" then wait, waitFor = wait or "Merchant", "the Travelling Merchant" end
		end
		if place == "Main" then
			local f = pick("What the Plan Needs")
			if f and (E.wanted[f.foe] or 0) >= 10 or here then return roam("Everything", on) end
			local cashShort = todo.cash > E.cash() and #todo == 1
			if (oreAt or away) and not cashShort and os.clock() - cameAt > 8 then E.travel(oreAt or away) return end
			local idle = wait == "Merchant" and "Waiting for the Travelling Merchant" or wait and wait ~= bio and ("Waiting for %s (%s)"):format(P.place(wait), waitFor or "") or "Waiting for enemies"
			E.waitingFor = idle
			return roam("Everything", on, idle)
		end
		-- the caverns
		if oreAt == place then
			local f = pick("What the Plan Needs")
			if f and (E.wanted[f.foe] or 0) >= 10 then return fight(f, on) end
			return mine(ore, on)
		end
		if oreAt then E.travel(oreAt) return end
		if away == place then return roam("What the Plan Needs", on, "Waiting for enemies") end
		E.travel("Main")
	end

	E.loop(0.05, "autopilot", function()
		if not active() then
			if E.moving() then E.stop() E.aim(nil) end
			E.doing = nil
			task.wait(0.3)
			return
		end
		if E.loading() or not E.me() then E.doing = "Waiting for the game" task.wait(0.5) return end
		if (LocalPlayer:GetAttribute("InMenu") or false) == true then E.doing = "Close the game's menu first" task.wait(0.5) return end
		-- names first: without them nothing owned counts
		local _, blank = E.owned()
		if blank == 0 then E.blankSeen = nil
		elseif blank > (E.blankSeen or 0) or os.clock() > (E.blankAt or 0) then
			E.doing = "Reading your inventory"
			for _ = 1, 3 do if E.learnNames() then break end task.wait(1) end
			local _, left = E.owned()
			E.blankSeen, E.blankAt = left, os.clock() + 180
			if left < blank then E.replan = true end
			return
		end
		if GS.autoCodes and GS.farm and not E.codesTried then
			E.codesTried = true
			if not next(E.prog.codes) then E.doing = "Redeeming codes" GF.redeemAll() return end
		end
		if GS.autoEquip and os.clock() - (E.woreAt or 0) > 15 and not E.usingWindow() then
			E.woreAt = os.clock()
			if E.needsWear() then E.wear() return end
		end
		if GS.farm then follow()
		elseif GS.runs then
			local want = BYNAME[GS.dungeon]
			local place = E.place()
			local function still() return GS.runs and not GS.farm end
			if P.DOORS[place] and place ~= "Caverns" and place ~= "Beneath" then dungeon(place, still)
			elseif #E.missing(want, E.state(), math.huge) > 0 then
				E.doing = GS.dungeon .. " needs " .. table.concat(E.missing(want, E.state(), math.huge), ", ")
				roam("Everything", still, E.doing)
			elseif E.isShut(want) then roam("Everything", still, "Waiting to try " .. GS.dungeon .. " again")
			else E.travel(want) end
		elseif GS.mineHere then
			local place = E.place()
			if place ~= "Caverns" and place ~= "Beneath" then
				if E.isShut("Caverns") then E.doing = "Waiting to try the caverns again" task.wait(1) else E.travel("Caverns") end
				return
			end
			local want = nil
			if GS.minePick == "What the Plan Needs" then
				local _, todo = E.now()
				want = {}
				for _, o in ipairs(todo or {}) do if o.src and o.src[1] == "@ore" then want[o.item] = true end end
				if not next(want) then want = nil end
			elseif GS.minePick ~= "Everything" then want = { [GS.minePick] = true } end
			mine(want, function() return GS.mineHere and not GS.farm end)
		else roam(GS.fightWhat, function() return GS.fightHere and not GS.farm end) end
	end)
	root:add(function() E.stop() end)

	-------- in words
	GF.doingLine = function()
		if not active() then return "off" end
		return E.doing or "starting in a moment"
	end
	GF.moneyLine = function() return E.short(E.cash()) end
	GF.lifeLine = function() return E.short(E.rank()) end
	GF.placeLine = function()
		local p = E.place()
		return p == "Main" and "Island, " .. (E.biome() or "-") or P.place(p)
	end
	GF.biomeLine = function() local b = E.biome() return b and b .. ", for " .. E.clock(os.clock() - E.biomeAt) or "Not on the island" end
	GF.bossLines = function()
		local t = {}
		for _, f in ipairs(E.foes()) do
			if f.boss then t[#t + 1] = ("%s, %s of %s%s"):format(f.name, E.short(f.hp), E.short(f.max), f.safe and ", shielded" or "") end
		end
		return #t > 0 and table.concat(t, "\n") or "No boss around"
	end
	GF.beatLines = function()
		local t = {}
		for f in pairs(E.prog.beat) do t[#t + 1] = f end
		table.sort(t)
		return #t > 0 and table.concat(t, "\n") or "None yet"
	end
	-- what stands between you and a place
	E.missing = function(id, st, dps)
		local d, miss = P.DOORS[id], {}
		if st.rank < (d.rank or 0) then miss[#miss + 1] = "rank " .. d.rank end
		for _, f in ipairs(d.beat or {}) do if not st.beat[f] then miss[#miss + 1] = "beat " .. (f:match("^(.-),") or f) end end
		if d.hm and not P.hard(st) then miss[#miss + 1] = "beat Atlas" end
		if d.item and not st.placed[id] and (st.inv[d.item] or 0) < 1 then miss[#miss + 1] = d.item:sub(1, 1) == "@" and "its portal" or d.item end
		if d.pick and P.pickPower(st) < d.pick then miss[#miss + 1] = "Viridis Pickaxe" end
		if (d.hp or 0) / dps > P.LIMIT * 4 then miss[#miss + 1] = "about " .. E.short(d.hp / (P.LIMIT * 4)) .. " damage a second" end
		return miss
	end
	GF.doorLines = function()
		local st, t = E.state(), {}
		local dps = E.power()
		local l = {}
		for id, d in pairs(P.DOORS) do l[#l + 1] = id end
		table.sort(l, function(a, b) return (P.DOORS[a].hp or 0) < (P.DOORS[b].hp or 0) end)
		for _, id in ipairs(l) do
			local d, miss = P.DOORS[id], E.missing(id, st, dps)
			t[#t + 1] = d.name .. ": " .. (E.isShut(id) and "refused, trying again later" or #miss == 0 and "ready" or "needs " .. table.concat(miss, ", "))
			if d.byHand and #miss == 0 then t[#t] ..= " (by hand if it won't open: " .. d.byHand .. ")" end
		end
		return table.concat(t, "\n")
	end
	GF.sessionLine = function() return ("%d foes, %d ores, fell %d times"):format(E.kills or 0, E.mined or 0, E.falls or 0) end
	GF.lastedLine = function() return E.clock(os.clock() - E.startedAt) end
	GF.runNow = function()
		local id = BYNAME[GS.dungeon]
		E.shut[id] = nil
		E.travel(id)
	end
	GF.forgetLosses = function() table.clear(E.prog.lost) table.clear(E.shut) E.saveSoon() E.replan = true notify("Autopilot", "Everything may be tried again") end
	GF.forgetWeapons = function() table.clear(E.prog.way) table.clear(E.prog.measured) E.prog.eff = nil E.saveSoon() E.replan = true notify("Weapons", "Measuring again") end
	local shownWay = { tap = "clicking", hold = "holding" }
	GF.weaponLine = function()
		local n = E.bestWeapon()
		if not n then return "None in your backpack" end
		local w = E.prog.way[n]
		if w and w.tap and w.hold then local k = w.hold > w.tap * 1.05 and "hold" or "tap" return ("%s, %s: %s a second"):format(P.shown(n), shownWay[k], E.short(w[k])) end
		return P.shown(n) .. ", still trying out"
	end
end

------------------------------------------------------------------------------------------------ marks
do
	GS.markBoss, GS.markWant, GS.markOre = false, false, false
	local folder = Instance.new("Folder")
	folder.Name = randomName()
	folder.Parent = CoreGui
	root:add(function() folder:Destroy() end)
	local P = E.plan
	local tags = {}
	local function tag(m, part, txt)
		local g = tags[m]
		if not g then
			g = Instance.new("BillboardGui")
			g.AlwaysOnTop, g.Size, g.StudsOffsetWorldSpace, g.LightInfluence = true, UDim2.fromOffset(200, 34), Vector3.new(0, 5, 0), 0
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.Size, t.FontFace, t.TextSize, t.TextColor3, t.TextStrokeTransparency = 1, UDim2.fromScale(1, 1), F(Enum.FontWeight.SemiBold), 14, Color3.new(1, 1, 1), 0.4
			t.Parent = g
			g.Parent = folder
			tags[m] = g
		end
		g.Adornee = part
		g.TextLabel.Text = txt
		return g
	end
	E.loop(0.4, "marks", function()
		local seen = {}
		local _, _, hrp = E.me()
		local function far(p) return hrp and math.floor((p.Position - hrp.Position).Magnitude) .. " studs" or "" end
		if GS.markBoss or GS.markWant then
			for _, f in ipairs(E.foes()) do
				if f.boss and GS.markBoss or GS.markWant and f.foe and E.wanted[f.foe] then
					seen[f.m] = true
					tag(f.m, f.hrp, f.name .. "\n" .. E.short(f.hp) .. ", " .. far(f.hrp))
				end
			end
		end
		if GS.markOre then for _, o in ipairs(E.ores()) do seen[o.m] = true tag(o.m, o.part, P.shown(o.name) .. "\n" .. far(o.part)) end end
		for m, g in pairs(tags) do if not seen[m] then g:Destroy() tags[m] = nil end end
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
	local bind = "rebel_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Rebel listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	local bindName = "rebel_cam_" .. randomName()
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
	-- Roblox kicks after 20 minutes without input; a fake click counts as input.
	local VirtualUser = ref(game:GetService("VirtualUser"))
	root:add(LocalPlayer.Idled:Connect(function()
		if GS.antiAfk then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end
	end))
	-- dungeons are private servers nobody can rejoin by id, so every way back goes to the island
	GF.rejoin = function() TeleportService:Teleport(MAIN, LocalPlayer) end
	-- dropped from the server: rejoin. Moved or rejoined for any reason: load Rebel again on the other side.
	local queueTeleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	GF.canReload = queueTeleport ~= nil
	-- Every place is a new server. What runs there is handed over right away, so it doesn't matter how the move
	-- comes about. It waits for the game, tries the download several times, and falls back on the copy it kept last time.
	local queued = false
	local BOOT = [[
local env = getgenv and getgenv() or _G
if game.GameId ~= 3339078226 or env.RebelBoot == game.JobId then return end
env.RebelBoot = game.JobId
if not game:IsLoaded() then game.Loaded:Wait() end
local me = game:GetService("Players").LocalPlayer
while not me do task.wait() me = game:GetService("Players").LocalPlayer end
local off = false
pcall(function() off = game:GetService("HttpService"):JSONDecode(readfile("GardenOfEden/rebel/config_" .. me.UserId .. ".json")).game.reload == false end)
if off then return end
local COPY = "GardenOfEden/rebel/last.lua"
for try = 1, 8 do
	local ok, src = pcall(function() return game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/rebel/main.lua") end)
	local fn = ok and type(src) == "string" and #src > 50000 and loadstring(src, "@GardenOfEden/rebel/main.lua")
	if fn then pcall(writefile, COPY, src) fn() return end
	if try == 4 and isfile and isfile(COPY) then
		fn = loadstring(readfile(COPY), "@GardenOfEden/rebel/main.lua")
		if fn then fn() return end
	end
	task.wait(try * 2)
end]]
	local function handOver()
		if queued or not GS.reload or not queueTeleport then return end
		queued = true
		pcall(queueTeleport, BOOT)
	end
	GF.handOver = handOver
	task.delay(4, handOver)
	root:add(LocalPlayer.OnTeleport:Connect(function()
		handOver()
		pcall(GF.saveConfig)
	end))
	local rejoining = false
	root:add(game:GetService("GuiService").ErrorMessageChanged:Connect(function(msg)
		if not GS.autoRejoin or rejoining or not msg or msg == "" then return end
		rejoining = true
		elog("disconnected: " .. tostring(msg))
		task.spawn(function()
			while GS.autoRejoin do
				task.wait(8)
				pcall(function() TeleportService:Teleport(MAIN, LocalPlayer) end)
				task.wait(20)
			end
			rejoining = false
		end)
	end))

	-- settings: GardenOfEden/rebel/config_<your user id>.json in the executor workspace, one for each account, loaded on
	-- start, auto-saved.
	local CONFIG_FILE = CACHE .. "/rebel/config_" .. tostring(LocalPlayer.UserId) .. ".json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/rebel") then makefolder(CACHE .. "/rebel") end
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

-- Autopilot: plays the plan by itself
local function buildAuto(cols)
	local a = Card(cols[1], "Autopilot", 1)
	TOGGLES.farm = Flag(a, 1, true, "Play by Itself", "Follows the plan: fights, mines, crafts, runs dungeons and waits for the right biome", "farm")
	StatusRow(a, 2, false, "Doing", 0.3, GF.doingLine)
	StatusRow(a, 3, false, "Next Upgrade", 1, GF.stepLine)
	StatusRow(a, 4, false, "What It Gives", 1, GF.whyLine)

	local s = Card(cols[1], "Still to Do for It", 2)
	TextBlock(s, 1, 1, GF.todoLines)

	local h = Card(cols[2], "It May", 1)
	Flag(h, 1, true, "Craft", "Makes what the plan needs as soon as everything's there", "autoCraft")
	Flag(h, 2, false, "Put On the Best Gear", "Weapon, armour, helmet, five accessories and pickaxe", "autoEquip")
	Flag(h, 3, false, "Redeem Codes", "The five working ones, once", "autoCodes")
	Flag(h, 4, false, "Skip Dungeon Talk", "Types /skipall in dungeons", "skipTalk")
	Flag(h, 5, false, "Fight Far Too Strong Foes", "Also those that would take more than a quarter of an hour", "tooStrong")

	local n = Card(cols[2], "Right Now", 2)
	StatusRow(n, 1, true, "You're At", 1, GF.placeLine)
	StatusRow(n, 2, false, "Biome", 1, GF.biomeLine)
	StatusRow(n, 3, false, "Your Damage", 2, GF.powerLine)
	StatusRow(n, 4, false, "This Session", 1, GF.sessionLine)
	StatusRow(n, 5, false, "Running For", 1, GF.lastedLine)
	ButtonRow(n, 6, { { "Forget Lost Fights", "rotate-ccw", false, function() GF.queue(GF.forgetLosses) end } })

	local l = Card(cols[2], "Picked Up", 3)
	TextBlock(l, 1, 2, GF.lootLines)
end

-- Plan: the build it's going for and the way there
local function buildPlan(cols)
	local g = Card(cols[1], "Final Build", 1)
	Pick(g, 1, true, "Class", GF.CLASSES, "class", 200)
	StatusRow(g, 2, false, "You Have", 2, GF.goalLine)
	TextBlock(g, 3, 2, GF.goalLines)

	local w = Card(cols[1], "Best of What You Own", 2)
	TextBlock(w, 1, 2, GF.wearLines)
	ButtonRow(w, 2, { { "Put It On", "check", true, function() GF.queue(GF.wearNow) end } })

	local r = Card(cols[2], "Step by Step", 1)
	StatusRow(r, 1, true, "All of It", 2, GF.routeLine)
	TextBlock(r, 2, 2, GF.routeLines)
	SubLabel(r, 3, "★ is a part of the final build. The times are rough and only there to put things in order.")
	ButtonRow(r, 4, { { "Plan Again", "rotate-ccw", false, GF.replan } })
end

-- Items: how to get anything
local function buildItems(cols)
	local a = Card(cols[1], "Look Something Up", 1)
	InputRow(a, 1, true, "Item", "Whole name or a part of it", GS.look, "Item name", function(t) GS.look = t end)
	TextBlock(a, 2, 1, GF.lookLines)

	local g = Card(cols[2], "Your Goal", 1)
	StatusRow(g, 1, true, "Going For", 1, GF.goalWish)
	ButtonRow(g, 2, { { "Go For This Item", "play", true, GF.setGoal }, { "The Best Build", "undo-2", false, GF.dropGoal } })
	SubLabel(g, 3, "It goes for the item you looked up first, and gets stronger on the way when it has to.")

	local c = Card(cols[2], "By Hand", 2)
	ButtonRow(c, 1, { { "Craft This Item", "check", true, function() GF.queue(GF.craftLook) end }, { "Redeem Codes", "tag", false, function() GF.queue(GF.redeemAll) end } })
end

-- Fight: how it fights, and fighting without the plan
local function buildFight(cols)
	local a = Card(cols[1], "Fight Here", 1)
	Flag(a, 1, true, "Fight", "Without the plan: whatever comes, where you are", "fightHere")
	Pick(a, 2, false, "Go For", GF.FIGHT, "fightWhat", 200)
	StatusRow(a, 3, false, "Weapon", 1, GF.weaponLine)
	ButtonRow(a, 4, { { "Measure Weapons Again", "rotate-ccw", false, function() GF.queue(GF.forgetWeapons) end } })

	local b = Card(cols[1], "Bosses Around", 2)
	TextBlock(b, 1, 1, GF.bossLines)

	local h = Card(cols[2], "How", 1)
	Pick(h, 1, true, "Mouse Button", { "Learn", "Click", "Hold" }, "weaponMode", 200)
	Num(h, 2, false, { "Distance (studs)", 8, 80, GS.dist, "", 0 }, "dist")
	Num(h, 3, false, { "Height Above Them (studs)", 0, 50, GS.height, "", 0 }, "height")
	Num(h, 4, false, { "Distance With a Blade (studs)", 2, 15, GS.closeDist, "", 0 }, "closeDist")
	Flag(h, 5, false, "Weapon Abilities", "The weapon's own keys, as soon as they're ready", "abilities")
	Flag(h, 6, false, "Accessory Abilities", "Presses the keys of what you wear", "accKeys")
	Flag(h, 7, false, "Camera on the Target", "Weapons aim along the mouse, so it can't hit without this", "camera")

	local s = Card(cols[2], "Staying Alive", 2)
	Flag(s, 1, true, "Back Off When Hurt", "Goes high up until you've healed", "retreat")
	Num(s, 2, false, { "Back Off Below (%)", 5, 80, GS.retreatAt, "", 0 }, "retreatAt")
	Num(s, 3, false, { "Come Back Above (%)", 20, 100, GS.backAt, "", 0 }, "backAt")
	Num(s, 4, false, { "Flying Speed", 30, 250, GS.glide, "", 0 }, "glide")
end

-- Places: dungeons, caverns, mining
local function buildPlaces(cols)
	local d = Card(cols[1], "Dungeons", 1)
	Pick(d, 1, true, "Dungeon", GF.DUNGEONS, "dungeon", 220)
	Flag(d, 2, false, "Run It Again and Again", "Without the plan", "runs")
	Flag(d, 3, false, "Friends Only", "Only friends can join the party it makes", "friendsOnly")
	ButtonRow(d, 4, { { "Go There", "play", true, function() GF.queue(GF.runNow) end } })

	local r = Card(cols[1], "What's Open to You", 2)
	TextBlock(r, 1, 3, GF.doorLines)

	local m = Card(cols[2], "Mining", 1)
	Flag(m, 1, true, "Mine", "Without the plan. Goes to the caverns by itself", "mineHere")
	Pick(m, 2, false, "Ore", GF.ORES, "minePick", 220)

	local g = Card(cols[2], "Go To", 2)
	ButtonRow(g, 1, { { "Island", "house", true, function() GF.queue(GF.goMain) end }, { "The Caverns", "play", false, function() GF.queue(GF.goCaverns) end }, { "The Beneath", "play", false, function() GF.queue(GF.goBeneath) end } })

	local b = Card(cols[2], "Bosses Beaten", 3)
	TextBlock(b, 1, 3, GF.beatLines)
end

-- Display: light, field of view, zoom
local function buildView(cols)
	local k = Card(cols[2], "Marks", 0)
	Flag(k, 1, true, "Bosses", "Name, health and distance through walls", "markBoss")
	Flag(k, 2, false, "Foes the Plan Needs", "The same for those with something for you", "markWant")
	Flag(k, 3, false, "Ores", "In the caverns", "markOre")
	local t = Card(cols[2], "Tell Me About", 0.5)
	Flag(t, 1, true, "Bosses", "When one turns up", "tellBoss")
	Flag(t, 2, false, "Biomes", "When it changes", "tellBiome")
	Flag(t, 3, false, "The Travelling Merchant", "He stays five minutes. Buying is up to you", "tellMerchant")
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
	KeyRow(kb, 1, true, "Autopilot Key", "Turns Play by Itself on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local af = Card(cols[1], "Away From Keyboard", 2)
	Flag(af, 1, true, "Anti-AFK", "Stops the 20 minute idle kick", "antiAfk")
	Flag(af, 2, false, "Auto Rejoin", "Comes back when you're disconnected", "autoRejoin")
	Flag(af, 3, false, "Load Again After Moving", GF.canReload and "Every dungeon is a new server. Without this the autopilot stops there" or "Your executor can't do this, so the autopilot stops at every dungeon", "reload")

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Rebel stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end, "hideHud")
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
	{ id = "auto", icon = "play", name = "Autopilot", desc = "Plays by itself, one upgrade at a time.", build = buildAuto },
	{ id = "plan", icon = "activity", name = "Plan", desc = "The best build there is, and every step to it.", build = buildPlan },
	{ id = "items", icon = "search", name = "Items", desc = "How to get anything, and going for one thing.", build = buildItems },
	{ id = "fight", icon = "shield", name = "Fight", desc = "How it fights and when it backs off.", build = buildFight },
	{ id = "places", icon = "server", name = "Places", desc = "Dungeons, the caverns and mining.", build = buildPlaces },
	{ id = "view", icon = "monitor", name = "Display", desc = "Marks, alerts, light, field of view and zoom.", build = buildView },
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
	if GF.moneyLine then more[1] = { block(3, "Cash", 1)[1], GF.moneyLine } end
	if GF.lifeLine then more[2] = { block(4, "Rank", 1)[1], GF.lifeLine } end
	-- the same line, small, in the title bar of the pages
	local small = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -140, 0, 37), Size = UDim2.fromOffset(520, 20), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = bar })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = small })
	local dot = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.g1, LayoutOrder = 1, ZIndex = 11, Parent = small })
	corner(dot, 99)
	local line = text({ Text = "", TextSize = Z.note, FontFace = F(SEMI), TextColor3 = C.g2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 2, ZIndex = 11, Parent = small })
	local function short(s, n) return utf8.len(s) and utf8.len(s) > n and string.sub(s, 1, utf8.offset(s, n - 1) - 1) .. "…" or s end
	onClock(1, function()
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Rebel is running"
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
