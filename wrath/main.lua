--!optimize 2
-- Garden of Eden / Wrath (Dungeon Quest, GameId 9931749389: lobby 77649408247578, dungeons 85776757589518)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Wrath's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/kenan/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/kenan/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/kenan") then makefolder(CACHE .. "/kenan") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Wrath started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "wrath/assets/painting.jpg",
	painting_dim = "wrath/assets/painting-dim.jpg",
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
local GAME_TITLE = "Dungeon Quest"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Wrath] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Wrath makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__wrath_unload", "__kenan_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__wrath_unload = unload
	root:add(function() if GENV.__wrath_unload == unload then GENV.__wrath_unload = nil end end)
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
	local AR = 1.8898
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
	local brand = new("TextButton", { Text = "Wrath.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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
	local b = new("TextButton", { Text = "Wrath is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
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
-- Wrath: Dungeon Quest (lobby 77649408247578, dungeons 85776757589518), built from dumps of both places
-- (tools/dumper.lua) and checked against the running game. What the game does that matters here:
--  * Hits are worked out by the server from where your character stands and looks: a weapon's swing event and an
--    ability's event are sent without any arguments. So fighting well means standing in the right place.
--  * The server also checks how far you move, over about three seconds: teleports and walking at 22 were undone, and
--    nothing you hit meanwhile counted; 16 is fine. Between 16 and 20 it depends, so Wrath turns itself down when undone.
--  * Everyone is told about every ability anyone casts (remotes.abilityCast). That's how Kenans in a party keep track of
--    each other's skills, without any messages.
--  * An ability is a Tool in your Backpack: abilitySlot ("q" / "e"), cooldown, damage, healAmount, buffPower. Firing its
--    localEvent is what the game's own Q / E keys do.
--  * A dungeon is workspace.dungeon: rooms with an order, an enemyFolder, and a barrier that opens once they're cleared.
local ContextActionService = ref(game:GetService("ContextActionService"))
local Lighting = ref(game:GetService("Lighting"))
local PathfindingService = ref(game:GetService("PathfindingService"))
local TeleportService = ref(game:GetService("TeleportService"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.F4,
	MenuAction = "kenan_menu_" .. randomName(), ActionName = "kenan_esp_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state
local LOBBY = 77649408247578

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
		notify("Auto Farm", GS.farm and "on" or "off")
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

------------------------------------------------------------------------------------------------ the game: remotes, you, worker
do
	local remotes = ReplicatedStorage:WaitForChild("remotes", 30)
	E.remote = function(name) return remotes and remotes:FindFirstChild(name) end
	-- a request without an answer; false when this place doesn't have it
	E.fire = function(name, ...)
		local r = E.remote(name)
		if not (r and r:IsA("RemoteEvent")) then return false end
		r:FireServer(...)
		return true
	end
	-- a request with an answer, given up on after 12 seconds so nothing waits forever
	E.ask = function(name, ...)
		local r = typeof(name) == "Instance" and name or E.remote(name)
		if not (r and r:IsA("RemoteFunction")) then return nil end
		local args, done, res = table.pack(...), false, nil
		task.spawn(function()
			local ok, v = pcall(function() return table.pack(r:InvokeServer(table.unpack(args, 1, args.n))) end)
			res = ok and v or nil
			done = true
		end)
		local t = os.clock()
		while not done and os.clock() - t < 12 do task.wait() end
		if res then return table.unpack(res, 1, res.n) end
		return nil
	end
	E.value = function(name, default)
		local v = LocalPlayer:FindFirstChild(name)
		if v and v:IsA("ValueBase") then return v.Value end
		return default
	end
	E.world = function(name, default)
		local v = Workspace:FindFirstChild(name)
		if v and v:IsA("ValueBase") then return v.Value end
		return default
	end
	E.stat = function(name)
		local ls = LocalPlayer:FindFirstChild("leaderstats")
		local v = ls and ls:FindFirstChild(name)
		return v and v.Value or 0
	end
	E.inLobby = function() return game.PlaceId == LOBBY or Workspace:FindFirstChild("dungeon") == nil end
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
		s = math.max(0, math.floor(s))
		if s >= 3600 then return ("%dh %02dm"):format(s // 3600, s % 3600 // 60) end
		return ("%dm %02ds"):format(s // 60, s % 60)
	end
	-- what this dungeon was started as (the game hands it over with the teleport)
	local run
	E.runInfo = function()
		if run == nil then
			run = false
			pcall(function()
				local d = TeleportService:GetLocalPlayerTeleportData()
				if type(d) == "table" and type(d.dungeonStats) == "table" then run = d.dungeonStats end
			end)
		end
		return run or nil
	end
	local placeManager
	E.ownerId = function()                                   -- whose dungeon this is
		if #Players:GetPlayers() == 1 then return LocalPlayer.UserId end
		if placeManager == nil then
			local ok, m = pcall(function() return require(ReplicatedStorage.Utility.PlaceManager) end)
			placeManager = ok and type(m) == "table" and m or false
		end
		local id
		if placeManager then pcall(function() id = placeManager.GetPublishedOwnerId() or placeManager.GetDungeonOwnerId() end) end
		return id
	end
	E.owner = function() return E.ownerId() == LocalPlayer.UserId end
	-- one worker for everything that isn't fighting: each job looks every `sec` seconds, one after the other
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
------------------------------------------------------------------------------------------------ moving
-- On foot, along paths the game's own pathfinding gives. Three limits come from the server, which puts you back when you
-- cover too much ground in about three seconds: running faster than 16 is careful and turns itself down, a blink (a very
-- short teleport) only happens when you've moved little enough lately, and the short float over an enemy goes at walking speed.
do
	local flat = Vector3.new(1, 0, 1)
	GS.walkSpeed, GS.blink, GS.dodge = 16, 6, true
	E.speedCap, E.pace, E.pulls, E.blinks, E.grounded, E.blinkOff, E.badBlinks = 20, 15, 0, 0, false, false, 0
	E.ray = RaycastParams.new()
	E.ray.FilterType = Enum.RaycastFilterType.Exclude
	E.ray.RespectCanCollide = true
	E.ray.IgnoreWater = true
	E.refreshRay = function()
		local skip = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
		for _, n in ipairs({ "enemies", "enemyPool", "abilities", "sfxPool", "vfxPool", "stunParts" }) do
			local f = Workspace:FindFirstChild(n)
			if f and not f:IsA("ValueBase") then skip[#skip + 1] = f end
		end
		for _, r in ipairs(E.rooms()) do if r.foes then skip[#skip + 1] = r.foes end end
		E.ray.FilterDescendantsInstances = skip
		E.solids.FilterDescendantsInstances = skip
	end
	-- Is a place inside something solid? A ray that starts inside a thing doesn't hit it, so to rays alone the inside of a thick
	-- wall looks like a big empty room, and whoever plans by them walks against the wall. A plain block is known by its outline;
	-- for any other shape: seen from above there's something over the place, seen from the place there isn't.
	E.solids = OverlapParams.new()
	E.solids.FilterType = Enum.RaycastFilterType.Exclude
	E.solids.RespectCanCollide = true
	E.solids.MaxParts = 16
	local one = RaycastParams.new()
	one.FilterType = Enum.RaycastFilterType.Include
	one.RespectCanCollide = true
	local SPECK = Vector3.new(0.2, 0.2, 0.2)
	E.inside = function(at)
		for _, p in ipairs(Workspace:GetPartBoundsInBox(CFrame.new(at), SPECK, E.solids)) do
			if p.ClassName == "Part" and p.Shape.Name == "Block" then return true end
			if p.ClassName ~= "Terrain" then
				one.FilterDescendantsInstances = { p }
				local up = Vector3.new(0, p.Size.Magnitude + 2, 0)
				local over = Workspace:Raycast(at + up, -up, one)
				if over and not Workspace:Raycast(at, Vector3.new(0, over.Position.Y - at.Y + 0.2, 0), one) then return true end
			end
		end
		return false
	end
	-- nothing solid between two points, at body height
	E.sees = function(a, b)
		local d = b - a
		return d.Magnitude < 0.5 or Workspace:Raycast(a, d, E.ray) == nil
	end
	-- The ground isn't flat: terrain rises and falls, so everything that asks "can I walk there" follows it step by step. A
	-- slope up to about 55 degrees is ground, anything steeper is a wall. `y` is where the feet are.
	local SLOPE, FEET = 0.57, 3
	local function ground(x, z, y)
		local hit = Workspace:Raycast(Vector3.new(x, y + 3.4, z), Vector3.new(0, -9.5, 0), E.ray)
		if hit and hit.Normal.Y >= SLOPE then return hit.Position.Y end
		return nil
	end
	-- something in the way between two points that isn't just the slope going up
	local function wall(a, d)
		local hit = Workspace:Raycast(a, d, E.ray)
		return hit ~= nil and hit.Normal.Y < SLOPE
	end
	-- one step of a few studs: the height of the ground there, or nil when you can't get there
	local function footing(x, z, y, nx, nz)
		local g = ground(nx, nz, y)
		if not g then return nil end
		local dx, dz = nx - x, nz - z
		local d = math.sqrt(dx * dx + dz * dz)
		if g - y > math.max(d * 1.35, 2) or y - g > 5.5 then return nil end
		local sx, sz = -dz / d * 1.4, dx / d * 1.4
		local go = Vector3.new(dx, g - y, dz)
		if wall(Vector3.new(x + sx, y + 1.8, z + sz), go) or wall(Vector3.new(x - sx, y + 1.8, z - sz), go) or wall(Vector3.new(x, y + 0.75, z), go) then return nil end
		return g
	end
	-- room for the whole body to walk straight there, with ground all the way
	E.open = function(a, b)
		local d = (b - a) * flat
		local far = d.Magnitude
		if far < 1 then return true end
		if far > 120 then return false end
		d = d.Unit
		local x, z, y = a.X, a.Z, a.Y - FEET
		local gone = 0
		while gone < far do
			local s = math.min(3, far - gone)
			local nx, nz = x + d.X * s, z + d.Z * s
			local g = footing(x, z, y, nx, nz)
			if not g then return false end
			x, z, y = nx, nz, g
			gone += 3
		end
		return math.abs(y + FEET - b.Y) < 7
	end
	-- The same for planning: squares of three studs with the height of their ground, or nil where there's none or something
	-- stands in them. Remembered for a few seconds (doors open, walls come down).
	local squares, squareN = {}, 0
	E.looked = 0                                             -- how many were looked up fresh, for whoever has to mind the time
	local function keyOf(x, z) return (math.floor(x / 3) + 20000) * 40000 + math.floor(z / 3) + 20000 end
	E.cell = function(x, z, y)
		local key, now = keyOf(x, z), os.clock()
		local s = squares[key]
		if s and now < s.till then
			if s.g then if math.abs(s.g - y) < 4.2 then return s.g end
			elseif math.abs(s.y - y) < 4 then return nil end
		end
		local mx, mz = math.floor(x / 3) * 3 + 1.5, math.floor(z / 3) * 3 + 1.5
		E.looked += 1
		local g = ground(mx, mz, y)
		if g and (math.abs(g - y) > 4.2 or wall(Vector3.new(mx - 2, g + 1.8, mz), Vector3.new(4, 0, 0)) or wall(Vector3.new(mx, g + 1.8, mz - 2), Vector3.new(0, 0, 4))
			or wall(Vector3.new(mx + 2, g + 0.75, mz), Vector3.new(-4, 0, 0)) or wall(Vector3.new(mx, g + 0.75, mz + 2), Vector3.new(0, 0, -4))
			or E.inside(Vector3.new(mx, g + 1.8, mz))) then g = nil end
		if squareN > 8000 then table.clear(squares); squareN = 0; s = nil end
		if not s then squareN += 1 end
		squares[key] = { g = g, y = y, till = now + 5 + key % 4 }
		return g
	end
	-- How many of eight directions lead on from a place for fourteen studs. Five and more is open ground; two is a passage, one
	-- a dead end. Whoever is chased into one of those gets caught there.
	local ends, endN = {}, 0
	E.exits = function(x, z, feet)
		local key, now = keyOf(x, z), os.clock()
		local e = ends[key]
		if e and now < e.till and math.abs(e.y - feet) < 5 then return e.n end
		local n = 0
		for i = 0, 7 do
			local a, y, free = i * math.pi / 4, feet, true
			for s = 1, 4 do
				y = E.cell(x + math.cos(a) * s * 3.5, z + math.sin(a) * s * 3.5, y)
				if not y then free = false break end
			end
			if free then n += 1 end
		end
		if endN > 3000 then table.clear(ends) endN = 0 end
		if not ends[key] then endN += 1 end
		ends[key] = { n = n, y = feet, till = now + 6 + key % 3 }
		return n
	end
	local TIGHT = { [0] = 26, 26, 18, 9, 3 }
	E.tight = function(x, z, feet) return TIGHT[E.exits(x, z, feet)] or 0 end      -- what a place like that costs, in studs
	-- what you pushed against without getting anywhere counts as wall for a while
	E.shutCell = function(p)
		for _, o in ipairs({ { 0, 0 }, { 1.5, 0 }, { -1.5, 0 }, { 0, 1.5 }, { 0, -1.5 } }) do
			local key = keyOf(p.X + o[1], p.Z + o[2])
			if not squares[key] then squareN += 1 end
			squares[key] = { y = p.Y - FEET, till = os.clock() + 25 }
		end
	end
	-- Wrath's own way round things, for where the game's pathfinding finds none or leads into a slope nobody can climb: over
	-- those squares, always the most promising one first. If it can't get all the way, it goes as near as it can.
	E.findWay = function(from, goal)
		local sx, sz = math.floor(from.X / 3), math.floor(from.Z / 3)
		local gx, gz = math.floor(goal.X / 3), math.floor(goal.Z / 3)
		local function left(x, z) return math.sqrt((x - gx) ^ 2 + (z - gz) ^ 2) end
		local function id(x, z) return (x + 20000) * 40000 + z + 20000 end
		local first = { x = sx, z = sz, y = from.Y - FEET, c = 0, f = left(sx, sz) }
		local seen, heap, best = { [id(sx, sz)] = first }, { first }, first
		local function push(n)
			local i = #heap + 1
			heap[i] = n
			while i > 1 and heap[i // 2].f > heap[i].f do heap[i], heap[i // 2] = heap[i // 2], heap[i]; i //= 2 end
		end
		local function pop()
			local top, last = heap[1], table.remove(heap)
			if #heap > 0 then
				heap[1] = last
				local i = 1
				while true do
					local k = i * 2
					if k > #heap then break end
					if k < #heap and heap[k + 1].f < heap[k].f then k += 1 end
					if heap[k].f >= heap[i].f then break end
					heap[i], heap[k] = heap[k], heap[i]; i = k
				end
			end
			return top
		end
		local tries, since = 0, os.clock()
		while #heap > 0 and tries < 4000 do
			local n = pop()
			if not n.done then
				n.done = true
				tries += 1
				if tries % 10 == 0 and os.clock() - since > 0.002 then task.wait() since = os.clock() end      -- two milliseconds a frame
				if left(n.x, n.z) < left(best.x, best.z) then best = n end
				if left(n.x, n.z) <= 1.5 then break end
				for dx = -1, 1 do
					for dz = -1, 1 do
						if dx ~= 0 or dz ~= 0 then
							local x, z = n.x + dx, n.z + dz
							local k = id(x, z)
							local o = seen[k]
							if not (o and o.done) then
								local g = E.cell(x * 3 + 1.5, z * 3 + 1.5, n.y)
								if g and (g - n.y > 3.6 or dx ~= 0 and dz ~= 0 and not (E.cell(x * 3 + 1.5, n.z * 3 + 1.5, n.y) and E.cell(n.x * 3 + 1.5, z * 3 + 1.5, n.y))) then g = nil end
								if g then
									local c = n.c + (dx ~= 0 and dz ~= 0 and 1.414 or 1) + math.max(g - n.y, 0) * 0.4
									if not o or c < o.c then
										local m = { x = x, z = z, y = g, c = c, f = c + left(x, z) * 1.05, from = n }
										seen[k] = m
										push(m)
									end
								end
							end
						end
					end
				end
			end
		end
		if left(best.x, best.z) > 1.5 and left(sx, sz) - left(best.x, best.z) < 4 then return nil end
		local pts, n = {}, best
		while n do table.insert(pts, 1, Vector3.new(n.x * 3 + 1.5, n.y + 1, n.z * 3 + 1.5)) n = n.from end
		return pts, left(best.x, best.z) <= 1.5
	end
	-- how far up there's room above a point, up to `most`
	E.headroom = function(p, most)
		local hit = Workspace:Raycast(p, Vector3.new(0, most + 3, 0), E.ray)
		return hit and math.max(hit.Distance - 3.5, 0) or most
	end
	E.speed = function()
		local _, hum = E.me()
		return hum and hum.WalkSpeed > 1 and hum.WalkSpeed or 16
	end

	local path, busy, noWay = nil, false, 0
	E.noWay = function() return noWay end                  -- how many plans in a row found no way
	local lastPos, lastMove, hopped = nil, 0, 0
	local goalAt, lookAt                                    -- where it floats to; nil on foot
	-- what the purple line shows: the rest of the way, from where you stand
	local shown, shownAt = {}, -10
	local function show(list) shown, shownAt = list, os.clock() end
	E.way = function() return os.clock() - shownAt < 0.4 and shown or {} end
	E.halt = function()
		path, lastPos, goalAt, shownAt = nil, nil, nil, -10
		local _, hum, hrp = E.me()
		if hum then hum:MoveTo(hrp.Position) end
	end

	-- what the server sees of you: how far you went lately, and whether it put you back ----------------------------------
	local log, gone, loggedAt = {}, 0, 0                    -- { time, studs so far, place } ten times a second, four seconds' worth
	E.moved = function(sec)
		local now = os.clock()
		for i = #log, 1, -1 do if now - log[i][1] >= sec then return gone - log[i][2] end end
		return log[1] and gone - log[1][2] or 0
	end
	local was, wasV, wasOf, pulledAt, recent, blinkAt, setSpeed = nil, Vector3.zero, nil, -100, 0, -100, nil
	local function pulled(far)
		local now = os.clock()
		recent = now - pulledAt < 45 and recent + 1 or 1
		pulledAt = now
		E.pulls += 1
		local what
		if now - blinkAt < (goalAt and 1 or 4) then
			E.badBlinks += 1
			what = "after a blink"
			if E.badBlinks >= 2 and not E.blinkOff then E.blinkOff = true; notify("Blink", "The server undoes blinks here, so Wrath stops using them in this dungeon.") end
		elseif goalAt then
			E.pace = math.max(E.pace - 1.5, 9)
			what = ("floating, now at %.1f"):format(E.pace)
			if recent >= 2 and not E.grounded then
				E.grounded = true
				E.land()
				notify("Float Over Enemies", "The server keeps pulling you back, so it stays on the ground in this dungeon.")
			end
		else
			E.speedCap = math.max(math.min(E.speedCap, GS.walkSpeed) - 1, 16)
			what = ("walking, now at %d"):format(E.speedCap)
		end
		elog(("pulled back %d studs (%s)"):format(far, what))
		if E.onPulled then E.onPulled(far, what) end
	end
	-- a jump to a place you were at a moment ago is the server putting you back; anywhere else is a knock or a teleporter
	local function beenHere(p)
		for i = 1, #log do if os.clock() - log[i][1] > 0.25 and ((log[i][3] - p) * flat).Magnitude < 5 then return true end end
		return false
	end
	E.blink = function(to)
		local _, _, hrp = E.me()
		local now = os.clock()
		if not hrp or GS.blink < 1 or E.blinkOff or goalAt or now - blinkAt < 2.5 then return false end
		local pos = hrp.Position
		local d = (to - pos) * flat
		if d.Magnitude < 1.5 then return false end
		if d.Magnitude > GS.blink then d = d.Unit * GS.blink end
		if E.moved(3) + d.Magnitude > 47 or not E.open(pos, pos + d) then return false end
		hrp.CFrame = hrp.CFrame + d
		was, blinkAt = nil, now
		gone += d.Magnitude
		E.blinks += 1
		return true
	end

	-- Facing: a skill goes off where the server sees you looking, and it learns of a turn a moment after you make it. So the
	-- body is turned first and held there, whichever way it's walking, until the skill is out.
	local aimP, aimTill, held, alignedAt = nil, -1, false, 0
	E.look = function(p, sec) aimP, aimTill = p, os.clock() + (sec or 0.2) end
	E.offBy = function(p)                                    -- degrees between where you look and a place
		local _, _, hrp = E.me()
		local d = hrp and (p - hrp.Position) * flat
		if not d or d.Magnitude < 0.3 then return 0 end
		local l = hrp.CFrame.LookVector * flat
		if l.Magnitude < 0.01 then return 180 end
		return math.deg(math.acos(math.clamp(l.Unit:Dot(d.Unit), -1, 1)))
	end
	-- looking at it, and has been for long enough that the server knows
	-- (`tight`: how many degrees off still hits; a narrow skill far away needs it exact)
	local fineAt = 0
	E.aimed = function(p, tight)
		tight = tight or 7
		return E.offBy(p) < tight and os.clock() - (tight < 5 and fineAt or alignedAt) >= (tight < 5 and 0.12 or 0.15)
	end
	-- Measured in the game: setting the body's direction every frame holds it in place, it can't take a step (0.4 studs instead of
	-- 9). The engine's own orientation constraint turns it just as exactly and leaves the walking alone.
	local turner, turnAt, turnFor
	local function turnTo(hrp, dir)
		if turnFor ~= hrp or not turner or turner.Parent ~= hrp then
			if turner then turner:Destroy(); turnAt:Destroy() end
			turnAt, turner, turnFor = Instance.new("Attachment"), Instance.new("AlignOrientation"), hrp
			turnAt.Name, turner.Name = randomName(), randomName()
			turner.Mode, turner.RigidityEnabled, turner.Enabled = Enum.OrientationAlignmentMode.OneAttachment, true, false
			turnAt.Parent = hrp
			turner.Attachment0, turner.Parent = turnAt, hrp
		end
		turner.CFrame = CFrame.lookAt(Vector3.zero, dir)
		turner.Enabled = true
	end
	local function letTurn() if turner then turner.Enabled = false end end
	local function keepLooking(hum, hrp, now)
		if aimP and now < aimTill then
			if not held then held = true; hum.AutoRotate = false end
			local off = E.offBy(aimP)
			if off > 7 then alignedAt = now end
			if off > 2.5 then fineAt = now end
			if not goalAt then
				local pos = hrp.Position
				local d = (aimP - pos) * flat
				if d.Magnitude > 0.3 then turnTo(hrp, d.Unit) end
			else letTurn() end
		else
			aimP = nil
			alignedAt, fineAt = now, now
			letTurn()
			if held then held = false; hum.AutoRotate = true end
		end
	end
	root:add(function()
		local _, hum = E.me()
		if hum and held then hum.AutoRotate = true end
		if turner then turner:Destroy(); turnAt:Destroy(); turner = nil end
	end)

	-- Floating: the body only gets a speed, the physics does the moving. (Setting its place as well moves it twice.)
	E.fly = function(goal, look)
		if not goalAt then                                    -- taking off: the walk you were on ends here
			local _, hum, hrp = E.me()
			if hum then hum:MoveTo(hrp.Position) end
		end
		goalAt, lookAt = goal, look
		show({ goal })
	end
	E.land = function()
		if goalAt then
			local _, _, hrp = E.me()
			if hrp then hrp.AssemblyLinearVelocity = Vector3.new(0, -10, 0) end
		end
		goalAt = nil
	end
	E.flying = function() return goalAt ~= nil end
	root:add(RunService.Heartbeat:Connect(function(dt)
		local _, hum, hrp = E.me()
		if not hum then was = nil return end
		local now, pos = os.clock(), hrp.Position
		-- the walk speed you asked for, never below what the game gives you
		local want = math.min(GS.walkSpeed, E.speedCap)
		if want > 16 and hum.WalkSpeed >= 15.9 and hum.WalkSpeed < want then
			hum.WalkSpeed = want
			setSpeed = want
		elseif setSpeed and hum.WalkSpeed == setSpeed and want < setSpeed then
			hum.WalkSpeed = math.max(want, 16)
			setSpeed = want > 16 and want or nil
		end
		if was and wasOf == hrp then
			local off = ((pos - was - wasV * dt) * flat).Magnitude
			if off > 4 + wasV.Magnitude * 0.15 then
				if beenHere(pos) then pulled(off) end
			else
				gone += ((pos - was) * flat).Magnitude
			end
		elseif wasOf ~= hrp then table.clear(log) end
		if now - loggedAt >= 0.1 then
			loggedAt = now
			log[#log + 1] = { now, gone, pos }
			if #log > 40 then table.remove(log, 1) end
		end
		keepLooking(hum, hrp, now)
		if not goalAt then was, wasV, wasOf = pos, hrp.AssemblyLinearVelocity, hrp return end
		local speed = math.min(hum.WalkSpeed > 0 and hum.WalkSpeed or 16, E.pace)
		-- Never higher than eight and a half studs over where you'd stand: at sixteen the server put a warrior back two seconds
		-- later and held it in place for three, in the middle of everyone.
		local goal = goalAt
		local under = Workspace:Raycast(pos, Vector3.new(0, -40, 0), E.ray)
		if under and goal.Y > under.Position.Y + 11.5 then goal = Vector3.new(goal.X, under.Position.Y + 11.5, goal.Z) end
		local d = goal - pos
		local v = d.Magnitude > 0.15 and d.Unit * math.min(speed, d.Magnitude * 6) or Vector3.zero
		if v.Magnitude > 0.5 and Workspace:Raycast(pos, v.Unit * 2.2, E.ray) then
			-- something solid ahead: slide along it
			local up, side = Vector3.new(0, v.Y, 0), v * flat
			if side.Magnitude > 0.5 and not Workspace:Raycast(pos, side.Unit * 2.2, E.ray) then v = side
			elseif up.Magnitude > 0.5 and not Workspace:Raycast(pos, up.Unit * 3.5, E.ray) then v = up
			else v = Vector3.zero end
		end
		local eye = aimP and aimP - pos or lookAt and lookAt - pos or v * flat
		if eye.Magnitude > 0.1 and (eye * flat).Magnitude > 0.05 then hrp.CFrame = CFrame.lookAt(pos, pos + eye) end
		hrp.AssemblyLinearVelocity = v + Vector3.new(0, Workspace.Gravity * math.min(dt, 0.05), 0)      -- carries its own weight
		hrp.AssemblyAngularVelocity = Vector3.zero
		was, wasV, wasOf = pos, v, hrp
	end))

	root:add(function()
		local _, hum = E.me()
		if hum and setSpeed and hum.WalkSpeed == setSpeed then hum.WalkSpeed = 16 end
	end)

	local stepped = -10
	local function level(v) return (v * flat).Magnitude end
	-- walking ------------------------------------------------------------------------------------------------------------
	-- Places the game's pathfinding thinks you can walk through and you can't: found by getting stuck there. Each gets an
	-- unseen marker the planning goes round, for a minute.
	local blocks = {}
	local function block(at, keep)
		for i = #blocks, 1, -1 do
			if not blocks[i].keep and os.clock() - blocks[i].at > 60 or #blocks > 12 then blocks[i].part:Destroy() table.remove(blocks, i)
			elseif level(blocks[i].pos - at) < 2.5 then return end
		end
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = randomName(), true, false, false, false, 1
		p.Size, p.CFrame = Vector3.new(7, 9, 7), CFrame.new(at)
		local m = Instance.new("PathfindingModifier")
		m.Label = "Blocked"
		m.Parent = p
		p.Parent = Workspace
		blocks[#blocks + 1] = { part = p, pos = at, at = os.clock(), keep = keep }
		if keep then return end
		elog(("stuck at %d, %d: going round it"):format(at.X, at.Z))
	end
	root:add(function() for _, b in ipairs(blocks) do b.part:Destroy() end end)
	E.avoid = function(at) if #blocks < 10 then block(at, true) end end           -- a place known from earlier runs
	E.plans, E.planTime, E.noPlans, E.ownWays = 0, 0, 0, 0
	local ownTill = -1                                       -- the game's way led into something: use our own until then
	local short = false
	local searching, searched = false, -10                   -- one search at a time and not more than one a second: it's work
	local function ourWay(from, goal)
		if searching or os.clock() - searched < 1 then return nil end
		searching = true
		local ok, pts = pcall(E.findWay, from, goal)
		searching, searched = false, os.clock()
		if not ok or not pts or #pts < 2 then return nil end
		E.ownWays += 1
		-- as near as it gets isn't there: still counts as no way, so that something else is tried
		local last = pts[#pts]
		short = ((last - goal) * flat).Magnitude > 7 or math.abs(last.Y - goal.Y) > 9
		for i, p in ipairs(pts) do pts[i] = { Position = p, Action = Enum.PathWaypointAction.Walk } end
		return pts
	end
	local function compute(from, goal)
		busy = true
		task.spawn(function()
			local best
			short = false
			local t0 = os.clock()
			if t0 < ownTill then best = ourWay(from, goal) end
			-- round things rather than over them: jumps only when there's no other way
			for _, r in ipairs(best and {} or { 2.5, 1.5, "own", -2.5, -1.5 }) do
				if r == "own" then best = ourWay(from, goal) if best then break end continue end
				local p = PathfindingService:CreatePath({ AgentRadius = math.abs(r), AgentHeight = 5, AgentCanJump = r < 0, WaypointSpacing = 6, Costs = { Blocked = math.huge } })
				local ok = pcall(function() p:ComputeAsync(from, goal) end)
				if ok and p.Status == Enum.PathStatus.Success then best = p:GetWaypoints(); break end
			end
			-- no way round: then it's the markers that are in the way
			if not best and #blocks > 0 then for _, b in ipairs(blocks) do b.part:Destroy() end table.clear(blocks) end
			path = { goal = goal, pts = best, i = 2, at = os.clock() }
			noWay = best and not short and 0 or noWay + 1
			E.plans += 1; E.planTime += os.clock() - t0
			if not best or short then E.noPlans += 1 end
			busy = false
		end)
	end
	-- a planned way to somewhere, for whoever wants to run along it with enemies behind: its points, or nil while it's worked out
	local far = { at = -10 }
	E.route = function(goal)
		local _, _, hrp = E.me()
		if not hrp then return nil end
		local now = os.clock()
		if not far.busy and (not far.goal or (far.goal - goal).Magnitude > 9 or now - far.at > 3) then
			far.busy, far.goal, far.at = true, goal, now
			local from = hrp.Position
			task.spawn(function()
				local got
				for _, r in ipairs({ 2.5, 1.5 }) do
					local p = PathfindingService:CreatePath({ AgentRadius = r, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6, Costs = { Blocked = math.huge } })
					local ok = pcall(function() p:ComputeAsync(from, goal) end)
					if ok and p.Status == Enum.PathStatus.Success then
						got = {}
						for i, w in ipairs(p:GetWaypoints()) do got[i] = w.Position end
						break
					end
				end
				if not got then local pts = ourWay(from, goal) if pts then got = {} for i, w in ipairs(pts) do got[i] = w.Position end end end
				far.pts, far.busy, far.ptsGoal = got, false, goal
			end)
		end
		if not far.pts or (far.ptsGoal - goal).Magnitude > 25 then return nil end
		-- from the point you're nearest to
		local best, d
		for i, p in ipairs(far.pts) do local x = ((p - hrp.Position) * flat).Magnitude if not d or x < d then best, d = i, x end end
		if not best or d > 14 then far.at = math.min(far.at, now - 2.5) return nil end
		local out = {}
		for i = best + 1, #far.pts do out[#out + 1] = far.pts[i] end
		return #out > 0 and out or nil
	end
	local function turn(d, a) return Vector3.new(d.X * math.cos(a) - d.Z * math.sin(a), 0, d.X * math.sin(a) + d.Z * math.cos(a)) end
	-- On the way to something that aims at you: not straight at it but at a slant, to one side as long as there's room, then to
	-- the other. Costs a third more way and is out of nearly every line.
	local slant, slantAt, slantOn = 1, -10, -10
	local function weave(pos, dir, far)
		local now = os.clock()
		if not GS.dodge or far < 13 or not E.aimedAt(pos) then return nil end
		-- a mage stops far off anyway: for it only when a boss is known for such lines
		if E.isMage() then
			local lines = false
			for _, f in ipairs(E.foes(0.3)) do if E.aimsFar(f) then lines = true break end end
			if not lines then return nil end
		end
		if now - slantOn > 2 then slantAt = now end                             -- a new way: whichever side has room
		slantOn = now
		local s = E.speed()
		-- (lines that strike the moment they show: the one lying here has struck already, straight on is only where the next one goes)
		local snaps = E.prey ~= nil and E.snaps(E.prey)
		for try = 1, snaps and 4 or 2 do
			local v = turn(dir, slant * (snaps and far > 16 and 1.2 or far > 30 and 1.05 or 0.85))
			local n = pos + v * s * 0.55
			if try > 2 then
				if E.open(pos, n) then E.slantedAt = now return v * s * 0.55 end
			else
			if (try == 2 or now - slantAt < 2.6) and E.open(pos, n) and E.tight(n.X, n.Z, pos.Y - FEET) < 15 and not E.hot(n, 0.55) and not E.hot(pos + v * s * 0.25, 0.25) then E.slantedAt = now return v * s * 0.55 end
			end
			slant, slantAt = -slant, now
		end
		return nil
	end
	-- A step towards a point, round whatever is in the way or about to be. With nobody near and nothing in the air that's simply
	-- walking there; otherwise the planner does it (see "steering").
	E.stepTo = function(to, quiet, slanted, chased)
		local _, hum, hrp = E.me()
		if not hum then return end
		goalAt = nil
		local pos = hrp.Position
		local dir = (to - pos) * flat
		if not quiet then show({ to }) end
		local S = E.steer
		-- (lines that strike the moment they show can't be planned round: the slanted walk below is the answer to those)
		-- (and a warrior on the way in to anything but a boss goes slanted anyway: that alone makes shots miss, and gets there no slower)
		local snaps = slanted and E.prey and E.snaps(E.prey)
		local askew = slanted and not snaps and not E.isMage() and not (E.prey and E.prey.boss)      -- (a boss has more than shots: planned)
		if GS.dodge and not chased and dir.Magnitude > 1.5 and not snaps and not askew then
			local near = #E.attacks() > 0 or #E.bombs() > 0
			if not near and S.list then for _, f in ipairs(S.list) do if f.d < 26 and f.awake ~= false then near = true end break end end
			if near then
				S.go({ kind = "way", x = to.X, z = to.Z, lo = 0, hi = 1, kHi = slanted and 1.5 or 2, list = S.list, room = S.air or 0, brave = 0.7, prey = E.prey and E.prey.m, from = E.prey and E.snaps(E.prey) and dir.Magnitude > 9 and (E.prey.root or E.prey.pos) or nil })
				return
			end
		end
		if askew and dir.Magnitude > 2 then
			local side = weave(pos, dir.Unit, dir.Magnitude)
			if side then hum:MoveTo(pos + side) return end
		end
		if snaps and dir.Magnitude > 0.1 then
			local side = weave(pos, dir.Unit, dir.Magnitude)
			if side then hum:MoveTo(pos + side * 1.3) return end
		end
		if GS.dodge and dir.Magnitude > 2 and not E.hot(pos) then
			dir = dir.Unit
			local s = E.speed()
			local function bad(v) return E.hot(pos + v * s * 0.35, 0.35) or E.hot(pos + v * s * 0.75, 0.75) end
			if bad(dir) then
				for _, a in ipairs({ 0.7, -0.7, 1.3, -1.3, 1.9, -1.9 }) do
					local v = turn(dir, a)
					if not bad(v) and E.open(pos, pos + v * s * 0.5) then hum:MoveTo(pos + v * s * 0.6) return end
				end
				if not chased then hum:MoveTo(pos) return end
				-- with something right behind you, waiting is the worst there is: the way with the fewest strikes on it
				local best, least
				for _, a in ipairs({ 0, 0.5, -0.5, 1, -1, 1.5, -1.5 }) do
					local v = turn(dir, a)
					local n = E.load(pos + v * s * 0.35, 0.35) + E.load(pos + v * s * 0.75, 0.75) + math.abs(a) * 0.35
					if (not least or n < least) and E.open(pos, pos + v * s * 0.5) then best, least = v, n end
				end
				hum:MoveTo(pos + (best or dir) * s * 0.6)
				return
			end
		end
		hum:MoveTo(Vector3.new(to.X, to.Y, to.Z))
	end
	local cutAt = 0
	local freeAt, freeFor, freeIs = -10, nil, false
	local function free(pos, goal)                           -- asked thirty times a second, worked out eight times
		local now = os.clock()
		if now - freeAt > 0.12 or freeFor ~= goal then freeAt, freeFor, freeIs = now, goal, E.open(pos, goal) end
		return freeIs
	end
	local jamAhead                                           -- the place in front of you that turned out to be blocked
	local jamPos, jamAt, pathOnly, loose = nil, 0, -1, 1   -- hardly getting anywhere: since when, and what's done about it
	-- one step of the way to a place; true once within `near` studs of it
	E.walk = function(goal, near)
		local _, hum, hrp = E.me()
		if not hum then return false end
		goalAt = nil
		local pos = hrp.Position
		if ((goal - pos) * flat).Magnitude <= (near or 3) then return true end
		-- stuck: hop first, then a small blink, then plan again
		local now = os.clock()
		if not lastPos or ((pos - lastPos) * flat).Magnitude > 1.2 or now - lastMove > 4 then lastPos, lastMove = pos, now end
		local stuck = now - lastMove
		if not jamPos or level(pos - jamPos) > 6 or now - stepped > 1 then
			if jamPos and now - jamAt >= 3 and now - stepped <= 1 and E.onStuck then E.onStuck(jamPos, now - jamAt, jamAhead) end
			jamPos, jamAt, jamAhead = pos, now, nil
		end
		stepped = now
		local jam = now - jamAt
		-- the straight line only looks free: stay on the planned path for a while
		if jam > 1.5 then pathOnly = now + 8 end
		if jam > 2.5 and (jam - 2.5) % 3 < 0.8 then
			-- still there: back out to one side, the other one next time, then plan from there
			if path and now - path.at > 1 then
				local w = path.pts and path.pts[path.i]
				local ahead = ((w and w.Position or goal) - pos) * flat
				if ahead.Magnitude > 0.5 then jamAhead = pos + ahead.Unit * 4; block(jamAhead); E.shutCell(pos + ahead.Unit * 2.5) end
				ownTill = now + 20
				path = nil
				loose = -loose
			end
			local d = (goal - pos) * flat
			local v = turn(d.Unit, loose * (jam % 6 < 3 and 1.8 or 2.6))
			if not E.blink(pos + v * 8) then hum:MoveTo(pos + v * 8) hum.Jump = jam % 1 < 0.1 end
			return false
		end
		if stuck > 0.8 and now - hopped > 1 then hopped = now; hum.Jump = true end
		if stuck > 2.4 and path and now - path.at > 1.5 then path = nil end
		if stuck < 0.8 and now > pathOnly and free(pos, goal) then
			path = nil
			show({ goal })
			E.stepTo(Vector3.new(goal.X, pos.Y, goal.Z), true, true)
			return false
		end
		if not busy and (not path or (path.goal - goal).Magnitude > 7 or now - path.at > 6 or (path.pts and path.i > #path.pts)) then compute(pos, goal) end
		if path and path.pts then
			local pts = path.pts
			local w = pts[path.i]
			while w and ((w.Position - pos) * flat).Magnitude < 2.6 do path.i += 1; w = pts[path.i] end
			-- cut the corners the plan leaves: go for the furthest point that can be walked to straight
			if w and now - cutAt > 0.15 and stuck < 0.8 and now > pathOnly then
				cutAt = now
				for k = math.min(path.i + 4, #pts), path.i + 1, -1 do
					local hop = false
					for j = path.i, k do if pts[j].Action == Enum.PathWaypointAction.Jump then hop = true end end
					if not hop and E.open(pos, Vector3.new(pts[k].Position.X, pos.Y, pts[k].Position.Z)) then path.i = k; w = pts[k] break end
				end
			end
			if w then
				if w.Action == Enum.PathWaypointAction.Jump and now - hopped > 0.5 then hopped = now; hum.Jump = true end
				if stuck > 1.6 then E.blink(w.Position) end
				local list = {}
				for k = path.i, math.min(#pts, path.i + 40) do list[#list + 1] = pts[k].Position end
				show(list)
				E.stepTo(w.Position, true, true)
			end
		elseif path then
			-- no way found: try the straight line; the next plan may find one once a barrier opens
			show({ goal })
			hum:MoveTo(goal)
		end
		return false
	end
end


------------------------------------------------------------------------------------------------ the dungeon
-- Nothing here is written for one dungeon. Rooms are whatever workspace.dungeon holds, in their own order; enemies are
-- every living body that carries the values the game gives its enemies, wherever it stands; attacks are the shapes the
-- game names in ReplicatedStorage.enemyProjectiles, which has those of every dungeon.
do
	local flat = Vector3.new(1, 0, 1)
	local rooms, roomsAt, roomsOf = {}, -10, nil
	E.rooms = function()
		local d = Workspace:FindFirstChild("dungeon")
		if not d then return {} end
		if d == roomsOf and os.clock() - roomsAt < 2 then return rooms end
		roomsOf, roomsAt = d, os.clock()
		rooms = {}
		for _, r in ipairs(d:GetChildren()) do
			if r:IsA("Model") or r:IsA("Folder") then
				local o = r:FindFirstChild("order")
				local n = string.lower(r.Name)
				rooms[#rooms + 1] = { model = r, name = r.Name, foes = r:FindFirstChild("enemyFolder"), boss = string.find(n, "boss", 1, true) ~= nil,
					order = o and o:IsA("ValueBase") and tonumber(o.Value) or (string.find(n, "initial", 1, true) and -1)
						or (string.find(n, "boss", 1, true) and 1000) or tonumber(string.match(n, "%d+")) or 500 }
			end
		end
		table.sort(rooms, function(a, b) return a.order < b.order end)
		return rooms
	end

	-- bodies: every Humanoid in the world that belongs to an enemy, kept up to date as they come and go
	local MARKS = { "enemyStyle", "enemyNameplate", "aggroRange", "meleeDistance", "attackSpeed", "exp" }
	local HOLDERS = { enemies = true, enemyFolder = true, enemyPool = true }
	local bodies = setmetatable({}, { __mode = "k" })        -- model -> { hum, boss }
	E.loose = setmetatable({}, { __mode = "k" })
	local function look(hum)
		local m = hum.Parent
		if not m or not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then return end
		local yes, boss = false, m:FindFirstChild("boss") ~= nil
		for _, n in ipairs(MARKS) do if m:FindFirstChild(n) then yes = true break end end
		local up = m.Parent
		for _ = 1, 5 do
			if not up or up == Workspace then break end
			if HOLDERS[up.Name] then yes = true end
			if string.find(string.lower(up.Name), "boss", 1, true) then boss = true end
			up = up.Parent
		end
		-- Something let loose in the world that has none of an enemy's values, not even damage, but does look for people: it runs
		-- at you and blows up. Not to be fought, only to be kept away from.
		if m.Parent == Workspace and m:FindFirstChild("aggroRange") then
			local plain = true
			for _, n in ipairs({ "enemyStyle", "damage", "meleeDistance", "attackDistance", "attackSpeed", "exp", "enemyNameplate" }) do if m:FindFirstChild(n) then plain = false break end end
			if plain then E.loose[m] = { hum = hum, at = os.clock() } return end
		end
		-- (not every boss is marked as one, or stands in a boss room: the second of The Canals is just called one)
		if string.find(m.Name, "Overlord", 1, true) then boss = true end
		if yes then bodies[m] = { hum = hum, boss = boss } end
	end
	root:add(Workspace.DescendantAdded:Connect(function(o)
		if o:IsA("Humanoid") then task.delay(0.1, function() pcall(look, o) end) end
	end))
	task.spawn(function()
		for i, o in ipairs(Workspace:GetDescendants()) do
			if o:IsA("Humanoid") then pcall(look, o) end
			if i % 4000 == 0 then task.wait() end
		end
	end)

	-- Giants: a body much bigger than its root part (a boss standing in a pit, its arms and head up at the ledge). What
	-- counts for reaching it, hitting it and its swings is the nearest part of the body, not the root down below.
	local function shapeOf(m, b, part)
		local cf, size = m:GetBoundingBox()
		b.box = { cf = cf, size = size }
		-- (Azrallik's root is itself a 35 x 174 x 46 box: anything this size counts, whatever its root looks like)
		b.big = math.max(size.X, size.Y, size.Z) >= 14
		if not b.big then b.parts = nil return end
		local parts = {}
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") and (p == part or p.Transparency < 0.95) and p.Size.Magnitude < 400 then parts[#parts + 1] = p end
			if #parts >= 80 then break end
		end
		b.parts = parts
	end
	-- the point of an enemy's body nearest to `from`; for ordinary ones simply where it stands
	E.bodyPoint = function(f, from)
		if not f.big or not f.parts then return f.root or f.pos end
		local best, bd
		for _, p in ipairs(f.parts) do
			if p.Parent then
				local cf, hs = p.CFrame, p.Size / 2
				local q = cf:PointToObjectSpace(from)
				local c = cf:PointToWorldSpace(Vector3.new(math.clamp(q.X, -hs.X, hs.X), math.clamp(q.Y, -hs.Y, hs.Y), math.clamp(q.Z, -hs.Z, hs.Z)))
				local d = (c - from).Magnitude
				if not bd or d < bd then best, bd = c, d end
			end
		end
		return best or f.root or f.pos
	end
	E.bodyOf = function(m) return bodies[m] end
	root:add(function() for _, b in pairs(bodies) do if b.conn then b.conn:Disconnect() end end end)
	local foes, foesAt, health = {}, -10, setmetatable({}, { __mode = "k" })
	E.hurtAt, E.kills = -100, 0
	-- everything alive that can be fought
	E.foes = function(maxAge)
		if os.clock() - foesAt < (maxAge or 0.1) then return foes end
		foesAt = os.clock()
		foes = {}
		for m, b in pairs(bodies) do
			local hum = b.hum
			local part = m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
			if not m.Parent or hum.Parent ~= m then
				-- what dies in one hit is gone before its health is ever seen to drop: gone from near you counts as that
				local _, _, hrp = E.me()
				if (health[m] or 0) > 0 and b.pos and hrp and (b.pos - hrp.Position).Magnitude < 50 then
					E.kills += 1
					E.hurtAt = os.clock()
					E.goneAt = os.clock()
					if E.onDeath then E.onDeath(m, b.pos) end
				end
				bodies[m] = nil
			elseif part then
				local was = health[m]
				if not b.watched then E.watchSwings(m, b) end
				if was and hum.Health < was then
					E.hurtAt = os.clock()
					b.hurtAt = os.clock()
					b.lost = was - hum.Health
					b.total = (b.total or 0) + b.lost
					if hum.Health <= 0 and was > 0 then E.kills += 1 if E.onDeath then E.onDeath(m, part.Position) end end
				end
				health[m] = hum.Health
				b.pos = part.Position
				if not b.shapeAt or os.clock() - b.shapeAt > 4 then b.shapeAt = os.clock(); pcall(shapeOf, m, b, part) end
				if hum.Health > 0 and m:IsDescendantOf(Workspace) and not m:FindFirstChildOfClass("ForceField") then
					foes[#foes + 1] = { m = m, hum = hum, part = part, pos = part.Position, boss = b.boss, big = b.big, parts = b.parts, box = b.box, hurtAt = b.hurtAt or -100, lost = b.lost or 0, total = b.total or 0 }
				end
			end
		end
		return foes
	end

	local function shutPart(o) return o:IsA("BasePart") and o.CanCollide end
	-- the part that keeps a room closed; its name differs between dungeons
	local function barrier(room)
		local b = room.model:FindFirstChild("barrier")
		if b then return b end
		for _, c in ipairs(room.model:GetChildren()) do
			local n = string.lower(c.Name)
			if string.find(n, "barrier", 1, true) or n == "door" or n == "gate" or n == "enddoor" or n == "endgate" then return c end
		end
		return nil
	end
	E.hasBarrier = function(room) return barrier(room) ~= nil end
	E.shut = function(room)
		local b = barrier(room)
		if not b then return false end
		if b:IsA("BasePart") then return b.CanCollide end
		for _, c in ipairs(b:GetChildren()) do if shutPart(c) then return true end end
		return false
	end

	-- where to go when nothing is left to fight. Every room gives its own points, in order: where it starts, its
	-- checkpoints, where its enemies come from, where it ends.
	local points = setmetatable({}, { __mode = "k" })
	local function pointsOf(room)
		local v = points[room.model]
		if v then return v end
		v = { i = 1 }
		points[room.model] = v
		local function add(p) if p and p:IsA("BasePart") then v[#v + 1] = p.Position + Vector3.new(0, 3, 0) end end
		add(room.model:FindFirstChild("startPart"))
		local mids = {}
		for _, c in ipairs(room.model:GetDescendants()) do if c.Name == "midCheckPoint" then mids[#mids + 1] = c end end
		table.sort(mids, function(a, b) return (a:GetAttribute("seq") or 0) < (b:GetAttribute("seq") or 0) end)
		for _, p in ipairs(mids) do add(p) end
		if room.foes and not room.boss then
			local list = room.foes:GetChildren()
			local last
			for _, p in ipairs(list) do
				if p:IsA("BasePart") and (not last or ((p.Position - last) * flat).Magnitude > 40) and #v < 14 then add(p) last = p.Position end
			end
		end
		v.inside = #v                                         -- what comes after this may lie behind the door
		add(room.model:FindFirstChild("checkPoint"))
		add(room.model:FindFirstChild("endPart"))
		if room.boss then
			if room.foes then add(room.foes:FindFirstChild("spawn")) end
			add(room.model:FindFirstChild("bossSpawn", true))
		end
		return v
	end
	local done, skipped = setmetatable({}, { __mode = "k" }), 0
	-- after a death: what's left may be anywhere in the room, look through it from the start
	E.searchAgain = function() for _, v in pairs(points) do v.i = 1 end end
	E.nextPlace = function(pos)
		local list = E.rooms()
		local target, anyBarrier
		for _, r in ipairs(list) do
			if r.order >= 0 and not r.boss and E.hasBarrier(r) then anyBarrier = true end
			if not target and r.order >= 0 and E.shut(r) then target = r end
		end
		if not target and not anyBarrier then
			-- rooms that don't say when they're cleared: walk through each once, in order
			for _, r in ipairs(list) do if not done[r.model] and not r.boss and r.order >= 0 and #pointsOf(r) > 0 then target = r break end end
		end
		if not target then for _, r in ipairs(list) do if r.boss then target = r end end end
		if not target then
			local b = Workspace:FindFirstChild("bossSpawnPart") or Workspace:FindFirstChild("bossSpawn")
			if b and b:IsA("BasePart") and ((b.Position - pos) * flat).Magnitude > 25 then return b.Position, "the boss" end
			return nil
		end
		local v = pointsOf(target)
		-- As long as the door is shut, whoever keeps it shut is on this side: search up to the door and then from the beginning
		-- again, never for a place behind it.
		local door = not target.boss and E.shut(target) and barrier(target)
		if door and not door:IsA("BasePart") then door = door:FindFirstChildWhichIsA("BasePart") end
		if door and v.inside and v.i > v.inside then
			local at = Vector3.new(door.Position.X, pos.Y, door.Position.Z)
			if ((at - pos) * flat).Magnitude > 16 and E.noWay() < 2 then return at, "room " .. tostring(target.order) end
			v.i = 1
		end
		local p = v[v.i]
		if not p then done[target.model] = true return nil end
		-- there, or no way to get there: on to the next point
		local stuck = E.noWay() >= 2 and os.clock() - skipped > 3
		if stuck then skipped = os.clock() end
		if stuck or ((p - pos) * flat).Magnitude < 7 then
			v.i += 1
			if v.i > #v then v.i = 1; done[target.model] = true end
			p = v[v.i]
		end
		-- (a room with a single place for an enemy to appear is a boss's, whatever it's called)
		local one = 0
		if target.foes and #v > 0 then for _, c in ipairs(target.foes:GetChildren()) do if c:IsA("BasePart") and c.Name == "spawn" then one += 1 end end end
		return p, target.boss and "the boss room" or ("room " .. tostring(target.order)), target.boss or one == 1, target.model
	end

	-- attacks ------------------------------------------------------------------------------------------------------
	-- Three kinds: shapes the game puts in the world (hitBox / precast parts, the neon marks of its telegraph modules),
	-- things that fly, and plain swings, known by the enemy starting its attack animation.
	GS.dodgeSwings = true
	local enemyMade, mine = {}, {}                          -- names of enemy attacks; names of players' own effects
	task.spawn(function()
		local function names(folder, into)
			if not folder then return end
			for _, o in ipairs(folder:GetDescendants()) do
				if (o:IsA("Model") or o.Parent == folder) and not o:FindFirstAncestorOfClass("Accessory") and not o:FindFirstAncestorOfClass("Tool") then into[o.Name] = true end
			end
		end
		pcall(names, ReplicatedStorage:FindFirstChild("projectiles"), mine)
		pcall(names, ReplicatedStorage:FindFirstChild("enemyProjectiles"), enemyMade)
		pcall(names, ReplicatedStorage:FindFirstChild("enemyAssets"), enemyMade)
	end)
	local marks, zones = {}, {}                             -- part -> when it came; places the game calls safe
	local things = {}                                       -- models without any hit part, see watchThing
	local WARNING = 1.1                                     -- about how long a mark is shown before it hits
	-- When each attack strikes, in seconds after it appears. Most stay in the world long after (one boss's lines lie across the
	-- whole room for fifteen seconds and strike once, at 0.83), some strike again further out without showing it. `r`: such a
	-- second strike, that many studs around it. Learned from every hit taken, shared by the accounts of this PC, and kept.
	-- The ones below are measured in The Underworld, from 124 hits.
	local STRIKES = CACHE .. "/kenan/strikes.json"
	local strikes = { fingerBlastHit = { { t = 0.93, n = 9 }, { t = 1.87, r = 22, n = 9 } }, azrallikPunchSpread = { { t = 0.83, n = 9 } },
		horizontalBeam = { { t = 1.35, n = 9 } }, npcMageSpikes = { { t = 1.2, n = 9 } }, overgrowthSpikes = { { t = 0.12, n = 9 } }, spikePrecast = { { t = 0.74, n = 9 } },
		["aims:Demonic Overgrowth"] = { { t = 0, n = 1 } }, ["snap:Demonic Overgrowth"] = { { t = 0, n = 1 } }, ["shoots:Dark Mage"] = { { t = 0, n = 3 } }, ["swing:Demon Warrior"] = { { t = 0.4, r = 8.2, n = 1 } } }
	local TELLS = { "precast", "indicator", "telegraph", "warning", "castmark" }      -- models that only announce something
	local samples, savedAt, felt = {}, 0, {}
	local function save() if os.clock() - savedAt > 5 then savedAt = os.clock() pcall(writefile, STRIKES, HttpService:JSONEncode(strikes)) end end
	local function addStrike(name, t, r, n)
		local l = strikes[name]
		if not l then l = {} strikes[name] = l end
		for _, s in ipairs(l) do if (s.r ~= nil) == (r ~= nil) and math.abs(s.t - t) < 0.15 then s.n = math.max(s.n, n); if r then s.r = math.max(s.r, r) end return end end
		l[#l + 1] = { t = t, r = r, n = n }
	end
	pcall(function()
		local d = isfile(STRIKES) and HttpService:JSONDecode(readfile(STRIKES))
		for name, l in pairs(type(d) == "table" and d or {}) do for _, s in ipairs(l) do if tonumber(s.t) then addStrike(name, s.t, tonumber(s.r), tonumber(s.n) or 2) end end end
	end)
	-- a hit nothing known explains: twice at the same age (four times when nothing showed it) and it's a strike of that attack
	E.noteHit = function(name, age, dist)
		if not name or age < 0 or age > 15 then return end
		local key = name .. (dist and "~" or "")
		local l = samples[key] or {}
		samples[key] = l
		l[#l + 1] = { age, dist or 0 }
		if #l > 30 then table.remove(l, 1) end
		local n, sum, far = 0, 0, 0
		for _, x in ipairs(l) do if math.abs(x[1] - age) < 0.12 then n += 1; sum += x[1]; far = math.max(far, x[2]) end end
		if n < (dist and 4 or 2) then return end
		addStrike(name, math.floor(sum / n * 100 + 0.5) / 100, dist and math.min(math.ceil(far), 40) or nil, n)
		save()
	end
	E.strikesOf = function(name) return strikes[name] end
	-- the next strike of a mark at that age: when, or nil when it isn't known; and whether they're all over
	local function upcoming(k, age)
		local l = strikes[k.name]
		local known, soon = false, nil
		for _, s in ipairs(l or {}) do
			if not s.r then
				known = true
				local till = s.t < 0.3 and s.t + 0.5 or s.t + 0.3
				if age < till and (not soon or s.t < soon) then soon = s.t end
			end
		end
		return soon, known and not soon
	end
	local inside
	local function size2(o)
		local s = { o.Size.X, o.Size.Y, o.Size.Z }
		table.sort(s)
		return s[2], s[3]
	end
	-- The rhythm of an attack: some come in bursts with seconds of quiet between them. `gap` is the shortest quiet seen.
	local rhythm = {}
	local function beatOf(name, now)
		local r = rhythm[name]
		if not r then rhythm[name] = { last = now } return end
		local d = now - r.last
		if d > 3.5 and d < 25 then r.gap = r.gap and math.min(r.gap, d) or d end
		r.last = now
	end
	local function quiet(now)                                -- in the middle of such a quiet
		local last, gap = nil, nil
		for _, r in pairs(rhythm) do if not last or r.last > last then last, gap = r.last, r.gap end end
		return gap ~= nil and now - last > 0.8 and now - last < gap - 1.3
	end
	local function watch(o)
		if not o:IsA("BasePart") or not o.Parent then return end
		local n, holder = string.lower(o.Name), o.Parent
		local hn = holder == Workspace and "" or holder.Name
		if string.find(string.lower(hn), "safe", 1, true) then
			if n == "precast" or n == "primarypart" then zones[o] = os.clock() end
			return
		end
		-- (the safe corners of The Canals are always there, each a model with a number for a name in a folder called safe spots)
		local up = holder.Parent
		for _ = 1, 4 do
			if not up or up == Workspace or up == game then break end
			if string.find(string.lower(up.Name), "safe", 1, true) then return end
			up = up.Parent
		end
		local ch = LocalPlayer.Character
		if ch and o:IsDescendantOf(ch) then return end
		local function add(exact)
			local shape
			pcall(function() shape = o.Shape.Name end)
			marks[o] = { name = hn ~= "" and hn or "a marked area", at = os.clock(), exact = exact, pos = o.Position, seen = os.clock(), v = Vector3.zero,
				round = shape == "Cylinder" and "X" or shape == "Ball" and "all" or nil }
		end
		-- the game's own names for them: hitBox, precast, and in some dungeons innerHitbox, leftPrecast, damageArea (and the
		-- one that marks the good side)
		local good = string.find(n, "good", 1, true) or string.find(n, "safe", 1, true)
		local hit = not good and (string.find(n, "hitbox", 1, true) or string.find(n, "damagearea", 1, true)) ~= nil
		if hit or not good and string.find(n, "precast", 1, true) then
			-- players' skills have such parts too; the game keeps those apart by name
			if mine[hn] and not enemyMade[hn] then return end
			add(hit)
			if hit then
				beatOf(hn, os.clock())
				-- a long line that starts at a boss: that boss aims at people far off. Good to know before the next one, too
				if math.max(o.Size.X, o.Size.Z) >= 60 then
					for _, f in ipairs(E.foes(0.5)) do
						if (f.boss or f.big) and not (strikes["aims:" .. f.m.Name] and strikes["snap:" .. f.m.Name]) and inside(o, { exact = true }, f.root or f.pos) then
							local first = 9
							for _, s in ipairs(strikes[hn] or {}) do if not s.r then first = math.min(first, s.t) end end
							if not strikes["aims:" .. f.m.Name] then addStrike("aims:" .. f.m.Name, 0, nil, 1) save() end
							-- ... and one that strikes the moment it shows can only be kept away from beforehand
							if first < 0.45 then addStrike("snap:" .. f.m.Name, 0, nil, 1) save() end
						end
					end
				end
			end
			local m = o:FindFirstAncestorOfClass("Model")
			while m do things[m] = nil m = m:FindFirstAncestorOfClass("Model") end
		elseif holder ~= Workspace and enemyMade[hn] and not mine[hn] and n ~= "primarypart" and o.Transparency < 1 and not o.CanCollide and math.max(o.Size.X, o.Size.Z) >= 5 then
			-- an enemy's model that's there to announce an attack, whatever its parts are called
			local low = string.lower(hn)
			for _, w in ipairs(TELLS) do if string.find(low, w, 1, true) and not string.find(low, "minion", 1, true) then add(false) break end end
		elseif (holder == Workspace or hn == "WinterBossFX") and not mine[o.Name] and o.Anchored and not o.CanCollide and o.Material == Enum.Material.Neon then
			local a, b = size2(o)
			if a >= (holder == Workspace and 6 or 2) and b <= 160 then add(false) end
		end
	end
	-- Everything else an enemy makes: rockets, rifle shots, thrown pumpkins, orbs, crescents. About a third of the game's enemy
	-- models have no part that says where they hit. Such a thing counts while it flies; one that lies still only once it has
	-- hurt somebody.
	local hatching = {}                                      -- marks where something is about to be let loose
	local function watchThing(o)
		if not (o:IsA("Model") or o:IsA("BasePart")) or o.Parent ~= Workspace or mine[o.Name] or things[o] then return end
		if Players:GetPlayerFromCharacter(o) or o:FindFirstChildOfClass("Humanoid") then return end
		local low = string.lower(o.Name)
		if enemyMade[o.Name] and string.find(low, "minion", 1, true) and string.find(low, "spawn", 1, true) then
			local p = o:IsA("BasePart") and o or nil
			if not p then for _, x in ipairs(o:GetDescendants()) do if x:IsA("BasePart") then p = x break end end end
			if p then hatching[o] = { at = os.clock(), pos = p.Position } end
			return
		end
		if string.find(low, "overhead", 1, true) or string.find(low, "safe", 1, true) or string.find(low, "onfire", 1, true)
			or string.find(low, "forcefield", 1, true) or string.find(low, "rotatingcircle", 1, true) or string.find(low, "explosion", 1, true) then return end
		-- what hangs over somebody's head follows them, it doesn't fly at them
		if string.find(low, "mark", 1, true) and (enemyMade[o.Name] or string.find(low, "boss", 1, true)) then
			local p = o:IsA("BasePart") and o or o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true)
			if p then E.overhead[o] = { at = os.clock(), part = p } end
			return
		end
		if o:IsA("BasePart") then if marks[o] then return end
		else
			for _, x in ipairs(o:GetDescendants()) do
				local n = string.lower(x.Name)
				if x:IsA("BasePart") and (string.find(n, "hitbox", 1, true) or string.find(n, "precast", 1, true) or string.find(n, "damagearea", 1, true)) then return end
			end
		end
		local n = 0
		for _ in pairs(things) do n += 1 end
		if n < 80 then things[o] = { name = o.Name, at = os.clock(), known = enemyMade[o.Name] == true or o:IsA("BasePart") and o.Name == "Model" } end
	end
	root:add(Workspace.ChildAdded:Connect(function(o) task.defer(function() pcall(watchThing, o) end) end))
	root:add(Workspace.DescendantAdded:Connect(function(o) if o:IsA("BasePart") then task.defer(function() pcall(watch, o) end) end end))
	-- how far in you are along each side of a shape, or nil when you're outside it
	function inside(p, k, pos)
		local l, s = p.CFrame:PointToObjectSpace(pos), p.Size
		local axes = { { l.X, s.X / 2, p.CFrame.RightVector }, { l.Y, s.Y / 2, p.CFrame.UpVector }, { l.Z, s.Z / 2, p.CFrame.LookVector * -1 } }
		for _, a in ipairs(axes) do
			-- a mark on the floor counts as high as a person; a hit box only as high as it is
			a[4] = math.abs(a[3].Y) > 0.7
			a[2] += a[4] and (k.exact and 3.5 or 8) or 2.5
			if math.abs(a[1]) > a[2] then return nil end
		end
		if k.round == "all" then if l.Magnitude > s.X / 2 + 2.5 then return nil end
		elseif k.round == "X" and math.sqrt(l.Y * l.Y + l.Z * l.Z) > math.max(s.Y, s.Z) / 2 + 2.5 then return nil end
		return axes
	end
	-- swings: enemy -> when it began
	local swings, swung, swungLast = {}, {}, setmetatable({}, { __mode = "k" })
	E.overhead = {}                                          -- marks over people's heads
	local FAST = { attack = true, swing = true, slash = true, smash = true, slam = true }
	local CALM = { "idle", "walk", "run", "jump", "fall", "land", "climb", "sit", "swim", "death", "die", "spawn", "hurt", "stun", "emote", "dance", "wave", "cheer", "point", "laugh", "tool" }
	local function watchSwings(m, b)
		pcall(function()
			local own = m:FindFirstChild("attack")
			own = own and own:IsA("Animation") and own.AnimationId or nil
			local animator = b.hum:FindFirstChildOfClass("Animator")
			if not animator then return end                   -- not there yet: looked for again next time
			b.watched = true
			b.conn = animator.AnimationPlayed:Connect(function(track)
				local a = track.Animation
				local name = a and string.lower(a.Name) or ""
				local yes = a and ((own and a.AnimationId == own) or FAST[name])
				-- most enemies have attacks under other names as well; anything that isn't standing or walking and doesn't repeat
				if a and not yes and not b.boss and not track.Looped then
					yes = true
					for _, w in ipairs(CALM) do if string.find(name, w, 1, true) then yes = false break end end
				end
				if yes then swings[m] = os.clock() swungLast[m] = swings[m] swung[m.Name] = true end
			end)
		end)
	end
	E.watchSwings = watchSwings
	-- how fast something goes, from two looks at it. Past 150 studs a second it takes two in a row that agree: a model is often
	-- made somewhere else and then put in its place
	local function speedOf(k, p, now)
		local v = (p - k.pos) / (now - k.seen)
		local m, was = v.Magnitude, k.raw
		k.raw, k.pos, k.seen = v, p, now
		if m > 1500 then return Vector3.zero end
		if m > 150 and not (was and was.Magnitude > 100 and was.Unit:Dot(v.Unit) > 0.95) then return Vector3.zero end
		return v
	end
	-- How far an enemy's swing reaches, in every direction. The game says how near it wants to be; how far it then really hits
	-- is learned from being hit (a Demon Warrior gets you seven studs up).
	local function swingReach(m, part)
		local d = m:FindFirstChild("meleeDistance")
		local _, wide = size2(part)
		local r = (d and tonumber(d.Value) or 3) + math.clamp(wide / 2, 1, 12) + 3.5
		for _, s in ipairs(strikes["swing:" .. m.Name] or {}) do if s.r then r = math.max(r, s.r) end end
		return r
	end
	-- Does it hit from afar? The game says so of most; of the rest it's learned from being hit with nobody near.
	-- (`only`: what the game says and nothing else. One that was only learned about may hit up close as well: it's kept clear of)
	E.shoots = function(m, only)
		local style = m:FindFirstChild("enemyStyle")
		return style ~= nil and style.Value == "ranged" or not only and strikes["shoots:" .. m.Name] ~= nil
	end
	-- One that keeps its distance itself. (A Dark Magician calls itself melee and shoots from fifty studs. It isn't one to run to
	-- first, though: the Bodyguards stand in between)
	E.standsOff = function(m)
		local far = m:FindFirstChild("attackDistance")
		return E.shoots(m) or far ~= nil and (tonumber(far.Value) or 0) >= 25
	end
	E.swingReach = function(f) return swingReach(f.m, f.part) end
	E.swungAt = function(m) return swungLast[m] or -100 end
	E.swinging = function(m) local at = swings[m] return at ~= nil and os.clock() - at < 0.6 end
	local act, actAt = {}, -1                               -- what's live right now, gathered once per step
	local done = {}                                          -- marks still there that have already struck
	local glow = {}                                          -- an attack's name -> how long after it shows it lights up
	local lit = setmetatable({}, { __mode = "k" })           -- an attack's model -> when its mark lit up
	local function scan()
		local now = os.clock()
		if now - actAt < 0.025 then return act end
		actAt = now
		table.clear(act)
		table.clear(done)
		for p, k in pairs(marks) do
			if not p.Parent or not p:IsDescendantOf(Workspace) or now - k.at > 12 then
				-- a warning that's just gone is when it hits: the place stays dangerous for a moment longer
				if not k.exact and k.last and now - k.at < 6 and not select(2, upcoming(k, now - k.at)) then
					k.gone = k.gone or now
					if now - k.gone < 0.45 then act[#act + 1] = { ghost = k.last, k = k, c = k.pos, rad = k.last.Size.Magnitude / 2 + 14 } else marks[p] = nil end
				else marks[p] = nil end
			else
				k.gone, k.last = nil, { CFrame = p.CFrame, Size = p.Size }
				if not k.noted or now - k.noted > 0.2 then k.noted = now; E.rememberAttack(p, k) end
				if now - k.seen > 0.05 then
					k.v = speedOf(k, p.Position, now)
				end
				local a = { p = p, k = k, c = p.Position, rad = p.Size.Magnitude / 2 + 14 }
				local age = now - k.at
				local soon, over_ = upcoming(k, age)
				-- never been hurt by it, but seen when it lights up
				local g = glow[k.name]
				if g and not soon and not over_ then if age < g + 0.35 then soon = g else over_ = true end end
				a.strike = soon
				-- A mark that suddenly lights up is striking at that moment (measured: a second after it shows, then it lies there for
				-- three more). Unless it's known to strike again later, it's over half a second after that.
				local holder = p.Parent
				local tr = k.exact and 1 or p.Transparency
				if k.tr and k.tr - tr >= 0.4 and now - k.trAt < 0.3 and age > 0.4 then lit[holder] = lit[holder] or now if holder ~= Workspace then glow[k.name] = glow[k.name] and math.max(glow[k.name], age) or age end end
				k.tr, k.trAt = tr, now
				if holder ~= Workspace and lit[holder] and not soon and now - lit[holder] > 0.6 then over_ = true end
				if over_ then done[#done + 1] = a else act[#act + 1] = a end
				-- the strikes nothing shows, further out
				if k.exact then for _, s in ipairs(strikes[k.name] or {}) do
					if s.r and age < s.t + 0.2 then act[#act + 1] = { ring = true, k = { name = k.name, at = k.at, exact = false, v = Vector3.zero, ring = true }, strike = s.t, c = p.Position, rad = s.r + 20, r = s.r + 2 } end
				end end
			end
		end
		for o, k in pairs(things) do
			if not o.Parent or now - k.at > 14 then things[o] = nil
			else
				local p = o
				if o:IsA("Model") then
					p = k.part
					if not p or not p.Parent then
						-- its middle: what the game moves it by, else its biggest part; its size: the biggest one that shows
						p = o.PrimaryPart
						local big = 0
						for _, x in ipairs(o:GetDescendants()) do
							if x:IsA("BasePart") then
								local s = math.max(x.Size.X, x.Size.Z)
								if s > big and s < 60 then big = s; if not o.PrimaryPart then p = x end end
							end
						end
						k.part, k.wide = p, math.clamp(big / 2, 1, 14) + 2.2
					end
				else k.wide = math.clamp(math.max(p.Size.X, p.Size.Z) / 2, 1, 14) + 2.2 end
				if p then
					local at = p.Position
					if not k.pos then k.pos, k.seen, k.v = at, now, Vector3.zero
					elseif now - k.seen > 0.05 then k.v = speedOf(k, at, now) end
					local hurts = strikes["thing:" .. k.name] ~= nil
					local fast = (k.v * flat).Magnitude > 9
					if hurts or k.known and fast then act[#act + 1] = { thing = o, k = k, c = at, rad = k.wide + 6, r = k.wide } end
				end
			end
		end
		for _, b in ipairs(E.bombs()) do
			act[#act + 1] = { ring = true, k = { name = b.name, at = b.at, exact = false, v = Vector3.zero, ring = true }, c = b.pos, rad = 28, r = b.left < 0.8 and 24 or 8 }
		end
		if GS.dodgeSwings then
			for m, at in pairs(swings) do
				local part = m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
				if not part or now - at > 0.65 then swings[m] = nil
				else
					local d = m:FindFirstChild("meleeDistance")
					local b = E.bodyOf(m)
					local k = { name = m.Name .. "'s swing", at = at, exact = false, swing = true, v = Vector3.zero }
					if b and b.big and b.parts and b.box then
						-- a giant swings with its whole body: measured from whichever part of it is nearest
						local r = (d and tonumber(d.Value) or 3) + 4
						act[#act + 1] = { swing = m, k = k, parts = b.parts, c = b.box.cf.Position, rad = b.box.size.Magnitude / 2 + r + 8, r = r }
					else
						local r = swingReach(m, part)
						act[#act + 1] = { swing = m, k = k, c = part.Position, rad = r + 8, r = r }
					end
				end
			end
		end
		return act
	end
	E.attacks = scan
	-- What runs at you and blows up (a box of 40 by 40, so 28 to its corners; enough to kill from full health; 3.5 seconds after it appears, or at
	-- once when it gets to you), and the places where one is about to appear.
	E.BLAST = 27
	local bombs, bombsAt = {}, -1
	E.bombs = function()
		local now = os.clock()
		if now - bombsAt < 0.05 then return bombs end
		bombsAt = now
		bombs = {}
		for m, b in pairs(E.loose) do
			local part = m.Parent and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
			if not part or b.hum.Health <= 0 or now - b.at > 15 then E.loose[m] = nil
			else bombs[#bombs + 1] = { m = m, name = m.Name, at = b.at, pos = part.Position, v = math.max(b.hum.WalkSpeed, 16), r = E.BLAST, wait = 0, left = math.max(b.at + 4 - now, 0.3) } end
		end
		for o, h in pairs(hatching) do
			if not o.Parent or now - h.at > 1.8 then hatching[o] = nil
			else bombs[#bombs + 1] = { m = o, name = "what's about to appear", at = h.at, pos = h.pos, v = 16, r = E.BLAST, mark = true, wait = math.max(h.at + 1.5 - now, 0), left = math.max(h.at + 5.5 - now, 0.3) } end
		end
		return bombs
	end
	-- Is something here aiming at you from afar? Lines, spikes and shots go to where you were a good half second ago (measured:
	-- 0.65 s for one boss's lines), so whoever keeps going sideways isn't there any more; whoever runs straight at it is.
	local aimedAt, met = -100, {}                            -- boss -> when you first came near it
	-- one that's been seen to aim, and any boss at first, until it's known what it does
	local function aims(f, now)
		if strikes["aims:" .. f.m.Name] then return true end
		met[f.m.Name] = met[f.m.Name] or now
		return now - met[f.m.Name] < 25
	end
	-- a boss known for lines that go to where you were, and not in one of its pauses
	E.aimsFar = function(f) return (f.boss or f.big) and strikes["aims:" .. f.m.Name] ~= nil and not quiet(os.clock()) end
	E.snaps = function(f) return strikes["snap:" .. f.m.Name] ~= nil and not quiet(os.clock()) end
	E.aimedAt = function(pos)
		local now = os.clock()
		local calm = quiet(now)
		if now - aimedAt < 0.3 and not calm then return true end
		for _, a in ipairs(scan()) do
			if not calm and not a.k.swing and not a.ring and now - a.k.at < 3 and (a.c - pos).Magnitude < a.rad + 60 then aimedAt = now + 6 return true end
		end
		for _, f in ipairs(E.foes(0.3)) do
			local d = ((f.pos - pos) * flat).Magnitude
			if d < 130 then
				if not calm and (f.boss or f.big) and d < 185 and aims(f, now) or d < 65 and E.shoots(f.m) then aimedAt = now + 0.5 return true end
			end
		end
		return false
	end
	-- an attack that covered this place within the last second, also one that's already over: for naming what hurt
	local over = {}
	E.lately = function(pos)
		local now = os.clock()
		for i = #over, 1, -1 do
			local o = over[i]
			if now - o.at > 1.2 then table.remove(over, i)
			else
				local l = o.cf:PointToObjectSpace(pos)
				if math.abs(l.X) < o.s.X / 2 + 5 and math.abs(l.Y) < o.s.Y / 2 + 8 and math.abs(l.Z) < o.s.Z / 2 + 5 then return o.name end
			end
		end
		return nil
	end
	local function remember(p, k) if #over < 60 then over[#over + 1] = { cf = p.CFrame, s = p.Size, name = k.name, at = os.clock() } end end
	E.rememberAttack = remember
	local X, Y, Z = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
	local function within(a, pos)
		if (a.c - pos).Magnitude > a.rad then return nil end
		if a.ghost then return inside(a.ghost, a.k, pos) end
		if a.p then return a.p.Parent and inside(a.p, a.k, pos) or nil end
		if a.ring then
			local d = pos - a.c
			local f = d * flat
			if f.Magnitude > a.r or math.abs(d.Y) > 16 then return nil end
			return { { f.Magnitude, a.r, f.Magnitude > 0.1 and f.Unit or X }, { d.Y, 16, Y, true } }
		end
		if a.parts then
			local d = pos - E.bodyPoint({ big = true, parts = a.parts, pos = a.c }, pos)
			if (d * flat).Magnitude > a.r or math.abs(d.Y) > a.r + 3 then return nil end
			return { { d.X, a.r, X }, { d.Y, a.r + 3, Y, true }, { d.Z, a.r, Z } }
		end
		local d = pos - a.c
		local f = (d * flat).Magnitude
		if a.thing then
			if f > a.r or math.abs(d.Y) > a.r + 3 then return nil end
			return { { d.X, a.r, X }, { d.Z, a.r, Z } }
		end
		-- a swing reaches as far up as it does to the side
		if d.Magnitude > a.r then return nil end
		local side, up = math.sqrt(math.max(a.r * a.r - d.Y * d.Y, 0)), math.sqrt(math.max(a.r * a.r - f * f, 0))
		local to = f > 0.1 and (d * flat).Unit or X
		return { { f, side, to }, { d.Y, up, Y, true }, { 0, side, Vector3.new(-to.Z, 0, to.X) } }
	end
	-- Something that flies: does it pass through a place between two moments from now? Its whole way counts, not a few points
	-- of it: at 70 studs a second it's ten studs further with every seventh of a second. Gives the time, and the way out to
	-- its sides.
	local function passes(a, pos, t0, t1)
		local v = a.k.v
		local speed = v.Magnitude
		if (a.c - pos).Magnitude > a.rad + speed * t1 then return nil end
		local lo, hi = t0, t1
		local function slab(x, u, h)                         -- |x - u t| <= h
			if math.abs(u) < 0.01 then if math.abs(x) > h then lo = math.huge end return end
			local p, q = (x - h) / u, (x + h) / u
			if p > q then p, q = q, p end
			lo, hi = math.max(lo, p), math.min(hi, q)
		end
		local across = Vector3.new(-v.Z, 0, v.X)
		across = across.Magnitude > 0.5 and across.Unit or X
		local half
		if a.p then
			local cf, s = a.p.CFrame, a.p.Size
			local l = cf:PointToObjectSpace(pos)
			local u = l - cf:PointToObjectSpace(pos - v)
			local up = a.k.exact and 3.5 or 6
			slab(l.X, u.X, s.X / 2 + 2.2) slab(l.Y, u.Y, s.Y / 2 + (math.abs(cf.UpVector.Y) > 0.7 and up or 2.2)) slab(l.Z, u.Z, s.Z / 2 + 2.2)
			half = math.abs(cf.RightVector:Dot(across)) * s.X / 2 + math.abs(cf.UpVector:Dot(across)) * s.Y / 2 + math.abs(cf.LookVector:Dot(across)) * s.Z / 2 + 2.2
		else
			local d = pos - a.c
			slab(d.X, v.X, a.r) slab(d.Y, v.Y, a.r + 3) slab(d.Z, v.Z, a.r)
			half = a.r
		end
		if lo > hi then return nil end
		return { { (pos - a.c):Dot(across), half, across } }, lo
	end
	-- is a point inside an attack `t` seconds from now? Without `t`: now or within the next half second
	E.hot = function(pos, t)
		for _, a in ipairs(scan()) do
			local v = a.k.v
			if v.Magnitude <= 2 then
				local axes = within(a, pos)
				if axes and not (t and a.strike and a.strike >= 0.3 and a.strike - (os.clock() - a.k.at) < t - 0.25) then return axes, a.k, a end
			elseif t then
				local axes, at = passes(a, pos, math.max(t - 0.02, 0), t + 0.02)
				if axes then return within(a, pos - v * at) or axes, a.k, a end
			else
				-- half a second ahead and no more: who dodges earlier is dodging all the time and lets the shooters walk up
				local axes, at = passes(a, pos, 0, 0.55)
				if axes then return within(a, pos - v * at) or axes, a.k, a end
			end
		end
		return nil
	end
	-- does anything strike this place just then, `t` seconds from now? For ways that only pass through
	E.strikesThen = function(pos, t)
		local now = os.clock()
		for _, a in ipairs(scan()) do
			if a.k.v.Magnitude > 2 then if passes(a, pos, math.max(t - 0.13, 0), t + 0.13) then return true end
			elseif not a.k.swing and not a.ring and within(a, pos) then
				if a.strike then local l = a.strike - (now - a.k.at) if l > t - 0.3 and l < t + 0.3 then return true end
				elseif t < 1.2 then return true end
			end
		end
		return false
	end
	-- how many strikes would still hit somebody who gets to a place `t` seconds from now and stays
	E.load = function(pos, t)
		local n, now = 0, os.clock()
		for _, a in ipairs(scan()) do
			local v = a.k.v
			if v.Magnitude > 2 then if passes(a, pos, t or 0, (t or 0) + 1.2) then n += 1 end
			elseif within(a, pos) and not (t and a.strike and a.strike >= 0.3 and a.strike - (now - a.k.at) < t - 0.2) then n += 1 end
		end
		return n
	end
	-- What just struck here, for naming it and learning from it: first what's known to strike at that age, then the only
	-- thing that covers the place, then (nothing shows it) the youngest attack close by.
	E.struckBy = function(pos, learn)
		local now = os.clock()
		scan()
		local cover, seen, names = nil, {}, 0
		local young, yd
		for _, list in ipairs({ act, done }) do
			for _, a in ipairs(list) do
				local age = now - a.k.at
				if within(a, pos) then
					if a.k.swing and learn and a.swing and not a.parts and (pos - a.c).Magnitude > a.r - 1.5 then
						-- caught at the very edge: it reaches a bit further than thought
						addStrike("swing:" .. a.swing.Name, 0.4, math.min(math.floor(((pos - a.c).Magnitude + 1.3) * 10) / 10, 16), 1)
						save()
					end
					if a.k.swing or a.thing or a.k.v.Magnitude > 2 then return a.k end
					for _, s in ipairs(strikes[a.k.name] or {}) do if (s.r ~= nil) == (a.ring == true) and math.abs(s.t - age) < 0.2 then return a.k end end
					if not a.ring and not seen[a.k.name] then seen[a.k.name] = true; names += 1; cover = a.k end
				end
				if a.p and age < 4 and a.k.v.Magnitude <= 2 then
					local d = ((pos - a.c) * flat).Magnitude
					if d < 40 and (not young or a.k.at > young.at + 0.05 or math.abs(a.k.at - young.at) <= 0.05 and d < yd) then young, yd = a.k, d end
				end
			end
		end
		if learn and names == 0 then
			-- something without a hit part right here: that's what it was. Twice, and it's kept clear of from then on
			for _, k in pairs(things) do
				if k.pos and k.part and (k.pos - pos).Magnitude < (k.wide or 3) + 4 then
					local key = "thing:" .. k.name
					felt[key] = (felt[key] or 0) + 1
					if felt[key] >= 2 then addStrike(key, 0, nil, felt[key]) save() end
					return k
				end
			end
			-- an enemy that swung a moment ago and wasn't thought to reach this far: it does
			local m, md
			for e, at in pairs(swings) do
				local part = now - at > 0.12 and e.Parent and (e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart)
				local d = part and (part.Position - pos).Magnitude
				if d and d < 15 and (not md or d < md) then m, md = e, d end
			end
			if m then
				-- a little further than thought: believed at once; a lot further may have been something else, so only the second time
				local key = "swing:" .. m.Name
				felt[key] = (felt[key] or 0) + 1
				local part = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				if md < swingReach(m, part) + 2.5 or felt[key] >= 3 then
					felt[key] = 0
					addStrike(key, 0.4, math.min(math.floor((md + 1.3) * 10) / 10, 16), 1)
					save()
				end
				return { name = m.Name .. "'s swing", at = swings[m], swing = true, v = Vector3.zero }
			end
		end
		if learn and names == 0 then
			-- nobody near and nothing to see: whoever's the nearest further off and can see you. Three times, and it's one that shoots
			local m, md, close = nil, 70, false
			for _, f in ipairs(E.foes(0.3)) do
				local d = (f.pos - pos).Magnitude
				if d < 15 then close = true elseif d < md and not f.boss and not swung[f.m.Name] and E.sees(f.pos, pos) then m, md = f.m, d end
			end
			if m and not close and not E.shoots(m) then
				local key = "shoots:" .. m.Name
				felt[key] = (felt[key] or 0) + 1
				if felt[key] >= 3 then addStrike(key, 0, nil, 3) save() end
			end
		end
		if learn then
			if names == 1 then E.noteHit(cover.name, now - cover.at)
			elseif names == 0 and young then E.noteHit(young.name, now - young.at, yd) end
		end
		return cover
	end
	-- Too late to get out of it: a line that strikes a tenth of a second after it shows. Turning round for it only puts you in
	-- the way of the next one, so whoever is going sideways keeps going.
	E.tooLate = function(pos, to)
		local far, sure = ((to - pos) * flat).Magnitude / E.speed(), false
		for _, a in ipairs(scan()) do
			if a.k.v.Magnitude <= 2 and within(a, pos) then
				if a.k.swing or not a.strike then return false end
				if a.strike - (os.clock() - a.k.at) > far - 0.05 then return false end
				sure = true
			elseif a.k.v.Magnitude > 2 and passes(a, pos, 0, 0.8) then return false end
		end
		return sure
	end
	-- the shortest way out of an attack you're standing in, or nil. `air`: upwards counts too
	E.wayOut = function(pos, air)
		local axes, k = E.hot(pos)
		if not axes then return nil end
		local best, cost
		for _, a in ipairs(axes) do
			for _, side in ipairs({ 1, -1 }) do
				local go = a[3] * side * (a[2] - a[1] * side + 1.5)
				local rise = go.Y
				if not a[4] or (air and rise > 0) then
					if not air then go = go * flat end
					local to = pos + go
					local c = go.Magnitude + (E.hot(to) and 40 or 0) + (E.sees(pos, to) and 0 or 60)
					-- sideways beats running along with something that's moving
					if go.Magnitude > 0.01 and k.v.Magnitude > 2 and math.abs(go.Unit:Dot(k.v.Unit)) > 0.7 then c += 25 end
					if not best or c < cost then best, cost = to, c end
				end
			end
		end
		return best
	end
	-- On foot: where to run from what's about to hit here, and how many seconds that leaves. Weighs how far it is, what's
	-- in the way, what will be hitting there on arrival, and who stands there. Keeps to its choice until that turns bad.
	local esc
	E.escape = function(pos)
		local axes, k = E.hot(pos)
		if not axes then esc = nil return nil end
		local now, speed = os.clock(), E.speed()
		-- the first of all the strikes that reach here
		local left
		for _, a in ipairs(scan()) do
			if a.k.v.Magnitude > 2 or within(a, pos) then
				local age = now - a.k.at
				local l = a.k.swing and math.max(0.45 - age, 0) or a.strike and math.max(a.strike - age, 0) or a.k.exact and 0.25 or math.max(WARNING - age, 0)
				if within(a, pos) and (not left or l < left) then left = l end
			end
		end
		left = left or 0.25
		if esc and now - esc.at < 0.6 and ((esc.to - pos) * flat).Magnitude > 1 and E.load(esc.to, ((esc.to - pos) * flat).Magnitude / speed) <= esc.n then return esc.to, left end
		local near = {}
		for _, f in ipairs(E.foes(0.2)) do if ((f.pos - pos) * flat).Magnitude < 45 then near[#near + 1] = f.pos end end
		local c = {}
		local function add(to)
			local d = (to - pos) * flat
			local far = d.Magnitude
			if far < 0.5 then return end
			local cost = far
			-- every strike it would still be under counts: when they can't all be got away from, the fewest
			local n = E.load(to, far / speed)
			cost += n * 90
			for _, x in ipairs({ 0.35, 0.7 }) do if E.hot(pos + d * x, far * x / speed) then cost += 4 end end
			for _, p in ipairs(near) do local x = ((p - to) * flat).Magnitude if x < 11 then cost += (11 - x) * 2 end end
			if #near > 0 then cost += E.tight(to.X, to.Z, pos.Y - 3) * 0.7 end
			c[#c + 1] = { to = to, cost = cost, n = n }
		end
		local short = E.wayOut(pos)
		if short then add(short) end
		for _, far in ipairs({ 4, 7, 11, 16, 23, 32, 42 }) do
			for i = 0, 11 do
				local a = i * math.pi / 6 + far
				add(pos + Vector3.new(math.cos(a) * far, 0, math.sin(a) * far))
			end
		end
		table.sort(c, function(a, b) return a.cost < b.cost end)
		local stay = E.load(pos, 0) * 90
		for i = 1, math.min(#c, 20) do
			if c[i].cost > stay + 60 then break end
			if E.open(pos, c[i].to) then
				esc = { to = c[i].to, at = now, n = c[i].n }
				return esc.to, left
			end
		end
		-- nothing's better than here: no use running in circles, the fight goes on
		if short and E.load(short, ((short - pos) * flat).Magnitude / speed) < E.load(pos, 0) then return short, left end
		esc = nil
		return nil
	end
	-- the nearest place the game marks as safe, while there is one
	E.safeZone = function(pos)
		local best, d
		for p, at in pairs(zones) do
			if not p.Parent or not p:IsDescendantOf(Workspace) or os.clock() - at > 30 then zones[p] = nil
			else
				local x = ((p.Position - pos) * flat).Magnitude
				if not d or x < d then best, d = p.Position, x end
			end
		end
		return best, d
	end
	-- Where the whole room is about to be hit and only one place isn't. Three ways the game does that:
	--  * places that are always there and light up for a few seconds ("Safe" written over them): The Canals' second boss
	--  * something with an arrow over it. Whoever gets to it is given a shield, and the shield covers everyone close to them:
	--    its last boss, who charges for eight seconds and then blows up everything within a hundred studs
	--  * a shield that's already there
	local signs, shields = {}, {}                            -- the boards over them; the shields
	local function sign(o)
		if o:IsA("BillboardGui") then
			local n = string.lower(o.Name)
			if string.find(n, "safe", 1, true) then signs[o] = "safe" elseif string.find(n, "arrowdown", 1, true) then signs[o] = "arrow" end
		elseif o:IsA("BasePart") and string.lower(o.Name) == "forcefield" and o.Size.X >= 8 then shields[o] = os.clock() end
	end
	root:add(Workspace.DescendantAdded:Connect(function(o) pcall(sign, o) end))
	task.spawn(function() for i, o in ipairs(Workspace:GetDescendants()) do pcall(sign, o) if i % 4000 == 0 then task.wait() end end end)
	local function partOf(o)
		local p = o:IsA("BillboardGui") and o.Adornee or o.Parent
		if p and p:IsA("Attachment") then p = p.Parent end
		if p and p:IsA("Model") then
			local h = p:FindFirstChild("hitBox") or p:FindFirstChild("HumanoidRootPart")
			p = h or p.PrimaryPart or p:FindFirstChildWhichIsA("BasePart", true)
		end
		return p and p:IsA("BasePart") and p or nil
	end
	local stay, stayTill = nil, -1
	E.refuge = function(pos)
		local now, best, bd = os.clock(), nil, nil
		for p, at in pairs(shields) do
			if not p.Parent or not p:IsDescendantOf(Workspace) or p.Transparency >= 1 or now - at > 40 then shields[p] = nil
			else
				local d = ((p.Position - pos) * flat).Magnitude
				if d < 200 and (not bd or d < bd) then best, bd = { pos = p.Position, r = math.max(p.Size.X / 2 - 3, 2), what = "the shield", mine = d < 1.8 }, d end
			end
		end
		if best then return best end
		for o, kind in pairs(signs) do
			if not o.Parent or not o:IsDescendantOf(Workspace) then signs[o] = nil
			elseif o.Enabled then
				local p = partOf(o)
				if p then
					local d = ((p.Position - pos) * flat).Magnitude
					if kind == "safe" then
						local box = p.Parent and p.Parent:FindFirstChild("hitBox") or p
						if box:IsA("BasePart") then p = box end
						if d < 200 and (not bd or d < bd) then
							best, bd = { pos = p.Position, r = math.clamp(math.min(math.max(p.Size.X, p.Size.Y), math.max(p.Size.Z, p.Size.Y)) / 2 - 3, 2, 12), what = "the safe spot" }, d
						end
					elseif d < 220 and (not bd or d < bd) then
						-- over a player: that's the one to be with; over an enemy: nothing to go to
						local m = p:FindFirstAncestorOfClass("Model")
						local who = m and Players:GetPlayerFromCharacter(m)
						if who or not (m and m:FindFirstChildOfClass("Humanoid")) then best, bd = { pos = p.Position, r = who and 5 or 1.2, part = p, fetch = who == nil, mine = who == LocalPlayer, what = who and who.Name or "what the arrow points at" }, d end
					end
				end
			end
		end
		if best and best.what == "the safe spot" then stay, stayTill = best, now + 1.3
		elseif not best and stay and now < stayTill then best = stay end            -- its light goes out a moment before it's over
		return best
	end
	-- who has such a sword over them, and since when
	E.marked = function()
		local t = {}
		for o, k in pairs(E.overhead) do
			if not o.Parent or not k.part.Parent or os.clock() - k.at > 8 then E.overhead[o] = nil
			else
				local at, near, nd = k.part.Position, nil, 5
				for _, m in ipairs(E.party and E.party.list or {}) do if m.alive then local d = ((m.pos - at) * flat).Magnitude if d < nd then near, nd = m, d end end end
				if near then t[#t + 1] = { pos = near.pos, at = k.at, me = near.p == LocalPlayer } end
			end
		end
		return t
	end
end

------------------------------------------------------------------------------------------------ steering
-- Every step on foot in a fight comes from here. There used to be five of these (one that dodged, one that ran away, one that
-- went round bosses, one that kept a warrior's distance, one that looked for a place to stand), each right by itself and each
-- undoing what the one before had just begun. Now there's one: it thinks about four seconds ahead, in ten steps, every one of
-- sixteen directions or standing still, keeps the best dozen ways after each step, and knows at any moment on the way what strikes
-- where, who would have come after you by then, and how good the place is for hitting. What it did a moment ago counts for
-- something, so it only changes its mind when there's a reason.
do
	local flat = Vector3.new(1, 0, 1)
	local S = { at = -10, thinks = 0, spent = 0, worst = 0 }
	E.steer = S
	local STEPS = { 0.2, 0.2, 0.25, 0.25, 0.35, 0.35, 0.45, 0.55, 0.65, 0.75 }
	local BEAM, WAYS = 12, 16
	local HARD, SOFT = 1.5, 1.7                              -- how much wider than drawn a strike is taken to be; and the margin it likes to keep
	local sin, cos, sqrt, abs, min, max, floor, huge = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.floor, math.huge

	-- What strikes, as flat shapes with a time: { x, z, two directions with a half width each (or a radius), speed, from, till, weight }
	local function shapeOf(a)
		local part = a.p or a.ghost
		if not part then return nil, a.r end
		local cf, s = part.CFrame, part.Size
		local k = a.k
		if k.round == "all" then return nil, s.X / 2 end
		if k.round == "X" and abs(cf.RightVector.Y) > 0.7 then return nil, max(s.Y, s.Z) / 2 end
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local ax, az, h1, h2
		if abs(u.Y) > 0.7 then ax, az, h1, h2 = r.X, r.Z, s.X / 2, s.Z / 2
		elseif abs(r.Y) > 0.7 then ax, az, h1, h2 = u.X, u.Z, s.Y / 2, s.Z / 2
		elseif abs(l.Y) > 0.7 then ax, az, h1, h2 = r.X, r.Z, s.X / 2, s.Y / 2
		else return nil, min(max(s.X, s.Y, s.Z) / 2, 30) end
		local n = sqrt(ax * ax + az * az)
		if n < 0.01 then return nil, max(h1, h2) end
		return { ax / n, az / n, h1, h2 }
	end
	local function reaches(a, pos)                           -- is any of it as high up as you are?
		local part = a.p or a.ghost
		local up = a.r or 16
		if part then
			local cf, s = part.CFrame, part.Size
			up = abs(cf.RightVector.Y) * s.X / 2 + abs(cf.UpVector.Y) * s.Y / 2 + abs(cf.LookVector.Y) * s.Z / 2 + (a.k.exact and 3.5 or 8)
		elseif a.ring then up = 16 else up += 3 end
		return abs(a.c.Y - pos.Y) <= up + abs(a.k.v.Y) * 0.5
	end
	local function strikes(pos, now, above, cover)
		local out, n = {}, 0
		for _, a in ipairs(E.attacks()) do
			local k, v = a.k, a.k.v
			local fast = v.Magnitude > 2
			local x, z = a.c.X - pos.X, a.c.Z - pos.Z
			if not (a.ring and not a.strike) and not (above and a.swing) and sqrt(x * x + z * z) < a.rad + 85 + (fast and v.Magnitude * 2 or 0) and reaches(a, pos) then
				local box, r = shapeOf(a)
				local age, from, till, w = now - k.at, 0, 0, 100
				if a.parts and a.swing then
					local p = E.bodyPoint({ big = true, parts = a.parts, pos = a.c }, pos)
					x, z = p.X - pos.X, p.Z - pos.Z
				end
				if fast then till = 2.6
				elseif a.swing then from, till = max(0.15 - age, 0), 0.6 - age
				elseif a.thing then till, w = 4, 45
				elseif a.strike then from, till = a.strike - age - 0.3, max(a.strike - age + 0.16, 0.06)
				elseif a.ghost then till = 0.4
				else
					-- nobody knows when: most likely about a second after it showed
					from, till, w = max(0.45 - age, 0), max(2 - age, 0.8), 85
				end
				local vague = not (fast or a.swing or a.thing or a.strike or a.ghost)
				if till > 0 then
					n += 1
					out[n] = { x = a.c.X, z = a.c.Z, box = box, r = r and r + (a.thing and 0.9 or HARD), vx = fast and v.X or 0, vz = fast and v.Z or 0, from = from, till = till, w = w, name = k.name, age = vague and age or nil }
					if a.parts then out[n].x, out[n].z = pos.X + x, pos.Z + z end
				end
			end
		end
		-- Somebody else is marked: the sword over them comes down after five seconds, on whoever stands there. Not when there's only
		-- one safe place for everybody: the game marks somebody just before it hits the whole room, and leaving is certain death.
		for _, m in ipairs(not cover and E.marked and E.marked() or {}) do
			local d = ((m.pos - pos) * flat).Magnitude
			if d > 3 and d < 60 then n += 1 out[n] = { x = m.pos.X, z = m.pos.Z, r = 14, vx = 0, vz = 0, from = max(4.2 - (now - m.at), 0), till = max(5.6 - (now - m.at), 0.1), w = 45, name = "a marked teammate" } end
		end
		return out, n
	end
	-- How deep a way from (x0, z0) to (x1, z1) between two moments goes into a strike: 1 right through it, a bit when it only
	-- passes close by, 0 not at all
	local function touches(h, x0, z0, x1, z1, t0, t1)
		local a, b = max(t0, h.from), min(t1, h.till)
		if a > b then return 0 end
		local long = t1 - t0
		local ux, uz = (x1 - x0) / long, (z1 - z0) / long
		local x, z = x0 + ux * (a - t0) - h.x - h.vx * a, z0 + uz * (a - t0) - h.z - h.vz * a
		ux -= h.vx uz -= h.vz
		local d = b - a
		local box = h.box
		if not box then
			local s = ux * ux + uz * uz
			local t = s > 0.01 and min(max(-(x * ux + z * uz) / s, 0), d) or 0
			local dx, dz = x + ux * t, z + uz * t
			local q = sqrt(dx * dx + dz * dz) - h.r
			return q <= 0 and 1 or q < SOFT and (1 - q / SOFT) * 0.16 or 0
		end
		local p, u = x * box[1] + z * box[2], ux * box[1] + uz * box[2]
		local q, v = z * box[1] - x * box[2], uz * box[1] - ux * box[2]
		local lo, hi = 0, d
		local h1, h2 = box[3] + HARD + SOFT, box[4] + HARD + SOFT
		if abs(u) < 0.01 then if abs(p) > h1 then return 0 end
		else local m, n = (-h1 - p) / u, (h1 - p) / u if m > n then m, n = n, m end lo, hi = max(lo, m), min(hi, n) end
		if abs(v) < 0.01 then if abs(q) > h2 then return 0 end
		else local m, n = (-h2 - q) / v, (h2 - q) / v if m > n then m, n = n, m end lo, hi = max(lo, m), min(hi, n) end
		if lo > hi then return 0 end
		h1 -= SOFT h2 -= SOFT lo, hi = 0, d
		if abs(u) < 0.01 then if abs(p) > h1 then return 0.1 end
		else local m, n = (-h1 - p) / u, (h1 - p) / u if m > n then m, n = n, m end lo, hi = max(lo, m), min(hi, n) end
		if abs(v) < 0.01 then if abs(q) > h2 then return 0.1 end
		else local m, n = (-h2 - q) / v, (h2 - q) / v if m > n then m, n = n, m end lo, hi = max(lo, m), min(hi, n) end
		return lo > hi and 0.1 or 1
	end

	-- Still standing in something that's about to strike: is there time left to get out? Counted at every step, else the way out
	-- of a big circle looks like a detour for so long that nobody goes on with it, until it's too late.
	local function doom(h, x, z, t, speed)
		x -= h.x z -= h.z
		local deep
		local box = h.box
		if box then deep = min(box[3] + HARD - abs(x * box[1] + z * box[2]), box[4] + HARD - abs(z * box[1] - x * box[2]))
		else deep = h.r - sqrt(x * x + z * z) end
		if deep <= 0 then return 0 end
		local at = h.age and max(1.15 - h.age, 0.1) or h.from
		local slack = at - t - deep / speed
		return h.w * (slack < 0 and 0.55 + 0.25 * min(deep / 10, 1) or 0.4 * max(1 - slack / 0.8, 0))
	end

	-- the outline of a giant from above: its middle seen from its root, which way it's turned, half its size
	S.outline = function(f)
		local b = f.box
		if not b or not b.cf or not f.root then return nil end
		local v = b.cf.RightVector
		local n = sqrt(v.X * v.X + v.Z * v.Z)
		if n < 0.9 then return nil end                         -- (lying on its side: no simple outline)
		return { b.cf.Position.X - f.root.X, b.cf.Position.Z - f.root.Z, v.X / n, v.Z / n, b.size.X / 2, b.size.Z / 2 }
	end
	-- how far a place is from it; (a, b): the place, seen from its root
	local function offBody(o, a, b)
		a -= o[1] b -= o[2]
		local u, v = max(abs(a * o[3] + b * o[4]) - o[5], 0), max(abs(b * o[3] - a * o[4]) - o[6], 0)
		return sqrt(u * u + v * v)
	end

	-- Who's coming, and after whom: an enemy that walks towards somebody else keeps going there
	local function chasers(pos, list, G)
		local out, sleep = {}, {}
		for _, b in ipairs(E.bombs()) do
			if ((b.pos - pos) * flat).Magnitude < 95 then out[#out + 1] = { x = b.pos.X, z = b.pos.Z, v = b.v * 1.03, r = 8, wait = b.wait, left = b.left, blast = b.r + 1.5, w = 400, me = true } end
		end
		for _, f in ipairs(list or {}) do
			local d = ((f.pos - pos) * flat).Magnitude
			if d > 75 then break end
			if f.awake == false and d > 20 then if #sleep < 8 then sleep[#sleep + 1] = f.pos end
			elseif d < 60 and #out < 9 and abs(f.pos.Y - pos.Y) < 14 then
				local v = f.vel or Vector3.zero
				local walk = f.stays and 0 or f.idle and ((f.boss or f.big) and 1 or 3) or max(f.hum.WalkSpeed, min(v.Magnitude, 24))
				if f.boss and v.Magnitude < 1 and d > 25 then walk = min(walk, 4) end
				if E.standsOff(f.m) then walk = min(walk, 10) end
				local tx, tz
				if v.Magnitude > 4 and d > 9 and v:Dot(((pos - f.pos) * flat).Unit) < v.Magnitude * 0.6 then
					for _, m in ipairs(E.party.list) do
						if m.alive and m.p ~= LocalPlayer then
							local o = (m.pos - f.pos) * flat
							if o.Magnitude < 60 and o.Magnitude > 1 and v:Dot(o.Unit) > v.Magnitude * 0.85 then tx, tz = m.pos.X, m.pos.Z break end
						end
					end
				end
				local c, r, body = f.pos, E.swingReach(f) + 0.4, nil
				if f.big and f.root then
					-- a giant: `pos` is the nearest bit of its body. Its reach goes round the whole of it
					local m = f.m:FindFirstChild("meleeDistance")
					c, r = f.root, ((f.root - f.pos) * flat).Magnitude + (m and tonumber(m.Value) or 3) + 4
					body = S.outline(f)
					if body then r = (m and tonumber(m.Value) or 3) + 4 end
				end
				-- fresh out of a swing it can't hit again for a moment
				out[#out + 1] = { m = f.m, x = c.X, z = c.Z, v = walk, r = r, body = body, tx = tx, tz = tz, w = 95 * (G.brave or 1) * (f.m == G.prey and 0.2 or 1), rest = E.swungAt and max(E.swungAt(f.m) + 0.95 - os.clock(), 0) or 0 }
			end
		end
		return out, sleep
	end

	-- the plan: a list of { t, x, z }, and what it costs
	local function think(pos, G)
		local now = os.clock()
		local speed = (G.speed or E.speed()) * 0.96
		local feet = G.feet or pos.Y - 3
		local hz, hn = strikes(pos, now, G.fly ~= nil, G.kind == "cover")
		local foes, asleep = chasers(pos, G.list, G)
		local fn = #foes
		local gx, gz = G.x, G.z
		local base = math.atan2(gz - pos.Z, gx - pos.X)
		local ox, oz = {}, {}
		for i = 1, WAYS do local a = base + (i - 1) * 2 * math.pi / WAYS ox[i], oz[i] = cos(a), sin(a) end
		-- where the last plan would have you at each step, to stay near it
		local keepX, keepZ
		if S.path and now - S.at < 0.6 and S.kind == G.kind and S.of == G.of then
			keepX, keepZ = {}, {}
			local t = now - S.at
			for i, dt in ipairs(STEPS) do t += dt keepX[i], keepZ[i] = S.place(t) end
		end
		-- the long way round somebody else worked out (running from a crowd)
		local guX, guZ
		if G.guide and now - G.guide.at < 0.5 then
			guX, guZ = {}, {}
			local t, px, pz = now - G.guide.at, G.guide.px, G.guide.pz
			for i, dt in ipairs(STEPS) do
				t += dt
				local k = t / 0.25
				local a = floor(k)
				if px[a + 1] then
					local x0, z0 = px[a] or pos.X, pz[a] or pos.Z
					guX[i], guZ[i] = x0 + (px[a + 1] - x0) * (k - a), z0 + (pz[a + 1] - z0) * (k - a)
				end
			end
		end
		local lastX, lastZ = 0, 0
		local _, _, hrp = E.me()
		local vel = hrp and hrp.AssemblyLinearVelocity * flat or Vector3.zero
		if vel.Magnitude > 4 then lastX, lastZ = vel.X / vel.Magnitude, vel.Z / vel.Magnitude
		elseif S.dir and now - S.at < 0.4 then lastX, lastZ = S.dir.X, S.dir.Z end
		local mates = {}
		if G.space ~= 0 then for _, m in ipairs(E.party.list) do if m.alive and m.p ~= LocalPlayer and (m.pos - pos).Magnitude < 40 then mates[#mates + 1] = m.pos end end end
		local seen = {}                                       -- squares looked up for this plan
		local budget = E.looked + (S.at < now - 2 and 260 or 110)
		local function cell(x, z, y)
			local key = (floor(x / 3) + 20000) * 40000 + floor(z / 3) + 20000
			local g = seen[key]
			if g == nil then
				if E.looked > budget then return y, true end
				g = E.cell(x, z, y) or false
				seen[key] = g
			end
			if g and abs(g - y) > 4.2 then return nil end
			return g or nil
		end
		local lo, hi, kLo, kHi, room = G.lo or 0, G.hi or 0, G.kLo or 1, G.kHi or 1, G.room or 0
		-- what the plan is about walks after you: the distance to keep is to where it will be, not to where it was
		local about = 0
		if G.of and not G.body then for i, f in ipairs(foes) do if f.m == G.of and f.v > 2 and not f.body then about = i end end end
		local fx0, fz0 = table.create(fn), table.create(fn)
		for i, f in ipairs(foes) do fx0[i], fz0[i] = f.x, f.z end
		local layer = { { x = pos.X, z = pos.Z, y = feet, c = 0, hit = 0, dx = lastX, dz = lastZ, fx = fx0, fz = fz0, clear = 99 } }
		local start = cell(pos.X, pos.Z, feet) ~= nil
		-- On bumpy ground every square round you can count as a wall. Standing there and being hit is no answer: then what a ray
		-- finds open is open, and squares that look blocked only cost something.
		local loose
		do
			local n, y = 0, feet
			for i = 1, WAYS, 2 do if cell(pos.X + ox[i] * 3.6, pos.Z + oz[i] * 3.6, y) then n += 1 end end
			if n < 2 then
				loose = {}
				for i = 1, WAYS do loose[i] = E.open(pos, pos + Vector3.new(ox[i] * 5, 0, oz[i] * 5)) or nil end
				if next(loose) == nil then loose = nil end
			end
		end
		local t0 = 0
		for n, dt in ipairs(STEPS) do
			local t1 = t0 + dt
			local far = speed * dt
			local parts = math.ceil(far / 3.6)
			local cand, cn, at = {}, 0, {}
			for _, p in ipairs(layer) do
				for i = 0, WAYS do
					local x, z, y, dx, dz = p.x, p.z, p.y, 0, 0
					local ok, dim = true, false
					if i > 0 then
						dx, dz = ox[i], oz[i]
						-- (standing against a wall or in a square that counts as one: the first step may lead out of it)
						for k = 1, parts do
							x, z = p.x + dx * far * k / parts, p.z + dz * far * k / parts
							local g, d = cell(x, z, y)
							if g then y = g dim = dim or d
							elseif loose and (n > 1 or loose[i]) then dim = true
							elseif start or n > 1 or k == parts then ok = false break end
						end
					end
					if ok then
						local c, hit = p.c, p.hit
						if dim then c += 3 end
						-- strikes on the way
						for q = 1, hn do
							local h = hz[q]
							if h.from <= t1 and h.till >= t0 then
								local w = touches(h, p.x, p.z, x, z, t0, t1)
								if w > 0 then
									-- (when nobody knows the moment: the longer it's been there, the likelier it is now)
									if h.age then w = w == 1 and 1.0001 or w c += w * h.w * min((h.age + t1) / 1.2, 1) ^ 2 * dt / 0.3
									else c += w * h.w * (t0 < 1.3 and 1 or 0.75) end
									if w >= 1 then hit += 1 end
								end
							end
						end
						-- how near they'd be by then
						local clear = 99
						local tgx, tgz = gx, gz
						for q = 1, fn do
							local f = foes[q]
							local ex, ez = p.fx[q], p.fz[q]
							local a, b = (f.tx or x) - ex, (f.tz or z) - ez
							local d = sqrt(a * a + b * b)
							if t1 > (f.wait or 0) and d > 2.5 then local s = min(f.v * dt, d - 2.5) ex += a / d * s ez += b / d * s end
							if q == about then tgx, tgz = ex, ez end
							a, b = x - ex, z - ez
							d = sqrt(a * a + b * b)
							if f.left then
								-- one that blows up: when it does, be far; until then only don't touch it
								if t0 <= f.left + 0.35 then
									local r = t1 >= f.left - 0.45 and f.blast or f.r
									if d < r then c += (d < f.r and f.w * 0.5 or f.w * (0.4 + 0.6 * (1 - d / r))) * (dt / 0.4) end
									-- it's as fast as you: the room to get away in has to be there before it's needed
									if d < f.blast + 8 then c += (f.blast + 8 - d) * dt * 4 end
								end
							else
								local e = (f.body and offBody(f.body, a, b) or d) - f.r
								if e < clear then clear = e end
								if e < 0 then c += f.w * dt * (t1 < f.rest and 0.25 or 1) * (0.55 + 0.45 * min(-e / 3, 1)) elseif e < 1.5 then c += (1.5 - e) * 6 * dt end
							end
						end
						if clear < room then c += (room - max(clear, 0)) * dt * 1.6 end
						-- the place itself
						local a, b = x - tgx, z - tgz
						local d = sqrt(a * a + b * b)
						local round = d
						if G.body then d = offBody(G.body, a, b) end
						if d > hi then c += (d - hi > 45 and 45 + (d - hi - 45) * 0.6 or d - hi) * kHi * dt elseif d < lo then c += (lo - d) * kLo * dt end
						if G.orbit and round > 1 then
							-- something aims at you: going round it is worth more than standing or running along the line
							local side = (a * dz - b * dx) / round
							local near = lo > 0 and min(round / lo, 1) or 1
							c += (1 - abs(side)) * 5 * G.orbit * near * near * dt
						end
						-- whirling round something close by, your own spells go past it
						if G.aims and round > 1 and i > 0 then c += max(abs(a * dz - b * dx) / round * speed / round - 0.8, 0) * G.aims * dt end
						-- on the way to one whose lines strike the moment they show: at a slant, and never standing
						if G.from then
							local a, b = x - G.from.X, z - G.from.Z
							local d = sqrt(a * a + b * b)
							if d > 1 then c += max(0.72 - abs(a * dz - b * dx) / d, 0) * 14 * dt end
						end
						for q = 1, #asleep do local s = asleep[q] local e = sqrt((x - s.X) ^ 2 + (z - s.Z) ^ 2) if e < 54 then c += (54 - e) * 0.35 * dt break end end
						for q = 1, #mates do local s = mates[q] local e = sqrt((x - s.X) ^ 2 + (z - s.Z) ^ 2) if e < 6 then c += (6 - e) * 1.6 * dt end end
						if guX and guX[n] then local e = sqrt((x - guX[n]) ^ 2 + (z - guZ[n]) ^ 2) c += min(e, 14) * 5 * dt end
						if keepX then local e = sqrt((x - keepX[n]) ^ 2 + (z - keepZ[n]) ^ 2) c += min(e, 8) * 0.55 * dt / 0.25 * (n < 6 and 1 or 0.5) end
						-- turning costs a little, turning round more
						local was = p.dx ~= 0 or p.dz ~= 0
						if i > 0 and was then c += (1 - (dx * p.dx + dz * p.dz)) * (n == 1 and 2.6 or 1.5) elseif i > 0 ~= was then c += n == 1 and 1.4 or 0.9 end
						local key = floor(x / 2.5) * 40009 + floor(z / 2.5)
						local o = at[key]
						if not o or c < cand[o].c then
							if not o then cn += 1 o = cn at[key] = o end
							cand[o] = { x = x, z = z, y = y, c = c, hit = hit, dx = dx, dz = dz, up = p, clear = clear, d = d, f1 = n == 1 and i or p.f1 }
						end
					end
				end
			end
			if cn == 0 then break end
			for _, m in ipairs(cand) do
				local r = m.c
				for q = 1, hn do local h = hz[q] if (h.from > t1 or h.age and h.till > t1) and h.vx == 0 and h.vz == 0 then r += doom(h, m.x, m.z, t1, speed) end end
				m.r = r
			end
			table.sort(cand, function(a, b) return a.r < b.r end)
			-- the best dozen, but not all of them in the same direction from here
			local nxt, from = {}, {}
			for _, m in ipairs(cand) do
				local f = from[m.f1] or 0
				if f < 4 then
					from[m.f1] = f + 1
					nxt[#nxt + 1] = m
					-- where everybody would be then
					local p = m.up
					local fx, fz = table.create(fn), table.create(fn)
					for q = 1, fn do
						local f_ = foes[q]
						local ex, ez = p.fx[q], p.fz[q]
						local a, b = (f_.tx or m.x) - ex, (f_.tz or m.z) - ez
						local d = sqrt(a * a + b * b)
						if t1 > (f_.wait or 0) and d > 2.5 then local s = min(f_.v * dt, d - 2.5) ex += a / d * s ez += b / d * s end
						fx[q], fz[q] = ex, ez
					end
					m.fx, m.fz = fx, fz
					if #nxt >= BEAM then break end
				end
			end
			layer = nxt
			t0 = t1
		end
		-- the end of each: is it a corner, can you still hit from there, how close are they
		for _, m in ipairs(layer) do
			if fn > 0 and m.y then m.c += E.tight(m.x, m.z, m.y) * (m.clear < 30 and 0.7 or 0.15) end
			if room > 0 and m.clear < room then m.c += (room - max(m.clear, -4)) * 0.8 end
			if m.d and m.d > hi then m.c += (m.d - hi > 45 and 45 + (m.d - hi - 45) * 0.6 or m.d - hi) * kHi * 0.7 end
		end
		table.sort(layer, function(a, b) return a.c < b.c end)
		if G.sight then
			for i = 1, min(#layer, 4) do local m = layer[i] if not E.sees(Vector3.new(m.x, m.y + 3, m.z), G.sight) then m.c += 14 end end
			table.sort(layer, function(a, b) return a.c < b.c end)
		end
		local best = layer[1]
		if not best or not best.up then return nil end
		local pts, m = {}, best
		while m do table.insert(pts, 1, m) m = m.up end
		local path, t = {}, 0
		for i, q in ipairs(pts) do path[i] = { t, q.x, q.z } t += STEPS[i] or 0 end
		return path, best, hn, pts[2]
	end
	-- the place the plan has you at, so many seconds after it was made
	S.place = function(t)
		local p = S.path
		local k = S.k or 1
		if t < p[k][1] then k = 1 end
		while p[k + 1] and p[k + 1][1] < t do k += 1 end
		S.k = k
		local a, b = p[k], p[k + 1]
		if not b then return a[2], a[3] end
		local f = (t - a[1]) / (b[1] - a[1])
		return a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
	end
	S.stop = function() S.path = nil end
	-- One step of it. G: x, z (what it's about), lo and hi (how near and how far from that), kLo and kHi (how much that matters),
	-- list (enemies), room (how much air it wants from them), brave (below 1: being in their reach is worth it), orbit, sight,
	-- kind and of (a new one of these is a new plan). True while there's somewhere to go.
	S.go = function(G)
		local _, hum, hrp = E.me()
		if not hum then return false end
		local now, pos = os.clock(), hrp.Position
		local n = #E.attacks()
		local fresh = S.path and S.kind == G.kind and S.of == G.of and now - S.at < (n ~= S.n and 0.05 or 0.13)
		if fresh and ((Vector3.new(S.path[1][2], pos.Y, S.path[1][3]) - pos)).Magnitude > 14 then fresh = false end      -- moved by something else
		if not fresh then
			local t0 = os.clock()
			local path, best, hz, first = think(pos, G)
			local took = os.clock() - t0
			S.thinks += 1 S.spent += took S.worst = max(S.worst, took)
			if not path then S.path = nil return false end
			S.path, S.k, S.at, S.n, S.kind, S.of = path, 1, now, n, G.kind, G.of
			S.cost, S.hit, S.hz = best.c, first and first.hit > 0, hz
			S.dir = first and (first.dx ~= 0 or first.dz ~= 0) and Vector3.new(first.dx, 0, first.dz) or nil
		end
		-- no way out on foot any more: the very short blink
		if S.hit and GS.blink >= 1 then
			local short = E.wayOut(pos)
			if short and ((short - pos) * flat).Magnitude <= GS.blink and not E.hot(short) and E.blink(short) then S.path = nil return true end
		end
		local x, z = S.place(now - S.at + 0.3)
		local d = Vector3.new(x - pos.X, 0, z - pos.Z)
		S.to = Vector3.new(x, pos.Y, z)
		if G.fly then G.fly(S.to) return true end
		if d.Magnitude < 0.9 then hum:MoveTo(pos) return false end
		-- Further along the same way than it has to be, so it never slows down before a point it only passes
		local x2, z2 = S.place(now - S.at + 0.55)
		local on = Vector3.new(x2 - x, 0, z2 - z)
		hum:MoveTo(on.Magnitude > 2 and S.to + on * 0.6 or S.to)
		return true
	end
	-- the way the line on the ground shows
	S.line = function()
		local t = {}
		if S.path then
			local _, _, hrp = E.me()
			local past = os.clock() - S.at
			for _, p in ipairs(S.path) do if p[1] > past then t[#t + 1] = Vector3.new(p[2], hrp and hrp.Position.Y or 0, p[3]) end end
		end
		return t
	end
end

------------------------------------------------------------------------------------------------ class and skills
-- What every skill does. The game doesn't say how far its skills reach, but the code that draws them does (how far the
-- effect travels, or where it lands), and so do the sizes of their hit boxes, read in the running game. The letter is the shape: L a line in front of you, S a spot that far ahead, A all around
-- you, H picks enemies by itself. Then reach / width in studs. The rest (damage, cooldown, buffs, heals, taunts) is read
-- from the skill itself, the size of its hit box from the game while it runs, and the last word is what your own casts hit.
do
	GS.class, GS.skillRange, GS.useQ, GS.useE, GS.swing, GS.useSets = "Auto-Detect", "", true, true, true, true
	GF.CLASSES = { "Auto-Detect", "Mage", "Warrior", "Guardian" }
	local SHAPES, KNOWN = { L = "line", S = "spot", A = "around", H = "hunt" }, {}
	for name, s, r, w in string.gmatch([[
Arrow Rain=A26/0;Blade Storm=A26/0;Chromatic Rain=A28/0;Demonic Curse=A22/0;Demonic Strike=A13/0;Earth Spikes=A28/0;
Electric Boom=A26/0;Electric Field=A24/0;Electric Grinder=A33/0;Enchanted Spinning Blades=A17/0;Explosive Mine=A32/0;Fire Bomb=L50/28;
Flame Cyclone=A19/0;Ghostly Rampage=A17/0;Ground Slam=A8/0;Ground Stomp=A30/0;Ice Barrage=A24/0;Ice Nova=A24/0;Ice Totem=A21/0;
Illusion Blast=A24/0;Infernal Strike=A12/0;Lava Cage=A18/0;Mighty Leap=A28/0;Orb Of Destruction=A30/0;Phantom Blades=A30/0;
Piercing Rain=A22/0;Pulse Waves=A32/0;Thunderous Blast=L29/13;Vortex=A24/0;Whirlwind=A11/0;Wind Blast=A36/0;Witches Brew=A21/0;
Agony Orbs=H30/12;Amethyst Beams=H36/8;Chain Lightning=H30/14;Chain Phase Shock=H30/14;Jade Rain=H36/12;Lightning Strikes=L49/5;
Phantom Striker=H34/15;Smite=H35/10;Starfall=H36/12;Amethyst Blast=L73/19;Arcane Barrage=L42/6;Arcane Spray=L18/9;Arrow Barrage=L67/20;
Berserk=L15/8;Blade Barrage=L60/8;Blade Revolver=L60/6;Blade Throw=L54/6;Blue Fireball=L30/4;Carrot Barrage=L40/8;
Chained Energy Blasts=L75/17;Demonic Spikes=L52/5;Earth Clap=L38/15;Earth Kick=L58/15;Electric Slash=L60/8;Enchanted Shuriken=L70/7;
Energy Orb=L56/9;Explosive Punch=L65/14;Fireball=L30/4;Flame Shuriken=L30/10;Focus Beam=L70/17;Forgotten Army=L61/14;Frost Cone=L80/40;
Fungal Poison=L80/23;Gale Barrage=L30/10;Gale Slice=L42/6;Ghostly Cannon Barrage=L40/10;Glacial Blows=L36/7;Guardian Roar=L42/11;
Hand Cannon=L53/4;Ice Crash=L78/26;Ice Needles=L40/4;Ice Spikes=L76/20;Icicle Barrage=L61/10;Infernal Blast=L68/20;Infernal Orbs=L63/9;
Jade Roller=L76/10;Lava Barrage=L80/17;Lava Lash=L60/7;Lightning Beam=L40/5;Lightning Burst=L85/27;Molten Ball=L38/10;
Molten Shards=L80/15;Overcharge=L66/7;Phantom Flames=L58/14;Phase Barrage=L64/8;Piercing Roots=L78/24;Pulse Beam=L61/15;
Pulsefire=L40/6;Rending Slice=L66/14;Runic Strike=L61/9;Searing Beam=L37/3;Skull Flames=L58/14;Spear Strike=L77/28;Star Barrage=L54/8;
Triple Blade Throw=L54/19;Tsunami=L66/15;Twin Slash=L30/8;Void Beam=L37/3;Void Spheres=L58/14;Concussive Blast=S40/16;
Crystalline Cannon=S41/40;Egg Bomb=S30/30;Flame Strike=S40/16;Geyser=S40/15;God Spear=S37/24;Mystery Matter=S30/13;Poison Cloud=S15/17;
Solar Beam=S40/15;Soul Drain=S40/15;Spirit Bomb=S25/15;Vortex Grenade=S40/14;Water Orb=S25/18;]], "%s*([^=;]+)=(%a)(%d+)/(%d+);") do
		KNOWN[name] = { shape = SHAPES[s], reach = tonumber(r), width = tonumber(w) }
	end
	local BUFFS = { ["Inner Rage"] = "physicalBuff", ["Enhanced Inner Rage"] = "physicalBuff", ["Battle Shout"] = "physicalBuff",
		["Inner Focus"] = "spellBuff", ["Enhanced Inner Focus"] = "spellBuff", Innervate = "spellBuff" }
	-- who a skill is for. The game's own words ("Scales with ...") decide whenever some account here has owned it; this is for
	-- the ones nobody here has seen yet, from what several guides agree on
	local SIDE = {}
	for side, list in pairs({
		Warrior = "Whirlwind,Berserk,Phantom Blades,Ground Slam,Rending Slice,Gale Slice,Arcane Barrage,Enchanted Spinning Blades,Blade Barrage",
		Mage = "Fireball,Blue Fireball,Lightning Strikes,Phantom Striker,Phantom Flames,Infernal Orbs,Fire Bomb,Arcane Spray,Lightning Beam,Piercing Rain,Searing Beam,Poison Cloud,Chain Lightning",
	}) do for n in string.gmatch(list, "[^,]+") do SIDE[n] = side end end
	-- how long you're busy with the ones that keep going, from their own scripts
	-- (measured: the beams and sprays don't hold you, they go on for six seconds while you move; only a few really keep you busy)
	local LASTS = { ["Rejuvenating Spray"] = 1, Berserk = 2.4, ["Arcane Barrage"] = 2.4, ["Gale Slice"] = 1.3 }
	-- heals: around whom, and whether you have to look at them
	local HEALS = { ["Universal Heal"] = { reach = 9999, says = "Heals the whole party, wherever they are." }, ["Rejuvenating Spray"] = { reach = 25, aimed = true, says = "Heals whoever stands in front of you." },
		["Chain Heal"] = { reach = 40, says = "Heals one after the other, jumping from player to player." }, ["Holy Circle"] = { reach = 37, says = "Heals everyone in a wide circle around you." },
		Redemption = { reach = 37, says = "Heals everyone in a wide circle around you." }, ["Aura of Life"] = { reach = 23, says = "Heals everyone near you for a while." },
		["Life Pulse"] = { reach = 60, says = "Sends out waves that heal." }, ["Life Dash"] = { reach = 60, says = "A dash that heals." }, Revitalize = { reach = 75, says = "Heals everyone around you." } }
	-- taunts: how far they reach, from the size of their hit boxes
	local TAUNTS = { Taunt = 38, ["Taunting Aura"] = 22, ["Guardian Call"] = 24 }
	local SHIELDS = { ["Holy Barrier"] = true, ["Guardian's Blessing"] = true }
	local function num(o, name)
		local v = o:FindFirstChild(name)
		return v and v:IsA("ValueBase") and tonumber(v.Value) or nil
	end
	local function str(o, name)
		local v = o:FindFirstChild(name)
		return v and v:IsA("StringValue") and v.Value or nil
	end

	-- your class: what you've put your skill points into; without any, what your weapon is made for
	E.weapon = function()
		local ch = LocalPlayer.Character
		for _, c in ipairs(ch and ch:GetChildren() or {}) do
			if c:IsA("Accessory") and c:FindFirstChild("Weapon") then return c, c:FindFirstChildOfClass("RemoteEvent") end
		end
		return nil
	end
	E.classOf = function(player)
		local sp, pp, st = num(player, "spellPower") or 0, num(player, "physicalPower") or 0, num(player, "stamina") or 0
		if st > sp and st > pp then return "Guardian", "skill points" end
		if sp ~= pp then return sp > pp and "Mage" or "Warrior", "skill points" end
		for _, c in ipairs(player.Character and player.Character:GetChildren() or {}) do
			if c:IsA("Accessory") and c:FindFirstChild("Weapon") then
				return (num(c, "spellPower") or 0) >= (num(c, "physicalDamage") or 0) and "Mage" or "Warrior", "weapon"
			end
		end
		return "Mage", "nothing to go by yet"
	end
	E.class = function()
		if GS.class == "Mage" or GS.class == "Warrior" or GS.class == "Guardian" then return GS.class, "you picked it" end
		return E.classOf(LocalPlayer)
	end
	E.isMage = function() return (E.class()) == "Mage" end
	E.isGuardian = function() return (E.class()) == "Guardian" end
	-- The power you hit with. A guardian's points are in stamina, so for one it's whatever the weapon is made for.
	E.side = function()
		local c = E.class()
		if c ~= "Guardian" then return c end
		local sp, pp = E.value("spellPower", 0), E.value("physicalPower", 0)
		if sp ~= pp then return sp > pp and "Mage" or "Warrior" end
		local w = E.weapon()
		return w and (num(w, "spellPower") or 0) > (num(w, "physicalDamage") or 0) and "Mage" or "Warrior"
	end
	E.bySpell = function() return E.side() == "Mage" end
	GF.classLine = function()
		local c, why = E.class()
		return ("%s (%s: %d spell, %d physical, %d stamina)"):format(c, why, E.value("spellPower", 0), E.value("physicalPower", 0), E.value("stamina", 0))
	end

	-- the size of a skill's hit box, for the round ones; the game only has it while it runs
	local boxes
	local function boxOf(name)
		if not boxes then
			boxes = {}
			local f = ReplicatedStorage:FindFirstChild("projectiles")
			for _, o in ipairs(f and f:GetDescendants() or {}) do
				if o:IsA("BasePart") and string.lower(o.Name) == "hitbox" and o.Parent:IsA("Model") then
					local key = string.gsub(string.lower(o.Parent.Name), "[^%a]", "")
					key = string.gsub(key, "hitbox$", "")
					pcall(function() boxes[key] = math.max(boxes[key] or 0, o.Size.X, o.Size.Y, o.Size.Z) end)
				end
			end
		end
		return boxes[(string.gsub(string.lower(name), "[^%a]", ""))]
	end
	-- The exact area of a skill. The game keeps a hit box for about eighty of them and puts it down relative to the caster the
	-- moment it's cast: how far ahead it begins and ends, how far to each side, how low and how high. Checked in the game: of
	-- what stood inside, all but one were hit, and up to a stud and a half beside it as well.
	local areas
	local function areaOf(name)
		if not areas then
			areas = {}
			local f = ReplicatedStorage:FindFirstChild("projectiles")
			for _, o in ipairs(f and f:GetDescendants() or {}) do
				if o:IsA("BasePart") and string.lower(o.Name) == "hitbox" and o.Parent:IsA("Model") then
					pcall(function()
						local key = string.gsub(string.gsub(string.lower(o.Parent.Name), "[^%a]", ""), "hitbox$", "")
						local main = o.Parent.PrimaryPart
						local rel = (main and main.CFrame or o.Parent:GetPivot()):ToObjectSpace(o.CFrame)
						local h, r, u, l = o.Size / 2, rel.RightVector, rel.UpVector, rel.LookVector
						local ball = false
						pcall(function() ball = o.Shape.Name == "Ball" end)
						local function half(n)
							local a = n == 1 and "X" or n == 2 and "Y" or "Z"
							return ball and h.X or math.abs(r[a]) * h.X + math.abs(u[a]) * h.Y + math.abs(l[a]) * h.Z
						end
						local a = { mid = -rel.Position.Z, up = rel.Position.Y, wide = half(1), tall = half(2), deep = half(3), ball = ball or nil }
						if not areas[key] or areas[key].wide < a.wide then areas[key] = a end
					end)
				end
			end
		end
		local key = string.gsub(string.lower(name), "[^%a]", "")
		return areas[key] or areas[(string.gsub(key, "s$", ""))]
	end
	-- how long after the cast it strikes, for those that take a moment (the others: at once)
	local STRIKES = { ["Earth Clap"] = 0.85, ["Berserk"] = 0.6, ["Fire Bomb"] = 1.6 }
	-- the game's own words about your skills, from your inventory (it fills in by itself)
	E.words = {}
	local infos = {}
	E.forgetAreas = function() areas = nil table.clear(infos) end
	-- everything there is to know about a skill; `tool` is the one in your backpack, or the game's original
	E.skill = function(name, tool)
		local i = infos[name]
		local said = E.words[name]
		if i and i.said == said and (i.tool or not tool) then return i end
		local t = tool
		if not t then
			local all = ReplicatedStorage:FindFirstChild("abilities")
			t = all and all:FindFirstChild(name)
		end
		i = { name = name, said = said, tool = tool ~= nil, dmg = 0, cd = 5, kind = "help", shape = "line", reach = 20, width = 6, taunt = false }
		infos[name] = i
		if not t then return i end
		-- what the game says about a skill is kept for every account on this PC, so it's known before you own it
		if not said and E.saidBefore then said = E.saidBefore[name]; i.said = said end
		local low = string.lower(said or "")
		local dmg, type_ = num(t, "damage"), str(t, "abilityType")
		i.cd = num(t, "cooldownLength") or 5
		i.taunt = t:FindFirstChild("taunted") ~= nil
		if BUFFS[name] or t:FindFirstChild("buffPower") then
			i.kind, i.power, i.mark = "buff", num(t, "buffPower") or 0.8, BUFFS[name]
		elseif type_ == "shield" or SHIELDS[name] then i.kind = "shield"
		elseif i.taunt and (not dmg or dmg <= 50) then i.kind = "taunt"
		elseif type_ == "heal" or t:FindFirstChild("healAmount") or t:FindFirstChild("heal") or (dmg and dmg <= 50) then i.kind = "heal"
		elseif dmg then i.kind, i.dmg = "spell", dmg end
		i.side = (BUFFS[name] == "physicalBuff" or string.find(low, "physical", 1, true)) and "Warrior"
			or (BUFFS[name] == "spellBuff" or string.find(low, "spell", 1, true) or string.find(low, "magic", 1, true)) and "Mage" or nil
		i.side = i.side or SIDE[name]
		i.lasts = LASTS[name] or 0.6
		i.late = name == "Fire Bomb" and 2.6 or nil               -- goes off well after the cast
		if i.kind == "heal" then i.heal = HEALS[name] or { reach = 35 } end
		local k = KNOWN[name]
		i.known = k ~= nil
		if TAUNTS[name] then k = { shape = "around", reach = TAUNTS[name], width = 0 }; i.known, i.kind = true, "taunt" end
		if k then i.shape, i.reach, i.width = k.shape, k.reach, k.width
		elseif string.find(low, "around", 1, true) or string.find(low, "nearby", 1, true) then i.shape, i.reach = "around", 16 end
		-- the game's own words win: what it says goes off in front of you has to be aimed
		if string.find(low, "in front of", 1, true) or string.find(low, "forward", 1, true) then
			if i.shape == "hunt" then i.shape = "line" end
			i.front = true
		end
		i.strikes = STRIKES[name] or 0.15
		local g = i.kind == "spell" and areaOf(name)
		if g and g.mid >= 3 then
			-- in front of you, whatever it's called: from just behind you or some way ahead to its far end
			i.shape, i.front, i.exact, i.known = "line", true, true, true
			i.from, i.reach, i.width, i.mid = g.mid - g.deep, g.mid + g.deep, g.wide, g.mid
			i.low, i.high, i.ball = g.up - g.tall, g.up + g.tall, g.ball
			return i
		elseif g and i.shape == "around" and math.abs(g.mid) < 3 and g.wide >= 4 then
			i.exact, i.reach, i.low, i.high = true, math.floor((g.wide + g.deep) / 2), g.up - g.tall, g.up + g.tall
			return i
		end
		local box = i.kind == "spell" and boxOf(name)
		if box and box >= 8 and box <= 120 then
			if i.shape == "around" then i.reach = math.floor(box / 2) elseif i.shape == "spot" then i.width = math.floor(box / 2) end
		end
		return i
	end

	-- how far each one really hits, corrected by your own casts: the reach, or for a spot how far ahead it lands
	local fit = {}
	E.fits = fit
	E.loadReach = function()
		table.clear(fit)
		for name, r in string.gmatch(GS.skillRange, "([^=;]+)=(%d+)") do fit[name] = tonumber(r) end
	end
	local function saveFit()
		local t = {}
		for n, r in pairs(fit) do t[#t + 1] = n .. "=" .. math.floor(r) end
		table.sort(t)
		GS.skillRange = table.concat(t, ";")
		if GF.markDirty then GF.markDirty() end
	end
	E.setFit = function(name, r) fit[name] = r; saveFit() end
	E.forgetReach = function()
		table.clear(fit)
		GS.skillRange = ""
		E.speedCap, E.pace, E.grounded, E.blinkOff, E.lift, E.badBlinks, E.pulls = 20, 15, false, false, nil, 0, 0
		if GF.markDirty then GF.markDirty() end
	end
	E.reachOf = function(i)
		if i.exact then return i.reach end                    -- known to the stud: nothing to learn
		local r = fit[i.name]
		return r and (i.shape == "spot" and r or math.max(r, i.reach * 0.6)) or i.reach
	end

	-- the skills in your Q and E right now, and whether they're ready
	E.abilities = function()
		local out = {}
		for _, box in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			for _, t in ipairs(box:GetChildren()) do
				if t:IsA("Tool") then
					local slot = t:FindFirstChild("abilitySlot")
					slot = slot and slot.Value
					if (slot == "q" and GS.useQ) or (slot == "e" and GS.useE) then
						local i = E.skill(t.Name, t)
						out[#out + 1] = { tool = t, name = t.Name, slot = slot, kind = i.kind, left = num(t, "cooldown") or 0, i = i }
					end
				end
			end
		end
		table.sort(out, function(a, b) return a.slot > b.slot end)
		return out
	end

	-- What you can do at all. Everything that depends on a skill asks here first: no heal, no healing, for you or anyone else.
	E.kit = function()
		local k = { attacks = 0, names = {} }
		for _, a in ipairs(E.abilities()) do
			if a.kind == "spell" then k.attacks += 1 else k[a.kind] = k[a.kind] or a end
			k.names[#k.names + 1] = a.name
		end
		return k
	end
	GF.kitLine = function()
		local k = E.kit()
		local yes, no = {}, {}
		for _, x in ipairs({ { "heal", "healing" }, { "shield", "shielding" }, { "buff", "buffs" }, { "taunt", "taunting" } }) do table.insert(k[x[1]] and yes or no, x[2]) end
		return ("%d attack%s%s%s"):format(k.attacks, k.attacks == 1 and "" or "s", #yes > 0 and ", " .. table.concat(yes, ", ") or "", #no > 0 and "; no " .. table.concat(no, ", ") .. ", so it never tries" or "")
	end
	GF.healLine = function()
		local h = E.kit().heal
		if h and not E.inLobby() then return ("%s (%s): %d heal%s, %d attacks here"):format(h.name, string.upper(h.slot), E.heals or 0, E.heals == 1 and "" or "s", E.hits or 0) end
		return h and ("with %s (%s), in between attacks"):format(h.name, string.upper(h.slot)) or "you have no healing skill: it only backs off"
	end
	-- skill texts seen on any account of this PC
	E.saidBefore = {}
	pcall(function() E.saidBefore = HttpService:JSONDecode(readfile(CACHE .. "/kenan/skilltexts.json")) end)
	if type(E.saidBefore) ~= "table" then E.saidBefore = {} end
	E.keepWords = function()
		local new = false
		for n, t in pairs(E.words) do if E.saidBefore[n] ~= t then E.saidBefore[n] = t; new = true end end
		if new then pcall(writefile, CACHE .. "/kenan/skilltexts.json", HttpService:JSONEncode(E.saidBefore)) end
	end

	-- in words, for the window
	local SAYS = {
		line = "Hits along a line in front of you, %d studs far.",
		spot = "Lands %d studs ahead of you and hits what's there.",
		around = "Hits everything within %d studs around you.",
		hunt = "Finds enemies within %d studs by itself.",
	}
	local DOES = {
		line = "Wrath turns until the line goes through as many enemies as it can.",
		spot = "Wrath stands exactly that far away from the middle of the group.",
		around = "Wrath uses it once enough of them are close.",
		hunt = "Wrath uses it as soon as enemies are in range.",
	}
	local KINDS = {
		buff = "Makes your next hits stronger. Wrath casts it right before a hard-hitting skill, when that will hit a group or something tough.",
		heal = "Heals. Attacks come first: Wrath only uses it below the health you set, while no attack is ready, or at once when you're about to die.",
		shield = "Protects. Wrath casts it when a boss or several enemies are on you and you've lost health; a guardian already when the group arrives.",
		taunt = "Makes enemies go for you. Wrath uses it when you're the one in front: to pull in those that haven't come yet, and to get them off the others.",
		help = "Wrath casts it when enemies are close.",
	}
	E.explain = function(name, tool)
		local i = E.skill(name, tool)
		local s
		if i.kind == "spell" then
			s = (SAYS[i.shape]):format(E.reachOf(i)) .. " " .. DOES[i.shape]
			if i.taunt then s = s .. " It also draws enemies to you." end
			if not i.known then s = s .. " (New to Wrath: it finds out how far it hits from your casts.)" end
		elseif i.kind == "heal" then s = (i.heal.says or "Heals.") .. " Attacks come first: Wrath uses it on you, or someone in its reach, below the health you set, " .. (i.lasts > 1.5 and "and only when somebody is about to die, because it keeps you from hitting." or "while no attack is ready, or at once when somebody is about to die.")
		else s = KINDS[i.kind] end
		if i.lasts > 1 then s = s .. (" You're busy with it for %s s; Wrath keeps it on the target."):format((string.format("%.1f", i.lasts):gsub("%.0$", ""))) end
		if i.side and i.kind == "spell" then s = s .. (" It goes by %s power."):format(i.side == "Mage" and "spell" or "physical") .. (i.side ~= E.side() and " That's not your class, so it's weak for you." or "") end
		return s, i
	end
	GF.skillLine = function(n)
		return function()
			local list = E.abilities()
			local a = list[n]
			if not a then return "nothing in this slot" end
			local s, i = E.explain(a.name, a.tool)
			local head = ("%s  (%s, every %s s%s)"):format(a.name, string.upper(a.slot), (string.format("%.1f", i.cd):gsub("%.0$", "")), i.dmg > 0 and ", damage " .. E.short(i.dmg) or "")
			return head .. "\n" .. s .. (i.said and i.said ~= "" and ("\nThe game says: " .. i.said) or "")
		end
	end
end
------------------------------------------------------------------------------------------------ which skills go together
-- A skill's number says little on its own: some hit once, some ten times, some make the next hits stronger, some keep you busy
-- for seconds. And the two skills in one slot share its cooldown. So Wrath plays it through: a whole fight with every pair
-- you own, against one tough enemy, a small group and a crowd, and takes what does most. Alone that also has to keep you
-- alive; in a group it's what the others don't bring that counts.
do
	-- Hits on one enemy per cast, and over how many seconds they come. The first lot was measured in the game, cast by cast, on
	-- living enemies (what ticks, ticks once a second; enemies walk out of what stays where it was put, so of six ticks of Piercing Rain or Poison
	-- Cloud two or three arrive); the second is read from
	-- the game's effect scripts with that in mind. The ones not listed hit once. What your own casts do corrects the guesses.
	local HITS, SPAN, SURE = {}, {}, {}
	for n, h, t in string.gmatch([[
Lightning Beam=6/6;Searing Beam=6/6;Arcane Spray=6/6;Piercing Rain=3/3;Poison Cloud=2/2;Enchanted Spinning Blades=6/6;Ghostly Cannon Barrage=5/3;
Ice Needles=5/1.5;Arcane Barrage=11/2.4;Gale Slice=6/1.2;Fire Bomb=1/1.6;Blue Fireball=1/1;Fireball=1/1;Lightning Strikes=1/1;Ground Slam=1/0.6;]],
		"%s*([^=;]+)=(%d+)/([%d%.]+);") do HITS[n], SPAN[n], SURE[n] = tonumber(h), tonumber(t), true end
	for n, h, t in string.gmatch([[
Arrow Rain=6/2;Berserk=8/2.4;Blade Revolver=6/1.5;Blade Storm=5/4;Blade Throw=2/1;Carrot Barrage=5/1;Chained Energy Blasts=3/1;Chromatic Rain=5/3;
Demonic Curse=3/3;Demonic Spikes=3/2.6;Demonic Strike=2/0.8;Electric Boom=6/6;Electric Field=2/1;Electric Grinder=4/2;Enchanted Shuriken=2/2;
Flame Cyclone=4/3.7;Forgotten Army=4/2;Fungal Poison=5/5;Gale Barrage=3/0.4;Ghostly Rampage=6/2;Glacial Blows=4/2;Gravebound=5/5;Ice Nova=6/6;
Ice Totem=5/5;Icicle Barrage=5/2;Illusion Blast=4/4;Infernal Blast=2/1.5;Infernal Orbs=5/3;Infernal Strike=2/1;Jack-o-Nade=4/3;Lava Barrage=4/2;
Lava Cage=5/5;Lava Lash=2/1.2;Mystery Matter=3/1;Orb Of Destruction=3/3;Overcharge=3/2;Phantom Blades=3/2;Phantom Flames=5/4.5;Phantom Striker=3/3;
Phase Barrage=4/2;Pulse Waves=6/3;Pulsefire=12/5;Rending Slice=8/2;Skull Flames=5/4.5;Soul Drain=5/4;Star Barrage=6/2;Sugarstorm=5/5;
Triple Blade Throw=2/1.5;Twin Slash=2/0.5;Void Beam=6/6;Void Spheres=6/2.8;Vortex=3/3;Vortex Grenade=2/1;Whirlwind=6/2.5;Witches Brew=4/4;]],
		"%s*([^=;]+)=(%d+)/([%d%.]+);") do HITS[n], SPAN[n] = tonumber(h), tonumber(t) end
	E.spanOf = function(name) return SPAN[name] or 0.8 end
	-- how long a boost lasts, from its description or its effect, and whether the others get it as well
	local BOOST = { ["Inner Focus"] = 4.2, ["Inner Rage"] = 4.2, ["Enhanced Inner Focus"] = 4.5, ["Enhanced Inner Rage"] = 4.5, Innervate = 8, ["Battle Shout"] = 8 }
	-- heals: what one is worth a second for yourself, and for a group
	local MEND = { ["Chain Heal"] = { 12, 14 }, ["Universal Heal"] = { 5, 13 }, ["Aura of Life"] = { 10, 11 }, ["Holy Circle"] = { 7, 10 }, ["Rejuvenating Spray"] = { 0.5, 9 },
		Revitalize = { 7, 10 }, ["Life Pulse"] = { 9, 11 }, ["Life Dash"] = { 5, 3 }, Redemption = { 4, 8 } }
	local SHARED = CACHE .. "/kenan/skillhits.json"
	local seen = {}                                          -- name -> { hits as measured, how often }
	pcall(function() local d = isfile(SHARED) and HttpService:JSONDecode(readfile(SHARED)) if type(d) == "table" then seen = d end end)
	E.seenHits = seen
	E.hitsOf = function(name)
		local base, s = HITS[name] or 1, seen[name]
		if SURE[name] or type(s) ~= "table" or not tonumber(s[1]) then return base end
		local w = math.min((tonumber(s[2]) or 0) / 6, 1)     -- six good looks and it's believed
		return base * (1 - w) + math.clamp(s[1], base / 4, base * 4) * w
	end
	-- What your power makes of a skill's number: learned from skills that hit once, and then the other way round how often the
	-- rest hit. Only from casts nothing else of yours could be mixed up with, on enemies that survived.
	local mult, multN = nil, 0
	E.power = function() return mult end
	E.learnHit = function(i, lost)
		if not (i.dmg > 0 and lost > 0) then return end
		if (HITS[i.name] or 1) == 1 then
			local m = lost / i.dmg
			-- new gear, new power: a clear change is taken over at once
			if not mult or math.abs(m / mult - 1) > 0.6 and multN > 3 then mult, multN = m, 1 else mult = mult * 0.75 + m * 0.25; multN += 1 end
		elseif mult and multN >= 2 then
			local h = lost / (i.dmg * mult)
			if h < 0.3 or h > 60 then return end
			local s = type(seen[i.name]) == "table" and seen[i.name] or { h, 0 }
			s[1] = s[2] == 0 and h or s[1] * 0.7 + h * 0.3
			s[2] += 1
			seen[i.name] = s
			pcall(writefile, SHARED, HttpService:JSONEncode(seen))
		end
	end
	local function fits(i) return not i.side or i.side == E.side() end
	-- one cast on one enemy, in the skill's own number; another class's skill only gets the little of that power you have
	-- (measured on a mage: 216 for each point with its own power, 3 with the other)
	E.castDamage = function(i) return i.dmg * E.hitsOf(i.name) * (fits(i) and 1 or 0.02) end
	E.boostFor = function(i) return BOOST[i.name] or 4.2 end
	E.boostFits = function(i) return i.mark == nil or (i.mark == "spellBuff") == E.bySpell() end
	-- How long a cast keeps you from the next one, from each skill's own script: most less than a second, some as long as they
	-- last, and these not at all: the other skill can go off at the same moment, and Lightning Beam burns on beside it.
	local FREE, HOLDS = {}, { ["Arcane Barrage"] = 2.4, ["Arcane Spray"] = 4.8, ["Blade Revolver"] = 2.5, ["Flame Cyclone"] = 3.5, ["Gale Slice"] = 1.2, ["Glacial Blows"] = 2.0, ["Ice Needles"] = 2.5, ["Pulsefire"] = 6.0, ["Rejuvenating Spray"] = 6.8, ["Searing Beam"] = 6.8, ["Void Beam"] = 6.8, ["Void Spheres"] = 2.8, ["Whirlwind"] = 2.5 }
	for n in string.gmatch([[
Agony Orbs;Arrow Barrage;Arrow Rain;Berserk;Blade Barrage;Blade Fall;Blade Throw;Chained Energy Blasts;Concussive Blast;Crystalline Cannon;
Demonic Curse;Demonic Spikes;Demonic Strike;Earth Spikes;Egg Bomb;Electric Field;Electric Slash;Energy Orb;Enhanced Inner Focus;Enhanced Inner Rage;
Explosive Mine;Explosive Punch;Flame Shuriken;Focus Beam;Frost Cone;Gale Barrage;God Spear;Gravebound;Ground Slam;Ground Stomp;Guardian Call;
Guardian's Blessing;Holy Barrier;Holy Circle;Ice Barrage;Ice Crash;Ice Totem;Infernal Orbs;Infernal Strike;Inner Focus;Inner Rage;Innervate;
Lava Barrage;Lava Cage;Lava Lash;Lightning Beam;Lightning Strikes;Molten Shards;Phantom Blades;Phase Barrage;Piercing Roots;Pulse Beam;Redemption;
Rending Slice;Runic Strike;Solar Beam;Spear Strike;Sugarstorm;Taunt;Triple Blade Throw;Twin Slash;Wind Blast;Witches Brew;]], "%s*([^;]+);") do FREE[n] = true end
	local function busyFor(i) return FREE[i.name] and 0.3 or HOLDS[i.name] or 0.9 end
	E.busyFor = busyFor
	-- how many of a group of n one cast reaches
	local function caught(i, n)
		if n <= 1 then return 1 end
		local w = i.shape == "around" and math.min(i.reach, 30) * 0.9 or i.name == "Blue Fireball" and 10 or math.max(i.width, 6)      -- they follow in a row
		return 1 + (n - 1) * math.clamp(w / 14, 0.2, 1)
	end

	-- What a skill is worth to you in practice: a mage has to walk right up for the round ones, the ones that keep you standing
	-- for seconds leave you open, and a number of hits nobody has seen yet is only a guess.
	local function practice(i)
		local w = 1
		if i.kind ~= "spell" then return w end
		if E.isMage() and i.shape == "around" and i.reach < 34 then w *= i.reach < 26 and 0.5 or 0.65 end
		if i.shape == "line" and i.width <= 5 then w *= E.spanOf(i.name) > 2 and 0.85 or 0.8 end       -- thin ones miss some of what moves
		if HITS[i.name] and not SURE[i.name] and HITS[i.name] > 1 then local s = seen[i.name] w *= 0.7 + 0.3 * math.min((type(s) == "table" and tonumber(s[2]) or 0) / 6, 1) end
		return w
	end
	local function real(i) return E.castDamage(i) * practice(i) end
	-- how much the enemies around here can take, in the skills' own numbers; seen while fighting
	local mob = nil
	E.seeMob = function(health) if health and health > 0 then mob = mob and mob * 0.98 + health * 0.02 or health end end
	-- (never less than a bit more than your best cast takes off: where everything drops at one hit any choice will do, it's the
	-- harder fights it has to be right for)
	local function toughness(list)
		local best = 0
		for _, i in ipairs(list) do if i.kind == "spell" then best = math.max(best, E.castDamage(i)) end end
		if best <= 0 then best = 100 end
		return math.clamp(mob and mult and mult > 0 and mob / mult or 0, best * 1.3, best * 8)
	end

	-- A fight with these two in Q and E: what's ready and does most for the time goes next, a boost only right before something,
	-- nothing big on what's nearly dead while the quick one is about to be ready. The same way Wrath fights, so what wins here
	-- wins there. One tough enemy (`h` nil): forty seconds of damage. A group: five of them one after the other with a short
	-- walk in between, and what counts is how soon they're dead, so overkill and waiting for a cooldown both cost.
	E.playThrough = function(a, b, n, h)
		local s = { a, b }
		local best1 = 0
		for k = 1, 2 do local i = s[k] if i and i.kind == "spell" then best1 = math.max(best1, real(i) / i.cd) end end
		if best1 <= 0 then return 0 end
		-- A warrior's weapon, measured: every half second about 100 in the skills' own numbers on everything around it, as long as
		-- no cast holds it. A boost counts for that too.
		local swing = not E.isMage() and 190 or 0
		local DT = 0.25
		local ready, t, total, till, boost, free = { 0, 0 }, 0, 0, -1, 0, 0
		local flying = {}                                        -- what's been cast and is still hitting: { damage, on how many, how often yet, when }
		local hp, pack, upAt, left = {}, 0, 0, n
		local idle, lastHit = 0, 0
		local function fresh(at) pack += 1 upAt = at left = n for k = 1, n do hp[k] = h end end
		if h then fresh(0) end
		local function hit(d, c)                                 -- on the `c` nearest: what it really takes off them
			if not h then return d * c end
			local did = 0
			for k = 1, n do
				if hp[k] > 0 and c > 0 then
					local x = math.min(hp[k], d * math.min(c, 1))
					hp[k] -= x; did += x; c -= 1
					if hp[k] <= 0 then left -= 1 end
				end
			end
			return did
		end
		local last = h and 90 or 40
		while t < last do
			for k = #flying, 1, -1 do
				local f = flying[k]
				while f[3] > 0 and f[4] <= t do
					if t >= upAt and left > 0 then total += hit(f[1], math.min(f[2], left)); lastHit = t end
					f[3] -= 1; f[4] += f[5]
				end
				if f[3] <= 0 then table.remove(flying, k) end
			end
			if h and left <= 0 then
				if pack >= 4 then break end
				fresh(t + 5)                                     -- a short walk to the next ones
				lastHit = t + 5
			end
			local there = t >= upAt
			if there and swing > 0 and t >= free then total += hit(swing * DT * (till > t and 1 + boost or 1), 5) lastHit = t end
			if there and t >= free then
				local pick, worth
				for k = 1, 2 do
					local i, o = s[k], s[3 - k]
					if i and ready[k] <= t then
						local w
						if i.kind == "spell" then
							local d, c = real(i), caught(i, left)
							local does = d * c
							if h then
								does = 0
								local r = c
								for x = 1, n do if hp[x] > 0 and r > 0 then does += math.min(hp[x], d * math.min(r, 1)); r -= 1 end end
							end
							if not (o and o.kind == "spell" and o.cd < i.cd * 0.75 and ready[3 - k] <= t + 1.5 and does < d * 0.45) then w = till > t and does or does / i.cd ^ 0.5 end
						elseif i.kind == "buff" and E.boostFits(i) and t >= till then
							if o and o.kind == "spell" and ready[3 - k] <= t + 0.5 then w = math.huge elseif swing > 0 and not (o and o.kind == "spell") then w = 1 end
						end
						if w and (not worth or w > worth) then pick, worth = k, w end
					end
				end
				if pick then
					local i = s[pick]
					local busy = busyFor(i)
					ready[pick] = t + math.max(i.cd, busy)
					free = t + busy
					if i.kind == "buff" then boost = i.power or 0.8; till = t + busy + E.boostFor(i)
					else
						local k = math.max(math.floor(E.hitsOf(i.name) + 0.5), 1)
						-- the boost counts for a cast made while it's on
						flying[#flying + 1] = { real(i) / k * (till > t and 1 + boost or 1), caught(i, left), k, t + busy, k > 1 and E.spanOf(i.name) / k or 1 }
					end
				end
			end
			-- nothing of yours hurting anybody for two seconds while they're at you: that costs more than the time
			if there and t - math.max(lastHit, upAt) > 2 then idle += DT end
			t += DT
		end
		return total / math.max(t, 1) * (1 - 0.4 * math.min(idle / math.max(t, 1), 1))
	end
	local function fight(a, b, group, h)
		h = h or toughness({ a, b })
		-- two slow bursts: one that comes a moment late or lands beside them, and there's nothing for nine seconds
		local function slow(i) return i == nil or i.kind ~= "spell" or i.cd >= 7 and E.spanOf(i.name) < 3.5 end
		local steady = E.isMage() and slow(a) and slow(b) and 0.45 or 1      -- (a warrior swings meanwhile)
		local boss, few, many = E.playThrough(a, b, 1), E.playThrough(a, b, 3, h), E.playThrough(a, b, group and 12 or 8, h)
		-- alone you meet small groups and one boss; in a group somebody gathers them
		if group then return steady * math.max(boss, 1) ^ 0.4 * math.max(few, 1) ^ 0.15 * math.max(many, 1) ^ 0.45 end
		return steady * math.max(boss, 1) ^ 0.35 * math.max(few, 1) ^ 0.4 * math.max(many, 1) ^ 0.25
	end
	E.pairValue = fight

	-- who's with you: { group, healer, taunter } as far as it's known from the notes, the bags and what was cast
	E.team = function()
		local P = E.party
		local t = { group = false, heals = false, taunts = false, shields = false }
		local ids = {}
		local lead = P.lead and P.lead()
		if lead then t.group = true; ids[lead.id] = true end
		for _, d in ipairs(P.coming and P.coming() or {}) do t.group = true; ids[d.id] = true end
		if P.crew then for _, d in ipairs(P.crew()) do t.group = true; ids[d.id] = true end end
		for _, m in ipairs(P.list or {}) do if m.p ~= LocalPlayer then t.group = true; ids[m.id] = true
			for _, k in ipairs({ "heal", "taunt", "shield" }) do if (P.has(m.p, k)) then t[k .. "s"] = true end end end end
		-- among your own accounts one heals, the one that can do it best; everybody works it out from the same bags
		local mine = E.mendValue and E.mendValue() or 0
		t.healer = mine > 0
		for _, o in ipairs(E.bags and E.bags() or {}) do
			if ids[o.id] then
				if (o.mend or 0) > mine or (o.mend or 0) == mine and o.id < LocalPlayer.UserId then if (o.mend or 0) > 0 then t.healer = false end end
				if o.class == "Guardian" then t.taunts = true end
			end
		end
		return t
	end

	-- The best use of what you own. `own`: list of { name, n (copies), key }. Gives the four slots, what it does a second, and why.
	-- `fixed`: two names that stay in Q and E whatever else
	E.unproven = function(i) local s = seen[i.name] return (HITS[i.name] or 1) > 1 and not SURE[i.name] and (type(s) ~= "table" or (tonumber(s[2]) or 0) < 4) end
	local answers, answered = {}, 0
	local since_ = 0
	local function breathe() if os.clock() - since_ > 0.006 and coroutine.isyieldable() then task.wait() since_ = os.clock() end end
	local function work(own, team, fixed)
		local level, guard = E.stat("Level"), E.isGuardian()
		local group = team and team.group
		local info, pool = {}, {}
		local function have(kind, test)
			local l = {}
			for _, o in ipairs(own) do local i = info[o.name] if i.kind == kind and (not test or test(i)) then l[#l + 1] = i end end
			return l
		end
		for _, o in ipairs(own) do info[o.name] = info[o.name] or E.skill(o.name) end
		-- enough candidates: the strongest for one enemy, for a crowd, and the quickest
		local att = have("spell", fits)
		if #att == 0 then att = have("spell") end
		local rank = {}
		local function top(f, n) table.sort(att, function(x, y) local a, b = f(x), f(y) if a ~= b then return a > b end return x.name < y.name end) for k = 1, math.min(n, #att) do rank[att[k]] = true end end
		top(function(i) return real(i) / math.max(i.cd, busyFor(i)) end, 5)
		top(function(i) return real(i) * caught(i, 8) / math.max(i.cd, busyFor(i)) end, 5)
		top(function(i) return -i.cd + math.min(E.castDamage(i) / 1e7, 0.5) end, 3)
		for i in pairs(rank) do pool[#pool + 1] = i end
		for _, i in ipairs(have("buff", E.boostFits)) do pool[#pool + 1] = i end
		table.sort(pool, function(a, b) return a.name < b.name end)
		local copies = {}
		for _, o in ipairs(own) do copies[o.name] = (copies[o.name] or 0) + (o.n or 1) end
		local out, used = { why = {} }, {}
		local function use(slot, i, why) if i then out[slot] = i.name; used[i.name] = (used[i.name] or 0) + 1; out.why[#out.why + 1] = i.name .. ": " .. why end end
		local function left(i) return (copies[i.name] or 0) - (used[i.name] or 0) > 0 end
		local function bestOf(list, f) local b, v for _, i in ipairs(list) do if left(i) then local x = f(i) if x and (not v or x > v or x == v and i.name < b.name) then b, v = i, x end end end return b, v end
		local taunt = function(i) return i.reach - i.cd + (i.name == "Guardian Call" and 14 or 0) end        -- the call brings a barrier along
		local guardOf = function(i) return (group and i.name == "Guardian's Blessing" and 20 or 0) - i.cd + 30 end
		if guard then
			use("q", bestOf(have("taunt"), taunt), "draws them in")
			use("e", bestOf(have("shield"), guardOf), "takes the hits")
		end
		-- the two that do the fighting
		local a, b, value
		local h = toughness(att)
		if fixed then a, b = E.skill(fixed[1]), E.skill(fixed[2]); value = fight(a, b, group, h) end
		for x = 1, fixed and 0 or #pool do
			for y = x, #pool do
				local p, q = pool[x], pool[y]
				if (x ~= y or (copies[p.name] or 0) > 1) and (p.kind == "spell" or q.kind == "spell") then
					breathe()
					local v = fight(p, q, group, h)
					if not value or v > value * 1.0001 then a, b, value = p, q, v end
				end
			end
		end
		if not a and pool[1] then a = pool[1]; value = fight(a, nil, group, h) end
		if a and b and b.kind == "spell" and (a.kind == "buff" or b.cd > a.cd) and a ~= b then a, b = b, a end        -- the slower one in Q
		local function says(i, o) return i.kind == "buff" and "right before " .. (o and o.name or "your hits") or i.cd >= 5 and "for groups and tough ones" or "quick, in between" end
		if not guard then
			use("q", a, a and says(a, b)); use("e", b, b and says(b, a))
		else
			if not out.q then use("q", a, "to hit with") elseif not out.e then use("e", a, "to hit with") end
		end
		out.value, out.h = value or 0, h
		-- The second set. Whatever is used from it costs its slot that long, so a heal goes where it costs least: with the slot
		-- whose own skill does less in that time. The other one gets something quick for when the big one would be wasted.
		local heals = have("heal", function(i) return (MEND[i.name] or { 4, 5 })[group and 2 or 1] > 1 end)
		local mend = bestOf(heals, function(i) local v = (MEND[i.name] or { 4, 5 })[group and 2 or 1] return v * ((i.lasts or 0.6) > 1.5 and 0.5 or 1) - i.cd * 0.1 end)
		local wants = mend and (not group or not team or team.healer and not team.heals)
		local function rate(i) return i and i.kind == "spell" and real(i) / math.max(i.cd, busyFor(i)) or 0 end
		local Q, K = out.q and info[out.q], out.e and info[out.e]
		local free = { "q2", "e2" }
		if rate(Q) > rate(K) then free = { "e2", "q2" } end
		if wants then use(table.remove(free, 1), mend, group and "for everyone" or "keeps you going") end
		if guard and #free > 0 then
			if mend and not wants and not (team and team.heals) then use(table.remove(free, 1), mend, "in case nobody heals") end
			while #free > 0 do
				local i = bestOf(att, rate)
				if not i then break end
				use(table.remove(free, 1), i, "to hit with in between")
			end
		end
		-- the slot with the slower skill first: that's where something quick is missing
		table.sort(free, function(x, y) local a, b = info[out[x == "q2" and "q" or "e"] or ""], info[out[y == "q2" and "q" or "e"] or ""] return (a and a.cd or 0) > (b and b.cd or 0) end)
		while #free > 0 do
			local slot = table.remove(free, 1)
			local host = info[out[slot == "q2" and "q" or "e"] or ""]
			local i, why
			-- quicker than what it shares the slot with, and good against one enemy
			i = bestOf(att, function(x) if host and (x.cd >= host.cd * 0.75 or x == host) then return nil end return rate(x) end)
			why = "when " .. (host and host.name or "the other") .. " would be wasted"
			if not i then i, why = bestOf(have("shield"), guardOf), "when it gets rough" end
			if not i then i, why = bestOf(att, rate), "in reserve" end
			if not i then break end
			use(slot, i, why)
		end
		return out
	end
	E.bestLoadout = function(own, team, fixed)
		local k = { E.class(), E.side(), E.stat("Level"), team and tostring(team.group) .. tostring(team.healer) .. tostring(team.heals) or "", fixed and fixed[1] .. "+" .. fixed[2] or "",
			mob and mult and math.floor(math.log(mob / mult) * 3) or "" }
		for _, o in ipairs(own) do k[#k + 1] = o.name .. (o.n or 1) end
		k = table.concat(k, "|")
		local a = answers[k]
		if not a or os.clock() - a.at > 240 then
			if answered > 60 then table.clear(answers); answered = 0 end
			since_ = os.clock()
			a = { at = os.clock(), l = work(own, team, fixed) }
			answers[k] = a
			answered += 1
		end
		local l = table.clone(a.l)
		l.why = table.clone(l.why)
		return l
	end
	-- how good a healer these skills make you, for a group
	E.mendOf = function(own)
		local best = 0
		for _, o in ipairs(own) do local i = E.skill(o.name) if i.kind == "heal" then best = math.max(best, (MEND[i.name] or { 4, 5 })[2]) end end
		-- a mage's heals are stronger, and a guardian's hands are full
		return best * (E.isMage() and 1 or E.isGuardian() and 0.3 or 0.6)
	end
end


------------------------------------------------------------------------------------------------ party
-- Everyone's Wrath sees the same dungeon and follows the same rules, so they end up with one plan without talking: who's in
-- front, who takes which enemy, where everybody stands, who heals. What can't be seen comes from the game itself, which tells
-- everyone about every skill anyone casts. Clients on one PC also leave each other a small note in the workspace folder.
do
	GS.teamwork, GS.regroup, GS.split, GS.leader, GS.leaderId, GS.members = true, true, "Automatic", "", 0, ""
	GS.joinLeader = true
	GF.SPLITS = { "Automatic", "Same Enemy", "One Each" }
	local flat = Vector3.new(1, 0, 1)
	local P = { list = {}, n = 1, me = nil }
	E.party = P
	local casts = setmetatable({}, { __mode = "k" })         -- player -> skill -> when they last cast it
	local notes = {}                                         -- user id -> what their Wrath on this PC wrote
	local function told(player, name)
		if typeof(player) ~= "Instance" or type(name) ~= "string" then return end
		local all = ReplicatedStorage:FindFirstChild("abilities")
		if not (all and all:FindFirstChild(name)) then return end             -- parts of a skill are announced as well
		local c = casts[player] or {}
		casts[player] = c
		c[name] = os.clock()
	end
	local ev = E.remote("abilityCast")
	if ev and ev:IsA("RemoteEvent") then root:add(ev.OnClientEvent:Connect(function(p, n) pcall(told, p, n) end)) end
	-- does this player have a skill of that kind, and is it ready? Only known once they've cast it, or from their note
	local function has(p, kind)
		if p == LocalPlayer then
			for _, a in ipairs(E.abilities()) do if a.kind == kind then return true, a.left <= 0 end end
			return false, false
		end
		local yes, ready = false, false
		for name, at in pairs(casts[p] or {}) do
			local i = E.skill(name)
			if i.kind == kind then yes = true; if os.clock() - at >= i.cd then ready = true end end
		end
		local note = notes[p.UserId]
		if note and note[kind] ~= nil then yes, ready = true, note[kind] == true end
		return yes, ready
	end
	P.has = has

	-- who's here and what they are, strongest in front; the order is the same on everyone's screen
	local at = -10
	P.update = function()
		if os.clock() - at < 0.2 then return P end
		at = os.clock()
		local list = {}
		local room = E.inLobby() and E.myRoom and E.myRoom()
		for _, p in ipairs(Players:GetPlayers()) do
			-- in the lobby, only those in your own waiting room are your party
			if E.inLobby() and p ~= LocalPlayer and not (room and room:FindFirstChild(p.Name)) then continue end
			local ch = p.Character
			local hum, hrp = ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
			local function stat(n) local v = p:FindFirstChild(n) return v and v:IsA("ValueBase") and tonumber(v.Value) or 0 end
			local class = p == LocalPlayer and E.class() or E.classOf(p)
			list[#list + 1] = { p = p, id = p.UserId, name = p.Name, class = class, mage = class == "Mage", guard = class == "Guardian", alive = hum ~= nil and hrp ~= nil and hum.Health > 0, hrp = hrp,
				pos = hrp and hrp.Position, hp = hum and hum.Health / math.max(hum.MaxHealth, 1) or 0, most = hum and hum.MaxHealth or 0,
				stamina = stat("stamina"), heals = (has(p, "heal")), linked = notes[p.UserId] ~= nil }
		end
		table.sort(list, function(a, b)
			if a.guard ~= b.guard then return a.guard end
			if a.mage ~= b.mage then return not a.mage end
			if a.stamina ~= b.stamina then return a.stamina > b.stamina end
			return a.id < b.id
		end)
		P.tank, P.trainer = nil, nil
		local warriors, mages = 0, 0
		for i, m in ipairs(list) do
			m.rank = i
			if m.alive and not m.mage and not P.tank and #list > 1 then P.tank = m end
			-- who gathers the enemies: the guardian, without one whoever can take it best
			-- (among those without one, whoever can take the most: a strong mage rather than a warrior a fifth its size)
			if m.alive then
				m.tough = m.guard and 1e9 + m.most or m.most * (m.mage and 1 or 1.3)
				if #list == 1 or not P.trainer or m.tough > P.trainer.tough * 1.05 then P.trainer = m end
			end
			if m.mage then mages += 1; m.slot = mages else warriors += 1; m.slot = warriors end
			if m.p == LocalPlayer then P.me = m end
		end
		for _, m in ipairs(list) do
			m.role = m == P.trainer and #list > 1 and (m.mage and "gathers enemies" or "in front, gathers enemies") or m == P.tank and "in front" or m.heals and "healer" or m.mage and "back row" or "close up"
		end
		P.list, P.n, P.mages, P.warriors = list, #list, mages, warriors
		return P
	end
	P.active = function() return GS.teamwork and P.n > 1 end

	-- which enemy is yours. Tough ones are fought together; a crowd of small ones is shared out, closest first, in order.
	local mineNow, since, wanted = nil, 0, nil
	P.target = function(list, pos)
		if not P.active() or #list == 0 then return nil end
		local alive, mid = {}, Vector3.zero
		for _, m in ipairs(P.list) do if m.alive and (m.pos - pos).Magnitude < 130 then alive[#alive + 1] = m; mid += m.pos end end
		if #alive < 2 then return nil end
		mid = mid / #alive
		-- the group everybody's nearest to, not whoever wandered off
		local lead, best = nil, nil
		for _, f in ipairs(list) do
			local d = ((f.pos - mid) * flat).Magnitude - (f.boss and 30 or 0)
			if not best or d < best then lead, best = f, d end
		end
		local pack, total = {}, 0
		for _, f in ipairs(list) do if ((f.pos - lead.pos) * flat).Magnitude < 35 then pack[#pack + 1] = f; total += f.hum.MaxHealth end end
		local pick
		local function tough(f) return f.boss or f.hum.MaxHealth > total / #pack * 2.5 end
		local share = GS.split == "One Each" or (GS.split == "Automatic" and #pack >= 2 and not tough(lead) and not E.grave)      -- hard hitters go down one after the other
		if share then
			local taken = {}
			for _, m in ipairs(alive) do
				local c, cd
				for _, f in ipairs(pack) do
					local d = ((f.pos - m.pos) * flat).Magnitude + (taken[f.m] or 0) * 25 + (tough(f) and -10 or 0)
					if not cd or d < cd then c, cd = f, d end
				end
				if c then taken[c.m] = (taken[c.m] or 0) + 1 end
				if m.p == LocalPlayer then pick = c end
			end
		else
			pick = lead
			for _, f in ipairs(pack) do if tough(f) and not tough(pick) then pick = f end end
		end
		if not pick then return nil end
		-- don't swap back and forth: a new one has to be yours for a moment, unless the old one is gone
		local now, old = os.clock(), nil
		for _, f in ipairs(list) do if f.m == mineNow then old = f end end
		if not old then mineNow, wanted = pick.m, nil return pick end
		if pick.m == mineNow then wanted = nil return old end
		if wanted ~= pick.m then wanted, since = pick.m, now end
		if now - since > 0.7 then mineNow, wanted = pick.m, nil return pick end
		return old
	end
	-- where around the target your place is: the back row spreads out behind the front, fighters go round it
	P.angle = function(target)
		if not P.active() or not (P.me and P.me.alive) then return nil end
		local me = P.me
		if not me.mage then return P.warriors > 1 and me.slot / P.warriors * math.pi * 2 or nil end
		if P.mages < 2 and not P.tank then return nil end
		local mid, n = Vector3.zero, 0
		for _, m in ipairs(P.list) do if m.alive and m.mage then mid += m.pos; n += 1 end end
		local d = (mid / math.max(n, 1) - target) * flat
		if d.Magnitude < 1 then return nil end
		return math.atan2(d.Z, d.X) + (me.slot - (P.mages + 1) / 2) * math.rad(40)
	end
	-- walking to the next room: wait for the ones behind, and let the one in front go first
	local heldAt, heldFor
	P.hold = function(place, pos)
		if not (P.active() and GS.regroup) then return nil end
		local key = math.floor(place.X) .. "," .. math.floor(place.Z)
		if heldFor ~= key then heldFor, heldAt = key, nil end
		local mine, why = ((place - pos) * flat).Magnitude, nil
		for _, m in ipairs(P.list) do
			if m.alive and m.p ~= LocalPlayer then
				local d, apart = ((place - m.pos) * flat).Magnitude, ((m.pos - pos) * flat).Magnitude
				if apart > 55 and d > mine + 20 then why = "waiting for " .. m.name
				elseif m == P.trainer and d > mine - 6 and apart < 40 then why = "letting " .. m.name .. " go first" end
			end
		end
		if not why then return nil end
		heldAt = heldAt or os.clock()
		return os.clock() - heldAt < 15 and why or nil             -- never longer than that for one place
	end
	-- How much somebody's heal gives back: what the skill says times their power. Known of yourself and of everyone on this PC
	local function healing(m)
		if m.p == LocalPlayer then return P.myHeal() end
		local note = notes[m.id]
		return note and tonumber(note.heals) or m.heals and 1 or 0
	end
	P.myHeal = function()
		local most = 0
		local function look(name, tool)
			local i = E.skill(name, tool)
			if i.kind ~= "heal" then return end
			local all = ReplicatedStorage:FindFirstChild("abilities")
			local t = tool or all and all:FindFirstChild(name)
			local v = t and (t:FindFirstChild("healAmount") or t:FindFirstChild("heal"))
			most = math.max(most, math.max(v and v:IsA("ValueBase") and tonumber(v.Value) or 0, 1) * (1 + math.max(E.value("spellPower", 0), 0)))
		end
		for _, a in ipairs(E.abilities()) do look(a.name, a.tool) end
		if E.slots then for _, n in pairs(E.slots() or {}) do look(n) end end
		return most
	end
	-- the one whose heal does most, the same on everyone's screen
	P.healer = function()
		local best, much
		for _, m in ipairs(P.list) do
			if m.alive then
				local h = healing(m)
				if h > 0 and (not best or h > much * 1.02 or h > much * 0.98 and m.id < best.id) then best, much = m, h end
			end
		end
		return best
	end
	-- Between two fights: get together at the best healer and be healed before going on. Always before a boss, otherwise only
	-- when somebody is really hurt. Not for ever: after 10 seconds in which nobody got better or closer, or 30 in all, it goes on; a run has a
	-- time limit, and with less than a minute and a half left there's no stopping at all.
	local G = {}
	P.gather = function(key, boss)
		if not GS.partyHeal and P.active() then return nil end
		P.update()
		if G.key ~= key then G = { key = key, at = os.clock(), bestAt = os.clock(), best = -1e9 } end
		if G.done then return nil end
		local h = P.healer()
		if not h or not P.active() and h ~= P.me then G.done = true return nil end
		-- (a stranger who runs ahead alone never comes back to be healed: they only count while they're near)
		local all = {}
		for _, m in ipairs(P.active() and P.list or { P.me }) do
			if m == P.me or notes[m.id] or m.pos and h.pos and ((m.pos - h.pos) * flat).Magnitude < 60 then all[#all + 1] = m end
		end
		local low, n, sum = nil, 0, 0
		for _, m in ipairs(all) do if m.alive and m.pos then n += 1 sum += m.hp * 100 if not low or m.hp < low.hp then low = m end end end
		if not low then return nil end
		local want = boss and 0.95 or 0.9
		if not G.on then
			if low.hp >= (boss and want or 0.7) and (n < 2 or not boss) then return nil end
			G.on, G.at, G.bestAt = true, os.clock(), os.clock()
		end
		local far = 0
		for _, m in ipairs(all) do if m.alive and m.pos then local d = ((m.pos - h.pos) * flat).Magnitude far = math.max(far, d) sum -= math.min(d, 200) * 0.5 end end
		if low.hp >= want and (far <= 16 or os.clock() - G.at > 5) then G.done = true return nil end      -- (nobody needs it: a moment to close up, no more)
		local now = os.clock()
		if sum > G.best + 2 then G.best, G.bestAt = sum, now end
		if now - G.bestAt > 10 or now - G.at > 30 or (tonumber(E.world("timeLeft", 999)) or 999) < 90 then G.done = true return nil end
		return { healer = h, low = low, want = want }
	end
	-- somebody needs a heal: are you the one to give it? One heals at a time, the next only if that didn't come
	local needSince
	P.needsHeal = function(pos, below, reach)
		local low
		-- the one worst off, you included
		for _, m in ipairs(P.list) do if m.alive and m.pos and (m.pos - pos).Magnitude < (reach or 40) and m.hp * 100 < below and (not low or m.hp < low.hp) then low = m end end
		if not low then needSince = nil return nil end
		needSince = needSince or os.clock()
		if not P.active() then return low.p == LocalPlayer and low or nil end
		if P.me and P.me.hp * 100 < below - 15 then return P.me end            -- yourself first when it's serious
		local before = 0
		for _, m in ipairs(P.list) do
			if m.p == LocalPlayer then break end
			if m.alive then local _, ready = has(m.p, "heal") if ready then before += 1 end end
		end
		return os.clock() - needSince >= before * 0.5 and low or nil
	end

	-- notes between clients on one PC -----------------------------------------------------------------------------------
	local DIR = CACHE .. "/kenan/party"
	local function noteFile(id) return DIR .. "/" .. tostring(id) .. ".json" end
	P.noteOf = function(id, oldest)
		if not (isfile and readfile and isfile(noteFile(id))) then return nil end
		local ok, d = pcall(function() return HttpService:JSONDecode(readfile(noteFile(id))) end)
		return ok and type(d) == "table" and math.abs(os.time() - (tonumber(d.t) or 0)) <= (oldest or 4) and d or nil
	end
	-- Every Wrath on this PC, in any server. While one changes servers its note stands still, so it counts for two minutes.
	local AWAY = 120
	local linked, linkedAt = {}, -10
	P.linked = function()
		if os.clock() - linkedAt < 1 then return linked end
		linkedAt = os.clock()
		table.clear(linked)
		local ok, all = pcall(function() return listfiles(DIR) end)
		for _, f in ipairs(ok and type(all) == "table" and all or {}) do
			local id = tonumber(string.match(tostring(f), "(%d+)%.json$"))
			local d = id and id ~= LocalPlayer.UserId and P.noteOf(id, AWAY)
			if d then d.id = id; d.age = math.abs(os.time() - d.t); linked[#linked + 1] = d end
		end
		return linked
	end
	local function byName(name) for _, d in ipairs(P.linked()) do if d.name == name then return d end end return nil end

	-- Who leads: the one you picked, or by itself the account on this PC that opens dungeons, the highest level first. Everyone
	-- works it out from the same notes, so everyone comes to the same answer. nil: you lead, or nobody does.
	P.ownRoom = function()
		local r = E.inLobby() and E.myRoom and E.myRoom()
		return r ~= nil and r ~= false and r.Name == LocalPlayer.Name
	end
	-- Who you played the last dungeon with, and whose it was. That's how a group from several PCs finds together again: there are
	-- no notes between PCs, but everyone remembers the one who led, and the one who led remembers who was there.
	local LAST = CACHE .. "/kenan/last_" .. tostring(LocalPlayer.UserId) .. ".json"
	P.last = {}
	pcall(function() local d = isfile(LAST) and HttpService:JSONDecode(readfile(LAST)) if type(d) == "table" then P.last = d end end)
	local function recent() return os.time() - (tonumber(P.last.t) or 0) < 300 end
	E.job(8, function()
		if E.inLobby() then return end
		local id = E.ownerId()
		local l = { t = os.time(), job = game.JobId, dungeon = E.world("dungeonName"), crew = {} }
		for _, p in ipairs(Players:GetPlayers()) do
			if p.UserId == id then l.host = { name = p.Name, id = p.UserId } end
			if p ~= LocalPlayer then
				local ls, hum = p:FindFirstChild("leaderstats"), p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				local lv = ls and ls:FindFirstChild("Level")
				l.crew[#l.crew + 1] = { name = p.Name, id = p.UserId, level = lv and lv.Value, hp = hum and hum.MaxHealth }
			end
		end
		l.host = l.host or P.last.job == game.JobId and P.last.host or nil   -- gone already: still the one to look for
		P.last = l
		pcall(writefile, LAST, HttpService:JSONEncode(l))
	end)
	local function noted(id) for _, d in ipairs(P.linked()) do if d.id == id then return true end end return false end
	-- the ones from other PCs who were in your last dungeon: let in and waited for again
	P.crew = function()
		local t = {}
		local l = P.last
		if not (GS.private and recent() and l.host and l.host.id == LocalPlayer.UserId) then return t end
		for _, m in ipairs(type(l.crew) == "table" and l.crew or {}) do
			if not noted(m.id) and os.time() - (tonumber(P.skip[tostring(m.id)]) or 0) > 600 then t[#t + 1] = m end
		end
		return t
	end
	P.lead = function()
		if not GS.joinLeader or GS.leader == LocalPlayer.Name then return nil end
		if GS.leader == "" and not GS.autoQueue and P.ownRoom() then return nil end           -- you opened one by hand: that's yours
		local me = { id = LocalPlayer.UserId, level = E.stat("Level"), opens = GS.autoQueue or P.ownRoom() }
		if GS.leader ~= "" then
			local d = byName(GS.leader)
			-- the one you picked may follow somebody else: then that's the leader for you as well
			if d and (d.follows or 0) ~= 0 and d.follows ~= d.id then
				if d.follows == me.id then if me.id < d.id then return nil end
				else for _, o in ipairs(P.linked()) do if o.id == d.follows then return { name = o.name, id = o.id, note = o } end end end
			end
			return { name = GS.leader, id = d and d.id or GS.leaderId, note = d }
		end
		-- the last dungeon was somebody's on another PC: stay with them
		local h = recent() and P.last.host
		if type(h) == "table" and h.id ~= me.id and not noted(h.id) then return { name = h.name, id = h.id } end
		local best = me.opens and me or nil
		for _, d in ipairs(P.linked()) do
			if d.leads or ((d.opens or d.room) and not d.lone) then
				local a, c = d, best
				if not c or (a.leads == true) ~= (c.leads == true) and a.leads == true
					or (a.leads == true) == (c.leads == true) and ((a.level or 0) > (c.level or 0) or (a.level or 0) == (c.level or 0) and a.id < c.id) then best = d end
			end
		end
		if not best or best == me then return nil end
		return { name = best.name, id = best.id, note = best }
	end
	-- Who follows you and can be there for the next dungeon: in the lobby, on the way, or in this dungeon with you. Somebody who
	-- didn't make it into your party isn't waited for again for ten minutes; somebody who stands right there in your lobby, for
	-- two at most, because then it was bad luck.
	P.skip = {}
	pcall(function() local old = P.noteOf(LocalPlayer.UserId, 900) if old and type(old.skip) == "table" then P.skip = old.skip end end)
	P.leaveOut = function(id) P.skip[tostring(id)] = os.time() end
	P.coming = function()
		local t = {}
		for _, d in ipairs(P.linked()) do
			local here = d.place == LOBBY and d.job == game.JobId and d.age <= 6
			if d.follows == LocalPlayer.UserId and os.time() - (tonumber(P.skip[tostring(d.id)]) or 0) > (here and 120 or 600)
				and (d.place == LOBBY or d.job == game.JobId or d.age > 6) then t[#t + 1] = d end
		end
		return t
	end
	-- followers who stand in the lobby while you play somewhere else
	P.waiting = function()
		local t = {}
		for _, d in ipairs(P.coming()) do if d.place == LOBBY and d.job ~= game.JobId and d.age <= 6 then t[#t + 1] = d.name end end
		return t
	end
	-- the dungeon has to let everyone in, and the weakest has to survive it
	P.limits = function(level, health)
		local who
		local others = 0
		local function count(name, l, h)
			others += 1
			if (tonumber(l) or 0) > 0 and l < level then level, who = l, name end
			if (tonumber(h) or 0) > 0 and health > 0 then health = math.min(health, h) end
		end
		if not P.lead() then
			for _, d in ipairs(P.coming()) do count(d.name, d.level, d.hp) end
			for _, m in ipairs(P.crew()) do count(m.name, m.level, m.hp) end
			for _, n in ipairs(P.names()) do
				local p = Players:FindFirstChild(n)
				local ls = p and p:FindFirstChild("leaderstats")
				local l = ls and ls:FindFirstChild("Level")
				local ch = p and p.Character
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				if l then count(n, l.Value, hum and hum.MaxHealth) end
			end
		end
		return level, health, who, others
	end

	local made, mostHp = false, 0
	local function exchange()
		if not (GS.teamwork or GS.joinLeader) or not writefile then table.clear(notes) return end
		if not made then
			made = true
			pcall(function() if makefolder and not isfolder(DIR) then makefolder(CACHE) makefolder(CACHE .. "/kenan") makefolder(DIR) end end)
			pcall(function() if makefolder and not isfolder(DIR) then makefolder(DIR) end end)
		end
		local lead = P.lead()
		local _, hum = E.me()
		if hum then mostHp = hum.MaxHealth end
		local d = { t = os.time(), name = LocalPlayer.Name, job = game.JobId, place = game.PlaceId, doing = GF.farmText, level = E.stat("Level"), hp = mostHp,
			opens = GS.autoQueue, leads = GS.leader == LocalPlayer.Name, lone = not GS.joinLeader, follows = lead and lead.id or 0,
			room = P.ownRoom(), skip = P.skip, sends = E.sends and E.sends() or false }
		for _, k in ipairs({ "heal", "taunt", "shield", "buff" }) do local yes, ready = has(LocalPlayer, k) if yes then d[k] = ready end end
		pcall(function() d.heals = P.myHeal() end)
		pcall(writefile, noteFile(LocalPlayer.UserId), HttpService:JSONEncode(d))
		table.clear(notes)
		for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then notes[p.UserId] = P.noteOf(p.UserId) end end
	end
	-- switched off by hand: the others needn't wait for you
	root:add(function() pcall(function() delfile(noteFile(LocalPlayer.UserId)) end) end)
	task.spawn(function()
		while E.alive() do
			pcall(exchange)
			pcall(P.update)
			task.wait(1)
		end
	end)

	GF.partyText = function()
		P.update()
		if P.n < 2 then return "Nobody else yet. Whoever is in your dungeon, or in its waiting room in the lobby, shows up here with their place in the group." end
		local t = {}
		for i, m in ipairs(P.list) do
			local can = {}
			for _, k in ipairs({ "heal", "taunt", "shield", "buff" }) do
				local yes, ready = has(m.p, k)
				if yes then can[#can + 1] = k .. (ready and " ready" or " on cooldown") end
			end
			t[#t + 1] = ("%d.  %s%s: %s, %s, %s%s%s"):format(i, m.name, m.p == LocalPlayer and " (you)" or "", m.class, m.role,
				m.alive and math.floor(m.hp * 100) .. "% health" or "down", #can > 0 and ", " .. table.concat(can, ", ") or "", m.linked and ", linked" or "")
		end
		return table.concat(t, "\n")
	end
	GF.linkLine = function()
		local n = 0
		local names = {}
		for _, d in ipairs(P.linked()) do n += 1; names[n] = d.name end
		table.sort(names)
		return n == 0 and "none on this PC" or table.concat(names, ", ")
	end
	-- who you open dungeons with
	P.names = function()
		local t = {}
		for n in string.gmatch(GS.members, "[^,]+") do t[#t + 1] = n end
		return t
	end
	P.add = function(name)
		if name == "" or name == LocalPlayer.Name or table.find(P.names(), name) then return end
		GS.members = GS.members == "" and name or GS.members .. "," .. name
		if GF.markDirty then GF.markDirty() end
	end
	P.clear = function() GS.members = "" if GF.markDirty then GF.markDirty() end end
	P.AUTO = "Automatic"
	P.follow = function(name)
		local p = Players:FindFirstChild(name)
		local d = byName(name)
		if name == P.AUTO then GS.leader, GS.leaderId = "", 0
		else GS.leader, GS.leaderId = name, d and d.id or p and p:IsA("Player") and p.UserId or GS.leader == name and GS.leaderId or 0 end
		if GF.markDirty then GF.markDirty() end
	end
	P.pickFrom = function()
		local t, have = { P.AUTO, LocalPlayer.Name }, { [LocalPlayer.Name] = true }
		local function add(n) if n and n ~= "" and not have[n] then have[n] = true; t[#t + 1] = n end end
		for _, d in ipairs(P.linked()) do add(d.name) end
		add(GS.leader)
		local here = {}
		for _, q in ipairs(Players:GetPlayers()) do here[#here + 1] = q.Name end
		table.sort(here)
		for _, n in ipairs(here) do add(n) end
		return t
	end
	GF.membersLine = function() return GS.members == "" and "nobody" or (string.gsub(GS.members, ",", ", ")) end
	GF.leaderLine = function()
		if not GS.joinLeader then return "you play on your own" end
		local l = P.lead()
		if l then return l.name .. (l.note and " (on this PC)" or "") end
		local n = #P.coming()
		return n > 0 and ("you, %d follow%s"):format(n, n == 1 and "s" or "") or (GS.autoQueue or GS.leader ~= "") and "you, nobody follows yet" or "nobody: turn on Auto Open on the account that should lead, or open a dungeon there by hand"
	end
end

------------------------------------------------------------------------------------------------ fighting
do
	-- (healBelow used to be healAt, which started at 60 and healed far too readily)
	GS.farm, GS.healBelow, GS.backOff, GS.yieldKeys, GS.keepAway, GS.float, GS.floatHeight, GS.partyHeal =
		false, 40, 35, true, 13, true, 6, true
	GS.floatBoss = true                                      -- warriors float over bosses too (off: on the ground against them)
	GF.farmText, GF.nextText, GF.hurtCount = "off", "-", 0
	local flat, UP = Vector3.new(1, 0, 1), Vector3.new(0, 1, 0)
	local function busyCasting(ch) local b = ch:FindFirstChild("busyCasting") return b ~= nil and b.Value == true end
	local function level(v) return (v * flat).Magnitude end

	local swungAt, castAt, retreating = 0, 0, false
	local focus = { m = nil, since = 0, shots = 0 }          -- who's being fought, and how many attacks without hurting them
	local ignored = setmetatable({}, { __mode = "k" })       -- enemies nothing hurts right now -> until when
	local used = {}                                          -- skill -> when you last cast it
	E.lastCast = function() return castAt end
	-- Attacking comes first: a heal only goes in between, while no attack is ready, and after three more attacks of yours.
	-- The one exception is somebody about to die.
	local spare                                              -- a heal that would do somebody good, for when there's nothing to hit with
	local healedAt, sinceHeal = -100, 99                     -- the last heal, and how many attacks since
	E.heals, E.hits = 0, 0
	GS.train, GS.trainMost, GS.bigHits = true, 10, 5
	-- who's gathered and who isn't yet: worked out anew every step, see "gathering"
	local train = { on = false, n = 0, asleep = {}, near = nil, rest = -100, since = nil, grewAt = 0, limit = 99, full = 0, low = 1 }
	E.train = train
	local function attacked() sinceHeal += 1; E.hits += 1 end

	-- what a cast did ----------------------------------------------------------------------------------------------------
	-- Only casts that nothing else of yours could be mistaken for teach anything, and only while you're alone.
	local pending, misses, typical = nil, {}, {}
	local shifts, tries = { -6, 6, -11, 11 }, {}
	-- Nearly every spell goes through walls. So nobody looks for a clear line first; only a skill that three times in a row did
	-- nothing to anyone behind a wall is kept for what can be seen, for two minutes, then it's tried again.
	local thru = { walled = {}, vain = {}, idle = 0 }     -- (idle: since when a spell has been ready without being used)
	E.passes = function(i) return (thru.walled[i.name] or -1) < os.clock() end
	thru.shot = function(a, p)
		if not p.blind then return end
		local who = {}
		for _, m in ipairs(p.who or {}) do local h = m:FindFirstChildOfClass("Humanoid") if h then who[#who + 1] = { m = m, h = h, hp = h.Health } end end
		thru.last = { name = a.name, at = os.clock(), wait = math.max(a.i.late or 1.6, (a.i.lasts or 0) + 0.9), who = who }
	end
	thru.judge = function()
		local b = thru.last
		if not b or os.clock() - b.at < b.wait then return end
		thru.last = nil
		for _, w in ipairs(b.who) do if not w.m.Parent or w.h.Health < w.hp - 0.5 then thru.vain[b.name] = 0 return end end
		thru.vain[b.name] = (thru.vain[b.name] or 0) + 1
		if thru.vain[b.name] >= 3 then thru.walled[b.name], thru.vain[b.name] = os.clock() + 120, 0 end
	end
	local function judge(list)
		thru.judge()
		local c = pending
		if c and c.i.exact and os.clock() - c.at > 3 then pending = nil return end
		if not c or os.clock() - c.at < math.max(c.i.late or 1.6, (c.i.lasts or 0) + 0.9) then return end
		pending = nil
		if #Players:GetPlayers() > 1 then return end
		if E.hurtAt > c.at then
			misses[c.name] = 0
			if c.alone then
				for _, f in ipairs(list) do
					if f.m == c.m and f.hurtAt > c.at then
						local all = f.total - (c.total or 0)           -- everything this one cast did to it
						typical[c.name] = all
						if c.total and not c.boosted then E.learnHit(c.i, all) end
					end
				end
				-- still hits from near the edge: try a little further next time
				local r = E.reachOf(c.i)
				if c.i.shape ~= "spot" and not c.i.exact and c.still and c.d > r - 2.5 and r < c.i.reach * 1.2 then E.setFit(c.name, r + 1) end
			end
			return
		end
		if (focus.m == c.m and focus.shots > 4) then return end   -- an enemy nothing hurts says nothing about your skills
		if c.i.exact then return end
		misses[c.name] = (misses[c.name] or 0) + 1
		if misses[c.name] < 2 then return end
		misses[c.name] = 0
		if c.i.shape == "spot" then
			local n = (tries[c.name] or 0) % 4 + 1
			tries[c.name] = n
			E.setFit(c.name, math.max(c.i.reach + shifts[n], 4))
		else
			E.setFit(c.name, math.max(math.min(E.reachOf(c.i), c.d + 1) * 0.82, c.i.reach * 0.6))     -- never down to arm's length
		end
	end

	-- what a skill would do from where you stand: who it hits, which way to turn, and what that's worth
	-- how much of a cast an enemy can still take: a big hit is wasted on something nearly dead
	local function expect(i) return typical[i.name] or E.power() and E.castDamage(i) * E.power() or nil end
	local function useful(f, i)
		local t = expect(i)
		return t and t > 0 and math.clamp(f.hum.Health / t, 0.03, 1) or 1
	end
	local function worth(f, i)
		local w = useful(f, i)
		return f.m == focus.m and w * 1.2 or w
	end
	-- Is an enemy inside the area when it strikes? Judged where it will be by then: they walk on while the skill winds up.
	-- Counts in full when it's inside both now and then, in part when only one of them holds.
	E.aheadOf = function(g, pos, sec)
		local v = g.vel or Vector3.zero
		if sec < 0.1 or v.Magnitude < 2 then return g.pos end
		local to = g.pos + v * math.min(sec, 1)
		-- they stop in front of you, not behind you
		local was, now_ = (g.pos - pos) * flat, (to - pos) * flat
		if was.Magnitude > 4 and (now_.Magnitude < 4 or was:Dot(now_) < 0) then to = pos + was.Unit * 4 + Vector3.new(0, g.pos.Y - pos.Y, 0) end
		return to
	end
	E.covers = function(i, r, w, pos, dir, p)
		if i.low and (pos.Y + i.low > p.Y + 2.5 or pos.Y + i.high < p.Y - 3) then return false end        -- over or under it
		local x, z = p.X - pos.X, p.Z - pos.Z
		local along, side = x * dir.X + z * dir.Z, math.abs(x * dir.Z - z * dir.X)
		if i.ball then return (along - i.mid) ^ 2 + side ^ 2 <= (i.ball and i.width + 1.2) ^ 2 end
		return along >= (i.from or 0) - 1 and along <= r + (i.exact and 1 or 0) and side <= w
	end
	local function plan(a, pos, list, main, only)
		local i = a.i
		local r, w = E.reachOf(i), i.width + (i.exact and 1 or 1.5)
		local best
		if i.shape == "around" then
			local sum, n = 0, 0
			local who = {}
			for _, f in ipairs(list) do
				if f.d <= r + (i.exact and 1 or 0) and math.abs(f.pos.Y - pos.Y) < 14 and not (i.low and (pos.Y + i.low > f.pos.Y + 2.5 or pos.Y + i.high < f.pos.Y - 3)) then sum += worth(f, i); n += 1; who[n] = f.m end
			end
			if n > 0 then best = { who = who, sum = sum, n = n, at = main.pos, d = main.d, m = main.m, still = level(main.vel) < 4 } end
		elseif i.shape == "line" then
			-- Every direction worth trying: straight at each enemy, and turned so far that it's still caught near the edge, which
			-- is where a wide one takes in its neighbours. The one that strikes the most wins.
			local then_, m = {}, math.min(#list, 24)
			for k = 1, m do then_[k] = E.aheadOf(list[k], pos, i.strikes or 0) end
			local tries = 0
			for k = 1, math.min(m, 9) do
				local f = list[k]
				local to = (then_[k] - pos) * flat
				local d = to.Magnitude
				if (not only or f.m == only) and d > 0.5 and math.min(f.d, d) <= r + 1 and (E.sees(pos, f.pos) or f.awake and E.passes(i)) then
					local turn = w > 4 and m > 1 and math.min(math.atan2(w * 0.8, math.max(d, 4)), 1) or 0
					for _, t in ipairs(turn > 0 and { 0, turn, -turn, turn / 2, -turn / 2 } or { 0 }) do
						local c, s = math.cos(t), math.sin(t)
						local u = to.Unit
						local dir = Vector3.new(u.X * c - u.Z * s, 0, u.X * s + u.Z * c)
						tries += 1
						local sum, n, hitsIt, who = 0, 0, false, {}
						for q = 1, m do
							local g = list[q]
							local late, soon = E.covers(i, r, w, pos, dir, then_[q]), E.covers(i, r, w, pos, dir, g.pos)
							if late or soon then
								sum += worth(g, i) * (late and 0.7 or 0) + worth(g, i) * (soon and 0.3 or 0)
								if late then n += 1; who[n] = g.m; if g.m == f.m then hitsIt = true end end
							end
						end
						-- (straight at it wins a tie: the middle forgives the most)
						if n > 0 and hitsIt and (not best or sum > best.sum + (t == 0 and 0 or 0.05)) then
							best = { who = who, sum = sum, n = n, at = pos + dir * math.max(d, 8) + Vector3.new(0, f.pos.Y - pos.Y, 0), d = f.d, m = f.m, still = level(f.vel or Vector3.zero) < 4,
								tight = math.clamp(math.deg(math.atan2(w * 0.6, math.max(d, 4))), 2.5, 7), dir = dir }
						end
					end
				end
			end
		else
			for k = 1, math.min(#list, 9) do
				local f = list[k]
				local lead = E.aheadOf(f, pos, math.max(i.strikes or 0, 0.2))
				local dir = (lead - pos) * flat
				if (not only or f.m == only) and dir.Magnitude > 0.5 and f.d <= r + (i.shape == "spot" and w or 0) and (E.sees(pos, f.pos) or f.awake and E.passes(i)) then
					dir = dir.Unit
					local sum, n, hitsIt, who = 0, 0, false, {}
					local spot = pos + dir * r
					for _, g in ipairs(list) do
						local p = E.aheadOf(g, pos, math.max(i.strikes or 0, 0.2))
						local hit
						if i.shape == "spot" then hit = level(p - spot) <= w else hit = level(p - lead) <= w end
						if hit then sum += worth(g, i); n += 1; who[n] = g.m; if g.m == f.m then hitsIt = true end end
					end
					if n > 0 and (hitsIt or i.shape == "spot") and (not best or sum > best.sum) then best = { who = who, sum = sum, n = n, at = lead, d = f.d, m = f.m, still = level(f.vel or Vector3.zero) < 4 } end
				end
			end
		end
		-- `score`: what the cast does, in all; `rate`: that for the time its slot is gone afterwards
		if best then
			for _, f in ipairs(list) do if f.m == best.m then best.blind = i.shape ~= "around" and not E.sees(pos, f.pos) break end end
			best.score = best.sum * math.max(E.castDamage(i), 1)
			best.rate = best.score / math.max(i.cd, E.busyFor(i))
		end
		return best
	end
	E.planFor = plan
	local function useTool(a)
		local ev = a.tool:FindFirstChild("localEvent")
		if not ev then return false end
		ev:Fire()
		E.fire("abilityUsed", a.slot, a.tool)
		used[a.name .. a.slot] = os.clock()
		return true
	end
	-- Which skills go where you look. Only the round ones don't care; those that find enemies themselves are aimed as well, it
	-- costs nothing and some only look ahead of you.
	local function aims(i) return i.shape ~= "around" or i.front == true end
	local beam                                               -- one that burns on for seconds: where you look is where it hits
	local cue, hold                                          -- the skill being turned for; the one that's just going off
	-- keep looking at where the skill goes until it's out: a beam is steered along, a shot only until it has left
	local function holdAim(ch, list)
		if not hold then return end
		local t = os.clock() - hold.from
		if t > 8 or (t > 0.45 and not busyCasting(ch)) then hold = nil return end
		if not hold.aimed then return end
		if not hold.fixed then for _, f in ipairs(list) do if f.m == hold.m then hold.at = f.pos break end end end
		E.look(hold.at, 0.2)
	end
	local function cast(a, hrp, p)
		if not useTool(a) then return false end
		cue = nil
		if p then hold = { m = p.m, at = p.at, aimed = aims(a.i), from = os.clock(), fixed = p.dir ~= nil and E.spanOf(a.i.name) < 2 } end
		if a.kind == "spell" and a.i.shape == "line" and E.spanOf(a.i.name) >= 4 then beam = { a = a, till = os.clock() + E.spanOf(a.i.name) + 0.9 } end
		if E.casted then E.casted(a, p) end
		local before = math.max(castAt, swungAt)
		castAt = os.clock()
		if a.kind == "heal" then healedAt, sinceHeal, spare = castAt, 0, nil; E.heals += 1 elseif a.kind == "spell" then attacked() end
		if a.kind == "spell" and p then
			thru.shot(a, p)
			if focus.m == p.m then focus.shots += 1 end
			if pending then pending.alone = false
			else
				pending = { name = a.name, i = a.i, d = p.d, at = castAt, m = p.m, alone = castAt - before > 1.2, still = p.still }
				for _, f in ipairs(E.foes(1)) do if f.m == p.m then pending.total = f.total end end
				local ch = LocalPlayer.Character
				pending.boosted = ch ~= nil and (ch:FindFirstChild("spellBuff") or ch:FindFirstChild("physicalBuff")) ~= nil
			end
		end
		return true
	end

	-- The two sets of skills (the game swaps them with F). Measured in the game: the cooldown belongs to the slot, not to the
	-- skill. Whatever goes off in E of one set keeps E of the other waiting just as long, so swapping never buys an extra
	-- attack. The set that hits hardest is home; it's only left for a heal somebody really needs, a buff that brings in more
	-- than the attack it costs, or an attack in a slot where home has none, and left for exactly that one skill.
	local swapAt, swapsDead, deadAt, errandAt, noErrand = -100, 0, -100, nil, -100
	local homeKit = {}                                       -- the attacking set, whichever one is on
	local function rateOf(name)
		local i = E.skill(name)
		if i.kind ~= "spell" then return 0 end
		return E.castDamage(i) / math.max(i.cd, E.busyFor(i))
	end
	-- is there an attack in any slot, in this set or the other?
	local function armed()
		for _, a in ipairs(homeKit) do if a.kind == "spell" then return true end end
		return false
	end
	local function swap(abil)
		swapAt = os.clock()
		E.fire("swapAbilitySet")
		local was = {}
		for _, a in ipairs(abil) do was[a.name .. a.slot] = true end
		task.spawn(function()
			-- still the same skills after a while: this place doesn't let you swap, try again in half a minute
			for _ = 1, 15 do
				task.wait(0.1)
				for _, a in ipairs(E.abilities()) do if not was[a.name .. a.slot] then swapsDead = 0 return end end
			end
			swapsDead += 1
			deadAt = os.clock()
		end)
	end
	-- what the other set is needed for right now: the slot, or nil
	local held = {}                                          -- big skills waiting for a group
	local function errand(away, left, ch, main, frac, pos, list)
		local now = os.clock()
		if now < noErrand then return nil end
		for slot, name in pairs(away) do
			local ready = false                              -- could home's other slot hit something this moment?
			for s, n in pairs(homeKit.names) do if s ~= slot and rateOf(n) > 0 and left[s] <= 0.4 then ready = true end end
			local i = E.skill(name)
			local mine = homeKit.names[slot]
			if left[slot] <= 0.05 then
				if i.kind == "heal" then
					local low = GS.healBelow
					if frac * 100 < low * 0.6 and now - healedAt > 3 then return slot end
					if not ready and sinceHeal >= 3 and now - healedAt > 5 and i.lasts <= 1.5 then
						if E.party.active() and GS.partyHeal then if E.party.needsHeal(pos, low, i.heal.reach) then return slot end
						elseif frac * 100 < low then return slot end
					end
				elseif i.kind == "buff" and E.boostFits(i) and main.d < 45 and main.seen and not ch:FindFirstChild(i.mark or "?") and (main.boss or main.hum.Health > main.hum.MaxHealth * 0.6) then
					-- eight seconds of harder hits from the other slot, against what this slot could have done meanwhile
					local gain, loss = 0, mine and rateOf(mine) * i.cd or 0
					for s, n in pairs(homeKit.names) do if s ~= slot and left[s] < 1 then gain += rateOf(n) * 8 * (i.power or 0.8) end end
					if gain > loss * 1.1 then return slot end
				elseif i.kind == "spell" and not ready and (main.awake or not train.on) and not (mine and E.isGuardian() and (E.skill(mine).kind == "taunt" or E.skill(mine).kind == "shield")) then
					-- What would each of the two do to who's here this moment, for the time the slot is gone? Three seconds of a quick
					-- skill beat nine of a big one on a single enemy with a sliver of health; on a group it's the other way round.
					local p = plan({ i = i, name = name, slot = slot }, pos, list, main)
					if p then
						local m = mine and E.skill(mine).kind == "spell" and not held[mine] and plan({ i = E.skill(mine), name = mine, slot = slot }, pos, list, main)
						local theirs = p.score / (math.max(i.cd, E.busyFor(i)) + 0.7)                          -- swapping there and back takes time
						if theirs > (m and m.rate or 0) * 1.3 then return slot end
					end
				end
			end
		end
		return nil
	end
	-- the skills to use this moment: home's, the one the other set was put on for, or none while it's being swapped
	local function chooseSet(abil, ch, hrp, main, frac, list)
		local now = os.clock()
		local s = E.slots and E.slots()
		local function set(q, e) local t = {} if GS.useQ then t.q = s[q] end if GS.useE then t.e = s[e] end return t end
		local one, two = s and set("q", "e"), s and set("q2", "e2")
		local left, on = { q = 0, e = 0 }, {}
		for _, a in ipairs(abil) do left[a.slot] = a.left; on[a.slot] = a.name end
		local function same(t) return t and t.q == on.q and t.e == on.e end
		-- a guardian's home is where its taunt and barrier are
		local guard = E.isGuardian()
		local function one1(n) local kd = n and E.skill(n).kind return n and rateOf(n) + (guard and (kd == "taunt" or kd == "shield") and 1e6 or 0) or 0 end
		local function worthOf(t) return one1(t.q) + one1(t.e) end
		homeKit = { names = on }
		if not (same(one) or same(two)) or not next(one) or not next(two) then for k, a in ipairs(abil) do homeKit[k] = a end return abil end
		local home, away = one, two
		if worthOf(two) > worthOf(one) then home, away = two, one end
		homeKit.names = home
		for _, slot in ipairs({ "q", "e" }) do
			if home[slot] then local i = E.skill(home[slot]) homeKit[#homeKit + 1] = { name = i.name, slot = slot, kind = i.kind, left = left[slot], i = i } end
		end
		if swapsDead >= 2 then if now - deadAt < 30 then return abil end swapsDead = 0 end
		if busyCasting(ch) or now - castAt < 0.35 then return same(home) and abil or {} end
		local need = (GS.useSets or worthOf(home) == 0) and errand(away, left, ch, main, frac, hrp.Position, list) or nil
		if need then
			errandAt = errandAt or now
			-- it doesn't come off (nobody in reach any more, the game says no): back to the attacks for a while
			if now - errandAt > 3 then noErrand, need = now + 6, nil end
		end
		if not need then errandAt = nil end
		if not same(need and away or home) then
			if now - swapAt > 0.6 then swap(abil) end
			return {}
		end
		if not need then return abil end
		for _, a in ipairs(abil) do
			if a.slot == need then
				if a.kind == "buff" then GF.nextText = a.name .. ": before the next attacks"; cast(a, hrp) return {} end
				return { a }
			end
		end
		return {}
	end

	-- which skill now, if any --------------------------------------------------------------------------------------------
	-- Everything that's ready is worked out for where you stand, and the one that does most goes. A buff goes first when the
	-- hit after it is worth it; shields and taunts when there's something to protect from.
	-- The big ones, with a long cooldown and a wide area, aren't spent on one enemy while more could be in it: they wait for
	-- the group. How long that pays off goes by the cooldown: one out of five is worth a long wait, four out of five hardly any.
	local bigSince = {}
	local function waitForMore(a, p, list, frac)
		local i, now = a.i, os.clock()
		if GS.bigHits < 2 or i.cd < 4 or (i.shape == "line" and i.width < 8) then return false end
		if not bigSince[a.name] then bigSince[a.name] = now end
		local spent, quick = 0, false
		for _, f in ipairs(list) do if table.find(p.who, f.m) then spent += useful(f, i) end end
		for _, o in ipairs(homeKit) do if o.kind == "spell" and o.name ~= a.name and o.i.cd < i.cd * 0.75 and o.left < 2 then quick = true end end
		if quick and spent < 0.45 then return true end                                 -- a scrap: the quick one does it
		local all, lone = 0, true
		for _, f in ipairs(list) do
			if f.boss and f.d < 80 then return false end
			if f.d < 75 and f.awake or (train.on or train.theirs) and not f.awake and f.d < 100 then all += 1 end
		end
		for _, o in ipairs(homeKit) do if o.kind == "spell" and o.name ~= a.name then lone = false end end
		local want = math.min(GS.bigHits, all)
		if p.n >= want then return false end
		if frac < 0.5 and list[1].d < 18 and p.n >= 2 then return false end           -- in trouble: whatever it hits helps
		local patience = math.min(i.cd * (want / p.n - 1), 14) * (lone and 0.35 or 1)
		return now - bigSince[a.name] < patience
	end
	local function pullable(f, r) return f.d <= r and f.m:GetAttribute("TauntImmune") ~= true end
	-- a taunt: to pull in who's still standing around while you gather, and to get them off the others
	local function tauntNow(a, list)
		local P, r = E.party, E.reachOf(a.i)
		if P.active() and P.trainer and P.trainer.p ~= LocalPlayer then return false end
		local n, sleepers, stolen = 0, 0, 0
		for _, f in ipairs(list) do
			if f.d > r then break end
			if pullable(f, r) then
				n += 1
				if not f.awake then sleepers += 1 end
				if P.active() then for _, m in ipairs(P.list) do if m.alive and m.p ~= LocalPlayer and level(m.pos - f.pos) < f.d - 3 then stolen += 1 break end end end
			end
		end
		if train.on and sleepers >= 1 then return true end
		return P.active() and (stolen >= 1 or n >= 2)
	end
	local function attack(ch, hrp, abil, list, main, frac, mage)
		local now, pos = os.clock(), hrp.Position
		if busyCasting(ch) or now - castAt < 0.2 then return true end
		local best, bestA, buff, buffSoon, soon, cooling
		local boosted = ch:FindFirstChild(mage and "spellBuff" or "physicalBuff") ~= nil
		-- Order: while boosted the one that does most; otherwise the one that does most for the time it's gone, so a quick skill
		-- goes first against few and the big one when it catches a crowd. Both go as soon as they can, one right after the other.
		local function value(p, i) return boosted and p.score or p.score / math.max(i.cd, 1) ^ 0.5 end
		for _, a in ipairs(abil) do
			if a.kind == "spell" then
				if a.left <= 0 then
					-- once it's turning for one, it stays with it as long as that still hits something
					local mine = cue and cue.name == a.name and now - cue.at < 0.8
					local p = mine and plan(a, pos, list, main, cue.m) or plan(a, pos, list, main)
					-- gathering: a shot from afar would only wake the one it hits; walked up to, the whole group comes
					if p and train.on and not mine then
						local up = false
						for _, g in ipairs(list) do if g.awake and table.find(p.who, g.m) then up = true break end end
						if not up then p = nil end
					end
					held[a.name] = p ~= nil and not mine and waitForMore(a, p, list, frac) or nil
					if held[a.name] then
						p = nil
						GF.nextText = a.name .. ": waiting for more of them"
					end
					if p and (mine or not best or value(p, a.i) > value(best, bestA.i)) and not (best and cue and cue.name == bestA.name and now - cue.at < 0.8) then best, bestA = p, a end
				elseif a.left < 0.5 and aims(a.i) and not hold then
					E.look(main.pos, 0.2)                     -- nearly ready: already face them
				end
				if a.left > 0.3 then bigSince[a.name], held[a.name] = nil, nil end
				if a.left <= 0.6 then soon = true; if a.left > 0 then cooling = true end end
			elseif a.kind == "buff" and E.boostFits(a.i) then if a.left <= 0 then buff = a elseif a.left <= 1.2 then buffSoon = a end end
		end
		local crowd = 0
		for _, f in ipairs(list) do if f.d < 16 then crowd += 1 end end
		for _, a in ipairs(abil) do
			if a.left <= 0 then
				if a.kind == "shield" and (frac < 0.85 or E.isGuardian()) and (crowd >= 2 or main.boss and main.d < 30) then GF.nextText = a.name .. ": protecting" return cast(a, hrp)
				elseif a.kind == "taunt" and tauntNow(a, list) then
					if aims(a.i) then E.look(main.pos, 0.4) if not E.aimed(main.pos) then return true end end
					GF.nextText = a.name .. (train.on and ": pulling them in" or ": keeping them on you")
					return cast(a, hrp)
				elseif a.kind == "help" and crowd >= 1 then GF.nextText = a.name return cast(a, hrp) end
			end
		end
		if not best then
			-- nothing to hit with for a moment: now a heal costs nothing
			if spare and not cooling and not hold then
				local a, who = spare.a, spare.who
				if a.i.heal.aimed and who.p ~= LocalPlayer and who.pos then
					E.look(who.pos, 0.4)
					if not E.aimed(who.pos) then return false end
				end
				GF.nextText = a.name .. ": healing " .. (who.p == LocalPlayer and "you" or who.name)
				return cast(a, hrp)
			end
			-- a warrior's own swings are boosted as well: worth it as soon as it stands in a fight
			if buff and not mage and main.d < 11 and (main.boss or crowd >= 2 or main.hum.Health > main.hum.MaxHealth * 0.6) and not ch:FindFirstChild(buff.i.mark or "?") then GF.nextText = buff.name .. ": hits harder now" return cast(buff, hrp) end
			return false
		end
		-- a boost is nearly back and this is a big cast: the second is worth waiting for, it nearly doubles it
		if buffSoon and not boosted and bestA.i.cd >= 4 and (best.n >= 3 or main.boss) and frac > 0.4 then
			GF.nextText = bestA.name .. ": waiting for " .. buffSoon.name
			E.look(best.at, 0.3)
			return false
		end
		if buff and (best.n >= 2 or main.boss or main.hum.Health > main.hum.MaxHealth * 0.5) and not ch:FindFirstChild(buff.i.mark or "?") then
			GF.nextText = buff.name .. ": before " .. bestA.name
			return cast(buff, hrp)
		end
		GF.nextText = ("%s: hits %d"):format(bestA.name, best.n)
		if aims(bestA.i) then
			-- turn first; fire once the server has seen it
			if not (cue and cue.name == bestA.name and cue.m == best.m) then cue = { name = bestA.name, m = best.m, at = now } end
			E.look(best.at, 0.4)
			if not E.aimed(best.at, best.tight) then GF.nextText = "turning for " .. bestA.name return true end
		end
		return cast(bestA, hrp, best)
	end
	-- how far from the enemy your skills want you: the strongest one that's ready or nearly, a long one before a short one
	local function stance(abil, mage)
		local keep, score, name
		if mage then
			-- as far back as most of your damage still reaches from; only round ones bring a mage closer
			local wants, all = {}, 0
			for _, a in ipairs(abil) do
				if a.kind == "spell" then
					local r = E.reachOf(a.i)
					local want = a.i.shape == "spot" and r or a.i.shape == "around" and r * 0.85 or math.min(r * 0.86, 43)
					local dps = rateOf(a.name)
					all += dps
					wants[#wants + 1] = { want = want, dps = dps, a = a }
				end
			end
			for _, w in ipairs(wants) do
				local sum = 0
				for _, o in ipairs(wants) do if o.want >= w.want - 1 and (o.a.i.shape ~= "spot" or o.want <= w.want + 4) then sum += o.dps end end
				if sum >= all * 0.7 and (not keep or w.want > keep) then keep, name = w.want, w.a end
			end
			if not keep then for _, w in ipairs(wants) do if not keep or w.want < keep then keep, name = w.want, w.a end end end
			return keep or 8, name
		end
		for _, a in ipairs(abil) do
			if a.kind == "spell" then
				local r = E.reachOf(a.i)
				local want = a.i.shape == "spot" and r or a.i.shape == "around" and r * 0.65 or math.min(r * 0.85, 30)
				local s = E.castDamage(a.i) / (1 + math.max(a.left, 0)) * (want >= 12 and 3 or 1)
				if not score or s > score then keep, score, name = want, s, a end
			end
		end
		return keep or (mage and 8 or 3), name
	end

	local steered = -10
	local function steering()
		if not GS.yieldKeys or UIS:GetFocusedTextBox() then return false end
		for _, k in ipairs({ "W", "A", "S", "D" }) do if UIS:IsKeyDown(Enum.KeyCode[k]) then steered = os.clock() end end
		return os.clock() - steered < 1.2
	end
	E.inDungeon = function() return not E.inLobby() and E.world("start", false) == true end
	local moving = false
	local function stop() if moving then moving = false; E.halt() end end
	-- Enemies walking doesn't bring nearer (down in a pit, up on a cliff, behind something): after six seconds without
	-- getting two studs closer, or four with no way found, they're fought from where you are for fifteen seconds, and
	-- anything else that can be reached goes first.
	local reach = { cant = setmetatable({}, { __mode = "k" }), m = nil, best = 0, at = 0, last = 0 }
	reach.out = function(f) return (reach.cant[f.m] or 0) > os.clock() end
	E.outOfReach = reach.out
	reach.walk = function(t, near)
		local now = os.clock()
		if reach.m ~= t.m or now - reach.last > 1.5 then reach.m, reach.best, reach.at = t.m, t.d, now end
		-- (dodging on the way takes time: that says nothing about whether it can be reached)
		if #E.attacks() > 0 or #E.bombs() > 0 then reach.at += math.min(now - reach.last, 0.2) * 0.66 end
		reach.last = now
		if t.d < reach.best - 2 then reach.best, reach.at = t.d, now end
		if now - (E.slantedAt or -1) < 0.3 then reach.at = math.max(reach.at, now - 3) end        -- going there at a slant takes longer
		if now - reach.at > 6 or (now - reach.at > 4 and E.noWay() >= 2) then
			reach.cant[t.m] = now + 15
			reach.m = nil
			if E.onCant then E.onCant(t) end
		end
		moving = true
		E.prey = t                                             -- (whoever you're after is no reason to stay away)
		E.walk(t.pos, near)
		E.prey = nil
	end
	-- it can't be walked to: near where you are, as close as the ground allows, and out of the way of everything
	local function wait_(t, list, near)
		if not GS.dodge or not E.steer.go({ kind = "wait", of = t.m, x = t.pos.X, z = t.pos.Z, lo = 0, hi = near, kHi = 0.6, list = list, room = 6 }) then return false end
		moving = true
		return true
	end
	-- out of the way of an attack: run, and when running won't make it in time, a very short blink
	local function dodge(pos)
		if not GS.dodge then return false end
		local to, left = E.escape(pos)
		if not to then
			local zone, zd = E.safeZone(pos)
			if zone and zd < 120 then
				moving = true
				if zd > 2 then GF.farmText = "going to the safe spot"; E.walk(zone, 2) else GF.farmText = "in the safe spot"; stop() end
				return true
			end
			return false
		end
		if level(to - pos) / E.speed() > left then
			-- as far as the shortest way out is, it may be a different one from where you'd run
			local short = E.wayOut(pos)
			if not (short and level(short - pos) <= GS.blink and not E.hot(short) and E.blink(short)) and E.aimedAt(pos) and E.tooLate(pos, short or to) then return false end
		end
		GF.farmText = "dodging"
		moving = true
		E.stepTo(to)
		return true
	end

	-- nearest first, with the things every choice needs
	local lastAt = setmetatable({}, { __mode = "k" })
	local function ready(list, pos)
		local now = os.clock()
		for _, f in ipairs(list) do
			-- a giant counts from the part of it nearest to you; where it's going still from its root
			f.root = f.root or f.pos
			if f.big then f.pos = E.bodyPoint(f, pos) end
			f.d = level(f.pos - pos)
			local l = lastAt[f.m]
			if not l then l = { p = f.root, t = now, v = Vector3.zero, home = f.root } lastAt[f.m] = l
			elseif now - l.t > 0.12 then
				l.v = (f.root - l.p) / (now - l.t) * flat
				if l.v.Magnitude > 60 then l.v = Vector3.zero end
				l.p, l.t = f.root, now
			end
			f.vel = l.v
			-- one that has stood for a while with you well out of its reach isn't coming
			if l.v.Magnitude > 1.5 or f.d < E.swingReach(f) then l.stood = nil else l.stood = l.stood or now end
			f.idle = l.stood ~= nil and now - l.stood > 1.2
			-- Each one stands where it is until you come within about 50 studs or hit it; from then on it follows for good
			if not l.awake and (f.boss or f.hurtAt > 0 or level(f.root - l.home) > 3 or f.hum.Health < f.hum.MaxHealth - 1) then l.awake = true end
			-- near it for a second and it still stands there: one that never walks, nothing to fetch
			if f.d > 42 then l.close = nil elseif not l.awake then l.close = l.close or now if now - l.close > 1 then l.awake, l.stays = true, true end end
			f.awake, f.stays = l.awake == true, l.stays == true
			if not l.seen and not f.boss then l.seen = true; E.seeMob(f.hum.MaxHealth) end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
	end
	local function pick(list, pos)
		local through = 25
		for _, a in ipairs(E.abilities()) do if a.kind == "spell" and E.passes(a.i) then through = 5 end end
		local theirs = E.party.target(list, pos)
		if theirs and not reach.out(theirs) then theirs.seen = E.sees(pos, theirs.pos) return theirs end
		local best, score
		for i = 1, math.min(#list, 10) do
			local f = list[i]
			f.seen = E.sees(pos, f.pos)
			local group = 0
			for j = 1, math.min(#list, 24) do if level(list[j].pos - f.pos) < 9 then group += 1 end end
			local s = f.d + (f.seen and 0 or f.awake and through or 25) - math.min(group, 6) * 2 - (f.m == focus.m and 5 or 0) + (reach.out(f) and 60 or 0)
			-- One that shoots hits from far off, with nothing to see and nothing to dodge (a Dark Mage every 1.5 s, up to 48 studs).
			-- The only thing against it is that it's dead.
			if f.awake and f.d < 62 and E.shoots(f.m) then s -= E.isMage() and 14 or 26 end
			if not score or s < score then best, score = f, s end
		end
		return best
	end
	local function swing(t, mage, d)
		if t.big then local _, _, hrp = E.me() if hrp then d = math.max(d, (t.pos - hrp.Position).Magnitude) end end
		if not GS.swing or os.clock() - swungAt < 0.25 or d > (mage and 8 or 11) then return end
		local _, ev = E.weapon()
		if not ev or E.offBy(t.pos) > 40 then return end
		swungAt = os.clock()
		if pending then pending.alone = false end
		ev:FireServer()
		E.fire("weaponUsed")
		attacked()
		if E.swung then E.swung(t.m) end
		if focus.m == t.m then focus.shots += 0.34 end
		return true
	end

	-- Getting away from what runs at you: a step back isn't enough, they're nearly as fast and end up all round you, or you end
	-- up in a corner. So it's played through first, five seconds ahead: sixteen directions, each straight on or in a wide or
	-- narrow curve, along walls where there are any, with everything that would come after you. The way that keeps them
	-- furthest off the whole time wins. You're a little faster than most of them, so a curve in the open never gets caught.
	local about = setmetatable({}, { __mode = "k" })         -- enemy -> how near it has to get, and whether it shoots
	local function foeInfo(f)
		local k = about[f.m]
		if not k then
			local near = f.m:FindFirstChild("meleeDistance")
			local size = 4
			pcall(function() size = math.max(f.part.Size.X, f.part.Size.Z) end)
			k = { ranged = E.shoots(f.m, true), reach = (near and tonumber(near.Value) or 4) + math.clamp(size / 2, 1, 12) + 2.5 }
			about[f.m] = k
		end
		return k
	end
	local ranDir, ranCurve, ranAngle, kiteAt, kiteTo = nil, nil, 0, -10, nil
	local guide                                              -- the way it chose, a point every quarter second, for the planner
	local function pickWay(w) guide = { px = w.px, pz = w.pz, at = os.clock() } ranDir, ranCurve, ranAngle, kiteTo = w.d, w.curve, math.atan2(w.d.Z, w.d.X), w.to end
	-- the way you came, a point every few studs; going back over it shortens it again
	local crumbs = {}
	local function drop(pos)
		local last = crumbs[#crumbs]
		if last and level(pos - last) < 4 then return end
		if last and level(pos - last) > 18 then table.clear(crumbs) end       -- respawned or moved by the game
		for i = 1, #crumbs - 3 do
			if level(crumbs[i] - pos) < 5 and math.abs(crumbs[i].Y - pos.Y) < 5 then for k = #crumbs, i + 1, -1 do crumbs[k] = nil end return end
		end
		crumbs[#crumbs + 1] = pos
		if #crumbs > 160 then table.remove(crumbs, 1) end
	end
	-- something about to blow up that can still get near enough to you before it does
	train.bombNear = function(pos)
		local best
		for _, b in ipairs(E.bombs()) do
			local d = level(b.pos - pos)
			if d - b.v * math.max(b.left - b.wait, 0) < b.r + 6 and (not best or d < best.d) then best = { d = d, b = b } end
		end
		return best
	end
	local function kite(pos, list, t, keep)
		local now = os.clock()
		if now - kiteAt < 0.15 and kiteTo then return kiteTo end
		kiteAt = now
		local me, foes, asleep, sleeping = E.speed() * 0.95, {}, {}, 0
		-- One that blows up: only touching it, and being near when it goes off, does any harm. In between it can be run past.
		local blast = train.bombNear(pos) ~= nil
		for _, b in ipairs(E.bombs()) do if level(b.pos - pos) < 100 then foes[#foes + 1] = { x = b.pos.X, z = b.pos.Z, v = b.v * 1.03, r = 9, far = b.r + 1, from = b.wait / 0.25, till = b.left / 0.25 + 1 } end end
		for _, f in ipairs(list) do
			if f.d > 110 then break end
			local k = foeInfo(f)
			-- a group further off that hasn't noticed you: don't run into it as well, unless you're gathering them
			if train.on and not f.awake then
				if sleeping < 6 and f.d < 100 then
					sleeping += 1
					foes[#foes + 1] = { x = f.pos.X, z = f.pos.Z, v = k.ranged and 2 or math.max(f.hum.WalkSpeed, 8), r = k.reach, asleep = true }
				end
			elseif f.d > 38 and level(f.vel or Vector3.zero) < 2 then asleep[#asleep + 1] = f.pos
			elseif f.d <= 55 and #foes - sleeping < 8 then
				foes[#foes + 1] = { x = f.pos.X, z = f.pos.Z, v = k.ranged and 2 or math.max(f.hum.WalkSpeed, level(f.vel or Vector3.zero), 8), r = k.reach }
			end
		end
		-- how much air it wants: while gathering just enough not to be hit, so there's something left for getting on
		local STEP, LONG, room = 0.25, 20, sleeping > 0 and 7 or 16
		local ex, ez, up = {}, {}, {}
		local px, pz = {}, {}                                 -- the first two seconds of the way last worked out
		local STEPS, LOOK = 12, 7
		-- five seconds of `steer(x, z, n)`, which says where the next step goes (or nil: standing still)
		local function play(steer)
			local x, z, ax, az = pos.X, pos.Z, pos.X, pos.Z
			for i, f in ipairs(foes) do ex[i], ez[i], up[i] = f.x, f.z, not f.asleep end
			local worst, last, sum = 99, 99, 0
			for n = 1, LONG do
				local nx, nz = steer(x, z, n)
				if nx then x, z = nx, nz end
				if n == 2 then ax, az = x, z end
				if n <= STEPS then px[n], pz[n] = x, z end
				last = 99
				for i, f in ipairs(foes) do
					local dx, dz = x - ex[i], z - ez[i]
					local d = math.sqrt(dx * dx + dz * dz)
					if not up[i] and d < 47 then up[i] = true end
					local s = up[i] and (not f.from or n > f.from) and math.min(f.v * STEP, math.max(d - 2, 0)) or 0
					if d > 0.01 then ex[i] += dx / d * s; ez[i] += dz / d * s end
					if not f.till then last = math.min(last, d - s - f.r) elseif n <= f.till then last = math.min(last, d - s - (n > f.till - 4 and f.far or f.r)) end
				end
				-- what goes wrong soon counts more than what may go wrong in five seconds
				worst = math.min(worst, last + n * 0.25)
				sum += math.min(last, room)
			end
			local s = math.min(worst, room) * (sleeping > 0 and 20 or 10) + sum / LONG * 6 + math.min(last, sleeping > 0 and 8 or 25) * 2
			if sleeping > 0 then
				-- gathering: every one that comes along counts, and getting nearer to the next one
				local woke, next_ = 0, nil
				for i, f in ipairs(foes) do
					if f.asleep then
						if up[i] then woke += 1 else local d = math.sqrt((x - ex[i]) ^ 2 + (z - ez[i]) ^ 2) if not next_ or d < next_ then next_ = d end end
					end
				end
				s += math.min(woke * 8, 40) - (woke == 0 and next_ and math.max(math.min(next_ - 46, 60), 0) * 1.2 or 0)
			elseif not blast then s -= math.max(math.sqrt((x - t.pos.X) ^ 2 + (z - t.pos.Z) ^ 2) - keep - 8, 0) end       -- still in reach to hit something
			for _, p in ipairs(asleep) do
				local d = math.sqrt((x - p.X) ^ 2 + (z - p.Z) ^ 2)
				if d < 56 then s -= 12 + (56 - d) * 1.5 break end
			end
			return s, ax, az, worst, x, z
		end
		local ways = {}
		local function way(s, ax, az, curve, ex_, ez_)
			local to = Vector3.new(ax, pos.Y, az)
			local d = (to - pos) * flat
			if d.Magnitude < 2 then return end
			d = d.Unit
			-- no dithering: what it's doing already has to be clearly beaten
			if ranDir then s += ranDir:Dot(d) * 14 + (curve == ranCurve and ranDir:Dot(d) > 0.8 and 14 or 0) end
			ways[#ways + 1] = { s = s, d = d, to = to, curve = curve, x = ex_, z = ez_, px = table.clone(px), pz = table.clone(pz) }
		end
		local go = me * STEP
		local looked = E.looked
		for i = 0, 15 do
			for _, curve in ipairs(E.looked - looked > 500 and { 0 } or { 0, 0.11, -0.11, 0.24, -0.24 }) do
				local a = i * math.pi / 8 + (ranDir and ranAngle or 0)
				local feet = pos.Y - 3
				local s, ax, az, _, fx, fz = play(function(x, z, n)
					if n > 1 then a += curve end
					-- a wall: along it, to the side it's curving to first
					for k = 0, 4 do
						for _, side in ipairs(k == 0 and { 0 } or curve < 0 and { -k, k } or { k, -k }) do
							local b = a + side * 0.4
							local nx, nz = x + math.cos(b) * go, z + math.sin(b) * go
							local g = E.cell(nx, nz, feet)
							if g then a, feet = b, g return nx, nz end
						end
					end
					return nil
				end)
				way(s, ax, az, curve, fx, fz)
			end
		end
		-- back the way you came: open, and nothing left alive there
		local back, far = {}, 0
		for i = #crumbs, 1, -1 do
			local p = crumbs[i]
			if #back > 0 or level(p - pos) > 5 then far += level(p - (back[#back] or pos)); back[#back + 1] = p end
			if far > 75 then break end
		end
		local function along(line, k)
			return play(function(x, z)
				local left = go
				while left > 0.01 and line[k] do
					local dx, dz = line[k].X - x, line[k].Z - z
					local d = math.sqrt(dx * dx + dz * dz)
					if d <= left then x, z = line[k].X, line[k].Z; left -= d; k += 1
					else x += dx / d * left; z += dz / d * left; left = 0 end
				end
				return x, z
			end)
		end
		-- gathering: the planned way to the next group, round the walls. Preferred as long as nobody gets you on it
		local route = sleeping > 0 and train.near and E.route(train.near.pos)
		if route then
			local s, ax, az, worst = along(route, 1)
			if worst > 3 then way(s + 60, ax, az, "route") end
		end
		if back[1] and level(back[1] - pos) < 14 then
			local k = 1
			for i = 2, math.min(#back, 4) do if E.open(pos, back[i]) then k = i end end
			local s, ax, az = along(back, k)
			way(s + (sleeping > 0 and 4 or 24), ax, az, "back")
		end
		table.sort(ways, function(a, b) return a.s > b.s end)
		-- what strikes along the way, step by step and at the moment it would be there; looked up for the better half
		if #E.attacks() > 0 then
			local half = math.min(#ways, 40)
			for i = half + 1, #ways do ways[i].s -= 100 end
			for i = 1, half do
				local w, n = ways[i], 0
				for k = 1, LOOK do if E.strikesThen(Vector3.new(w.px[k], pos.Y, w.pz[k]), k * STEP) then n += k <= 4 and 1 or 0.6 end end
				if n > 0 then w.s -= 90 + n * 15 end
			end
			table.sort(ways, function(a, b) return a.s > b.s end)
		end
		-- where it ends up in five seconds: not in a corner. Looked up for the best few only
		-- (not while gathering: there the way leads past them, not away)
		if sleeping == 0 then
			for i = 1, math.min(#ways, 10) do local w = ways[i] if w.x then w.s -= E.tight(w.x, w.z, pos.Y - 3) * 1.6 end end
			for i = 11, #ways do ways[i].s -= 12 end
			table.sort(ways, function(a, b) return a.s > b.s end)
		end
		kiteTo = nil
		for i = 1, math.min(#ways, 8) do if E.open(pos, ways[i].to) then pickWay(ways[i]) break end end
		if not kiteTo and ways[1] then pickWay(ways[1]) end
		return kiteTo
	end
	local function shutSquare(p)
		E.shutCell(p)
		ranDir, kiteTo, kiteAt = nil, nil, -10
	end
	local pushAt, pushFrom = 0, nil
	local function pushing(pos, to)                          -- running for a third of a second and still in the same place
		local now = os.clock()
		if not pushFrom or level(pos - pushFrom) > 1.5 or now - pushAt > 1 then pushAt, pushFrom = now, pos return end
		if now - pushAt > 0.35 then
			pushFrom = nil
			local d = (to - pos) * flat
			if d.Magnitude > 0.5 then shutSquare(pos + d.Unit * 2.5) end
		end
	end
	-- is anything that fights up close near enough to run from? Once running, it goes on until there's real room again
	-- Running is for shooting from further off. If nothing has been cast for three seconds although something was ready, running
	-- keeps you out of your own reach: then it holds its ground, lets them come to a normal distance, and fires first.
	local running, readySince, standTill = false, nil, -1
	local function chased(list, keep, hrpPos)
		local now, ready = os.clock(), false
		for _, a in ipairs(homeKit) do if a.kind == "spell" and a.left <= 0 and not held[a.name] then ready = true end end
		if not ready or train.on then readySince = nil else readySince = readySince or now end
		if readySince and now - math.max(readySince, castAt) > 3 and now > standTill then standTill = now + 5 end
		if castAt > standTill - 5 then standTill = math.min(standTill, castAt + 0.3) end
		local far = math.min(math.max(GS.keepAway, math.min(keep * 0.7, 30)) * (running and 1.25 or 1), keep * 0.9)
		if now < standTill then far = math.min(GS.keepAway * 0.8, far) end
		if train.on then far = running and 24 or 19 end           -- they're supposed to come along
		for _, f in ipairs(list) do
			if f.d > 45 then break end
			local k = foeInfo(f)
			-- one that's already coming for you: keep the lead you have instead of waiting till it's used up
			local v, off = f.vel or Vector3.zero, (hrpPos - f.pos) * flat
			local mine = now >= standTill and not train.on and off.Magnitude > 1 and v:Dot(off.Unit) > 6 and math.max(far, keep * 0.95) or far
			if not k.ranged and f.d < mine + k.reach - 8 and (f.seen ~= false or f.d < 18) then running = true return f end
		end
		running, ranDir = false, nil
		return nil
	end

	-- Enemies that take a quarter of your health or more with one hit: four of them at once and it's over. Nobody is gathered
	-- then, and a warrior strikes from as far off as its skills reach instead of standing among them.
	train.howBad = function(list)
		local _, hum = E.me()
		-- (nobody near enough to tell: what was true for the last ones still is)
		if not list[1] or list[1].d > 120 then return end
		local most = 0
		for _, f in ipairs(list) do
			if f.d > 120 then break end
			local v = f.m:FindFirstChild("damage")
			local n = v and tonumber(v.Value)
			if n and hum then most = math.max(most, n / math.max(hum.MaxHealth, 1)) end
		end
		E.grave = most >= 0.25
	end
	-- gathering ("training") ---------------------------------------------------------------------------------------------
	-- One of the party runs past the groups, near enough that they come along, until they're one big bunch behind it; that's
	-- when the area skills are worth it. The guardian does it, without one a warrior, without one a mage; alone it's you.
	local skipped = setmetatable({}, { __mode = "k" })       -- enemies that couldn't be fetched -> until when
	local function planTrain(list, pos, frac)
		local now, P = os.clock(), E.party
		local guard = E.isGuardian()
		local mine = not P.active() or P.trainer ~= nil and P.trainer.p == LocalPlayer
		local n, boss, rooms, shoot = 0, false, {}, 0
		for _, f in ipairs(list) do
			if f.awake and not f.stays and f.d < 80 then n += 1; if foeInfo(f).ranged then shoot += 1 end rooms[f.m.Parent or f.m] = true; if f.boss then boss = true end end
		end
		if list[1] then rooms[list[1].m.Parent or list[1].m] = true end
		table.clear(train.asleep)
		for _, f in ipairs(list) do
			if not f.awake and not f.boss and f.d < 115 and rooms[f.m.Parent or f.m] and math.abs(f.pos.Y - pos.Y) < 16 and (skipped[f.m] or 0) < now then train.asleep[#train.asleep + 1] = f end
		end
		if n > train.n then train.grewAt = now end
		-- it learns how many it can handle: fewer after dying of it, one more each time a big group was no trouble
		train.low = n > 0 and math.min(train.low, frac) or 1
		if n == 0 and train.full >= math.min(train.limit, GS.trainMost) and train.was and train.was > 0.7 then train.limit = math.min(train.limit + 1, 99) end
		train.was = n > 0 and train.low or nil
		train.full = n > 0 and math.max(train.full, n) or 0
		train.n = n
		-- a guardian with friends takes more, a warrior, who has to get right among them, fewer
		local most = math.max(math.min(GS.trainMost, train.limit), 2) * (guard and P.active() and 1.5 or guard and 1 or E.isMage() and 1 or 0.6)
		local enough = frac < (guard and 0.4 or E.isMage() and 0.55 or 0.65)
		-- shooters don't come along, they stand back and fire: up close, two of them are reason enough to start fighting
		if shoot >= (E.isMage() and 2 or 1) and not guard then enough = true end
		local on = GS.train and not E.grave and mine and not boss and not retreating and not enough and #train.asleep > 0 and n < most and now > train.rest
		if not on or n == 0 then train.since = nil else train.since = train.since or now end
		if on and n > 0 and (now - math.max(train.grewAt, train.since) > 12 or now - train.since > 40) then
			-- nobody new for a while: what's still standing there can't be fetched from here
			if now - train.grewAt > 12 then skipped[train.asleep[1].m] = now + 30 end
			train.rest, on = now + 8, false
		end
		train.on = on
		train.near = train.asleep[1]
	end
	-- everyone who isn't gathering leaves the sleeping ones alone and stays near the one who does, for fifteen seconds at most
	local waitFrom, onMyOwn = nil, -1
	local function leaveToTrainer(list, pos)
		local P = E.party
		train.theirs = false
		if E.grave or not (GS.train and P.active()) or not P.trainer or P.trainer.p == LocalPlayer or not P.trainer.alive or os.clock() < onMyOwn or level(P.trainer.pos - pos) > 140 then waitFrom = nil return list end
		local up = {}
		-- (a boss isn't fetched: as soon as whoever goes first is with it, everybody is on it)
		for _, f in ipairs(list) do if f.awake or f.d < 20 or f.boss and level(f.pos - P.trainer.pos) < 40 then up[#up + 1] = f elseif level(f.pos - P.trainer.pos) < 100 then train.theirs = true end end
		if #up > 0 then waitFrom = nil return up end
		waitFrom = waitFrom or os.clock()
		if os.clock() - waitFrom > 15 then train.theirs, onMyOwn = false, os.clock() + 60 return list end      -- nothing's coming of it
		return nil
	end

	-- Shots nothing announces, or that strike the moment they show: the only thing against those is not to be where they're aimed.
	-- So it goes round the enemy instead of standing. Not needed for what's marked on the floor first, that's seen in time.
	local function unseen(pos, t, list)
		for _, f in ipairs(list) do
			if f.d > 65 then break end
			if f.awake ~= false and E.shoots(f.m) then return 1 end
		end
		if E.snaps(t) then return 2.8 end
		return E.aimsFar(t) and 0.2 or nil
	end

	-- a mage: stands back, in reach of its skills, and keeps moving away from whatever comes close ---------------------------
	local idleAt, closeUntil = 0, -1
	-- Never goes in to hit with the staff. Only a mage without a single attack skill uses it, and only then, when nothing has
	-- been hurt for a while, does it walk up.
	local function mageStep(ch, hum, hrp, abil, list, t, frac)
		local pos = hrp.Position
		local keep, a = stance(homeKit, true)
		local bare = not a and not armed()                       -- not one attack skill anywhere: only the staff is left
		local exact = a ~= nil and a.i.shape == "spot"
		local clear = t.seen or a ~= nil and t.awake and E.passes(a.i)      -- it can be hit from here, seen or not
		-- eyes on the enemy all through the fight, whichever way it walks: a spell never has to wait for a turn
		if beam and os.clock() > beam.till then beam = nil end
		if beam and not hold and not cue then
			-- swept along the line with the most of them on it
			local p = plan(beam.a, pos, list, t)
			if p then E.look(p.at, 0.25) elseif t.seen and t.d < 50 then E.look(t.pos, 0.25) end
		elseif t.seen and t.d < 50 and not hold and not cue then E.look(t.pos + (t.vel or Vector3.zero) * 0.2, 0.25) end
		local near = list[1]
		if clear and not t.seen and t.d < 50 and not hold and not cue and not beam then E.look(t.pos, 0.25) end
		if E.hurtAt > idleAt or castAt > idleAt or t.d > keep + 14 then idleAt = os.clock() end
		if os.clock() - idleAt > 5 then closeUntil, idleAt = os.clock() + 8, os.clock() end
		local close = os.clock() < closeUntil and not retreating
		if not a then keep = bare and close and 5 or GS.keepAway
		elseif close then keep, exact = math.max(keep * 0.7, math.min(keep, 10)), false end       -- nothing hits from here: a bit nearer
		-- Only while gathering them the way leads past them, not away: that has its own way of choosing (see `kite`). All the rest,
		-- keeping off, going round, dodging and standing right, is one plan (see "steering").
		local bomb = train.bombNear(pos)
		local from = bomb and near or not (bare and close) and chased(list, keep, pos)
		-- A spell has been ready for three seconds and nothing was in its reach: running on like that never ends, the one behind
		-- is as fast as you. So it's let into reach, hit, and only then it goes on.
		local ready = false
		for _, b in ipairs(abil) do if b.kind == "spell" and b.left <= 0 then ready = true break end end
		if not ready or castAt > thru.idle or t.d > 60 then thru.idle = os.clock() end
		local starved = not retreating and not train.on and os.clock() - thru.idle > 3
		if starved and not bomb then from = nil end
		local dodging = train.on and dodge(pos)
		local done = attack(ch, hrp, abil, list, t, frac, true)
		if not done then
			if bare and near.d < 8 and not busyCasting(ch) then
				E.look(near.pos, 0.3)
				swing(near, true, near.d)
			end
		end
		if dodging then return end
		local name = t.m.Name
		if from and train.on and not bomb then
			GF.farmText = ("gathering them: %d with you, %d to fetch"):format(train.n, #train.asleep)
			local to = kite(pos, list, t, keep)
			if to then
				moving = true
				if from.d < foeInfo(from).reach and level(to - pos) > 3 then E.blink(to) end
				E.stepTo(to, nil, nil, true)
				pushing(pos, to)
				return
			end
		end
		if train.on and train.n > 0 and train.near.d > 36 then
			GF.farmText = ("gathering them: %d with you, %d to fetch"):format(train.n, #train.asleep)
			moving = true
			E.walk(train.near.pos, 34)
			return
		end
		if bomb then GF.farmText = "getting away from " .. bomb.b.name
		elseif retreating or (near.d < GS.keepAway * 0.7 and keep > 9) then GF.farmText = (retreating and "hurt, keeping away from " or "backing away from ") .. near.m.Name
		else GF.farmText = ("%s %s from %d studs (%d left)"):format(t.d > keep + 10 and "walking to" or "fighting", name, math.floor(t.d), #list) end
		-- never stop short of where the skill reaches: up to there it's walked along a planned way, not guessed
		local enough = a and math.min(keep + 10, E.reachOf(a.i) - 3) or keep + 10
		if train.on and not t.awake then enough = math.min(enough, 36) end            -- near enough that the whole group wakes
		if not bomb and (not retreating or t.d > enough + 15) and (t.d > enough + 6 or not clear and not (t.awake and t.d < 14)) then      -- (right on top of you behind a bump: that's no reason to walk to it)
			if reach.out(t) then
				-- nothing nearer to walk to: whatever reaches from here goes, and it keeps out of the way
				GF.farmText = ("%s can't be reached, fighting it from here (%d studs)"):format(name, math.floor(t.d))
				if not wait_(t, list, enough) then stop() end
				return
			end
			reach.walk(t, clear and math.max(math.min(keep, enough) - 2, 3) or 2)
			return
		end
		local far = math.min(keep, enough)
		local G = { kind = "mage", of = t.m, x = t.pos.X, z = t.pos.Z, list = list, sight = not (a and E.passes(a.i)) and t.pos or nil, orbit = unseen(pos, t, list),
			lo = far * 0.85, hi = enough - 1, kLo = 1.1, kHi = 2.5, room = retreating and 22 or math.max(math.min(GS.keepAway, keep * 0.8), math.min(keep * 0.6, 18)) }
		G.aims = a and a.i.shape ~= "around" and 7 or nil
		if exact and not retreating then G.lo, G.hi, G.kLo, G.kHi = keep - 1.5, keep + 1, 3, 4 end
		if close and bare then G.lo, G.hi, G.room, G.brave = 0, 5, 0, 0.2 end
		if retreating then G.kHi = 1.2 end
		if starved then G.hi, G.lo, G.kHi, G.room = math.min(G.hi, (a and E.reachOf(a.i) or 18) - 4), 0, 5, math.min(G.room, 7) end
		-- something runs at you: where to in the long run is worked out over five seconds, the planner takes that way and dodges on it
		if from then
			kite(pos, list, t, keep)
			G.guide, G.kind, G.of, G.orbit = guide, "run", nil, nil
			G.kHi, G.kLo = math.min(G.kHi, 0.8), 0.3
		end
		if E.steer.go(G) then moving = true if level(E.steer.to - pos) > 2 then pushing(pos, E.steer.to) end else stop() end
	end

	-- a warrior: walks up, rises just over the enemy's reach when it's close, and swings from there --------------------------
	-- On the ground a warrior fights at sword's length: near enough to hit, a step outside of where they hit, moving round to
	-- where the fewest reach. Standing still in the middle of them is what got it killed.
	local blade = { at = -10, to = nil, side = 1, sideAt = 0, vain = 0, vainAt = 0, healsAt = -100, tried = 0, hurtThen = 0 }      -- (healsAt: when health last went up)
	blade.arm = function() return E.arm or 8 end
	blade.off = function(t) return math.clamp(E.swingReach(t) + 1, 3.5, math.max(blade.arm(), 3.5)) end
	-- the one who can heal you, if there is one: the only reason for a warrior to back off, health doesn't come back by itself
	blade.healer = function(pos)
		local best, d
		for _, m in ipairs(E.party.list) do
			if m.alive and m.p ~= LocalPlayer and m.heals and m.pos then local x = level(m.pos - pos) if x < 160 and (not d or x < d) then best, d = m, x end end
		end
		return best, d
	end
	local function warriorStep(ch, hum, hrp, abil, list, t, frac)
		local now, pos = os.clock(), hrp.Position
		local name = t.m.Name
		-- high enough that its swing doesn't get there, as long as your own still gets down (`lift` finds that out)
		local clear = math.min(math.sqrt(math.max((E.swingReach(t) + 0.5) ^ 2 - 6.25, 0)), 9)
		local over = math.min(math.max(GS.floatHeight, clear) + (E.lift or 0), E.headroom(t.pos + UP, 14))
		-- not over a giant (its body is the ledge you'd float off), and over bosses only when that's on
		local air = GS.float and (GS.floatBoss or not t.boss) and not t.big and not E.grounded and over >= 2.5
		local near = list[1]
		-- in front: first run past the groups that aren't here yet, then fight all of them at once
		if train.on and not E.flying() and (train.n > 0 or train.near.d > 12) then
			local dodging = dodge(pos)
			attack(ch, hrp, abil, list, t, frac, false)
			if dodging then return end
			GF.farmText = ("gathering them: %d with you, %d to fetch"):format(train.n, #train.asleep)
			moving = true
			local to = chased(list, 30, pos) and kite(pos, list, t, 30)
			if to then E.stepTo(to, nil, nil, true); pushing(pos, to) else E.walk(train.near.pos, 36) end
			return
		end
		if air and t.seen and t.d < ((E.flying() or train.n >= 4) and 20 or 12) then
			local angle = E.party.angle(t.pos)
			local back = (pos - t.pos) * flat
			local now_ = back.Magnitude > 0.5 and math.atan2(back.Z, back.X) or 0
			angle = angle or now_
			local wide = 2.5
			-- something aims at you: round and round over it. A line that starts at the enemy goes to where you were
			local round = E.aimedAt(pos)
			if round then angle, wide = now_ + (t.d > 9 and 0.7 or 1.25), math.max(t.d - 4, 4.5) end
			local h = over
			-- a skill with a flat box goes over their heads from up there: down for it as soon as it's nearly ready
			if not retreating then for _, a in ipairs(abil) do if a.kind == "spell" and a.i.low and a.left < 0.7 then h = math.max(math.min(h, 2.5 - a.i.low - 0.8), 1.5) end end end
			if retreating then h = math.min(over + 5, E.headroom(t.pos + UP, over + 6)) end
			local goal = t.pos + Vector3.new(math.cos(angle) * wide, h, math.sin(angle) * wide)
			-- a whole bunch coming: up first, then over them, not through them
			if train.n >= 3 and pos.Y < t.pos.Y + h - 2 then goal = Vector3.new(pos.X, t.pos.Y + h, pos.Z) end
			-- a boss: the same plan as on foot, only over its head, and slower
			-- (only once something's marked on the floor, or runs at you: a crescent or a swing goes by underneath, circling and hopping does it)
			local marked = #E.bombs() > 0
			for _, a in ipairs(E.attacks()) do if not a.swing and not a.thing and not a.ring and (a.c - pos).Magnitude < a.rad + 30 then marked = true break end end
			if marked then blade.markAt = now end
			if t.boss and GS.dodge and not retreating and now - (blade.markAt or -10) < 0.4 then
				moving = true
				GF.farmText = ("fighting %s from above (%d left)"):format(name, #list)
				E.steer.go({ kind = "over", of = t.m, x = t.pos.X, z = t.pos.Z, lo = 1.5, hi = 4.5, kHi = 3, list = nil, room = 0, speed = math.min(E.speed(), E.pace), feet = t.pos.Y - 3,
					orbit = unseen(pos, t, list), fly = function(to)
						local at = Vector3.new(to.X, t.pos.Y + h, to.Z)
						-- its swing is got out of upwards
						if E.swinging(t.m) then at = Vector3.new(to.X, t.pos.Y + math.min(math.max(math.sqrt(math.max((E.swingReach(t) + 0.7) ^ 2 - level(at - t.pos) ^ 2, 0)), h), E.headroom(t.pos + UP, 14)), to.Z) end
						E.fly(at, t.pos)
					end })
				attack(ch, hrp, abil, list, t, frac, false)
				if not busyCasting(ch) and swing(t, false, (t.pos - pos).Magnitude - 1.5) and (t.pos - pos).Magnitude < over + 4 then blade.tried += 1 end
				if math.max(t.hurtAt, E.goneAt or -1) > blade.hurtThen then blade.hurtThen, blade.tried = math.max(t.hurtAt, E.goneAt or -1), 0 end
				if blade.tried >= 9 and over > 2.5 then blade.tried = 0; E.lift = (E.lift or 0) - 1.5 end
				return
			end
			-- a small hop up clears a swing; anything bigger is left sideways, not by going up and up
			local out = GS.dodge and E.wayOut(pos, true)
			if out and out.Y - pos.Y > 4 then
				local to = E.escape(pos)
				out = to and Vector3.new(to.X, pos.Y, to.Z) or out
			elseif not out and GS.dodge and E.hot(goal) then
				-- it's swinging down there: stay over its reach, and keep going round
				goal = Vector3.new(goal.X, t.pos.Y + math.min(math.sqrt(math.max((E.swingReach(t) + 0.7) ^ 2 - wide * wide, 0)), E.headroom(t.pos + UP, 14)), goal.Z)
				if E.hot(goal) then out = pos end
			end
			if out and round and E.tooLate(pos, out) then out = nil end
			-- up out of a swing, but still going round
			if out and round and level(out - pos) < 1 and out.Y > pos.Y then out = Vector3.new(goal.X, math.max(out.Y, goal.Y), goal.Z) end
			moving = true
			if out then GF.farmText = "dodging"; E.fly(out, t.pos)
			else
				GF.farmText = retreating and "hurt, staying higher until it's better" or ("fighting %s from above (%d left)"):format(name, #list)
				E.fly(goal, t.pos)
			end
			attack(ch, hrp, abil, list, t, frac, false)
			local dist = (t.pos - pos).Magnitude
			if not busyCasting(ch) and swing(t, false, dist - 1.5) and not out and not retreating and dist < over + 4 then blade.tried += 1 end
			-- nothing arrives from up here: a little lower. Found out again in every dungeon
			if math.max(t.hurtAt, E.goneAt or -1) > blade.hurtThen then blade.hurtThen, blade.tried = math.max(t.hurtAt, E.goneAt or -1), 0 end
			if blade.tried >= 9 and over > 2.5 then blade.tried = 0; E.lift = (E.lift or 0) - 1.5 end
			return
		end
		if E.flying() then E.land() end
		if not attack(ch, hrp, abil, list, t, frac, false) then
			if near.d < 9 and not busyCasting(ch) then
				if not hold and not cue then E.look(near.pos, 0.3) end
				if swing(near, false, near.d) then blade.vain += 1 end
			end
		end
		-- nothing arrives from this far off: a step nearer from now on
		if math.max(t.hurtAt, E.goneAt or -1) > blade.vainAt then blade.vainAt, blade.vain = math.max(t.hurtAt, E.goneAt or -1), 0 end
		if blade.vain >= 7 then blade.vain = 0 E.arm = math.max(blade.arm() - 1.2, 3.5) end
		if retreating then
			local m, md = blade.healer(pos)
			if m and md > 14 then
				GF.farmText = "hurt, going to " .. m.name .. " for a heal"
				moving = true
				E.walk(m.pos, 12)
				return
			end
			GF.farmText = "hurt, backing off from " .. near.m.Name
			if E.steer.go({ kind = "back", x = t.pos.X, z = t.pos.Z, lo = 18, hi = 32, kLo = 2, kHi = 1, list = list, room = 20 }) then moving = true else stop() end
			return
		end
		GF.farmText = ("%s %s (%d left)"):format(t.d > 9 and "walking up to" or "fighting", name, #list)
		if (t.d > blade.arm() + 3 or not t.seen) and reach.out(t) then
			GF.farmText = ("%s can't be reached, fighting it from here"):format(name)
			if not wait_(t, list, blade.off(t)) then stop() end
		elseif not t.seen or t.d > blade.off(t) + 7 then reach.walk(t, t.seen and blade.off(t) or 2)
		else
			reach.m = nil
			local want, mid = blade.off(t), t.pos
			local body = t.big and t.root and E.steer.outline(t) or nil
			if t.big and t.root then mid = Vector3.new(t.root.X, t.pos.Y, t.root.Z) if not body then want += level(mid - t.pos) end end
			if E.steer.go({ kind = "blade", of = t.m, body = body, prey = (blade.arm() < 7.5 or blade.arm() < E.swingReach(t)) and t.m or nil, x = mid.X, z = mid.Z, lo = want - 0.8, hi = want + 0.6, kLo = 2, kHi = 3.5, list = list, room = 0, brave = 0.8, orbit = unseen(pos, t, list) }) then
				moving = true
				if level(E.steer.to - pos) > 2 then pushing(pos, E.steer.to) end
			else stop() end
		end
	end

	-- Where the room is about to be hit everywhere but in one place: there, before anything else, and hitting on the way.
	-- Something with an arrow over it is fetched by whoever is nearest; the others keep close to that one.
	local cover = { at = -10, thing = nil, since = 0, poked = -10 }
	cover.go = function(pos, list)
		local ref = GS.dodge and E.refuge(pos)
		if not ref then cover.thing = nil return false end
		local now, to, r, say = os.clock(), ref.pos, ref.r, "going to " .. ref.what
		if ref.mine then
			-- you carry it: near the others, and out of everything else's way
			local mid, n = Vector3.zero, 0
			for _, m in ipairs(E.party.list) do if m.alive and m.p ~= LocalPlayer and level(m.pos - pos) < 70 then mid += m.pos n += 1 end end
			to, r, say = n > 0 and mid / n or pos, n > 0 and 5 or 3, "sharing the shield"
		elseif ref.fetch then
			local mine, near, nd = level(ref.pos - pos), nil, nil
			for _, m in ipairs(E.party.list) do
				if m.alive and m.p ~= LocalPlayer then local d = level(ref.pos - m.pos) if not nd or d < nd then near, nd = m, d end end
			end
			if near and E.party.active() and (nd < mine - 3 or math.abs(nd - mine) <= 3 and near.id < LocalPlayer.UserId) and (not cover.thing or now - cover.since < 6) then to, r, say = near.pos, 6, "staying with " .. near.name .. ", who fetches the shield" end
			if cover.thing ~= ref.part then cover.thing, cover.since = ref.part, now end
			if mine < 6 and now - cover.poked > 0.5 then
				-- walking onto it should do; otherwise whatever else it could want
				cover.poked = now
				local m = ref.part:FindFirstAncestorOfClass("Model") or ref.part
				if m == Workspace then m = ref.part end
				for _, o in ipairs(m:GetDescendants()) do
					if o:IsA("ProximityPrompt") and fireproximityprompt then pcall(fireproximityprompt, o)
					elseif o:IsA("ClickDetector") and fireclickdetector then pcall(fireclickdetector, o) end
				end
				if now - cover.since > 3 then
					local _, ev = E.weapon()
					E.look(ref.pos, 0.4)
					if ev then ev:FireServer() E.fire("weaponUsed") end
				end
			end
		end
		if E.flying() then E.land() end
		GF.farmText = level(to - pos) > r and say or string.gsub(string.gsub(say, "^going to", "in"), "^staying with", "with")
		if level(to - pos) > 6 and not E.open(pos, to) then moving = true E.walk(to, math.max(r - 1, 1)) return true end
		if E.steer.go({ kind = "cover", x = to.X, z = to.Z, lo = 0, hi = math.max(r - 1, 0.5), kHi = 6, list = list, room = 0, brave = 0.6, space = 0 }) then moving = true else stop() end
		return true
	end
	-- Nobody left to fight and somebody hurt, or a boss next: everyone to the best healer, who heals until all are well again
	GS.healUp = true
	local function gather(pos, ch, hrp, key, boss)
		local P = E.party
		local g = GS.healUp and P.gather(key, boss)
		if not g then return false end
		if E.flying() then E.land() end
		local me = g.healer.p == LocalPlayer
		local far = level(g.healer.pos - pos)
		local now = os.clock()
		GF.farmText = (boss and "before the boss: " or "") .. (me and "healing everyone up" or "gathering at " .. g.healer.name .. " for a heal") .. (" (%d%% the weakest)"):format(math.floor(g.low.hp * 100))
		if not me and far > 9 then moving = true E.walk(g.healer.pos, 7) else stop() end
		-- the best one heals; the others only while that one can't
		local turn = me or g.low.hp < 0.8 and not select(2, P.has(g.healer.p, "heal"))
		if g.low.hp >= g.want or not turn or busyCasting(ch) or now - castAt < 0.4 then return true end
		local abil, have = E.abilities(), nil
		for _, a in ipairs(abil) do if a.kind == "heal" then have = a end end
		if not have then
			local s = E.slots and E.slots()
			for _, n in pairs(s or {}) do if E.skill(n).kind == "heal" and now - swapAt > 1.2 and swapsDead < 2 then swap(abil) break end end
			return true
		end
		if have.left > 0 then return true end
		local reach = have.i.heal.reach
		local who, wd = g.low, level(g.low.pos - pos)
		if wd > reach - 2 then
			-- the worst one is still on the way: wait for them, unless somebody else here needs it as well
			who = nil
			for _, m in ipairs(P.list) do if m.alive and m.hp < 0.7 and level(m.pos - pos) < reach - 2 then who = m break end end
			if not who then return true end
		end
		if have.i.heal.aimed and who.p ~= LocalPlayer then
			E.look(who.pos, 0.4)
			if not E.aimed(who.pos) then return true end
		end
		GF.nextText = have.name .. ": healing " .. (who.p == LocalPlayer and "you" or who.name)
		cast(have, hrp)
		return true
	end

	-- one step, thirty times a second --------------------------------------------------------------------------------------
	local rayAt, lastHp = -10, nil
	local backedAt, fightOn = 0, -1
	local function step()
		if not GS.farm then if GF.farmText ~= "off" then moving = true E.steer.list = nil end GF.farmText = "off" stop() return end      -- (whatever it was in the middle of: stand still)
		if E.hold then GF.farmText = "paused" return end          -- something else is steering for a moment
		if E.inLobby() then GF.farmText = "waiting for a dungeon" return end
		if not E.inDungeon() then GF.farmText = "waiting for the dungeon to start" stop() return end
		local ch, hum, hrp = E.me()
		if not ch then
			if train.full >= 4 then train.limit = math.max(math.min(GS.trainMost, train.limit, train.full) - 2, 3) end
			train.full, train.n, train.was = 0, 0, nil
			if E.searchAgain then E.searchAgain() end
			GF.farmText = "waiting to respawn" moving = false return
		end
		if steering() then
			if E.flying() then E.land() end
			GF.farmText = "you're steering"
			moving = false
			return
		end
		local now, pos = os.clock(), hrp.Position
		if now - rayAt > 1 then rayAt = now; E.refreshRay() end
		drop(pos)
		E.party.update()
		local list = table.clone(E.foes())
		judge(list)
		if hum.Health > (lastHp or hum.Health) + 0.5 then blade.healsAt = now end
		if hum.Health < (lastHp or 0) - 0.5 then GF.hurtCount += 1 if E.onHurt then E.onHurt(lastHp - hum.Health, pos) end end
		lastHp = hum.Health
		-- leave out for a while what nothing hurts
		if next(ignored) then
			local keep = {}
			for _, f in ipairs(list) do if (ignored[f.m] or 0) <= now then keep[#keep + 1] = f end end
			list = keep
		end
		if #list == 0 then
			retreating = false
			if E.flying() then E.land() end
			if E.world("dungeonProgress", "") == "bossKilled" then GF.farmText = "dungeon cleared" stop() return end
			E.steer.list = nil
			if cover.go(pos, nil) or dodge(pos) then return end
			local p, name, boss, key = E.nextPlace(pos)
			if p and gather(pos, ch, hrp, key or name, boss) then return end
			if not p then GF.farmText = "looking for enemies" stop() return end
			local held = E.party.hold(p, pos)
			if held then GF.farmText = held stop() return end
			GF.farmText = "walking to " .. name
			moving = true
			E.walk(p, 2)
			return
		end
		ready(list, pos)
		train.howBad(list)
		E.steer.list, E.steer.air = list, E.isMage() and 10 or 0
		-- The next ones are there already, but nobody has touched them and they're a good way off: the same as when their room is
		-- still empty
		if list[1].d > 48 and #E.attacks() == 0 then
			local calm = true
			for _, f in ipairs(list) do if f.d < 170 and (f.awake and not f.boss or f.hum.Health < f.hum.MaxHealth) then calm = false break end end
			local room = list[1].m.Parent
			if room and room.Name == "enemyFolder" then room = room.Parent end
			if calm and gather(pos, ch, hrp, room, list[1].boss and #list == 1) then return end
		end
		planTrain(list, pos, hum.Health / math.max(hum.MaxHealth, 1))
		local list_ = list
		list = leaveToTrainer(list, pos)
		if not list then
			if E.flying() then E.land() end
			if cover.go(pos, nil) or dodge(pos) then return end
			local tr = E.party.trainer
			GF.farmText = list_[1].boss and #list_ == 1 and "letting " .. tr.name .. " go first" or "waiting while " .. tr.name .. " gathers them"
			if level(tr.pos - pos) > (E.isMage() and 34 or 20) then moving = true; E.walk(tr.pos, E.isMage() and 30 or 16) else stop() end
			return
		end
		holdAim(ch, list)
		if cue and now - cue.at > 1 then cue = nil end
		local abil = E.abilities()
		local frac = hum.Health / math.max(hum.MaxHealth, 1)
		local t = pick(list, pos)
		if focus.m ~= t.m then focus.m, focus.since, focus.shots = t.m, now, 0 end
		if t.hurtAt > focus.since then focus.since, focus.shots = now, 0 end
		if not t.boss and focus.shots >= 6 and now - focus.since > 10 then ignored[t.m] = now + 25; focus.since, focus.shots = now, 0 end
		abil = chooseSet(abil, ch, hrp, t, frac, list)
		-- Heals: you, or whoever in the party it's your turn to help. Somebody about to die gets it at once; everyone else once
		-- no attack is ready (see attack), and long ones, which keep you from hitting for seconds, only in that emergency.
		spare = nil
		if not busyCasting(ch) and now - castAt > 0.25 then
			local low = GS.healBelow
			for _, a in ipairs(abil) do
				if a.kind == "heal" and a.left <= 0 then
					-- whoever is worst off, you or anyone in the party within the heal's reach: under the line it goes at once,
					-- a little above it only in a pause between attacks
					local who = GS.partyHeal and E.party.needsHeal(pos, low + 15, a.i.heal.reach)
						or frac * 100 < low + 15 and (E.party.me or { p = LocalPlayer, hp = frac })
					if who then
						local hp = who.p == LocalPlayer and frac or who.hp
						-- about to die: straight away; under the line: with an attack in between, and a heal that keeps you busy
						-- for seconds only in that emergency
						local dying = hp * 100 < low * 0.6
						if (dying and now - healedAt > 2.5) or (hp * 100 < low and math.max(a.i.lasts, E.busyFor(a.i)) <= 1.5 and sinceHeal >= 1 and now - healedAt > 3.5) then
							if a.i.heal.aimed and who.p ~= LocalPlayer and who.pos then
								E.look(who.pos, 0.4)
								if not E.aimed(who.pos) then break end
							end
							GF.nextText = a.name .. ": saving " .. (who.p == LocalPlayer and "you" or who.name)
							cast(a, hrp)
						elseif sinceHeal >= 3 and now - healedAt > 5 and math.max(a.i.lasts, E.busyFor(a.i)) <= 1.5 then spare = { a = a, who = who } end
						break
					end
				end
			end
		end
		-- backing off is a breather, not the plan: seven seconds at most, then it fights on for twelve
		-- (a warrior only when that brings something: health that comes back, a heal of its own, or somebody to heal it)
		local use = E.isMage() or now - blade.healsAt < 12 or blade.healer(pos) ~= nil
		-- and never from those that shoot, when nobody else is near: they'd only go on shooting
		if use then
			local run_ = false
			for _, f in ipairs(list) do if f.d > 45 then break end if not E.shoots(f.m) then run_ = true break end end
			if not run_ and not (blade.healer(pos) and not E.isMage()) then use = false retreating = false end
		end
		if not use then for _, a in ipairs(homeKit) do if a.kind == "heal" and not E.isMage() then use = true end end end
		if frac * 100 < GS.backOff and now > fightOn and use then
			if not retreating then retreating, backedAt = true, now end
			if now - backedAt > 7 then retreating, fightOn = false, now + 12 end
		elseif frac > math.min(0.9, GS.backOff / 100 + 0.2) then retreating = false end
		if cover.go(pos, list) then
			attack(ch, hrp, abil, list, t, frac, E.isMage())
			return
		end
		if E.isMage() or train.bombNear(pos) then
			if E.flying() then E.land() end
			mageStep(ch, hum, hrp, abil, list, t, frac)
		else
			warriorStep(ch, hum, hrp, abil, list, t, frac)
		end
	end
	task.spawn(function()
		local why
		while E.alive() do
			local ok, err = pcall(step)
			if not ok and err ~= why then why = err; elog("farm step failed: " .. tostring(err)) end
			task.wait(GS.farm and 0.03 or 0.25)
		end
	end)
	root:add(function() GS.farm = false pcall(stop) end)
	GF.styleLine = function()
		local keep, a = stance(#homeKit > 0 and homeKit or E.abilities(), E.isMage())
		if E.isMage() then return a and ("stands back, about %d studs, for %s"):format(math.floor(keep), a.name) or "no attack skill in your slots: can only use the staff" end
		return GS.float and (E.grounded and "on the ground in this dungeon" or ("walks up, floats %.1f studs over the enemy%s"):format(math.max(GS.floatHeight + (E.lift or 0), 2.5), GS.floatBoss and "" or ", not over bosses")) or "walks up and fights on the ground"
	end
	GF.trainLine = function()
		if not GS.train then return "off" end
		local P = E.party
		if P.active() and P.trainer and P.trainer.p ~= LocalPlayer then return P.trainer.name .. " gathers, you hit the group" end
		local most = math.max(math.min(GS.trainMost, train.limit), 2)
		if E.inLobby() or train.n == 0 and not train.on then return ("you gather, up to %d"):format(most) end
		return ("%d with you, %d to fetch, up to %d"):format(train.n, #train.asleep, most)
	end
	GF.serverLine = function()
		return ("put you back %d time%s, %d blink%s%s"):format(E.pulls, E.pulls == 1 and "" or "s", E.blinks, E.blinks == 1 and "" or "s",
			GS.walkSpeed > 16 and (", walking at %d"):format(math.min(GS.walkSpeed, E.speedCap)) or "")
	end
	GF.foeLine = function()
		if E.inLobby() then return "-" end
		local list = E.foes(0.5)
		return #list == 0 and "none in sight" or (#list .. " alive")
	end
	GF.roomLine = function()
		if E.inLobby() then return "in the lobby" end
		local open, total = 0, 0
		for _, r in ipairs(E.rooms()) do
			if r.order >= 0 and not r.boss then
				total += 1
				if not E.shut(r) then open += 1 end
			end
		end
		return ("%d of %d rooms cleared"):format(open, total)
	end
end

------------------------------------------------------------------------------------------------ choosing dungeons
do
	GS.autoStart, GS.autoReplay, GS.autoQueue, GS.dungeon, GS.difficulty, GS.hardcore, GS.private, GS.margin, GS.stepDown, GS.winsSince =
		false, false, false, "Best for My Level", "Best for My Level", false, true, 0, 0, 0
	GS.bonusBoss, GS.autoReady, GS.lobbyEvery = "Leave It to Me", false, 10
	GF.VOTES = { "Leave It to Me", "Yes", "No" }
	local BEST = "Best for My Level"
	local LIST = { { "Desert Temple", 1 }, { "Winter Outpost", 33 }, { "Pirate Island", 60 }, { "King's Castle", 70 }, { "The Underworld", 80 },
		{ "Samurai Palace", 90 }, { "The Canals", 100 }, { "Ghastly Harbor", 110 }, { "Steampunk Sewers", 120 }, { "Orbital Outpost", 140 },
		{ "Volcanic Chambers", 150 }, { "Aquatic Temple", 160 }, { "Enchanted Forest", 170 }, { "Northern Lands", 180 }, { "Gilded Skies", 190 } }
	-- dungeons the game has added since, from its own list
	pcall(function()
		local maps = require(ReplicatedStorage.Utility.MapPlaces)
		local have = { ["Wave Defence"] = true, ["Boss Raid"] = true, Tutorial = true, ["Tutorial Dungeon"] = true, ["Winter Bosses"] = true }
		for _, d in ipairs(LIST) do have[d[1]] = true end
		for name, m in pairs(maps.Maps) do
			if not have[name] and m.released and not m.closed and not m.testOnly then LIST[#LIST + 1] = { name, 1e9 } end
		end
	end)
	GF.DUNGEONS, GF.DIFFS = { BEST }, { BEST, "Easy", "Medium", "Hard", "Insane", "Nightmare" }
	for _, d in ipairs(LIST) do GF.DUNGEONS[#GF.DUNGEONS + 1] = d[1] end
	local stats = {}
	E.dungeonStats = function(name)
		if not stats[name] then
			local r = E.ask("getDungeonStats", name)
			if type(r) == "table" then stats[name] = r end
		end
		return stats[name]
	end
	local ORDER = { "Easy", "Medium", "Hard", "Insane", "Nightmare" }
	-- How every choice went so far, kept per account: wins and losses in a row, how close it got, what it earned an hour.
	GS.fullAuto, GS.modifier = false, "None"
	local BOOK = CACHE .. "/kenan/progress_" .. tostring(LocalPlayer.UserId) .. ".json"
	local book = {}
	pcall(function() book = HttpService:JSONDecode(readfile(BOOK)) end)
	if type(book) ~= "table" then book = {} end
	E.book = book
	local function page(name, diff, mod)
		local k = name .. "|" .. diff .. "|" .. (mod or "None")
		if type(book[k]) ~= "table" then book[k] = { w = 0, l = 0, inRow = 0, lostRow = 0, clean = 0, low = 1, rate = 0, at = 0 } end
		return book[k]
	end
	E.page = page
	local function runsSoFar() return type(book.runs) == "number" and book.runs or 0 end
	-- called once at the end of every run
	E.noteRun = function(r)
		if not (r.name and r.diff) then return end
		local p = page(r.name, r.diff, r.mod)
		book.runs = runsSoFar() + 1
		p.at = book.runs
		if r.won then
			p.w += 1; p.inRow += 1; p.lostRow = 0
			p.clean = r.taken <= 0 and p.clean + 1 or 0
			p.low = r.low or 1
			if r.sec > 10 then local rate = r.xp / r.sec * 3600 p.rate = p.rate == 0 and rate or p.rate * 0.7 + rate * 0.3 end
			if r.sec > 10 and r.dealt and r.dealt > 0 then book.dps = math.max(r.dealt / math.max(r.fight or r.sec, 5), (book.dps or 0) * 0.9) end
		else p.l += 1; p.lostRow += 1; p.inRow, p.clean = 0, 0 end
		pcall(writefile, BOOK, HttpService:JSONEncode(book))
	end
	-- modifiers, from the game's own list: which exist and where each is allowed
	local Mods
	pcall(function() Mods = require(ReplicatedStorage.modules.DungeonModifiers) end)
	GF.MODS = { "Automatic", "None" }
	pcall(function() for _, id in ipairs(Mods.Ids()) do if id ~= "None" then GF.MODS[#GF.MODS + 1] = id end end end)
	local function allowed(mod, name, diff)
		local ok, yes = pcall(function() return Mods.IsAllowed(mod, name, diff, false) end)
		return ok and yes == true
	end
	-- Automatic: only once this dungeon has been beaten again and again without trouble, and not for a while after it went wrong
	local function modFor(name, diff)
		if GS.modifier ~= "Automatic" then return GS.modifier ~= "None" and allowed(GS.modifier, name, diff) and GS.modifier or "None" end
		local p = page(name, diff, "None")
		local function fine(mod)
			local m = page(name, diff, mod)
			return allowed(mod, name, diff) and not (m.lostRow > 0 and runsSoFar() - m.at < 12 * m.lostRow)
		end
		-- Hell: more health on everything and one life. No Hit: one touch ends it, so only after five runs without a scratch
		if p.inRow >= 5 and p.low >= 0.6 and fine("Hell") then return "Hell", "you clear it easily" end
		if p.clean >= 5 and fine("NoHit") then return "NoHit", "five runs without a scratch" end
		return "None"
	end
	local myHealth = 0
	-- would it be foolish? From what its enemies do and have, against your health and the damage you've been doing
	local function tooHard(c, s)
		local p = page(c.name, c.diff, "None")
		if p.lostRow >= 2 and runsSoFar() - p.at < 5 * math.min(p.lostRow - 1, 4) then return "lost it " .. p.lostRow .. " times in a row" end
		if p.w > 0 and p.lostRow == 0 then return nil end
		local _, hum = E.me()
		if hum then myHealth = hum.MaxHealth end
		local _, myHealth = E.party.limits(1, myHealth)          -- in a party, the weakest one's
		local boss, mob = type(s.boss) == "table" and s.boss or {}, type(s.melee) == "table" and s.melee or {}
		if myHealth > 0 then
			if (tonumber(boss.damage) or 0) > myHealth * 0.45 then return "its boss would take half the health of whoever has least" end
			if (tonumber(mob.damage) or 0) > myHealth * 0.2 then return "its enemies hit too hard" end
		end
		if (book.dps or 0) > 0 and (tonumber(boss.health) or 0) / book.dps > 240 then return "its boss would take over four minutes" end
		return nil
	end

	-- the dungeon and difficulty your settings ask for at your level right now
	GF.whyText = "-"
	E.choice = function()
		local auto = GS.fullAuto
		local level, _, low, others = E.party.limits(E.stat("Level"), 0)
		level = math.max(level - (auto and 0 or GS.margin), 1)
		local names = {}
		if auto or GS.dungeon == BEST then
			for i = #LIST, 1, -1 do
				if LIST[i][2] <= level and #names < 2 then names[#names + 1] = LIST[i][1] end
			end
		else
			names[1] = GS.dungeon
			-- a dungeon of your own choice that somebody who follows you can't enter: the best one everybody can
			local st = low and E.dungeonStats(GS.dungeon)
			if st and type(st.Easy) == "table" and (tonumber(st.Easy.levelReq) or 0) > level then
				for i = #LIST, 1, -1 do if LIST[i][2] <= level then names[1] = LIST[i][1] break end end
			end
		end
		local all = {}
		for k = #names, 1, -1 do
			local st = E.dungeonStats(names[k])
			for _, d in ipairs(ORDER) do
				local s = st and st[d]
				local req = type(s) == "table" and tonumber(s.levelReq)
				if req and (auto or GS.difficulty == BEST or GS.difficulty == d) and req <= level then
					all[#all + 1] = { name = names[k], diff = d, req = req, s = s }
				end
			end
		end
		if #all == 0 then return nil end
		-- by the level they ask for, whichever dungeon that's in; equal ones stay in the dungeons' own order
		for i, c in ipairs(all) do c.n = i end
		table.sort(all, function(a, b) if a.req ~= b.req then return a.req < b.req end return a.n < b.n end)
		GF.whyText = low and ("for %s, level %d"):format(low, level) or "your own choice"
		if not auto then
			-- after losing the same choice twice Wrath goes one step easier, and tries the harder one again after ten wins (three if they were easy)
			local c = all[math.max(1, #all - (GS.difficulty == BEST and GS.stepDown or 0))]
			c.mod = modFor(c.name, c.diff)
			return c
		end
		-- With others along: the highest one everybody can get into. Only losing it twice in a row makes it one step easier.
		if others > 0 then
			local c, why = all[1], low and ("the highest everyone can join: %s is level %d"):format(low, level) or "the highest everyone can join"
			for i = #all, 1, -1 do
				local p = page(all[i].name, all[i].diff, "None")
				if not (p.lostRow >= 2 and runsSoFar() - p.at < 5 * math.min(p.lostRow - 1, 4)) then c = all[i] break end
				why = ("lost %s %s twice in a row, so one step easier for now"):format(all[i].name, all[i].diff)
			end
			local mod, mwhy = modFor(c.name, c.diff)
			c.mod = mod
			GF.whyText = why .. (mwhy and ("; " .. mod .. " because " .. mwhy) or "")
			return c
		end
		-- Full Auto: the hardest one your level opens that isn't foolish, unless an easier one has been earning you clearly more
		local c, why = nil, low and ("the hardest %s's level allows"):format(low) or "the hardest your level allows"
		for i = #all, 1, -1 do
			local no = tooHard(all[i], all[i].s)
			if not no then c = all[i] break end
			if i == #all then why = ("not %s %s yet: %s"):format(all[i].name, all[i].diff, no) end
		end
		c = c or all[1]
		local mine = page(c.name, c.diff, "None")
		if mine.w >= 2 and mine.rate > 0 then
			for _, o in ipairs(all) do
				local p = page(o.name, o.diff, "None")
				if p.w >= 2 and p.rate > mine.rate * 1.4 then c, mine, why = o, p, ("earns more XP an hour than %s"):format(c.diff) end
			end
		end
		local mod, mwhy = modFor(c.name, c.diff)
		c.mod = mod
		GF.whyText = why .. (mwhy and ("; " .. mod .. " because " .. mwhy) or "")
		return c
	end
	E.sameRun = function(c, info) return c.name == info.dungeonName and c.diff == info.difficulty and (c.mod or "None") == (info.modifier or "None") end
	local shownChoice = "-"
	GF.choiceLine = function() return shownChoice end
	E.job(5, function()
		local c = E.choice()
		shownChoice = c and ("%s, %s%s (level %d)"):format(c.name, c.diff, c.mod ~= "None" and ", " .. c.mod or "", c.req) or "nothing open at your level"
	end)

	-- in a dungeon -----------------------------------------------------------------------------------------
	local startedAsk = -100
	E.job(1, function()
		if E.inLobby() then return end
		if GS.autoStart and E.world("start", true) == false and E.owner() and os.clock() - startedAsk > 5 then
			startedAsk = os.clock()
			E.fire("changeStartValue")
		end
		if GS.autoReady and E.world("dungeonProgress", "") == "playersNotReady" and E.value("ready", true) == false then E.fire("readyUp") end
		local vote = Workspace:FindFirstChild("bonusBossVotingActive")
		if vote and vote.Value == true and GS.bonusBoss ~= "Leave It to Me" and E.value("voteStatus", "x") == "" then
			E.ask("bonusBossPlayerVote", GS.bonusBoss == "Yes" and "yes" or "no")
		end
	end)
	-- replay: the game's own Auto Replay switch, kept on only while the same dungeon is still the right choice
	local replayAsk = -100
	GF.replayText = "-"
	E.job(3, function()
		if E.inLobby() then return end
		-- you follow somebody who isn't here: to the lobby after this one, and from there into their party
		local lead = E.party.lead()
		if lead and not Players:FindFirstChild(lead.name) and E.owner() then
			GF.replayText = "lobby, then join " .. lead.name
			if E.value("autoReplay", false) == true and os.clock() - replayAsk > 4 then replayAsk = os.clock(); E.fire("hostSetAutoReplay", false) end
			return
		end
		if not GS.autoReplay then GF.replayText = E.value("autoReplay", false) == true and "the game's own Auto Replay" or "back to the lobby" return end
		if not E.owner() then GF.replayText = "only the host can replay" return end
		local info = E.runInfo()
		local want, reason = true, "replaying this one"
		if GS.autoQueue and info then
			local c, wait = E.choice(), E.party.waiting()
			if #wait > 0 then want, reason = false, "lobby: " .. table.concat(wait, ", ") .. (#wait == 1 and " is" or " are") .. " waiting for you"
			elseif c and not E.sameRun(c, info) then want, reason = false, ("lobby, then %s, %s%s"):format(c.name, c.diff, c.mod ~= "None" and ", " .. c.mod or "")
			elseif E.gearWaiting and E.gearWaiting() then want, reason = false, "lobby: better gear to put on"
			elseif GS.lobbyEvery > 0 and E.session.sinceLobby + 1 >= GS.lobbyEvery then want, reason = false, "lobby: regular visit" end
		end
		GF.replayText = reason
		local v = LocalPlayer:FindFirstChild("autoReplay")
		if v and v.Value ~= want and os.clock() - replayAsk > 4 then
			replayAsk = os.clock()
			E.fire("hostSetAutoReplay", want)
		end
	end)
	GF.toLobby = function() return E.fire("ReturnToLobbyEvent") end
	GF.replayNow = function()
		if E.inLobby() then return false end
		local d = { dungeonName = E.world("dungeonName"), dungeonProgress = E.world("dungeonProgress"), dungeonStarted = E.world("dungeonStarted"),
			hardcore = E.world("hardcore"), isHardcore = E.world("hardcore") }
		local boss = Workspace.dungeon:FindFirstChild("bossRoom")
		for _, c in ipairs(boss and boss:GetChildren() or {}) do if c:IsA("ValueBase") then d[c.Name] = c.Value end end
		return E.fire("replayDungeon", d)
	end
	GF.startNow = function() return not E.inLobby() and E.fire("changeStartValue") end

	-- in the lobby -----------------------------------------------------------------------------------------
	GF.queueText = "-"
	GS.partyWait = 60
	-- your own dungeon's waiting room in the lobby, and who's in it
	local function roomOf(name)
		local g = Workspace:FindFirstChild("games")
		g = g and g:FindFirstChild("inLobby")
		return g and g:FindFirstChild(name)
	end
	-- somebody who joined from another server isn't in the folder, only on the room's list
	local function sitsIn(room, name)
		if not room then return false end
		if room:FindFirstChild(name) then return true end
		local list = room:GetAttribute("Roster")
		if type(list) ~= "string" then return false end
		local ok, t = pcall(function() return HttpService:JSONDecode(list) end)
		for _, m in ipairs(ok and type(t) == "table" and t or {}) do if type(m) == "table" and m.n == name then return true end end
		return false
	end
	E.myRoom = function()
		local g = Workspace:FindFirstChild("games")
		g = g and g:FindFirstChild("inLobby")
		for _, r in ipairs(g and g:GetChildren() or {}) do if sitsIn(r, LocalPlayer.Name) then return r end end
		return nil
	end
	-- a private dungeon lets in whoever follows you, also one you opened by hand
	local letIn = {}
	local function allow(name)
		if os.clock() - (letIn[name] or -100) < 8 then return end
		local room = roomOf(LocalPlayer.Name)
		local shut = room and room:FindFirstChild("private", true)
		if sitsIn(room, name) or shut and (shut.Value == false or shut:FindFirstChild(name)) then return end
		letIn[name] = os.clock()
		E.fire("addPlayerToWhitelist", name)
	end
	E.job(2, function()
		if E.inLobby() and E.party.ownRoom() then
			for _, d in ipairs(E.party.linked()) do if d.follows == LocalPlayer.UserId then allow(d.name) end end
			for _, d in ipairs(E.party.crew()) do allow(d.name) end
		end
	end)
	-- let your party in and wait for those who are in the lobby or on the way, for a minute at most
	E.gather = function()
		local t, missing, ids = os.clock(), {}, {}
		-- somebody from another PC has to find you through the game's list first, which is renewed every half a minute
		local long = #E.party.crew() > 0 and math.max(GS.partyWait, 110) or GS.partyWait
		while os.clock() - t < long and E.alive() do
			local names = {}
			for _, n in ipairs(E.party.names()) do if Players:FindFirstChild(n) then names[n] = true end end
			for _, d in ipairs(E.party.coming()) do names[d.name] = true; ids[d.name] = d.id end
			for _, d in ipairs(E.party.crew()) do names[d.name] = true; ids[d.name] = d.id end
			missing = {}
			for n in pairs(names) do
				if GS.private then allow(n) end
				if not sitsIn(roomOf(LocalPlayer.Name), n) then missing[#missing + 1] = n end
			end
			if #missing == 0 then return end
			table.sort(missing)
			GF.queueText = "waiting for " .. table.concat(missing, ", ")
			task.wait(1)
		end
		for _, n in ipairs(missing) do
			if ids[n] then E.party.leaveOut(ids[n]) end
			elog(n .. " didn't make it into the party")
		end
	end
	-- Someone else leads: into their party once it's open. From the same server directly; from another one with the game's own
	-- joining across servers, and if that doesn't work by going to their server. The note says where they are when they play on
	-- this PC, otherwise the game's list of open parties does.
	local joinAt, hopAt, hops, farTries, farFor, since, sinceFor, look = -100, -100, 0, 0, nil, 0, nil, 0
	local function hop(job, name)
		if os.clock() - hopAt < math.min(25 * hops, 120) then return end
		hopAt = os.clock()
		hops += 1
		GF.queueText = "going to " .. name .. "'s lobby"
		elog(GF.queueText)
		pcall(function() TeleportService:TeleportToPlaceInstance(LOBBY, job, LocalPlayer) end)
	end
	local function joinFar(job, name)
		if farFor ~= job then farFor, farTries = job, 0 end
		if os.clock() - joinAt <= 4 then return end
		if farTries >= 2 then hop(job, name) return end
		joinAt = os.clock()
		farTries += 1
		GF.queueText = "joining " .. name .. " in another server"
		if E.remote("joinGlobalParty") then E.ask("joinGlobalParty", job, name) else farTries = 2 end
	end
	local function follow(lead)
		local name, note = lead.name, lead.note
		if sinceFor ~= name then sinceFor, since = name, os.clock() end
		local mine = E.myRoom()
		local room = roomOf(name)
		if sitsIn(room, LocalPlayer.Name) then farTries = 0; GF.queueText = "in " .. name .. "'s party, waiting for the start" return end
		if mine and mine.Name ~= name then
			if os.clock() - joinAt > 4 then joinAt = os.clock(); GF.queueText = "leaving the other party"; E.fire("leaveGame") end
			return
		end
		if room then
			local shut = room:FindFirstChild("private", true)
			if shut and shut:IsA("BoolValue") and shut.Value and not shut:FindFirstChild(LocalPlayer.Name) then GF.queueText = "waiting for " .. name .. " to let you in" return end
			if os.clock() - joinAt > 4 then
				joinAt = os.clock()
				GF.queueText = "joining " .. name
				local map = room:FindFirstChild("mapName", true)
				local need = map and map:FindFirstChild("minLevelReq")
				if need and need:IsA("ValueBase") and E.stat("Level") < (tonumber(need.Value) or 0) then GF.queueText = name .. "'s dungeon is for level " .. tostring(need.Value) .. " and up" return end
				local said = E.ask("joinDungeon", name)
				if not sitsIn(roomOf(name), LocalPlayer.Name) and said ~= nil and said ~= true then GF.queueText = "joining " .. name .. ", the game says: " .. tostring(said):sub(1, 60) end
			end
			return
		end
		if Players:FindFirstChild(name) then GF.queueText = "waiting for " .. name .. " to open a dungeon" return end
		if note then
			if note.age > 6 then GF.queueText = name .. " is changing servers" since = os.clock() return end
			if note.place ~= LOBBY then GF.queueText = name .. " is in a dungeon and comes for you after it" since = os.clock() return end
			if type(note.job) ~= "string" or note.job == "" then return end
			if note.room then joinFar(note.job, name) return end
			-- no party open yet: give them a moment, then go and stand in the same lobby
			if os.clock() - since > 20 then hop(note.job, name) else GF.queueText = "waiting for " .. name .. " to open a dungeon" end
			return
		end
		-- they play on another PC: look through the parties open on other servers, one dungeon at a time
		local open = {}
		-- the dungeon you were just in first, then from the highest down
		local was = E.party.last.dungeon
		for i = #LIST, 1, -1 do if LIST[i][2] <= E.stat("Level") and LIST[i][1] ~= was then open[#open + 1] = LIST[i][1] end end
		if type(was) == "string" and was ~= "" then table.insert(open, 1, was) end
		look = look % math.max(#open, 1) + 1
		GF.queueText = "looking for " .. name .. "'s party on other servers"
		if open[look] and E.remote("listGlobalParties") and os.clock() - joinAt > 4 then
			local all = E.ask("listGlobalParties", open[look])
			for _, g in ipairs(type(all) == "table" and all or {}) do
				if type(g) == "table" and g.ownerName == name and type(g.jobId) == "string" then look -= 1; joinFar(g.jobId, name) return end
			end
		end
	end
	E.makeDungeon = function()
		if not E.inLobby() then GF.queueText = "only in the lobby" return false end
		local c = E.choice()
		if not c then GF.queueText = "nothing open at your level" return false end
		GF.queueText = ("opening %s, %s%s"):format(c.name, c.diff, c.mod ~= "None" and ", " .. c.mod or "")
		local ok = E.ask("createLobby", c.name, c.diff, 0, GS.hardcore and (c.mod == "None" or c.mod == "BossBlitz"), GS.private, false, c.mod or "None")
		if ok ~= true then GF.queueText = "the game didn't open it (" .. tostring(ok) .. ")" return false end
		task.wait(1.2)
		E.gather()
		E.fire("startDungeon")
		GF.queueText = ("starting %s, %s"):format(c.name, c.diff)
		elog(GF.queueText)
		return true
	end
	GF.makeNow = E.makeDungeon
	local tried = -100
	E.job(1, function()
		if not E.inLobby() then return end
		local lead = E.party.lead()
		if not lead and not GS.autoQueue then GF.queueText = "off" return end
		if E.value("teleporting", false) then GF.queueText = "teleporting" return end
		local busy = E.lobbyBusy and E.lobbyBusy()
		if busy then GF.queueText = busy return end
		if lead then follow(lead) return end
		local left = math.max(12 - (os.clock() - E.startedAt), 45 - (os.clock() - tried))
		if left > 0 then
			if tried < 0 or left < 35 then GF.queueText = ("next dungeon in %d s"):format(math.ceil(left)) end
			return
		end
		tried = os.clock()
		E.makeDungeon()
	end)
end

------------------------------------------------------------------------------------------------ session figures
-- They carry over from place to place: every dungeon is a new server, and Wrath starts again in each.
do
	local FILE = CACHE .. "/kenan/session_" .. tostring(LocalPlayer.UserId) .. ".json"
	local s = { at = os.time(), last = os.time(), runs = 0, lost = 0, xp = 0, gold = 0, kills = 0, runTime = 0, best = 0, sinceLobby = 0 }
	pcall(function()
		if isfile and isfile(FILE) then
			local d = HttpService:JSONDecode(readfile(FILE))
			if type(d) == "table" and os.time() - (d.last or 0) < 1800 then for k, v in pairs(s) do if type(d[k]) == type(v) then s[k] = d[k] end end end
		end
	end)
	E.session = s
	if E.inLobby() then s.sinceLobby = 0 end
	local function save()
		s.last = os.time()
		pcall(writefile, FILE, HttpService:JSONEncode(s))
	end
	root:add(save)
	GF.resetSession = function()
		for k in pairs(s) do s[k] = 0 end
		s.at = os.time()
		save()
	end
	local gold, xp, need, kills = E.stat("Gold"), E.value("XP", 0), E.value("XPNeeded", 0), 0
	local runFrom, counted, lostCounted = nil, false, false
	local lowest = 1                                         -- your lowest health in this dungeon
	E.job(1, function()
		local g = E.stat("Gold")
		if g > gold then s.gold += g - gold end
		gold = g
		local x = E.value("XP", 0)
		if x > xp then s.xp += x - xp elseif x < xp then s.xp += math.max(need - xp, 0) + x end
		xp, need = x, E.value("XPNeeded", 0)
		s.kills += E.kills - kills
		kills = E.kills
		if not E.inLobby() then
			if E.world("start", false) and not runFrom then runFrom = os.clock() end
			if runFrom and not counted then local _, hum = E.me() if hum then lowest = math.min(lowest, hum.Health / math.max(hum.MaxHealth, 1)) end end
			if E.world("dungeonProgress", "") == "bossKilled" and not counted then
				counted = true
				s.runs += 1
				s.sinceLobby += 1
				local t = runFrom and math.floor(os.clock() - runFrom) or 0
				s.runTime += t
				if t > 20 and (s.best == 0 or t < s.best) then s.best = t end
				-- an easy one, never under half your health and within six minutes, says as much as four others
				GS.winsSince += lowest > 0.5 and t > 20 and t < 360 and 4 or 1
				if GS.stepDown > 0 and GS.winsSince >= 10 then GS.stepDown -= 1; GS.winsSince = 0 end
				GS.losses = 0
				elog(("dungeon cleared in %d s"):format(t))
				if GF.saveConfig then pcall(GF.saveConfig) end
				save()
			end
		end
	end)
	GS.losses = 0
	local failed = E.remote("loadFailedGui")
	if failed then
		root:add(failed.OnClientEvent:Connect(function()
			if lostCounted or counted then return end
			lostCounted = true
			s.lost += 1
			GS.losses += 1
			GS.winsSince = 0
			if GS.losses >= 2 then GS.losses = 0; GS.stepDown = math.min(GS.stepDown + 1, 4) end
			elog("dungeon lost")
			if GF.saveConfig then pcall(GF.saveConfig) end
			save()
		end))
	end
	E.job(15, save)
	local function perHour(v) return E.short(v / math.max((os.time() - s.at) / 3600, 1 / 60)) .. " an hour" end
	GF.xpLine = function() return ("%s (%s)"):format(E.short(s.xp), perHour(s.xp)) end
	GF.goldLine = function() return ("%s (%s)"):format(E.short(s.gold), perHour(s.gold)) end
	GF.runsLine = function() return ("%d cleared, %d lost"):format(s.runs, s.lost) end
	GF.timeLine = function() return s.runs > 0 and ("%s on average, best %s"):format(E.clock(s.runTime / s.runs), E.clock(s.best)) or "-" end
	GF.killLine = function() return E.short(s.kills) end
	GF.lastedLine = function() return E.clock(os.time() - s.at) end
	GF.moneyLine = function() return E.short(E.stat("Gold")) .. " gold" end
	GF.lifeLine = function() return ("%d, %d%% to the next"):format(E.stat("Level"), math.floor(E.value("XP", 0) / math.max(E.value("XPNeeded", 1), 1) * 100)) end
	GF.levelEta = function()
		local rate = s.xp / math.max(os.time() - s.at, 60)
		if rate <= 0 then return "-" end
		return "about " .. E.clock((E.value("XPNeeded", 0) - E.value("XP", 0)) / rate)
	end
	GF.doingLine = function()
		if E.inLobby() then return GF.queueText ~= "off" and GF.queueText or "in the lobby" end
		return GF.farmText
	end
end

------------------------------------------------------------------------------------------------ gear
do
	-- (these used to be autoSell, sellUpTo and sellAbilities, which went by rarity; then sellMost, which stopped at rare)
	GS.autoEquip, GS.sellAuto, GS.sellBelow, GS.sellSkills, GS.upgradeGear, GS.keepGold, GS.autoSkill, GS.skillStat =
		true, true, "epic", true, true, 0, false, "Auto"
	GF.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
	GF.SELL_UP_TO = { "common", "uncommon", "rare", "epic" }
	GF.SKILLS = { "Auto", "Spell Power", "Physical Power", "Stamina" }
	GF.gearText, GF.sellText, GF.upgradeText, GF.skillText, GF.junkText = "-", "-", "-", "-", "press Look First"
	GF.junkNames = "Press Look First for the list."
	local RANK = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, ultimate = 6 }
	local bag, bagAt = nil, -100
	E.bag = function(fresh)
		if fresh or not bag or os.clock() - bagAt > 60 then
			local r = E.ask("reloadInvy")
			if type(r) == "table" and type(r.weapons) == "table" then
				bag, bagAt = r, os.clock()
				for _, a in pairs(r.abilities or {}) do if type(a) == "table" and a.name and type(a.description) == "string" then E.words[a.name] = a.description end end
				E.keepWords()
			end
		end
		return bag
	end
	E.bagNow = function() return bag end                     -- what's known already, without asking the game
	local KINDS = { { "weapons", "weapon" }, { "chests", "chest" }, { "helmets", "helmet" } }
	local function power(it, mage) return tonumber(mage and (it.spellPower or 0) or not mage and (it.physicalDamage or it.physicalPower)) or 0 end
	local function rank(it) return RANK[string.lower(tostring(it.rarity))] or 9 end
	-- Legendaries are kept whatever they're worth today, one of each per account; spare copies go to an account of yours
	-- without one, and only what none of them wants is sold.
	local function legendary(it) local r = rank(it) return r >= 5 and r < 9 end
	E.isLegend = legendary
	local function id(key) return tonumber(string.match(key, "(%d+)$")) end
	local function worn(list)
		for k, it in pairs(list or {}) do if it.equipped == true then return it, k end end
		return nil
	end
	-- what the next upgrade of an item costs, as the blacksmith works it out
	local costs, c0 = { [0] = 100 }, 100
	for n = 1, 466 do c0 = (c0 * 1.06 + 50 - c0 > 220) and c0 + 220 or c0 * 1.06 + 50 costs[n] = math.floor(math.min(c0, 100000)) end
	local function upgradeCost(n) return costs[n] or 100000 end
	-- What one upgrade adds: five percent of what it is by then, at least 1 and at most 10. Worked out from upgrades made in
	-- the game (54 to 240 in 34, 22 to 139 in 47, 689 to 829 in 14), and it fits every one of them exactly.
	local function step(v) return math.clamp(math.floor(v * 0.05), 1, 10) end
	local function grown(v, n) for _ = 1, n do v += step(v) end return v end
	-- A guardian lives off health: armor goes by it and is upgraded in it (the game allows that on armor only)
	local function tanky(kind) return kind ~= "weapons" and E.isGuardian() end
	local noUpgrades = -1000                                 -- when the game last refused
	local function upgrading() return GS.upgradeGear and os.clock() - noUpgrades > 300 end
	-- upgrades an item still has room for and you have the gold for
	local function roomFor(it)
		local from, most, have, n = tonumber(it.currentUpgrade) or 0, tonumber(it.maxUpgrades) or 0, E.stat("Gold") - GS.keepGold, 0
		while from + n < most and have >= upgradeCost(from + n) do have -= upgradeCost(from + n); n += 1 end
		return n
	end
	-- How good a piece is for your class: the power you use, and a little for the health on it. With Auto Upgrade it's what it
	-- will be once upgraded that counts: a plain new staff with room for a hundred upgrades beats an old one that's full.
	local function score(it, mage, kind)
		if kind and tanky(kind) then return grown(tonumber(it.health) or 0, upgrading() and roomFor(it) or 0) + power(it, mage) * 0.3 end
		local p = power(it, mage)
		if kind and upgrading() then p = grown(p, roomFor(it)) end
		return p + (tonumber(it.health) or 0) * (mage and 0.05 or 0.12)
	end
	-- What an item is in itself, whatever has been put into it so far: its power without its upgrades, and what it would be with
	-- all of them. That's what pieces are compared by when it's about keeping, selling and giving away.
	local function bare(v, n)
		for _ = 1, n do
			local was
			for d = 10, 1, -1 do if v - d > 0 and step(v - d) == d then was = v - d break end end
			if not was then break end
			v = was
		end
		return v
	end
	local function pw_(it) return (tonumber(it.spellPower) or 0) * 7 + (tonumber(it.physicalDamage or it.physicalPower) or 0) end
	local known = setmetatable({}, { __mode = "k" })        -- worked out once per item; a fresh look into the bag brings fresh ones
	local function measure_(it, kind, tank, mage)
		local up, most = tonumber(it.currentUpgrade) or 0, tonumber(it.maxUpgrades) or 0
		local pw, hp = power(it, mage), tonumber(it.health) or 0
		if tank and kind ~= "weapons" then
			local more = pw * 0.3
			return hp + more, grown(hp, most) + more
		end
		-- upgrades go into one power; into this one if it's the bigger of the two
		local v = pw >= power(it, not mage) and bare(pw, up) or pw
		local more = hp * (mage and 0.05 or 0.12)
		return v + more, grown(v, most) + more
	end
	E.measure = function(it, kind, tank, mage)
		local all = known[it]
		if not all then all = {} known[it] = all end
		local k = (tank and 2 or 0) + (mage and 1 or 0) + 1
		local m = all[k]
		if not m or m[3] ~= it.currentUpgrade or m[4] ~= pw_(it) then local b, f = measure_(it, kind, tank, mage) m = { b, f, it.currentUpgrade, pw_(it) } all[k] = m end
		return m[1], m[2]
	end
	local function mine(it, kind) return E.measure(it, kind, E.isGuardian(), E.bySpell()) end
	-- the best you could wear fully upgraded, leaving one piece out of it
	E.bestBut = function(kind, key)
		local level, top = E.stat("Level"), 0
		for k, it in pairs(bag and bag[kind] or {}) do
			if k ~= key and (tonumber(it.levelReq) or 0) <= level then top = math.max(top, (select(2, mine(it, kind)))) end
		end
		return top
	end
	E.measureMine = function(it, kind) return mine(it, kind) end
	-- the best piece you could wear at your level right now: plain, and fully upgraded
	E.bestOwned = function(kind)
		local level, b1, f1 = E.stat("Level"), nil, nil
		for _, it in pairs(bag and bag[kind] or {}) do
			if (tonumber(it.levelReq) or 0) <= level then
				local b, f = mine(it, kind)
				if not f1 or f > f1 or f == f1 and b > b1 then b1, f1 = b, f end
			end
		end
		return b1, f1
	end
	-- Nothing you'd ever put on: something else of yours that you can wear today is at least as good, plain and fully upgraded.
	local function outdone(kind, key, it)
		local b, f = mine(it, kind)
		local level = E.stat("Level")
		for k, o in pairs(bag and bag[kind] or {}) do
			if k ~= key and (tonumber(o.levelReq) or 0) <= level then
				local ob, of = mine(o, kind)
				if ob >= b and of >= f and (ob > b or of > f or o.equipped == true or it.equipped ~= true and tostring(k) < tostring(key)) then return o end
			end
		end
		return nil
	end
	-- your skills by name, with how many copies; with `all` also the ones your level doesn't allow yet
	E.ownSkills = function(all)
		local level, by, out = E.stat("Level"), {}, {}
		for _, it in pairs(bag and bag.abilities or {}) do
			if it.name and (all or (tonumber(it.levelReq) or 0) <= level) then
				local o = by[it.name]
				if not o then o = { name = it.name, n = 0 } by[it.name] = o out[#out + 1] = o end
				o.n += 1
			end
		end
		table.sort(out, function(a, b) return a.name < b.name end)
		return out
	end
	E.rateAlone = function(i) return i.kind == "spell" and E.castDamage(i) / math.max(i.cd, E.busyFor(i)) or 0 end
	E.mendAlone = function(i) return i.kind == "heal" and E.mendOf({ { name = i.name } }) or 0 end
	E.mendValue = function() return bag and E.mendOf(E.ownSkills()) or 0 end
	-- Skills worth keeping: what you'd use alone and in a group, as healer or not, the best of every other kind, the next best
	-- attacks, and what a higher level opens if it's better.
	local keep, keepAt, keepFor = nil, -100, nil
	local function keepSkills()
		if keep and keepFor == bag and os.clock() - keepAt < 30 then return keep end
		local want, own = {}, E.ownSkills()
		local function need(name, n) if name then want[name] = math.max(want[name] or 0, n or 1) end end
		for _, team in ipairs({ { group = false }, { group = true, healer = true }, { group = true, healer = false, heals = true } }) do
			local l = E.bestLoadout(own, team)
			local c = {}
			for _, s in ipairs({ "q", "e", "q2", "e2" }) do if l[s] then c[l[s]] = (c[l[s]] or 0) + 1 end end
			for n, k in pairs(c) do need(n, k) end
		end
		-- what a higher level opens: kept if it beats the weakest attack (or heal) that's in use now
		local weakest, mend = nil, nil
		for name in pairs(want) do
			local i = E.skill(name)
			if i.kind == "spell" and i.side == E.side() and (not weakest or E.rateAlone(i) < weakest) then weakest = E.rateAlone(i) end
			if i.kind == "heal" and (not mend or E.mendAlone(i) < mend) then mend = E.mendAlone(i) end
		end
		local level = E.stat("Level")
		for _, it in pairs(bag and bag.abilities or {}) do
			if it.name and not want[it.name] then
				local i = E.skill(it.name)
				local later = (tonumber(it.levelReq) or 0) > level
				if i.side == nil and i.kind == "spell" then need(it.name)                       -- nobody here knows yet who it's for
				elseif later and i.kind == "spell" and i.side == E.side() and E.rateAlone(i) > (weakest or 0) then need(it.name)
				elseif later and i.kind == "heal" and E.mendAlone(i) > (mend or 0) then need(it.name) end
			end
		end
		for _, it in pairs(bag and bag.abilities or {}) do if legendary(it) then need(it.name) end end
		keep, keepAt, keepFor = want, os.clock(), bag
		return want
	end
	local function inUse(it) if type(it.equipped) ~= "table" then return true end for _, v in pairs(it.equipped) do if v ~= false then return true end end return false end
	-- something you can do without, whoever else might like it
	E.spare = function(kind, key, it)
		if kind ~= "abilities" then
			if it.equipped ~= false then return false end
			local whose = E.promised and E.promised(kind, key, it)
			if whose then return whose.id ~= nil end
			if legendary(it) then
				-- the copy that's kept: the one you wear, otherwise the best of them
				local _, f = mine(it, kind)
				for k, o in pairs(bag and bag[kind] or {}) do
					if k ~= key and o.name == it.name then
						if o.equipped == true then return true end
						local _, of = mine(o, kind)
						if of > f or of == f and tostring(k) < tostring(key) then return true end
					end
				end
				return false
			end
			return outdone(kind, key, it) ~= nil
		end
		if inUse(it) then return false end
		local n = keepSkills()[it.name] or 0
		if n == 0 then return true end
		-- copies: the ones in use count first, then by their number
		local before = 0
		for k, o in pairs(bag.abilities or {}) do if k ~= key and o.name == it.name and (inUse(o) or tostring(k) < tostring(key)) then before += 1 end end
		return before >= n
	end
	-- for the report: how much better a piece is than what you wear, or nil; and whether Auto Sell would take it
	E.betterBy = function(kind, it)
		local mage = E.bySpell()
		local on = worn(bag and bag[kind])
		if kind == "abilities" then return nil end
		local a, b = score(it, mage, kind), on and score(on, mage, kind) or 0
		return a > b * 1.001 and (b > 0 and ("%d%%"):format(math.floor((a / b - 1) * 100 + 0.5)) or "much") or nil
	end
	-- below the rarity you allow by what it's worth next to what you have; legendaries by the one-of-each rule; never what one
	-- of your other accounts has asked for or could use
	local function sellable(kind, it)
		if kind == "abilities" and not GS.sellSkills then return false end
		return legendary(it) or rank(it) <= (RANK[GS.sellBelow] or 1)
	end
	local function sells(kind, key, it)
		if not sellable(kind, it) then return false end
		return not (E.promised and E.promised(kind, key, it)) and E.spare(kind, key, it) and E.wantedBy(kind, it) == nil
			and not (E.askedFor and E.askedFor(it.UniqueItemID))
	end
	E.willSell = function(kind, it)
		if not GS.sellAuto then return false end
		for key, o in pairs(bag and bag[kind] or {}) do if o == it or o.UniqueItemID ~= nil and o.UniqueItemID == it.UniqueItemID then return sells(kind, key, o) end end
		return false
	end
	local function better(kind, mage, level)
		local on = worn(bag and bag[kind])
		local best, key, top = nil, nil, on and score(on, mage, kind) or 0
		for k, it in pairs(bag and bag[kind] or {}) do
			if it.equipped ~= true and (tonumber(it.levelReq) or 0) <= level and id(k) then
				local s = score(it, mage, kind)
				-- (what does more for somebody else isn't put on, so nothing is upgraded into it either)
				if s > top * 1.001 and not (E.promised and E.promised(kind, k, it)) then best, key, top = it, k, s end
			end
		end
		return best, key
	end
	-- does something better wait that could only be put on in the lobby?
	E.gearWaiting = function()
		if not GS.autoEquip or not E.bag() then return false end
		for _, k in ipairs(KINDS) do if better(k[1], E.bySpell(), E.stat("Level")) then return true end end
		return false
	end
	-- put on whatever is better than what you wear, piece by piece, wherever the game lets you
	local refused = 0
	E.equipBetter = function()
		if not E.bag(true) then return false end
		local did, left = {}, {}
		for _, k in ipairs(KINDS) do
			local it, key = better(k[1], E.bySpell(), E.stat("Level"))
			if it then
				E.ask("equipItem", k[2], id(key))
				task.wait(0.4)
				E.bag(true)
				local now = bag[k[1]][key]
				if now and now.equipped == true then did[#did + 1] = it.name else left[#left + 1] = it.name end
			end
		end
		if #left > 0 then refused += 1 elseif #did > 0 then refused = 0 end
		if #did > 0 then
			GF.gearText = "put on " .. table.concat(did, ", ")
			notify("Better Gear", GF.gearText)
			elog(GF.gearText)
		elseif #left > 0 then GF.gearText = "the game won't let you put on " .. table.concat(left, ", ") .. " here"
		else GF.gearText = "already wearing your best" end
		return #left == 0
	end
	E.job(15, function()
		if not GS.autoEquip or (refused >= 2 and not E.inLobby()) or E.value("busyTrading", false) then return end
		if E.gearWaiting() then E.equipBetter() end
	end)
	-- what's in each slot of both skill sets, by name
	E.slots = function()
		local b = E.bag()
		if not b then return nil end
		local s = {}
		for _, a in pairs(b.abilities or {}) do
			if type(a) == "table" and type(a.equipped) == "table" then for slot, v in pairs(a.equipped) do if v == true then s[slot] = a.name end end end
		end
		return s
	end
	-- Puts in what goes together best (see "which skills go together"), for the way you're playing right now: alone or in a group,
	-- and there by what the others bring. What's in stays unless the new choice is clearly better.
	GS.autoAbil = true
	GF.abilText = "-"
	local pickedFor
	local function teamKey(t)
		local own = {}
		for k, o in ipairs(E.ownSkills()) do own[k] = o.name .. o.n end
		return table.concat({ E.class(), E.side(), E.stat("Level"), tostring(t.group), tostring(t.healer), tostring(t.heals), tostring(t.taunts), table.concat(own, ",") }, "|")
	end
	E.pickSkills = function()
		local b = E.bag(true)
		if not b then return end
		local level, did = E.stat("Level"), {}
		local team = E.team()
		local want = E.bestLoadout(E.ownSkills(), team)
		pickedFor = teamKey(team)
		local function inSlot(slot) for k, it in pairs(b.abilities or {}) do if type(it.equipped) == "table" and it.equipped[slot] == true then return it, k end end return nil end
		local function nameIn(slot) local it = inSlot(slot) return it and it.name or nil end
		-- the fighting pair: the same two the other way round is the same thing, and a hair more isn't worth a change
		local q, e = nameIn("q"), nameIn("e")
		if q and e and (q == want.e and e == want.q) then want.q, want.e, want.q2, want.e2 = want.e, want.q, want.e2, want.q2
		elseif q and e and not E.isGuardian() then
			local a, c = E.skill(q), E.skill(e)
			-- (a little more when the new pair counts on a number of hits that's only been counted, not seen)
			local sure = not (want.q and E.unproven(E.skill(want.q)) or want.e and E.unproven(E.skill(want.e)))
			if (a.kind == "spell" or c.kind == "spell") and E.pairValue(a, c, team.group, want.h) * (sure and 1.05 or 1.2) >= (want.value or 0) then
				want = E.bestLoadout(E.ownSkills(), team, { q, e })
				want.q, want.e = q, e
				if want.q2 and nameIn("e2") == want.q2 and nameIn("q2") == want.e2 then want.q2, want.e2 = want.e2, want.q2 end
			end
		end
		for _ = 1, 2 do
			for _, slot in ipairs({ "q", "e", "q2", "e2" }) do
				local name = want[slot]
				if name and nameIn(slot) ~= name then
					-- a copy that isn't in any slot, else one that isn't where it's wanted
					local key, loose
					for k, it in pairs(b.abilities or {}) do
						if it.name == name and (tonumber(it.levelReq) or 0) <= level and id(k) and type(it.equipped) == "table" then
							local at
							for s, v in pairs(it.equipped) do if v == true then at = s end end
							if not at then key, loose = k, true elseif not loose and want[at] ~= name then key = k end
						end
					end
					if key then
						local old = nameIn(slot)
						-- the game won't change a slot while it's on cooldown
						local from = os.clock()
						while not E.inLobby() and os.clock() - from < 14 do
							local left = 0
							for _, a in ipairs(E.abilities()) do if a.slot == string.sub(slot, 1, 1) then left = a.left end end
							if left <= 0 then break end
							task.wait(0.2)
						end
						for _ = 1, 3 do
							E.ask("equipItem", "ability", id(key), slot)
							task.wait(0.4)
							b = E.bag(true) or b
							if nameIn(slot) == name then break end
							task.wait(0.6)
						end
						if nameIn(slot) == name then did[#did + 1] = name .. " in " .. string.upper(slot) .. (old and " instead of " .. old or "") end
					end
				end
			end
		end
		GF.loadoutText = (team.group and "In this group:\n" or "Alone:\n") .. table.concat(want.why, "\n")
		GF.abilText = #did > 0 and table.concat(did, ", ") or "nothing better to put in"
		if #did > 0 then elog("skills: " .. GF.abilText) end
	end
	GF.loadoutText = "worked out in the lobby"
	-- others joined or left, a new skill, a new level: worked out again, between fights
	E.job(12, function()
		if not (GS.autoEquip and GS.autoAbil) or not bag or not pickedFor or E.value("busyTrading", false) then return end
		if teamKey(E.team()) == pickedFor then return end
		local _, _, hrp = E.me()
		if not E.inLobby() then for _, f in ipairs(E.foes(0.5)) do if hrp and (f.pos - hrp.Position).Magnitude < 90 then return end end end
		E.pickSkills()
	end)
	GF.wornLine = function(i)
		return function()
			if not bag then return "reading" end
			local it = worn(bag[KINDS[i][1]])
			if not it then return "nothing" end
			return ("%s (%s), %s spell, %s physical, %d/%d upgrades"):format(it.name, it.rarity, E.short(power(it, true)), E.short(power(it, false)),
				it.currentUpgrade or 0, it.maxUpgrades or 0)
		end
	end
	GF.bagLine = function()
		if not bag then return "reading" end
		local n = 0
		for _, k in ipairs({ "weapons", "chests", "helmets", "abilities" }) do for _ in pairs(bag[k] or {}) do n += 1 end end
		return n .. " items"
	end
	E.job(45, function() E.bag(true) end)

	E.equipBest = function()
		local r = E.ask("equipBest")
		if type(r) ~= "table" then GF.gearText = "only in the lobby" return false end
		if r.ok then GF.gearText = (tonumber(r.changed) or 0) > 0 and ("changed " .. r.changed .. " piece(s)") or "already wearing your best"
		else GF.gearText = "not now (" .. tostring(r.reason) .. ")" end
		E.bag(true)
		return r.ok == true
	end

	-- What Auto Sell would sell: what you can do without, up to the rarity you allow, unless one of your other accounts could use it
	E.junk = function()
		local b = E.bag(true)
		local out, n, gold, kept, names = { weapon = {}, ability = {}, chest = {}, helmet = {} }, 0, 0, 0, {}
		if not b then return out, 0, 0, 0 end
		for _, k in ipairs({ KINDS[1], KINDS[2], KINDS[3], { "abilities", "ability" } }) do
			for key, it in pairs(b[k[1]] or {}) do
				if E.promised and k[1] ~= "abilities" and E.promised(k[1], key, it) then kept += 1
				elseif id(key) and sellable(k[1], it) and E.spare(k[1], key, it) then
					if E.wantedBy(k[1], it) or E.askedFor and E.askedFor(it.UniqueItemID) then kept += 1
					else
						-- the game wants each one as "number:its own id"; plain numbers are ignored without a word
						table.insert(out[k[2]], ("%d:%s"):format(id(key), type(it.UniqueItemID) == "string" and it.UniqueItemID ~= "" and it.UniqueItemID or "none"))
						n += 1
						gold += tonumber(it.sellPrice) or 0
						names[it.name] = (names[it.name] or 0) + 1
					end
				end
			end
		end
		return out, n, gold, kept, names
	end
	GF.lookJunk = function()
		local _, n, gold, kept, names = E.junk()
		local l = {}
		for name, c in pairs(names or {}) do l[#l + 1] = c > 1 and name .. " x" .. c or name end
		table.sort(l)
		GF.junkNames = #l > 0 and table.concat(l, ", ") or "Nothing."
		GF.junkText = (n == 0 and "nothing to sell" or ("%d item(s) for %s gold"):format(n, E.short(gold))) .. (kept > 0 and (", %d kept for your other accounts"):format(kept) or "")
	end
	-- Sells it a couple of dozen at a time and looks after each lot whether it's really gone. If the game takes nothing from where
	-- you stand, it goes over to the seller and tries again there.
	local BOX = { weapon = "weapons", ability = "abilities", chest = "chests", helmet = "helmets" }
	local selling = false
	E.sellJunk = function()
		if selling then return false end
		if not E.inLobby() then GF.sellText = "only in the lobby" return false end
		if E.value("busyTrading", false) then GF.sellText = "not while you're trading" return false end
		selling = true
		local before, sold, refusedOnes, near, why = E.stat("Gold"), 0, {}, false, nil
		local function still(kind, x)
			local n, u = string.match(x, "^(%d+):(.*)$")
			for key, it in pairs(bag and bag[BOX[kind]] or {}) do if id(key) == tonumber(n) and (u == "none" or it.UniqueItemID == u) then return true end end
			return false
		end
		-- one lot: how many of it are gone afterwards
		local function lot(flat)
			local list = { weapon = {}, ability = {}, chest = {}, helmet = {} }
			for _, o in ipairs(flat) do table.insert(list[o[1]], o[2]) end
			if not E.fire("sellItemEvent", list) then return nil end
			local gone = 0
			for _ = 1, 5 do
				task.wait(0.7)
				E.bag(true)
				gone = 0
				for _, o in ipairs(flat) do if not still(o[1], o[2]) then gone += 1 end end
				if gone == #flat then break end
			end
			if gone < #flat then for _, o in ipairs(flat) do if still(o[1], o[2]) then refusedOnes[o[2]] = (refusedOnes[o[2]] or 0) + 1 end end end
			return gone
		end
		local ok, err = pcall(function()
			for _ = 1, 40 do
				if not E.inLobby() or not E.alive() or E.value("busyTrading", false) or E.value("teleporting", false) then why = "interrupted" break end
				local list, n = E.junk()
				local flat = {}
				for kind, l in pairs(list) do for _, x in ipairs(l) do if (refusedOnes[x] or 0) < 2 and #flat < 25 then flat[#flat + 1] = { kind, x } end end end
				if #flat == 0 then break end
				GF.sellText = ("selling, %d to go"):format(n)
				local gone = lot(flat)
				if gone == nil then why = "can't sell here" break end
				sold += gone
				if gone == 0 and sold == 0 and not near then
					near = true
					local lobby = Workspace:FindFirstChild("Lobby")
					local npc = lobby and lobby:FindFirstChild("Seller", true)
					local at = npc and (npc:IsA("BasePart") and npc.Position or npc:IsA("Model") and npc:GetPivot().Position)
					if at and not (E.myRoom and E.myRoom()) then
						GF.sellText = "going to the seller"
						E.refreshRay()
						local t = os.clock()
						while os.clock() - t < 45 and E.alive() and E.inLobby() do if E.walk(at, 7) then break end task.wait(0.05) end
						E.halt()
					end
				end
			end
		end)
		selling = false
		if not ok then elog("selling: " .. tostring(err)) why = "something went wrong, tried again in a while" end
		local _, left = E.junk()
		GF.junkText = left == 0 and "nothing to sell" or (left .. " item(s)")
		if sold > 0 then
			GF.sellText = ("sold %d item(s), +%s gold"):format(sold, E.short(math.max(E.stat("Gold") - before, 0))) .. (left > 0 and (", %d left"):format(left) or "")
			elog(GF.sellText)
			return left == 0
		end
		GF.sellText = why or left == 0 and "nothing to sell" or near and "the game didn't take them, not even next to the seller" or "the game didn't take them"
		return left == 0
	end

	-- Puts your gold into what you wear, in the power your class uses, always where it brings the most for the money. Works in
	-- dungeons as well as in the lobby.
	local upgradingNow = false
	-- How far what you wear is upgraded (0 to 1, all pieces together) and the gold it would take to finish it
	E.upgradeStanding = function()
		local b = E.bagNow()
		if not b then return nil end
		local done, most, need = 0, 0, 0
		for _, k in ipairs(KINDS) do
			local it = worn(b[k[1]])
			if it then
				local from, top = tonumber(it.currentUpgrade) or 0, tonumber(it.maxUpgrades) or 0
				done += math.min(from, top) most += top
				for n = from, top - 1 do need += upgradeCost(n) end
			end
		end
		return most > 0 and done / most or 1, need
	end
	E.upgradeWorn = function()
		if upgradingNow then return false end
		-- ahead of one of your other accounts that's short of gold: the gold goes to them first (see "Share Gold")
		local behind = E.goldFor and E.goldFor()
		if behind then GF.upgradeText = ("saving gold for %s, whose gear is less upgraded"):format(behind.name) return false end
		local b = E.bag(true)
		if not b then return false end
		upgradingNow = true
		local on, have, full, did, tried = {}, E.stat("Gold") - GS.keepGold, true, {}, false
		for _, k in ipairs(KINDS) do
			local it, key = worn(b[k[1]])
			if it and id(key) and (tonumber(it.currentUpgrade) or 0) < (tonumber(it.maxUpgrades) or 0) then full = false; on[#on + 1] = { k = k, it = it, key = key, from = it.currentUpgrade or 0, n = 0, v = tanky(k[1]) and (tonumber(it.health) or 0) or power(it, E.bySpell()) } end
		end
		while true do
			local best, rate
			for _, o in ipairs(on) do
				local c = upgradeCost(o.from + o.n)
				if o.from + o.n < o.it.maxUpgrades and c <= have then
					local each = step(o.v) / c
					if not rate or each > rate then best, rate = o, each end
				end
			end
			if not best then break end
			have -= upgradeCost(best.from + best.n)
			best.n += 1
			best.v += step(best.v)
		end
		local mage = E.bySpell()
		for _, o in ipairs(on) do
			if o.n > 0 then
				tried = true
				E.fire("upgradeItem", o.k[2], id(o.key), tanky(o.k[1]) and "health" or mage and "spell" or "physical", o.n, o.from + o.n == o.it.maxUpgrades and "spendAll" or nil)
				task.wait(1)
				local now = (E.bag(true) or b)[o.k[1]][o.key]
				local got = now and (now.currentUpgrade or 0) - o.from or 0
				if got > 0 then
					if tanky(o.k[1]) then
						did[#did + 1] = ("%s +%d (%s health)"):format(o.it.name, got, E.short(tonumber(now.health) or 0))
						continue
					end
					did[#did + 1] = ("%s +%d (%s %s power)"):format(o.it.name, got, E.short(power(now, mage)), mage and "spell" or "physical")
				end
			end
		end
		upgradingNow = false
		if tried and #did == 0 then noUpgrades = os.clock() elseif #did > 0 then noUpgrades = -1000; elog("upgraded " .. table.concat(did, ", ")) end
		GF.upgradeText = #did > 0 and table.concat(did, ", ") or full and "everything you wear is fully upgraded" or tried and "the game didn't take it here" or "saving up for the next one"
		return full or #did > 0
	end
	-- all the time, not only in the lobby: as soon as there's gold for it
	E.job(12, function()
		if not upgrading() or E.value("busyTrading", false) or E.stat("Gold") <= 0 then return end
		if GS.autoEquip and refused < 2 and E.gearWaiting() then return end        -- something better goes on first
		local b = E.bag()
		for _, k in ipairs(KINDS) do
			local it = worn(b and b[k[1]])
			if it and roomFor(it) > 0 then E.upgradeWorn() return end
		end
		if b and GF.upgradeText == "-" then GF.upgradeText = "nothing to upgrade right now" end
	end)

	local STAT = { ["Spell Power"] = "spellPower", ["Physical Power"] = "physicalPower", Stamina = "stamina" }
	E.spendPoints = function()
		local n = E.value("skillPoints", 0)
		if n <= 0 then GF.skillText = "no points to spend" return end
		local sp, pp = E.value("spellPower", 0), E.value("physicalPower", 0)
		local stat = STAT[GS.skillStat] or E.isGuardian() and "stamina" or (sp > pp and "spellPower" or pp > sp and "physicalPower" or E.bySpell() and "spellPower" or "physicalPower")
		E.fire("spendSkillPoint", stat, n)
		GF.skillText = ("%d point(s) into %s"):format(n, stat == "spellPower" and "spell power" or stat == "physicalPower" and "physical power" or "stamina")
	end
	E.job(5, function() if GS.autoSkill and E.value("skillPoints", 0) > 0 then E.spendPoints() end end)

	-- once per visit to the lobby, before the next dungeon opens
	local did, doing = false, nil
	E.lobbyBusy = function()
		if doing then return doing end
		-- trades go on for as long as they take, also ones that begin after the sorting: no dungeon is opened or joined meanwhile
		local sharing = E.shareBusy and E.shareBusy()
		if sharing then return sharing end
		if not did and (GS.autoEquip or GS.sellAuto or GS.upgradeGear) then return "sorting your gear" end
		return E.rewardBusy and E.rewardBusy() or nil
	end
	-- Selling isn't only once: also when Auto Sell is switched on later, or when something new lies there. What the game refuses
	-- twice is left for ten minutes.
	local sellAt, sellFails, wasOn = -100, 0, false
	local function sellAgain()
		if not GS.sellAuto then wasOn = false return end
		if not wasOn then wasOn, sellAt, sellFails = true, -100, 0 end
		if os.clock() - sellAt < (sellFails >= 2 and 600 or 25) or E.value("busyTrading", false) or E.value("teleporting", false) or E.shareBusy and E.shareBusy() then return end
		sellAt = os.clock()
		local _, n = E.junk()
		if n == 0 then sellFails = 0 return end
		doing = "selling what you don't need"
		local ok, all = pcall(E.sellJunk)
		sellFails = ok and all and 0 or sellFails + 1
		doing = nil
	end
	E.job(2, function()
		if not E.inLobby() or os.clock() - E.startedAt < 6 or doing then return end
		if did then sellAgain() return end
		-- first whatever your accounts have for each other, then the rest
		local sharing = E.shareBusy and E.shareBusy()
		if sharing then return end
		doing = "sorting your gear"
		if GS.autoEquip then pcall(E.equipBetter) if GS.autoAbil then pcall(E.pickSkills) end end
		if GS.upgradeGear then pcall(E.upgradeWorn) end
		doing = nil
		pcall(sellAgain)
		did, doing = true, nil
	end)
end

------------------------------------------------------------------------------------------------ rewards
do
	GS.autoDaily, GS.autoCalendar = false, false
	GF.dailyText, GF.calendarText = "-", "-"
	GF.dailyLine = function()
		local at = LocalPlayer:GetAttribute("DailyRewardReadyAt")
		if type(at) ~= "number" then return E.inLobby() and "unknown" or "shown in the lobby" end
		local left = at - Workspace:GetServerTimeNow()
		return left <= 0 and "ready" or ("in " .. E.clock(left))
	end
	local walking = false
	E.rewardBusy = function() return walking and "collecting your daily reward" or nil end
	-- the reward is a pad in the lobby: walk onto it
	E.getDaily = function()
		if not E.inLobby() then GF.dailyText = "only in the lobby" return false end
		local function ready()
			local at = LocalPlayer:GetAttribute("DailyRewardReadyAt")
			return type(at) ~= "number" or at <= Workspace:GetServerTimeNow()
		end
		if not ready() then GF.dailyText = "not ready yet" return false end
		local lobby = Workspace:FindFirstChild("Lobby")
		local pad = lobby and lobby:FindFirstChild("dailyRewardTouchPart", true)
		if not (pad and pad:IsA("BasePart")) then GF.dailyText = "couldn't find the reward pad" return false end
		walking = true
		E.refreshRay()
		local t, got = os.clock(), false
		GF.dailyText = "walking to it"
		while os.clock() - t < 60 and E.alive() and not got do
			if E.walk(pad.Position, 1.5) then task.wait(1.2) end
			got = not ready()
			task.wait(0.05)
		end
		GF.dailyText = got and "collected" or "didn't get it in time"
		E.halt()
		walking = false
		return got
	end
	local dailyTry = -1000
	E.job(5, function()
		if not GS.autoDaily or not E.inLobby() or os.clock() - dailyTry < 300 then return end
		local at = LocalPlayer:GetAttribute("DailyRewardReadyAt")
		if type(at) == "number" and at <= Workspace:GetServerTimeNow() then dailyTry = os.clock(); E.getDaily() end
	end)

	-- the Christmas calendar: only today's free gift, never a missed day (those cost candy)
	local folder = ReplicatedStorage:FindFirstChild("ChristmasCalendar")
	E.claimToday = function()
		local req = folder and folder:FindFirstChild("Request")
		local ok, cal = pcall(function() return require(folder.Calendar) end)
		if not (req and ok) then GF.calendarText = "only in the lobby, while the event is on" return false end
		local day = cal.eventDay(Workspace:GetServerTimeNow())
		if day < 1 or day > 12 then GF.calendarText = "no gift today" return false end
		local info = E.ask(req, "View", nil)
		if type(info) ~= "table" or type(info.mask) ~= "number" then GF.calendarText = "couldn't read the calendar" return false end
		if cal.has(info.mask, day) then GF.calendarText = ("day %d is already claimed"):format(day) return true end
		local now = E.ask(req, "Claim", day)
		local got = type(now) == "table" and type(now.mask) == "number" and cal.has(now.mask, day)
		GF.calendarText = got and ("claimed day " .. day) or "the game said no"
		return got
	end
	local lastDay = -10000
	E.job(10, function()
		if GS.autoCalendar and E.inLobby() and os.clock() - lastDay > 1800 then lastDay = os.clock(); E.claimToday() end
	end)

	-- what the dungeon you'd play next can drop
	GF.dropsText = "-"
	E.job(20, function()
		local c = E.choice()
		local st = c and E.dungeonStats(c.name)
		local d = st and st.possibleDrops and st.possibleDrops[c.diff]
		if type(d) ~= "table" then return end
		local l = {}
		for _, it in pairs(d) do if type(it) == "table" and it.name then l[#l + 1] = it end end
		table.sort(l, function(a, b) return (tonumber(a.chance) or 0) < (tonumber(b.chance) or 0) end)
		local t = { ("%s, %s"):format(c.name, c.diff) }
		for i = 1, math.min(#l, 14) do
			t[#t + 1] = ("%s%%  %s (%s %s)"):format((string.format("%.2f", (tonumber(l[i].chance) or 0) * 100)), tostring(l[i].name), tostring(l[i].rarity), tostring(l[i].itemType))
		end
		GF.dropsText = table.concat(t, "\n")
	end)
end

------------------------------------------------------------------------------------------------ markers
do
	GS.markers, GS.markNames, GS.markGlow, GS.markRange = false, true, true, 250
	local tags = {}
	local folder = root:add(hidden("Folder"))
	local function drop(m)
		local t = tags[m]
		if not t then return end
		tags[m] = nil
		t.bb:Destroy()
		if t.hl then t.hl:Destroy() end
	end
	local RED = Color3.fromRGB(255, 110, 110)
	local function step()
		local seen = {}
		local _, _, hrp = E.me()
		if GS.markers and hrp and not E.inLobby() then
			local list = table.clone(E.foes(0.25))
			for _, f in ipairs(list) do f.md = (f.pos - hrp.Position).Magnitude end
			table.sort(list, function(a, b) return a.md < b.md end)
			for i, f in ipairs(list) do
				if i > 40 or f.md > GS.markRange then break end
				seen[f.m] = true
				local t = tags[f.m]
				if not t then
					t = { bb = new("BillboardGui", { Name = randomName(), AlwaysOnTop = true, Size = UDim2.fromOffset(170, 30), StudsOffset = Vector3.new(0, 4, 0),
						Adornee = f.part, Parent = folder }) }
					t.label = text({ TextSize = 12, FontFace = F(Enum.FontWeight.SemiBold), Size = UDim2.fromScale(1, 0.6), TextXAlignment = Enum.TextXAlignment.Center,
						TextStrokeTransparency = 0.4, Parent = t.bb })
					local back = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(70, 4),
						BackgroundColor3 = C.track, Parent = t.bb })
					t.fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = f.boss and RED or C.ink, Parent = back })
					corner(back, 99); corner(t.fill, 99)
					tags[f.m] = t
				end
				if GS.markGlow and i <= 25 then
					if not t.hl then
						t.hl = Instance.new("Highlight")
						t.hl.Name, t.hl.FillTransparency = randomName(), 0.8
						t.hl.OutlineColor, t.hl.FillColor = f.boss and RED or C.ink, f.boss and RED or C.ink
						t.hl.Adornee = f.m
						t.hl.Parent = folder
					end
				elseif t.hl then
					t.hl:Destroy()
					t.hl = nil
				end
				t.label.Visible = GS.markNames
				t.label.Text = ("%s  %s  %dm"):format(f.m.Name, E.short(f.hum.Health), math.floor(f.md))
				t.fill.Size = UDim2.fromScale(math.clamp(f.hum.Health / math.max(f.hum.MaxHealth, 1), 0, 1), 1)
			end
		end
		for m in pairs(tags) do if not seen[m] then drop(m) end end
	end
	task.spawn(function()
		while E.alive() do
			pcall(step)
			task.wait(GS.markers and 0.2 or 0.5)
		end
	end)
end

------------------------------------------------------------------------------------------------ autopilot
-- One switch for the whole loop. Left to you: selling and the bonus boss vote.
do
	GS.autopilot, GS.autoSet = false, ""
	local LIST = { "farm", "autoStart", "autoReplay", "autoQueue", "autoReady", "autoEquip", "autoSkill", "autoDaily", "autoCalendar" }
	-- Full Auto: the autopilot, plus which dungeon, difficulty and modifier to play as you level up
	GF.setFullAuto = function(v)
		GS.fullAuto = v
		if v then
			GS.modifier = "Automatic"
			if not GS.autopilot then GF.setAutopilot(true) if TOGGLES.autopilot then TOGGLES.autopilot.set(true) end end
		elseif GS.modifier == "Automatic" then GS.modifier = "None" end
		if GF.markDirty then GF.markDirty() end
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
end
------------------------------------------------------------------------------------------------ sharing between your accounts
-- Every account on this PC writes down what's in its bag, what it wears and what it could use. From that each one works out what
-- another has lying around that would make it stronger, and asks for it; the owner hands it over in the game's own trade window.
-- Three rules keep that safe: only with accounts that leave such a file in this PC's folder and stand in the same lobby, only
-- gifts (nobody puts gold in, the one who gets something puts nothing in), and the receiver only accepts exactly what was agreed.
do
	GS.shareItems = true
	GS.shareGold = true                                      -- evens out how far everyone's gear is upgraded
	GF.shareText = "-"
	local DIR = CACHE .. "/kenan/bags"
	local KINDS = { { "weapons", "weapon" }, { "chests", "chest" }, { "helmets", "helmet" }, { "abilities", "ability" } }
	local ONE = { weapons = "weapon", chests = "chest", helmets = "helmet", abilities = "ability" }
	local made = false
	local ask, give = {}, nil                                -- what this account asks for; what it's handing over right now
	local failed, misses = {}, {}                            -- item -> until when not to try again, and how often it went wrong
	local past = {}                                          -- the last few things that happened, for the window
	local function say(text)
		GF.shareText = text
		past[#past + 1] = os.date("%H:%M:%S  ") .. text
		if #past > 7 then table.remove(past, 1) end
	end
	GF.shareLog = function() return #past == 0 and "nothing yet" or table.concat(past, "\n") end
	-- a hitch is tried again soon; only after three of them it's left alone for ten minutes
	local function missed(u)
		misses[u] = (misses[u] or 0) + 1
		failed[u] = os.clock() + (misses[u] >= 3 and 600 or 12)
		if misses[u] >= 3 then misses[u] = 0 end
	end
	local bags, bagsAt = {}, -10
	-- the bags of the others, also of those who aren't playing right now (a week back)
	local good_ = {}                                         -- the last readable page of each: one that's just being written can't be read
	E.bags = function(now)
		if not now and os.clock() - bagsAt < 1.5 then return bags end
		bagsAt = os.clock()
		bags = {}
		local ok, all = pcall(function() return listfiles(DIR) end)
		for _, f in ipairs(ok and type(all) == "table" and all or {}) do
			local id = tonumber(string.match(tostring(f), "(%d+)%.json$"))
			if id and id ~= LocalPlayer.UserId then
				local good, d = pcall(function() return HttpService:JSONDecode(readfile(f)) end)
				if good and type(d) == "table" and d.v == 1 and d.id == id and type(d.items) == "table" and os.time() - (tonumber(d.t) or 0) < 604800 then good_[id] = d end
				if good_[id] and os.time() - (tonumber(good_[id].t) or 0) < 604800 then bags[#bags + 1] = good_[id] end
			end
		end
		table.sort(bags, function(a, b) return a.id < b.id end)
		return bags
	end
	-- one that's here with you: its note says this very lobby, and the game shows the player
	local function here(id)
		for _, d in ipairs(E.party.linked()) do
			if d.id == id and d.job == game.JobId and d.age <= 8 then
				local p = Players:FindFirstChild(d.name)
				if p and p:IsA("Player") and p.UserId == id then return p end
			end
		end
		return nil
	end
	local function seated(name)
		local g = Workspace:FindFirstChild("games")
		g = g and g:FindFirstChild("inLobby")
		for _, r in ipairs(g and g:GetChildren() or {}) do if r:FindFirstChild(name) then return true end end
		return false
	end
	E.matesHere = function()
		local t = {}
		for _, o in ipairs(E.bags()) do if here(o.id) then t[#t + 1] = o end end
		return t
	end

	-- what an item would be to somebody, by their class: plain, and fully upgraded
	local function worthTo(it, kind, o) return E.measure(it, kind, o.class == "Guardian", o.side == "Mage") end
	-- Whose is it? Upgrades go into one power for good, so a fresh piece belongs to whoever gets the most out of it, fully upgraded:
	-- if that's another of your accounts, this one neither wears nor upgrades nor sells it, but hands it over in the lobby. An epic
	-- or better piece made for the other class is also kept as it is when somebody of that class plays with you from elsewhere; that
	-- one is yours to trade, and after two days it's free again. Once it's worn or upgraded, it's decided.
	local HELD = CACHE .. "/kenan/held_" .. tostring(LocalPlayer.UserId) .. ".json"
	local held
	local function holds()
		if not held then
			held = {}
			pcall(function() if isfile(HELD) then local d = HttpService:JSONDecode(readfile(HELD)) if type(d) == "table" then held = d end end end)
			for u, h in pairs(held) do if type(h) ~= "table" or (tonumber(h.till) or 0) < os.time() then held[u] = nil end end
		end
		return held
	end
	local FINE = { epic = true, legendary = true, ultimate = true }
	E.promised = function(kind, key, it)
		if kind == "abilities" or not GS.shareItems or it.equipped ~= false or (tonumber(it.currentUpgrade) or 0) > 0 or (tonumber(it.maxUpgrades) or 0) <= 0 then return nil end
		local need, most = tonumber(it.levelReq) or 0, nil
		local own = 0
		if need <= E.stat("Level") then
			local _, f = E.measureMine(it, kind)
			own = math.max(f / math.max(E.bestBut(kind, key), 1) - 1, 0)
		end
		for _, o in ipairs(E.bags()) do
			local best = type(o.best) == "table" and type(o.best[kind]) == "table" and tonumber(o.best[kind][2])
			-- (somebody who hasn't played for a day doesn't keep things from you)
			if best and o.wants ~= false and need <= (tonumber(o.level) or 0) + 2 and os.time() - (tonumber(o.t) or 0) < 86400 then
				local _, f = worthTo(it, kind, o)
				local gain = f / math.max(best, 1) - 1
				if gain > own + 0.05 and (not most or gain > most.gain) then most = { id = o.id, name = o.name, gain = gain } end
			end
		end
		if most then return most end
		if not FINE[string.lower(tostring(it.rarity))] or not it.UniqueItemID then return nil end
		local h = holds()[it.UniqueItemID]
		if h then return (tonumber(h.till) or 0) > os.time() and { name = h.name, gain = 0 } or nil end
		local sp, pp = tonumber(it.spellPower) or 0, tonumber(it.physicalDamage or it.physicalPower) or 0
		local side = sp > pp * 1.5 and "Mage" or pp > sp * 1.5 and "Warrior" or nil
		if not side or side == E.side() then return nil end
		for _, m in ipairs(E.party.list or {}) do
			if m.p ~= LocalPlayer and not m.linked and (m.mage and "Mage" or "Warrior") == side then
				held[it.UniqueItemID] = { name = m.name, till = os.time() + 172800 }
				pcall(writefile, HELD, HttpService:JSONEncode(held))
				return { name = m.name, gain = 0 }
			end
		end
		return nil
	end
	GF.promisedLine = function()
		local b, t = E.bagNow(), {}
		if not b then return "reading" end
		for _, k in ipairs(KINDS) do
			if k[1] ~= "abilities" then for key, it in pairs(b and b[k[1]] or {}) do local w = E.promised(k[1], key, it) if w then t[#t + 1] = it.name .. " for " .. w.name end end end
		end
		table.sort(t)
		return #t == 0 and "nothing" or #t <= 3 and table.concat(t, ", ") or table.concat(t, ", ", 1, 3) .. " and " .. (#t - 3) .. " more"
	end
	-- would it help one of your other accounts, playing right now or not? Then it isn't sold.
	-- Gold: one of your accounts whose worn gear is clearly less upgraded than yours and who can't pay for more itself. You
	-- stop upgrading your own and, in the lobby, hand it what it's short.
	E.goldFor = function()
		if not (GS.shareGold and GS.shareItems and GS.upgradeGear) then return nil end
		local mine = E.upgradeStanding()
		if not mine then return nil end
		local best
		for _, o in ipairs(E.bags()) do
			local short = (tonumber(o.need) or 0) - (tonumber(o.gold) or 0)
			if o.wants ~= false and tonumber(o.upg) and o.upg < mine - 0.04 and short > 500 and os.time() - (tonumber(o.t) or 0) < 3 * 3600
				and (failed["gold" .. o.id] or 0) < os.clock() and (not best or o.upg < best.upg) then best = o end
		end
		return best
	end
	-- has one of your other accounts asked this one for it?
	E.askedFor = function(u)
		if not u or not GS.shareItems then return false end
		for _, o in ipairs(E.bags()) do
			if type(o.ask) == "table" then for _, w in ipairs(o.ask) do if w.to == LocalPlayer.UserId and w.u == u then return true end end end
		end
		return false
	end
	E.wantedBy = function(kind, it)
		if not GS.shareItems then return nil end
		local lv = tonumber(it.levelReq) or 0
		for _, o in ipairs(E.bags()) do
			-- a legendary they don't have one of yet, whatever it's worth to them today
			if E.isLegend(it) and type(o.legend) == "table" and not o.legend[it.name] then return o end
			-- (also what they'll only grow into: a weapon five levels up can be their next one)
			-- Only what they'd really put on, now or within two levels: clearly better than the best they have, plain and
			-- fully upgraded. Skills only once they've asked for one (their own Wrath plays it through with what it has).
			if kind ~= "abilities" and lv <= (o.level or 0) + 2 then
				local b, f = worthTo(it, kind, o)
				local best = type(o.best) == "table" and o.best[kind]
				if f > 0 and (type(best) ~= "table" or f > (best[2] or 0) * 1.05 and b >= (best[1] or 0) * 0.9) then return o end
			end
			-- a skill of its class it has none of, while it isn't in this lobby: it couldn't ask yet, so nothing is sold until
			-- it has stood here with you once (accounts not seen for a day don't count)
			if kind == "abilities" and lv <= (o.level or 0) and os.time() - (tonumber(o.t) or 0) < 86400 and not (type(o.skills) == "table" and o.skills[it.name]) then
				local i = E.skill(it.name)
				if (i.side == nil or i.side == o.side) and not here(o.id) then return o end
			end
		end
		return nil
	end

	-- this account's page ---------------------------------------------------------------------------------------------------
	local written
	local function publish()
		local b = E.bag()
		if not b or not writefile then return end
		if not made then
			made = true
			for _, d in ipairs({ CACHE, CACHE .. "/kenan", DIR }) do pcall(function() if not isfolder(d) then makefolder(d) end end) end
		end
		local own = E.ownSkills(true)
		local d = { v = 1, id = LocalPlayer.UserId, name = LocalPlayer.Name, t = os.time(), level = E.stat("Level"), class = E.class(), side = E.side(), items = {}, best = {}, skills = {}, has = {},
			mend = E.mendOf(own), mendBest = 0, third = 0, ask = ask, give = give, wants = GS.shareItems, legend = {} }
		for _, box in pairs(b) do if type(box) == "table" then for _, it in pairs(box) do if type(it) == "table" and it.name and E.isLegend(it) then d.legend[it.name] = true end end end end
		d.upg, d.need = E.upgradeStanding()
		d.gold = math.max(E.stat("Gold") - GS.keepGold, 0)
		for _, k in ipairs(KINDS) do
			if k[1] ~= "abilities" then local x, y = E.bestOwned(k[1]) if x then d.best[k[1]] = { x, y } end end
			for key, it in pairs(b[k[1]] or {}) do
				local n = tonumber(string.match(key, "(%d+)$"))
				if n and it.UniqueItemID and E.spare(k[1], key, it) then
					d.items[#d.items + 1] = { k = k[1], n = n, u = it.UniqueItemID, name = it.name, levelReq = it.levelReq, spellPower = it.spellPower, physicalDamage = it.physicalDamage, physicalPower = it.physicalPower,
						health = it.health, currentUpgrade = it.currentUpgrade, maxUpgrades = it.maxUpgrades, rarity = it.rarity }
				end
			end
		end
		local rates = {}
		for _, o in ipairs(own) do
			local i = E.skill(o.name)
			d.skills[o.name] = o.n
			d.has[i.kind] = true
			if i.kind == "heal" then d.mendBest = math.max(d.mendBest, E.mendAlone(i)) elseif i.kind == "spell" and i.side == d.side then rates[#rates + 1] = E.rateAlone(i) end
		end
		table.sort(rates, function(x, y) return x > y end)
		d.third = rates[3] or 0
		pcall(writefile, DIR .. "/" .. tostring(d.id) .. ".json", HttpService:JSONEncode(d))
		written = d
		return d
	end
	E.publishBag = publish

	-- what others have lying around that would help this account, best first
	local tried, triedFor = {}, nil                           -- what one more skill would bring, worked out once per skill
	local function ownsLegend(name)
		for _, box in pairs(E.bagNow() or {}) do if type(box) == "table" then for _, it in pairs(box) do if type(it) == "table" and it.name == name then return true end end end end
		return false
	end
	local function wishes()
		local out = {}
		local level = E.stat("Level")
		local best = {}
		local own = E.ownSkills()
		local team = E.team()
		local now = E.bestLoadout(own, team)
		local kinds = {}
		for _, o in ipairs(own) do kinds[E.skill(o.name).kind] = true end
		local sig = { E.class(), E.stat("Level"), tostring(team.group), tostring(team.healer) }
		for _, o in ipairs(own) do sig[#sig + 1] = o.name end
		sig = table.concat(sig, "|")
		if sig ~= triedFor then tried, triedFor = {}, sig end
		local fresh = 0
		for _, o in ipairs(E.matesHere()) do
			for _, it in ipairs(o.items) do
				-- a legendary of which this account has none: wanted whatever it's worth today, and also before its level
				local legend = E.isLegend(it) and not ownsLegend(it.name)
				if (legend or (tonumber(it.levelReq) or 0) <= level) and (failed[it.u] or 0) < os.clock() then
					local gain
					if it.k ~= "abilities" then
						local _, mine = E.bestOwned(it.k)
						local _, f = E.measure(it, it.k, E.isGuardian(), E.bySpell())
						gain = mine and f / math.max(mine, 1) - 1 or f > 0 and 9 or nil
						if gain and gain < 0.03 then gain = nil end
					else
						local i = E.skill(it.name)
						if (i.kind == "spell" and i.side == E.side() or i.kind == "buff" and E.boostFits(i)) then
							if tried[it.name] == nil and fresh < 4 then         -- a few at a time, the rest the next second
								fresh += 1
								local with = table.clone(own)
								with[#with + 1] = { name = it.name, n = 1 }
								local l = E.bestLoadout(with, team)
								tried[it.name] = l.value > (now.value or 0) * 1.05 and l.value / math.max(now.value or 0, 1) - 1 or false
							end
							gain = tried[it.name] or nil
						elseif i.kind == "taunt" or i.kind == "shield" then gain = E.isGuardian() and not kinds[i.kind] and 5 or nil
						elseif i.kind == "heal" then gain = not kinds.heal and (E.isMage() or E.isGuardian()) and 1 or nil end
					end
					local slot = it.k == "abilities" and "abilities" .. E.skill(it.name).kind or it.k
					if legend and not gain then gain, slot = 0.5, "legend " .. it.name end
					if gain and (not best[slot] or gain > best[slot].gain) then best[slot] = { to = o.id, u = it.u, k = it.k, n = it.n, name = it.name, gain = math.min(gain, 9) } end
				end
			end
		end
		for _, w in pairs(best) do out[#out + 1] = w end
		table.sort(out, function(a, b) if a.gain ~= b.gain then return a.gain > b.gain end return a.u < b.u end)
		return out
	end

	-- the trade window, as the server keeps it --------------------------------------------------------------------------------
	local function trade()
		local all = Workspace:FindFirstChild("trading")
		for _, t in ipairs(all and all:GetChildren() or {}) do
			local mine, theirs
			for _, v in ipairs(t:GetChildren()) do
				if v:IsA("ObjectValue") then if v.Value == LocalPlayer then mine = v elseif v.Value ~= nil then theirs = v end end
			end
			if mine then return t, mine, theirs end
		end
		return nil
	end
	local function offered(side)
		local t = {}
		for _, v in ipairs(side and side:GetChildren() or {}) do
			local kind = v:FindFirstChild("type")
			-- (the number is only sure to be there on your own side; the kind is what the game itself goes by)
			if kind and v.Name ~= "goldOffer" then
				local name = v:FindFirstChild("name")
				t[#t + 1] = { kind = kind.Value, n = tonumber(v:GetAttribute("uniqueTradeId")), name = name and name.Value or v.Name }
			end
		end
		local gold = side and side:FindFirstChild("goldOffer")
		return t, gold and tonumber(gold.Value) or 0
	end
	local function accepted(t, name) local v = t and t:FindFirstChild(name .. "Accepted") return v ~= nil and v.Value == true end
	local function wait_(sec, test) local at = os.clock() while os.clock() - at < sec and E.alive() do local r = test() if r then return r end task.wait(0.2) end return nil end
	local function stopTrade() if trade() then E.fire("changePlayerToNotBusyTrading") task.wait(0.5) end end
	local function locked() return ReplicatedStorage:GetAttribute("TradingLocked") == true and LocalPlayer:GetAttribute("TradeAllowlisted") ~= true end
	local function free() return E.inLobby() and not E.value("busyTrading", false) and not E.value("teleporting", false) and not trade() end

	local function settled() local t = trade() if not t then return true end local n = 0 for _, v in ipairs(t:GetChildren()) do if v:IsA("BoolValue") and string.sub(v.Name, -8) == "Accepted" and v.Value == true then n += 1 end end return n >= 2 end
	-- Accept and see it through. `right` says whether what lies there is what was agreed. Right at the end the game clears the
	-- table before it closes the window: so once both have accepted nothing is called off any more, and before that only if it
	-- stays wrong for a while. Returns nil when the window closed, or why it was called off.
	local function seeThrough(right, patient)
		local at, wrong, both, told = os.clock(), nil, false, -100
		while E.alive() do
			local t = trade()
			if not t then return nil end
			if settled() then both = true end
			if not both then
				if right() then
					wrong = nil
					if not accepted(t, LocalPlayer.Name) and os.clock() - told > 3 then told = os.clock(); E.fire("playerAcceptTrade") end
				else
					wrong = wrong or os.clock()
					if os.clock() - wrong > (patient or 4) then return "it wasn't what was agreed" end
				end
				if os.clock() - at > (patient and 90 or 45) then return "the other one didn't accept" end
			elseif os.clock() - at > 75 then return "the game didn't finish it" end
			task.wait(0.25)
		end
		return "stopped"
	end
	-- handing over: ask them into a trade, put in what was promised and nothing else, accept, look whether it's gone
	local busyWith
	local function handOver(o, p, items, gold)
		gold = math.floor(gold or 0)
		busyWith = p.Name
		say("giving " .. p.Name .. " " .. (#items > 0 and items[1].name .. (#items > 1 and " and " .. (#items - 1) .. " more" or "") or E.short(gold) .. " gold"))
		give = { to = o.id, t = os.time(), items = {}, gold = gold > 0 and gold or nil }
		publish()
		local function fail(why, soft)
			stopTrade()
			for _, it in ipairs(items) do if soft then failed[it.u] = os.clock() + 8 else missed(it.u) end end
			say("didn't work with " .. p.Name .. ": " .. why)
			elog("trade: " .. GF.shareText)
			give, busyWith = nil, nil
			publish()
			return false
		end
		task.wait(1)                                          -- they have to have read it before the request comes
		local said = E.ask("sendTradeRequest", p)
		if said ~= "sent" then return fail(said == "DND" and "they have trade requests switched off in the game's settings" or said == "busyTrading" and "busy with another trade" or "the game said " .. tostring(said), said ~= "DND") end
		if not wait_(20, function() local t, _, theirs = trade() return theirs and theirs.Value == p and t or nil end) then return fail("they didn't come into the trade") end
		task.wait(0.8)
		-- one after the other, each until it lies there; the game doesn't always take the first try
		local function lies(it) local _, mine = trade() for _, x in ipairs((offered(mine))) do if x.n == it.n and x.kind == ONE[it.k] then return true end end return nil end
		local inside = {}
		for _, it in ipairs(items) do
			for _ = 1, 3 do
				if not trade() then return fail("the trade was closed while the items went in") end
				if not lies(it) then E.fire("addItemToTradeFolder", ONE[it.k], it.n) end
				if wait_(2.5, function() return lies(it) end) then inside[#inside + 1] = it break end
			end
			if inside[#inside] ~= it then missed(it.u); say("the game didn't take " .. it.name .. " into the trade") end
		end
		if #inside == 0 and #items > 0 then return fail("nothing went in") end
		items = inside
		local goldBefore = E.stat("Gold")
		if gold > 0 then
			local function laid() local _, mine = trade() local _, g = offered(mine) return g == gold or nil end
			for _ = 1, 3 do
				if not trade() then return fail("the trade was closed before the gold went in") end
				E.fire("updateGoldInTrade", gold)
				if wait_(2.5, laid) then break end
			end
			if not laid() then return fail("the game didn't take the gold into the trade", true) end
		end
		-- only now the other one is told what to expect: exactly what really lies there
		for i, it in ipairs(items) do give.items[i] = { name = it.name, k = ONE[it.k] } end
		give.t, give.ready = os.time(), true
		publish()
		local why = seeThrough(function()
			local _, mine, theirs = trade()
			if not mine or not theirs or theirs.Value ~= p then return nil end
			local a, g = offered(mine)
			if g ~= gold or #a ~= #items then return nil end
			for _, it in ipairs(items) do if not lies(it) then return nil end end
			return true
		end)
		if why then return fail(why) end
		task.wait(1.2)
		local b = E.bag(true)
		local gone = 0
		for _, it in ipairs(items) do
			local still = false
			for _, x in pairs(b and b[it.k] or {}) do if x.UniqueItemID == it.u then still = true end end
			if not still then gone += 1 misses[it.u] = nil else missed(it.u) end
		end
		local paid = gold > 0 and goldBefore - E.stat("Gold") >= gold * 0.99
		give, busyWith = nil, nil
		publish()
		if #items == 0 then
			say(paid and ("gave %s %s gold for upgrades"):format(p.Name, E.short(gold)) or "the gold didn't go over to " .. p.Name)
			if not paid then failed["gold" .. o.id] = os.clock() + 300 end
			elog("trade: " .. GF.shareText)
			return paid
		end
		say(gone == #items and ("gave %s %d item%s%s"):format(p.Name, gone, gone == 1 and "" or "s", paid and " and " .. E.short(gold) .. " gold" or "") or gone == 0 and "the trade with " .. p.Name .. " closed before it was done" or ("only %d of %d went over"):format(gone, #items))
		elog("trade: " .. GF.shareText)
		return gone > 0
	end
	-- getting something: only from the account whose file says it's giving to you, and only exactly that
	local function receive(p)
		local function page() for _, x in ipairs(E.bags(true)) do if x.id == p.UserId then return here(p.UserId) and type(x.give) == "table" and x.give.to == LocalPlayer.UserId and os.time() - (tonumber(x.give.t) or 0) < 90 and x.give or nil end end return nil end
		if not wait_(4, page) then return false end           -- somebody else's request, or an old one: left alone
		busyWith = p.Name
		say("trading with " .. p.Name)
		local function out(why) stopTrade() say("called off: " .. why) elog("trade: " .. GF.shareText) busyWith = nil return false end
		local before = {}
		for _, box in pairs(E.bag(true) or {}) do if type(box) == "table" then for _, it in pairs(box) do if type(it) == "table" and it.UniqueItemID then before[it.UniqueItemID] = true end end end end
		local goldBefore = E.stat("Gold")
		local said = E.ask("acceptTradeRequest", p)
		pcall(function() local gui = LocalPlayer.PlayerGui:FindFirstChild("tradeRequest") if gui then gui:Destroy() end end)
		if said ~= "beginTrade" and not trade() then return out("the game said " .. tostring(said)) end
		if not wait_(10, function() local _, _, theirs = trade() return theirs and theirs.Value == p or nil end) then return out("the trade didn't open") end
		-- This side puts nothing in, so there's nothing to lose: whatever one of your own accounts lays down is taken, as soon as it
		-- has lain there unchanged for a moment. Accepted again whenever something is added, until the window closes.
		local names, had, since = {}, "", os.clock()
		local why = seeThrough(function()
			local _, mine, theirs = trade()
			if not mine or not theirs or theirs.Value ~= p then return nil end
			local a, gold = offered(mine)
			if #a > 0 or gold ~= 0 then return nil end           -- never anything of yours
			local b, g = offered(theirs)
			if #b == 0 and g <= 0 then return nil end
			-- gold only as much as their page said they'd give
			local said = page()
			if g > 0 and not (said and tonumber(said.gold) == g) then return nil end
			local sig = {}
			for k, x in ipairs(b) do sig[k] = x.kind .. x.name end
			table.sort(sig)
			sig = table.concat(sig, "|") .. "|" .. g
			if sig ~= had then had, since, names = sig, os.clock(), b end
			return os.clock() - since > 1 or nil
		end, 45)
		if why then return out(why) end
		task.wait(1.2)
		local new = 0
		for _, box in pairs(E.bag(true) or {}) do if type(box) == "table" then for _, it in pairs(box) do if type(it) == "table" and it.UniqueItemID and not before[it.UniqueItemID] then new += 1 end end end end
		local gotGold = math.max(E.stat("Gold") - goldBefore, 0)
		say(new > 0 and ("got %s%s from %s"):format(names[1] and names[1].name or "something", #names > 1 and " and " .. (#names - 1) .. " more" or "", p.Name)
			or gotGold > 0 and ("got %s gold from %s for upgrades"):format(E.short(gotGold), p.Name) or "the trade with " .. p.Name .. " closed before it was done")
		elog("trade: " .. GF.shareText)
		busyWith = nil
		if gotGold > 0 then pcall(E.upgradeWorn) publish() end
		if new == 0 then return gotGold > 0 end
		ask = {}
		pcall(E.equipBetter)
		if GS.autoAbil then pcall(E.pickSkills) end
		publish()
		return true
	end
	E.tradeParts = { trade = trade, offered = offered, receive = receive, handOver = handOver, wishes = wishes, here = here }

	local knocked
	local ev = E.remote("cloneTradeRequestGui")
	if ev and ev:IsA("RemoteEvent") then root:add(ev.OnClientEvent:Connect(function(p) if typeof(p) == "Instance" and p:IsA("Player") then knocked = { p = p, at = os.clock() } end end)) end

	-- Anything still to be settled before the next dungeon opens? A minute and a half at most, then life goes on.
	local quietSince, beganAt = nil, nil
	local done = false
	E.shareBusy = function()
		if not E.inLobby() then return nil end
		if busyWith then return "trading with " .. busyWith end
		if not GS.shareItems or locked() or done then return nil end
		local mates = E.matesHere()
		if #mates == 0 then
			-- they may still be on their way out of the dungeon
			if os.clock() - E.startedAt < 12 and #E.bags() > 0 then for _, d in ipairs(E.party.linked()) do if d.age > 4 and d.age < 40 then return "waiting for the others, to share items" end end end
			return nil
		end
		beganAt = beganAt or os.clock()
		if os.clock() - beganAt > 90 then done = true return nil end
		if seated(LocalPlayer.Name) then return nil end
		for _, o in ipairs(mates) do if not seated(o.name) and type(o.ask) == "table" then for _, w in ipairs(o.ask) do if w.to == LocalPlayer.UserId and (failed[w.u] or 0) < os.clock() then return "sharing items" end end end end
		for _, w in ipairs(ask) do for _, o in ipairs(mates) do if o.id == w.to and not seated(o.name) then return "asked " .. o.name .. " for " .. w.name end end end
		for _, o in ipairs(mates) do if type(o.give) == "table" and o.give.to == LocalPlayer.UserId and not seated(o.name) then return "getting something from " .. o.name end end
		local o = E.goldFor()
		if o and here(o.id) and not seated(o.name) and E.stat("Gold") - GS.keepGold >= 1000 then return "handing " .. o.name .. " gold for upgrades" end
		if os.clock() - beganAt < 9 then return "seeing what the others have" end
		return nil
	end
	local function step()
		if not E.inLobby() or not GS.shareItems then
			if not written or os.time() - written.t > 45 then publish() end
			return
		end
		if busyWith then return end
		if locked() then GF.shareText = "the game has trading switched off" return end
		-- somebody at the door?
		if knocked then
			local k = knocked
			knocked = nil
			if os.clock() - k.at < 15 and not trade() and not seated(LocalPlayer.Name) then receive(k.p) return end
		end
		local mates = E.matesHere()
		local want = #mates > 0 and not done and wishes() or {}
		local sig = {}
		for i, w in ipairs(want) do sig[i] = w.u end
		local old = {}
		for i, w in ipairs(ask) do old[i] = w.u end
		if table.concat(sig) ~= table.concat(old) or not written or os.time() - written.t > 20 then ask = want publish() end
		if #mates == 0 then if GF.shareText == "-" then GF.shareText = "none of your other accounts is here" end return end
		-- once the time for it is over or somebody sits in a waiting room, nothing new is begun
		if not free() or done or seated(LocalPlayer.Name) then return end
		-- who asks for something of mine: each item goes to whom it helps most
		local asked = false
		for _, o in ipairs(mates) do for _, w in ipairs(type(o.ask) == "table" and o.ask or {}) do if w.to == LocalPlayer.UserId then asked = true end end end
		local b = E.bag(asked)
		local has = {}
		for _, k in ipairs(KINDS) do for key, it in pairs(b and b[k[1]] or {}) do if it.UniqueItemID and E.spare(k[1], key, it) then has[it.UniqueItemID] = { k = k[1], n = tonumber(string.match(key, "(%d+)$")), u = it.UniqueItemID, name = it.name } end end end
		local to = {}
		for _, o in ipairs(mates) do
			for _, w in ipairs(type(o.ask) == "table" and o.ask or {}) do
				if w.to == LocalPlayer.UserId and has[w.u] and (failed[w.u] or 0) < os.clock() then
					local c = to[w.u]
					if not c or (w.gain or 0) > c.gain then to[w.u] = { o = o, gain = tonumber(w.gain) or 0 } end
				end
			end
		end
		local who, sum = nil, {}
		for _, c in pairs(to) do sum[c.o.id] = (sum[c.o.id] or 0) + c.gain if not who or sum[c.o.id] > sum[who.id] or sum[c.o.id] == sum[who.id] and c.o.id < who.id then who = c.o end end
		if not who then
			-- no items wanted: gold for whoever's gear is least upgraded, as much as they're short
			local o = E.goldFor()
			local p = o and here(o.id)
			local spare = math.floor(math.max(E.stat("Gold") - GS.keepGold, 0))
			if p and not seated(p.Name) and type(o.give) ~= "table" and spare >= 1000 then
				return handOver(o, p, {}, math.min(spare, (tonumber(o.need) or 0) - (tonumber(o.gold) or 0)))
			end
			if GF.shareText == "-" and beganAt and os.clock() - beganAt > 9 then GF.shareText = "nobody needs anything of the others'" end
			return
		end
		if type(who.give) == "table" then return end              -- they're busy handing something over themselves
		-- both want something of each other: the one with the lower number goes first, so they don't knock at the same moment
		if who.id < LocalPlayer.UserId and beganAt and os.clock() - beganAt < 45 then for _, w in ipairs(ask) do if w.to == who.id and (failed[w.u] or 0) < os.clock() then return end end end
		local items = {}
		for u, c in pairs(to) do if c.o.id == who.id and #items < 8 then items[#items + 1] = has[u] end end
		table.sort(items, function(a, b_) return a.u < b_.u end)
		local p = here(who.id)
		if p and not seated(p.Name) then handOver(who, p, items) end
	end
	E.shareStep = step
	task.spawn(function()
		local why
		task.wait(4)
		while E.alive() do
			local ok, err = pcall(step)
			if not ok then busyWith, give = nil, nil if err ~= why then why = err; elog("sharing failed: " .. tostring(err)) end end
			task.wait(E.inLobby() and 1 or 10)
		end
	end)
	GF.shareLine = function() return GS.shareItems and GF.shareText or "off" end
	GF.goldLine = function()
		local mine = E.upgradeStanding()
		if not mine then return "-" end
		local o = E.goldFor()
		local t = ("yours %d%%"):format(math.floor(mine * 100))
		for _, x in ipairs(E.bags()) do if tonumber(x.upg) then t ..= (", %s %d%%"):format(tostring(x.name), math.floor(x.upg * 100)) end end
		return o and (t .. "; your gold goes to " .. o.name) or t
	end
	GF.bagsLine = function()
		local t = {}
		for _, o in ipairs(E.bags()) do t[#t + 1] = ("%s (%s %d%s)"):format(o.name, o.class, o.level or 0, here(o.id) and ", here" or "") end
		return #t == 0 and "no other account yet" or table.concat(t, ", ")
	end
end


------------------------------------------------------------------------------------------------ what you see
-- The way it's walking, as neon purple parts on the floor; enemy attacks, as boxes over exactly the shape that hits.
do
	GS.showPath, GS.showHits, GS.hitNames = true, true, false
	local folder                                            -- the parts need the world to be drawn; nobody else sees them
	local PURPLE = Color3.fromRGB(176, 38, 255)
	local pool, dots = {}, {}
	local function part(list, i, ball)
		local p = list[i]
		if p and p.Parent == folder and folder:IsDescendantOf(Workspace) then return p end
		if p then p:Destroy() end
		if not (folder and folder:IsDescendantOf(Workspace)) then
			folder = Instance.new("Folder")
			folder.Name = randomName()
			folder.Parent = Workspace.CurrentCamera or Workspace
		end
		p = Instance.new("Part")
		p.Name = randomName()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = Enum.Material.Neon, PURPLE
		if ball then p.Shape = Enum.PartType.Ball; p.Size = Vector3.new(0.9, 0.9, 0.9) end
		p.Parent = folder
		list[i] = p
		return p
	end
	root:add(function() if folder then folder:Destroy() end end)
	local function away(list, from) for i = from, #list do if list[i] then list[i].Transparency = 1 end end end
	local ground = Vector3.new(0, -2.6, 0)
	E.drawPath = function()
		local _, _, hrp = E.me()
		local way = GS.showPath and hrp and E.way() or {}
		if #way == 0 then away(pool, 1) away(dots, 1) return 0 end
		local from = hrp.Position + ground
		local n = 0
		for i, w in ipairs(way) do
			if i > 40 then break end
			-- a path's points lie on the floor, other places are at body height
			local to = Vector3.new(w.X, math.abs(w.Y - hrp.Position.Y) < 1.5 and w.Y - 2.6 or w.Y + 0.4, w.Z)
			local d = to - from
			if d.Magnitude > 0.3 then
				n += 1
				local p = part(pool, n)
				p.Size = Vector3.new(0.35, 0.2, d.Magnitude)
				p.CFrame = CFrame.lookAt(from + d / 2, to)
				p.Transparency = 0.15
				local b = part(dots, n, true)
				b.CFrame = CFrame.new(to)
				b.Transparency = 0
			end
			from = to
		end
		away(pool, n + 1) away(dots, n + 1)
		return n
	end

	local shapes = root:add(hidden("Folder"))                -- these can live in CoreGui
	local drawn = {}                                         -- attack part, or the enemy that swings -> what's drawn for it
	local RED, AMBER = Color3.fromRGB(255, 48, 64), Color3.fromRGB(255, 160, 40)
	local quarter = CFrame.Angles(0, math.pi / 2, 0)
	local function draw(a)
		local class = a.swing and "CylinderHandleAdornment" or a.k.round == "X" and "CylinderHandleAdornment" or a.k.round == "all" and "SphereHandleAdornment" or "BoxHandleAdornment"
		local o = Instance.new(class)
		o.Name, o.AlwaysOnTop, o.ZIndex, o.Transparency = randomName(), true, 2, 0.6
		o.Adornee = a.p or Workspace.Terrain
		if a.k.round == "X" then o.CFrame = quarter end
		o.Parent = shapes
		return o
	end
	E.drawHits = function()
		local seen, n = {}, 0
		local _, _, hrp = E.me()
		if GS.showHits and hrp and not E.inLobby() then
			for _, a in ipairs(E.attacks()) do
				local key = a.p or a.swing
				if key and (a.c - hrp.Position).Magnitude < 260 and n < 80 then
					n += 1
					seen[key] = true
					local o = drawn[key]
					if not o then o = draw(a) drawn[key] = o end
					if a.swing then
						o.Radius, o.Height = a.r, 0.4
						o.CFrame = CFrame.new(a.c + ground) * CFrame.Angles(math.pi / 2, 0, 0)
					elseif a.k.round == "X" then o.Radius, o.Height = math.max(a.p.Size.Y, a.p.Size.Z) / 2, math.max(a.p.Size.X, 0.4)
					elseif a.k.round == "all" then o.Radius = a.p.Size.X / 2
					else o.Size = a.p.Size + Vector3.new(0.1, 0.1, 0.1) end
					-- red: it hits now, or you're in it; amber: only announced
					o.Color3 = (a.k.exact or E.hot(hrp.Position)) and RED or AMBER
				end
			end
		end
		for key, o in pairs(drawn) do if not seen[key] then o:Destroy() drawn[key] = nil end end
		return n
	end
	task.spawn(function()
		local said
		while E.alive() do
			local ok, err = pcall(function() E.drawPath() E.drawHits() end)
			if not ok and err ~= said then said = err; elog("drawing failed: " .. tostring(err)) end
			task.wait((GS.showPath or GS.showHits) and GS.farm and 0.05 or 0.25)
		end
	end)
end


------------------------------------------------------------------------------------------------ pictures
-- The reports are pictures drawn right here: a canvas, the game's item icons (PNG files from Roblox), letters, and a PNG at
-- the end. Everything gives the game its turn every few milliseconds, so nothing stutters while one is made.
do
	local D = {}
	E.draw = D
	local band, bor, bxor, shl, shr = bit32.band, bit32.bor, bit32.bxor, bit32.lshift, bit32.rshift
	local r8, w8 = buffer.readu8, buffer.writeu8
	local turn = 0
	local function breathe() if os.clock() - turn > 0.004 then task.wait() turn = os.clock() end end
	D.breathe = breathe

	-- unpacking (deflate) -------------------------------------------------------------------------------------------------
	local LEN, LENX, DIST, DISTX = {}, {}, {}, {}
	do
		local base = 3
		for i = 0, 28 do
			local x = i < 8 and 0 or (i - 4) // 4
			if i == 28 then base, x = 258, 0 end
			LEN[i], LENX[i] = base, x
			base += 2 ^ x
		end
		base = 1
		for i = 0, 29 do local x = i < 4 and 0 or (i - 2) // 2 DIST[i], DISTX[i] = base, x base += 2 ^ x end
	end
	local function tree(lens, n)
		local count, nextc, t = {}, {}, {}
		for i = 0, 15 do count[i] = 0 end
		for i = 0, n - 1 do count[lens[i] or 0] += 1 end
		count[0] = 0
		local code = 0
		for b = 1, 15 do code = (code + count[b - 1]) * 2 nextc[b] = code end
		for i = 0, n - 1 do
			local l = lens[i] or 0
			if l > 0 then t[bor(shl(1, l), nextc[l])] = i nextc[l] += 1 end       -- a leading one keeps lengths apart
		end
		return t
	end
	local fixedL, fixedD
	D.inflate = function(src, at, size)                      -- buffer, where the packed bytes begin, how big it gets
		local out, n = buffer.create(size), 0
		local bits, have, p = 0, 0, at
		local function take(k)
			while have < k do bits = bor(bits, shl(r8(src, p), have)) p += 1 have += 8 end
			local v = band(bits, shl(1, k) - 1)
			bits = shr(bits, k) have -= k
			return v
		end
		local function sym(t)
			local c = 1
			for _ = 1, 15 do
				if have == 0 then bits = r8(src, p) p += 1 have = 8 end
				c = c * 2 + band(bits, 1)
				bits = shr(bits, 1) have -= 1
				local s = t[c]
				if s then return s end
			end
			error("bad picture data")
		end
		repeat
			local last, kind = take(1), take(2)
			if kind == 0 then
				bits, have = 0, 0
				local l = buffer.readu16(src, p) p += 4
				buffer.copy(out, n, src, p, l)
				n += l p += l
			else
				local L, Dt
				if kind == 1 then
					if not fixedL then
						local a, b = {}, {}
						for i = 0, 287 do a[i] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8 end
						for i = 0, 29 do b[i] = 5 end
						fixedL, fixedD = tree(a, 288), tree(b, 30)
					end
					L, Dt = fixedL, fixedD
				else
					local nl, nd, nc = take(5) + 257, take(5) + 1, take(4) + 4
					local c = {}
					for i, o in ipairs({ 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }) do c[o] = i <= nc and take(3) or 0 end
					local ct, all, i = tree(c, 19), {}, 0
					while i < nl + nd do
						local s = sym(ct)
						if s < 16 then all[i] = s i += 1
						else
							local v, k = 0, 0
							if s == 16 then v, k = all[i - 1], 3 + take(2) elseif s == 17 then k = 3 + take(3) else k = 11 + take(7) end
							for _ = 1, k do all[i] = v i += 1 end
						end
					end
					local dl = {}
					for j = 0, nd - 1 do dl[j] = all[nl + j] end
					L, Dt = tree(all, nl), tree(dl, nd)
				end
				while true do
					local s = sym(L)
					if s < 256 then w8(out, n, s) n += 1
					elseif s == 256 then break
					else
						local l = LEN[s - 257] + (LENX[s - 257] > 0 and take(LENX[s - 257]) or 0)
						local d = sym(Dt)
						d = DIST[d] + (DISTX[d] > 0 and take(DISTX[d]) or 0)
						if d >= l then buffer.copy(out, n, out, n - d, l) n += l
						else for _ = 1, l do w8(out, n, r8(out, n - d)) n += 1 end end
						if n % 512 < 8 then breathe() end
					end
				end
			end
		until last == 1
		return out, n
	end

	-- a PNG file -> { w, h, px = buffer of red, green, blue, opacity }
	local function u32(b, p) return r8(b, p) * 16777216 + r8(b, p + 1) * 65536 + r8(b, p + 2) * 256 + r8(b, p + 3) end
	D.chunks = function(b)
		local out, p = {}, 8
		while p + 8 <= buffer.len(b) do
			local n = u32(b, p)
			out[#out + 1] = { kind = buffer.readstring(b, p + 4, 4), at = p + 8, n = n }
			p += n + 12
		end
		return out
	end
	D.decode = function(file)
		if string.sub(file, 2, 4) ~= "PNG" then error("not a PNG") end
		local b = buffer.fromstring(file)
		local w, h, depth, color, lace, pal, trans
		local parts, total = {}, 0
		for _, c in ipairs(D.chunks(b)) do
			if c.kind == "IHDR" then w, h, depth, color, lace = u32(b, c.at), u32(b, c.at + 4), r8(b, c.at + 8), r8(b, c.at + 9), r8(b, c.at + 12)
			elseif c.kind == "PLTE" then pal = c.at
			elseif c.kind == "tRNS" then trans = c
			elseif c.kind == "IDAT" then parts[#parts + 1] = c total += c.n end
		end
		if depth ~= 8 or lace ~= 0 then error("a kind of PNG this can't read") end
		local z, at = buffer.create(total), 0
		for _, c in ipairs(parts) do buffer.copy(z, at, b, c.at, c.n) at += c.n end
		local ch = ({ [0] = 1, [2] = 3, [3] = 1, [4] = 2, [6] = 4 })[color]
		local line = w * ch
		local raw = D.inflate(z, 2, (line + 1) * h)
		for y = 0, h - 1 do
			local f, o, up = r8(raw, y * (line + 1)), y * (line + 1) + 1, (y - 1) * (line + 1) + 1
			if f > 0 then
				for x = 0, line - 1 do
					local a = x >= ch and r8(raw, o + x - ch) or 0
					local u = y > 0 and r8(raw, up + x) or 0
					local add
					if f == 1 then add = a elseif f == 2 then add = u elseif f == 3 then add = (a + u) // 2
					else
						local c = x >= ch and y > 0 and r8(raw, up + x - ch) or 0
						local q = a + u - c
						local pa, pb, pc = math.abs(q - a), math.abs(q - u), math.abs(q - c)
						add = (pa <= pb and pa <= pc) and a or pb <= pc and u or c
					end
					w8(raw, o + x, band(r8(raw, o + x) + add, 255))
				end
			end
			if y % 8 == 0 then breathe() end
		end
		local px = buffer.create(w * h * 4)
		for y = 0, h - 1 do
			for x = 0, w - 1 do
				local s, t = y * (line + 1) + 1 + x * ch, (y * w + x) * 4
				local r, g, bl, a
				if color == 6 then r, g, bl, a = r8(raw, s), r8(raw, s + 1), r8(raw, s + 2), r8(raw, s + 3)
				elseif color == 2 then r, g, bl, a = r8(raw, s), r8(raw, s + 1), r8(raw, s + 2), 255
				elseif color == 3 then
					local i = r8(raw, s)
					r, g, bl, a = r8(b, pal + i * 3), r8(b, pal + i * 3 + 1), r8(b, pal + i * 3 + 2), trans and i < trans.n and r8(b, trans.at + i) or 255
				else r = r8(raw, s) g, bl, a = r, r, color == 4 and r8(raw, s + 1) or 255 end
				w8(px, t, r) w8(px, t + 1, g) w8(px, t + 2, bl) w8(px, t + 3, a)
			end
			if y % 8 == 0 then breathe() end
		end
		return { w = w, h = h, px = px }
	end

	-- packing: repeats are found with a small table of the last place every three bytes were seen; fixed codes ---------------------
	local CRC = {}
	for i = 0, 255 do local c = i for _ = 1, 8 do c = band(c, 1) == 1 and bxor(0xEDB88320, shr(c, 1)) or shr(c, 1) end CRC[i] = c end
	local function rev(v, n) local o = 0 for _ = 1, n do o = o * 2 + band(v, 1) v = shr(v, 1) end return o end
	local LC, LN = {}, {}
	for i = 0, 287 do
		if i < 144 then LC[i], LN[i] = rev(48 + i, 8), 8 elseif i < 256 then LC[i], LN[i] = rev(400 + i - 144, 9), 9
		elseif i < 280 then LC[i], LN[i] = rev(i - 256, 7), 7 else LC[i], LN[i] = rev(192 + i - 280, 8), 8 end
	end
	local DC = {}
	for i = 0, 29 do DC[i] = rev(i, 5) end
	local LS = {}                                            -- match length -> its code
	for i = 0, 28 do for l = LEN[i], math.min(LEN[i] + 2 ^ LENX[i] - 1, 258) do LS[l] = i end end
	LS[258] = 28
	local function distCode(d) local lo, hi = 0, 29 while lo < hi do local m = (lo + hi + 1) // 2 if DIST[m] <= d then lo = m else hi = m - 1 end end return lo end
	D.deflate = function(src, n)
		local out, o = buffer.create(n + n // 8 + 64), 0
		local bits, have = 0, 0
		local function put(v, k)
			bits = bor(bits, shl(v, have)) have += k
			while have >= 8 do w8(out, o, band(bits, 255)) o += 1 bits = shr(bits, 8) have -= 8 end
		end
		put(1, 1) put(1, 2)
		local last = table.create(16384, -1)
		local i = 0
		while i < n do
			local l, d = 0, 0
			if i + 3 < n then
				local a, b, c = r8(src, i), r8(src, i + 1), r8(src, i + 2)
				local k = band(a * 2053 + b * 331 + c * 17, 16383) + 1
				local p = last[k]
				last[k] = i
				if p >= 0 and i - p <= 32000 and r8(src, p) == a and r8(src, p + 1) == b and r8(src, p + 2) == c then
					l = 3
					local most = math.min(258, n - i)
					while l < most and r8(src, p + l) == r8(src, i + l) do l += 1 end
					d = i - p
				end
			end
			if l >= 3 then
				local s = LS[l]
				put(LC[257 + s], LN[257 + s])
				if LENX[s] > 0 then put(l - LEN[s], LENX[s]) end
				local dc = distCode(d)
				put(DC[dc], 5)
				if DISTX[dc] > 0 then put(d - DIST[dc], DISTX[dc]) end
				i += l
			else
				local v = r8(src, i)
				put(LC[v], LN[v])
				i += 1
			end
			if i % 256 < 4 then breathe() end
		end
		put(LC[256], LN[256])
		if have > 0 then put(0, 8 - have) end
		return out, o
	end
	-- the finished file; `note` is text stored inside it where no viewer shows it
	D.encode = function(cv, note)
		local w, h, px = cv.w, cv.h, cv.px
		local line = w * 3
		local raw = buffer.create((line + 1) * h)
		for y = 0, h - 1 do
			local o, s = y * (line + 1), y * line
			if y == 0 then buffer.copy(raw, 1, px, 0, line)
			else
				w8(raw, o, 2)
				for x = 0, line - 1 do w8(raw, o + 1 + x, band(r8(px, s + x) - r8(px, s + x - line), 255)) end
			end
			if y % 4 == 0 then breathe() end
		end
		local n = (line + 1) * h
		local a, b = 1, 0
		for i = 0, n - 1 do a += r8(raw, i) b += a if i % 3000 == 0 then a %= 65521 b %= 65521 breathe() end end
		a %= 65521 b %= 65521
		local z, zn = D.deflate(raw, n)
		local out = { "\137PNG\r\n\26\n" }
		local function chunk(kind, data)
			local c = 0xFFFFFFFF
			local body = kind .. data
			local bb = buffer.fromstring(body)
			for i = 0, #body - 1 do c = bxor(CRC[band(bxor(c, r8(bb, i)), 255)], shr(c, 8)) if i % 4096 == 0 then breathe() end end
			out[#out + 1] = string.pack(">I4", #data) .. body .. string.pack(">I4", bxor(c, 0xFFFFFFFF))
		end
		chunk("IHDR", string.pack(">I4I4BBBBB", w, h, 8, 2, 0, 0, 0))
		if note then chunk("knDt", note) end
		chunk("IDAT", "\120\1" .. buffer.readstring(z, 0, zn) .. string.pack(">I4", b * 65536 + a))
		chunk("IEND", "")
		return table.concat(out)
	end
	D.note = function(file)
		local b = buffer.fromstring(file)
		for _, c in ipairs(D.chunks(b)) do if c.kind == "knDt" then return buffer.readstring(b, c.at, c.n) end end
		return nil
	end

	-- the canvas --------------------------------------------------------------------------------------------------------------
	local function rgb(c) return shr(c, 16), band(shr(c, 8), 255), band(c, 255) end
	D.canvas = function(w, h, color)
		local cv = { w = w, h = h, px = buffer.create(w * h * 3) }
		local r, g, b = rgb(color or 0)
		for x = 0, w - 1 do w8(cv.px, x * 3, r) w8(cv.px, x * 3 + 1, g) w8(cv.px, x * 3 + 2, b) end
		for y = 1, h - 1 do buffer.copy(cv.px, y * w * 3, cv.px, 0, w * 3) end
		return cv
	end
	local function blend(px, i, r, g, b, a)
		if a >= 0.996 then w8(px, i, r) w8(px, i + 1, g) w8(px, i + 2, b) return end
		w8(px, i, (r8(px, i) + (r - r8(px, i)) * a) // 1)
		w8(px, i + 1, (r8(px, i + 1) + (g - r8(px, i + 1)) * a) // 1)
		w8(px, i + 2, (r8(px, i + 2) + (b - r8(px, i + 2)) * a) // 1)
	end
	-- how much of a pixel lies inside a rounded box
	local function cover(x, y, w, h, rad)
		local dx = x < rad and rad - x - 0.5 or x >= w - rad and x - (w - rad) + 0.5 or 0
		local dy = y < rad and rad - y - 0.5 or y >= h - rad and y - (h - rad) + 0.5 or 0
		if dx <= 0 or dy <= 0 then return 1 end
		return math.clamp(rad - math.sqrt(dx * dx + dy * dy) + 0.5, 0, 1)
	end
	-- a box; `to` fades into a second colour downwards, `rad` rounds it
	D.box = function(cv, x, y, w, h, color, alpha, rad, to)
		x, y, w, h = x // 1, y // 1, w // 1, h // 1
		alpha, rad = alpha or 1, math.min(rad or 0, w / 2, h / 2)
		local r, g, b = rgb(color)
		local r2, g2, b2 = rgb(to or color)
		for j = math.max(0, -y), math.min(h, cv.h - y) - 1 do
			local t = h > 1 and j / (h - 1) or 0
			local R, G, B = r + (r2 - r) * t, g + (g2 - g) * t, b + (b2 - b) * t
			local edge = rad > 0 and (j < rad or j >= h - rad)
			for i = math.max(0, -x), math.min(w, cv.w - x) - 1 do
				local a = edge and alpha * cover(i, j, w, h, rad) or alpha
				if a > 0 then blend(cv.px, ((y + j) * cv.w + x + i) * 3, R, G, B, a) end
			end
			if j % 8 == 0 then breathe() end
		end
	end
	-- only its outline
	D.frame = function(cv, x, y, w, h, color, alpha, rad, thick)
		thick = thick or 1
		local r, g, b = rgb(color)
		for j = 0, h - 1 do
			for i = 0, w - 1 do
				local near = math.min(i, j, w - 1 - i, h - 1 - j)
				if near >= math.max(thick, rad or 0) then
					if i < w / 2 then continue end
				else
					local a = cover(i, j, w, h, rad or 0)
					if i >= thick and j >= thick and i < w - thick and j < h - thick then a -= cover(i - thick, j - thick, w - 2 * thick, h - 2 * thick, math.max((rad or 0) - thick, 0)) end
					if a > 0 and x + i >= 0 and x + i < cv.w and y + j >= 0 and y + j < cv.h then blend(cv.px, ((y + j) * cv.w + x + i) * 3, r, g, b, a * (alpha or 1)) end
				end
			end
			if j % 8 == 0 then breathe() end
		end
	end
	-- a picture fitted into a box, whole ("fit") or filling it; `dark` dims it, `rad` rounds the box
	D.image = function(cv, im, x, y, w, h, o)
		o = o or {}
		local s = o.fill and math.max(w / im.w, h / im.h) or math.min(w / im.w, h / im.h)
		local iw, ih = im.w * s, im.h * s
		local ox, oy = (w - iw) / 2, (h - ih) * (o.top or 0.5)
		local dim, al = 1 - (o.dark or 0), o.alpha or 1
		for j = math.max(0, math.floor(oy)), math.min(h, math.ceil(oy + ih)) - 1 do
			local v = math.clamp((j + 0.5 - oy) / s - 0.5, 0, im.h - 1)
			local v0 = v // 1
			local v1, fv = math.min(v0 + 1, im.h - 1), v - v0
			local edge = o.rad and (j < o.rad or j >= h - o.rad)
			for i = math.max(0, math.floor(ox)), math.min(w, math.ceil(ox + iw)) - 1 do
				local X, Y = x + i, y + j
				if X >= 0 and Y >= 0 and X < cv.w and Y < cv.h then
					local u = math.clamp((i + 0.5 - ox) / s - 0.5, 0, im.w - 1)
					local u0 = u // 1
					local u1, fu = math.min(u0 + 1, im.w - 1), u - u0
					local a00, a10, a01, a11 = (v0 * im.w + u0) * 4, (v0 * im.w + u1) * 4, (v1 * im.w + u0) * 4, (v1 * im.w + u1) * 4
					local k00, k10, k01, k11 = (1 - fu) * (1 - fv) * r8(im.px, a00 + 3), fu * (1 - fv) * r8(im.px, a10 + 3), (1 - fu) * fv * r8(im.px, a01 + 3), fu * fv * r8(im.px, a11 + 3)
					local a = k00 + k10 + k01 + k11
					if a > 1 then
						local px = im.px
						local r = (r8(px, a00) * k00 + r8(px, a10) * k10 + r8(px, a01) * k01 + r8(px, a11) * k11) / a * dim
						local g = (r8(px, a00 + 1) * k00 + r8(px, a10 + 1) * k10 + r8(px, a01 + 1) * k01 + r8(px, a11 + 1) * k11) / a * dim
						local b = (r8(px, a00 + 2) * k00 + r8(px, a10 + 2) * k10 + r8(px, a01 + 2) * k01 + r8(px, a11 + 2) * k11) / a * dim
						local c = a / 255 * al * (edge and cover(i, j, w, h, o.rad) or 1)
						blend(cv.px, (Y * cv.w + X) * 3, r, g, b, c)
					end
				end
			end
			if j % 4 == 0 then breathe() end
		end
	end
	D.line = function(cv, x0, y0, x1, y1, color, alpha, thick)
		local r, g, b = rgb(color)
		local half = (thick or 2) / 2
		local dx, dy = x1 - x0, y1 - y0
		local len2 = dx * dx + dy * dy
		for y = math.max(0, math.floor(math.min(y0, y1) - half - 1)), math.min(cv.h - 1, math.ceil(math.max(y0, y1) + half + 1)) do
			for x = math.max(0, math.floor(math.min(x0, x1) - half - 1)), math.min(cv.w - 1, math.ceil(math.max(x0, x1) + half + 1)) do
				local t = len2 > 0 and math.clamp(((x - x0) * dx + (y - y0) * dy) / len2, 0, 1) or 0
				local ex, ey = x - x0 - dx * t, y - y0 - dy * t
				local a = math.clamp(half + 0.5 - math.sqrt(ex * ex + ey * ey), 0, 1)
				if a > 0 then blend(cv.px, (y * cv.w + x) * 3, r, g, b, a * (alpha or 1)) end
			end
		end
		breathe()
	end
	D.dot = function(cv, x, y, rad, color, alpha, ring)
		local r, g, b = rgb(color)
		for j = math.max(0, math.floor(y - rad - 1)), math.min(cv.h - 1, math.ceil(y + rad + 1)) do
			for i = math.max(0, math.floor(x - rad - 1)), math.min(cv.w - 1, math.ceil(x + rad + 1)) do
				local d = math.sqrt((i - x) ^ 2 + (j - y) ^ 2)
				local a = math.clamp(rad + 0.5 - d, 0, 1)
				if ring then a -= math.clamp(rad - ring + 0.5 - d, 0, 1) end
				if a > 0 then blend(cv.px, (j * cv.w + i) * 3, r, g, b, a * (alpha or 1)) end
			end
		end
	end
	-- a filled four-cornered shape, for the floor plan
	D.quad = function(cv, pts, color, alpha)
		local r, g, b = rgb(color)
		local top, bottom = math.huge, -math.huge
		for _, p in ipairs(pts) do top = math.min(top, p[2]) bottom = math.max(bottom, p[2]) end
		for y = math.max(0, math.ceil(top)), math.min(cv.h - 1, math.floor(bottom)) do
			local lo, hi = math.huge, -math.huge
			for i = 1, #pts do
				local p, q = pts[i], pts[i % #pts + 1]
				if (p[2] <= y and q[2] >= y or q[2] <= y and p[2] >= y) and p[2] ~= q[2] then
					local x = p[1] + (y - p[2]) / (q[2] - p[2]) * (q[1] - p[1])
					lo = math.min(lo, x) hi = math.max(hi, x)
				end
			end
			for x = math.max(0, math.ceil(lo)), math.min(cv.w - 1, math.floor(hi)) do blend(cv.px, (y * cv.w + x) * 3, r, g, b, alpha or 1) end
		end
		breathe()
	end

	-- letters -----------------------------------------------------------------------------------------------------------------
	local faces
	D.loadFont = function(data)
		local b = buffer.fromstring(data)
		if string.sub(data, 1, 3) ~= "KF1" then error("not the letters file") end
		local n, hl = r8(b, 3), buffer.readu32(b, 4)
		local p, base = 8, 8 + hl
		faces = {}
		for _ = 1, n do
			local f = { size = r8(b, p + 1), asc = r8(b, p + 2), line = r8(b, p + 3), g = {}, b = b }
			faces[r8(b, p)] = f
			local k = buffer.readu16(b, p + 4)
			p += 6
			for _ = 1, k do
				f.g[buffer.readu16(b, p)] = { w = r8(b, p + 2), h = r8(b, p + 3), x = buffer.readi8(b, p + 4), y = buffer.readi8(b, p + 5), adv = buffer.readu16(b, p + 6) / 64, at = base + buffer.readu32(b, p + 8) }
				p += 12
			end
		end
	end
	D.font = function(id) return faces[id] end
	local function codes(s)
		local t = {}
		if not pcall(function() for _, c in utf8.codes(s) do t[#t + 1] = c end end) then t = {} for i = 1, #s do t[i] = string.byte(s, i) end end
		return t
	end
	D.width = function(s, id)
		local f, w = faces[id], 0
		for _, c in ipairs(codes(tostring(s))) do local g = f.g[c] or f.g[63] w += g.adv end
		return w
	end
	D.cut = function(s, id, most)
		s = tostring(s)
		if D.width(s, id) <= most then return s end
		while #s > 1 and D.width(s .. "...", id) > most do s = string.sub(s, 1, #s - 1) end
		return s .. "..."
	end
	-- lines that fit a width
	D.wrap = function(s, id, most, lines)
		local out, cur = {}, ""
		for word in string.gmatch(tostring(s), "%S+") do
			local try = cur == "" and word or cur .. " " .. word
			if D.width(try, id) <= most then cur = try
			else out[#out + 1] = cur cur = word if lines and #out >= lines then out[#out] = D.cut(out[#out] .. " " .. word .. " ...", id, most) return out end end
		end
		if cur ~= "" then out[#out + 1] = cur end
		return out
	end
	D.text = function(cv, s, x, y, id, color, align, alpha)
		s = tostring(s)
		local f = faces[id]
		local r, g, b = rgb(color or 0xFFFFFF)
		if align == "right" then x -= D.width(s, id) elseif align == "center" then x -= D.width(s, id) / 2 end
		for _, c in ipairs(codes(s)) do
			local q = f.g[c] or f.g[63]
			local X, Y = (x + q.x + 0.5) // 1, y // 1 + q.y
			for j = 0, q.h - 1 do
				if Y + j >= 0 and Y + j < cv.h then
					for i = 0, q.w - 1 do
						local a = r8(f.b, q.at + j * q.w + i)
						if a > 0 and X + i >= 0 and X + i < cv.w then blend(cv.px, ((Y + j) * cv.w + X + i) * 3, r, g, b, a / 255 * (alpha or 1)) end
					end
				end
			end
			x += q.adv
		end
		breathe()
		return x
	end
end

------------------------------------------------------------------------------------------------ what happened in a run
-- Everything the reports tell: who did what, what dropped and what became of it, where it walked and where it got stuck.
do
	local flat = Vector3.new(1, 0, 1)
	local R
	E.run = function() return R end
	local function now() return Workspace:GetServerTimeNow() end
	local function r1(x) return math.floor(x * 10 + 0.5) / 10 end
	local function roomAt(pos)
		local best, d
		for _, r in ipairs(E.rooms()) do
			local p = r.model:FindFirstChild("startPart") or r.model:FindFirstChild("checkPoint")
			if p and p:IsA("BasePart") then local x = ((p.Position - pos) * flat).Magnitude if not d or x < d then best, d = r, x end end
		end
		return best and (best.boss and "boss room" or "room " .. tostring(best.order)) or "?"
	end
	local function gameStat(kind)                             -- the game's own count, for everyone in the dungeon
		local s = Workspace:FindFirstChild("stats")
		s = s and s:FindFirstChild(kind)
		local out = {}
		for _, v in ipairs(s and s:GetChildren() or {}) do if v:IsA("ValueBase") then out[v.Name] = tonumber(v.Value) or 0 end end
		return out
	end
	E.gameStat = gameStat

	-- places it got stuck in before, on any account of this PC: kept per dungeon, and walked round from the second time on
	local STUCK = CACHE .. "/kenan/stuck.json"
	local spots = {}
	pcall(function() spots = HttpService:JSONDecode(readfile(STUCK)) end)
	if type(spots) ~= "table" then spots = {} end
	E.stuckSpots = function(name) return type(spots[name]) == "table" and spots[name] or {} end
	local function remember(name, s)
		pcall(function() spots = HttpService:JSONDecode(readfile(STUCK)) end)         -- another client may have written meanwhile
		if type(spots) ~= "table" then spots = {} end
		spots[name] = type(spots[name]) == "table" and spots[name] or {}
		local key
		for k, o in pairs(spots[name]) do if math.abs(o.x - s.x) < 7 and math.abs(o.z - s.z) < 7 then key = k break end end
		key = key or ("%d,%d"):format(s.x, s.z)
		local o = spots[name][key] or { x = s.x, z = s.z, n = 0, sec = 0, most = 0, room = s.room }
		o.n += 1; o.sec = r1(o.sec + s.sec); o.most = math.max(o.most, s.sec); o.last = os.time()
		if s.ax then o.ax, o.ay, o.az = s.ax, s.ay, s.az end
		spots[name][key] = o
		pcall(writefile, STUCK, HttpService:JSONEncode(spots))
		return o
	end

	local rewards, shout = {}, {}
	local ev = E.remote("cloneRewardGui")
	if ev and ev:IsA("RemoteEvent") then
		root:add(ev.OnClientEvent:Connect(function(d) if type(d) == "table" and not d.isDailyReward then rewards[#rewards + 1] = { at = os.clock(), d = d } end end))
	end
	ev = E.remote("AnnounceDrop")
	if ev and ev:IsA("RemoteEvent") then
		root:add(ev.OnClientEvent:Connect(function(t, rarity) if type(t) == "string" then shout[#shout + 1] = { at = os.clock(), text = t, rarity = tostring(rarity) } end end))
	end
	local KIND = { weapons = "weapon", chests = "chest", helmets = "helmet", abilities = "ability" }
	local function owned()
		local b, t = E.bag(true), {}
		if not b then return nil end
		for box in pairs(KIND) do for key, it in pairs(b[box] or {}) do if type(it) == "table" then t[it.UniqueItemID or (box .. key)] = { box = box, key = key, it = it } end end end
		return t
	end

	local function begin()
		local info = E.runInfo() or {}
		local _, hum = E.me()
		R = { id = tostring(info.dungeonMatchID or game.JobId), dungeon = info.dungeonName or E.world("dungeonName", "?"), diff = info.difficulty or "?",
			mod = info.modifier or "None", hardcore = E.world("hardcore", false) == true, at = now(), clock = os.clock(), time = os.time(),
			level = E.stat("Level"), gold = E.stat("Gold"), xp = E.session.xp, low = 1, fight = 0, most = hum and hum.MaxHealth or 0,
			route = {}, stuck = {}, hurt = {}, pulls = {}, kills = {}, rooms = {}, deaths = 0 }
		task.spawn(function() local r, had = R, owned() r.had = had end)
		-- what's known to be impassable here from earlier runs
		for _, s in pairs(E.stuckSpots(R.dungeon)) do if s.n >= 2 and s.ax then E.avoid(Vector3.new(s.ax, s.ay or 3, s.az)) R.known = (R.known or 0) + 1 end end
	end
	E.newRun = function() R = nil end
	E.onStuck = function(pos, sec, ahead)
		if not R then return end
		local s = { x = math.floor(pos.X), z = math.floor(pos.Z), sec = r1(sec), room = roomAt(pos), t = r1(os.clock() - R.clock) }
		if ahead then s.ax, s.ay, s.az = r1(ahead.X), r1(ahead.Y), r1(ahead.Z) end
		local o = remember(R.dungeon, s)
		s.before = o.n - 1
		R.stuck[#R.stuck + 1] = s
	end
	E.onPulled = function(far, what)
		local _, _, hrp = E.me()
		if R and hrp then R.pulls[#R.pulls + 1] = { x = math.floor(hrp.Position.X), z = math.floor(hrp.Position.Z), far = math.floor(far), what = what, t = r1(os.clock() - R.clock) } end
	end
	E.onHurt = function(loss, pos)
		local k = E.struckBy and E.struckBy(pos, true)
		if not R then return end
		-- what's gone off here in the last second, then who's close enough to swing, then who shoots and can see you
		local by = k and k.name or E.lately and E.lately(pos)
		if not by then
			local near, d, far, fd = nil, 15, nil, 95
			for _, f in ipairs(E.foes(0.2)) do
				local x = ((f.big and E.bodyPoint(f, pos) or f.pos) - pos).Magnitude
				local style = f.m:FindFirstChild("enemyStyle")
				if style and style.Value == "ranged" then if x < fd then far, fd = f.m.Name, x end elseif x < d then near, d = f.m.Name, x end
			end
			by = near and near .. ", up close" or far and far .. ", from afar" or nil
		end
		if #R.hurt < 60 then R.hurt[#R.hurt + 1] = { x = math.floor(pos.X), z = math.floor(pos.Z), loss = math.floor(loss + 0.5), by = by or "something unseen", t = r1(os.clock() - R.clock) } end
	end
	-- whose kill: the one who hit it last. Each Wrath notes when its own skills and swings went to an enemy; the report
	-- settles kills that two of them noted
	local touched = setmetatable({}, { __mode = "k" })
	local aimed = {}                                         -- where your last attacks went: what stood right beside it got hit too
	E.casted = function(_, p)
		if not p then return end
		for _, m in ipairs(p.who or {}) do touched[m] = now() end
		table.insert(aimed, 1, { at = now(), p = p.at })
		aimed[6] = nil
	end
	E.swung = function(m) touched[m] = now() end
	E.onDeath = function(m, pos)
		local t = touched[m]
		if not t or now() - t >= 3.5 then
			for _, a in ipairs(aimed) do if now() - a.at < 2.5 and ((a.p - pos) * flat).Magnitude < 13 then t = a.at break end end
			if #Players:GetPlayers() == 1 then t = now() end      -- alone, it can only have been you
		end
		if R and not R.over and t and now() - t < 3.5 and #R.kills < 600 then
			R.kills[#R.kills + 1] = { math.floor(pos.X), math.floor(pos.Z), r1(now() - 1.7e9), r1(t - 1.7e9), m:FindFirstChild("boss") and 1 or string.find(string.lower(m.Name), "giant", 1, true) and 1 or 0 }
		end
	end

	-- what becomes of a drop: the same rules the gear page follows, put into words
	local RANK = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, ultimate = 6 }
	local function decide(box, key, it)
		local level, mage = E.stat("Level"), E.bySpell()
		local needs = tonumber(it.levelReq) or 0
		if box == "abilities" then
			for slot, on in pairs(type(it.equipped) == "table" and it.equipped or {}) do if on == true then return "worn", "Put in your " .. string.upper(slot) .. " slot" end end
			local i = E.skill(it.name)
			if i.side and i.side ~= E.side() then return E.willSell("abilities", it) and "sell" or "keep", "For a " .. string.lower(i.side) .. ", not for you" end
			if needs > level then return "keep", "Waits for level " .. needs end
			if E.willSell("abilities", it) then return "sell", "Sold on the next lobby visit" end
			return "keep", i.kind ~= "spell" and "A " .. i.kind .. " skill, yours to place" or "Your own skills do more"
		end
		if it.equipped == true then return "worn", "Put on: better than what you wore" end
		local whose = E.promised and E.promised(box, key, it)
		if whose then return "keep", "For " .. whose.name .. ", who gets more out of it; not upgraded" end
		local by = E.betterBy(box, it)
		if by and needs > level then return "keep", ("Waits for level %d, %s better"):format(needs, by) end
		if by then return "keep", by .. " better, waiting to be put on" end
		if E.willSell(box, it) then return "sell", ("Sold on the next lobby visit, %s gold"):format(E.short(tonumber(it.sellPrice) or 0)) end
		if not GS.sellAuto then return "keep", "Not better; selling is off, worth " .. E.short(tonumber(it.sellPrice) or 0) end
		return "keep", (RANK[string.lower(tostring(it.rarity))] or 9) > (RANK[GS.sellMost] or 1) and "Not better, but rarer than you sell" or E.wantedBy and E.wantedBy(box, it) and "For " .. E.wantedBy(box, it).name .. ", who can use it" or "Good to have later"
	end
	local function drops(had)
		local out, seen = {}, {}
		local have = had and owned()
		if have then
			if GS.autoEquip then
				local new = false
				for id in pairs(have) do if not had[id] then new = true end end
				if new then pcall(E.equipBetter) have = owned() or have end
			end
			for id, o in pairs(have) do
				if not had[id] then
					local it = o.it
					local todo, why = decide(o.box, o.key, it)
					out[#out + 1] = { name = it.name, kind = KIND[o.box], rarity = string.lower(tostring(it.rarity or "common")), image = tostring(it.imageId or ""), sp = tonumber(it.spellPower), pp = tonumber(it.physicalDamage or it.physicalPower),
						hp = tonumber(it.health), up = tonumber(it.currentUpgrade), max = tonumber(it.maxUpgrades), level = tonumber(it.levelReq), sell = tonumber(it.sellPrice), text = it.description, todo = todo, why = why }
					seen[it.name] = (seen[it.name] or 0) + 1
				end
			end
		end
		-- shown as a reward, but not found in the bag (it was full, or the bag couldn't be read)
		for _, r in ipairs(rewards) do
			for _, it in pairs(type(r.d.items) == "table" and r.d.items or {}) do
				local n = type(it) == "table" and (it.itemName or it.name)
				-- gold and the like come as items too; those are counted elsewhere
				if n and (tostring(it.imageId or "") ~= "" or it.rarity) and string.lower(n) ~= "gold" then
					if (seen[n] or 0) > 0 then seen[n] -= 1
					else out[#out + 1] = { name = tostring(n), kind = tostring(it.itemType or "item"), rarity = string.lower(tostring(it.rarity or "common")), image = tostring(it.imageId or ""), todo = "keep", why = have and "Not in your bag: it may be full" or "Couldn't read your bag" } end
				end
			end
		end
		table.sort(out, function(a, b) local x, y = RANK[a.rarity] or 0, RANK[b.rarity] or 0 if x ~= y then return x > y end return a.name < b.name end)
		return out
	end

	-- the run is over: put everything together and hand it on
	local function finish(won)
		local r = R
		r.over = true
		r.sec = os.clock() - r.clock
		local t = os.clock()
		while won and #rewards == 0 and os.clock() - t < 7 and E.alive() do task.wait(0.2) end
		if #rewards > 0 then task.wait(1) end
		local list = drops(r.had)
		local taken, dealt = gameStat("taken")[LocalPlayer.Name] or 0, gameStat("dealt")[LocalPlayer.Name] or 0
		local money = {}
		local gold = 0
		for _, w in ipairs(rewards) do
			gold += tonumber(w.d.gold) or 0
			for k, v in pairs(type(w.d.eventCurrency) == "table" and w.d.eventCurrency or {}) do if type(v) == "number" and v > 0 then money[tostring(k)] = (money[tostring(k)] or 0) + v end end
		end
		local xp = E.session.xp - r.xp
		E.noteRun({ name = r.dungeon, diff = r.diff, mod = r.mod, won = won, taken = taken, low = r.low, sec = r.sec, fight = r.fight, xp = xp, dealt = dealt })
		local route = {}
		for i, p in ipairs(r.route) do route[i] = p end
		local part = { v = 1, id = r.id, uid = LocalPlayer.UserId, name = LocalPlayer.Name, shown = LocalPlayer.DisplayName, class = E.class(), level = { r.level, E.stat("Level") }, won = won,
			dungeon = r.dungeon, diff = r.diff, mod = r.mod, hardcore = r.hardcore, image = r.image, sec = r1(r.sec), time = r.time, xp = math.floor(xp), gold = math.floor(math.max(gold, 0)), money = money,
			kills = r.kills, drops = list, dealt = dealt, taken = taken, healed = gameStat("healed")[LocalPlayer.Name] or 0, low = r1(r.low * 100), deaths = r.deaths,
			all = { dealt = gameStat("dealt"), taken = gameStat("taken"), healed = gameStat("healed") }, skills = E.kit().names, next = GF.replayText, runs = E.session.runs, plan = GS.fullAuto and GF.whyText or nil }
		local path = { v = 1, id = r.id, uid = LocalPlayer.UserId, name = LocalPlayer.Name, class = E.class(), won = won, dungeon = r.dungeon, diff = r.diff, sec = r1(r.sec), time = r.time, route = route, stuck = r.stuck, hurt = r.hurt, pulls = r.pulls,
			rooms = r.rooms, blinks = E.blinks, plans = E.plans, planMs = E.plans > 0 and math.floor(E.planTime / E.plans * 1000) or 0, noPlans = E.noPlans, speed = math.min(GS.walkSpeed, E.speedCap), grounded = E.grounded, known = r.known or 0,
			idle = r1(r.idle or 0), walked = math.floor(r.walked or 0) }
		if E.report then E.report(part, path) end
	end
	E.finishRun = finish

	local lastPos, lastRoom, roomAtT, wasDead = nil, nil, 0, false
	task.spawn(function()
		while E.alive() do
			pcall(function()
				if E.inLobby() then return end
				if not R and E.world("start", false) == true and E.world("dungeonProgress", "") ~= "bossKilled" then begin() end
				if not R or R.over then return end
				local _, hum, hrp = E.me()
				if hum then
					wasDead = false
					R.low = math.min(R.low, hum.Health / math.max(hum.MaxHealth, 1))
					local p = hrp.Position
					if not lastPos or ((p - lastPos) * flat).Magnitude > 4 then
						if lastPos then R.walked = (R.walked or 0) + math.min(((p - lastPos) * flat).Magnitude, 40) end
						lastPos = p
						if #R.route < 900 then R.route[#R.route + 1] = { math.floor(p.X), math.floor(p.Z), math.floor(os.clock() - R.clock) } end
					elseif GS.farm then R.idle = (R.idle or 0) + 0.25 end
					for _, f in ipairs(E.foes(0.3)) do if ((f.pos - p) * flat).Magnitude < 40 then R.fight += 0.25 break end end
					local n = roomAt(p)
					if n ~= lastRoom then
						if lastRoom then R.rooms[#R.rooms + 1] = { lastRoom, r1(os.clock() - roomAtT) } end
						lastRoom, roomAtT = n, os.clock()
					end
				elseif not wasDead then wasDead = true; R.deaths += 1 end
				if E.world("dungeonProgress", "") == "bossKilled" then
					if lastRoom then R.rooms[#R.rooms + 1] = { lastRoom, r1(os.clock() - roomAtT) } end
					R.over = true
					task.spawn(function() local ok, err = pcall(finish, true) if not ok then elog("run report failed: " .. tostring(err)) end end)
				end
			end)
			task.wait(0.25)
		end
	end)
	ev = E.remote("loadFailedGui")
	if ev then
		root:add(ev.OnClientEvent:Connect(function()
			if R and not R.over then R.over = true task.spawn(function() local ok, err = pcall(finish, false) if not ok then elog("run report failed: " .. tostring(err)) end end) end
		end))
	end
	-- the dungeon's picture, for the top of the report
	E.job(6, function()
		if R and not R.image and not E.inLobby() then local st = E.dungeonStats(R.dungeon) R.image = st and st.imageId or "" end
	end)
end

------------------------------------------------------------------------------------------------ reports
-- Two webhooks: one picture per run with everybody's results and drops, and one about the way it took. One message per run,
-- however many accounts play it: on one PC they put their parts in a folder and one of them sends; on several PCs the first
-- message is found again through the webhook itself, and the others' parts are added to it.
do
	GS.hookRun, GS.hookPath, GS.sendRuns, GS.sendPaths, GS.pathWhen, GS.mergePCs = "", "", true, true, "Every Run", true
	GF.PATHWHEN = { "Every Run", "Only When It Got Stuck" }
	GF.reportText, GF.pathText = "-", "-"
	local D = E.draw
	local DIR = CACHE .. "/kenan/runs"
	local FONT = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/wrath/font.bin"
	local ask = request or http_request or (syn and syn.request)
	E.canReport = ask ~= nil
	local function folder(d) pcall(function() if not isfolder(d) then makefolder(d) end end) end
	local function read(f) local ok, s = pcall(function() return isfile(f) and readfile(f) or nil end) return ok and s or nil end
	local function json(s) local ok, d = pcall(function() return HttpService:JSONDecode(s) end) return ok and type(d) == "table" and d or nil end
	E.goodHook = function(u)
		if type(u) ~= "string" then return false end
		local host, rest = string.match(u, "^https://([%w%.]+)(/.+)$")
		if host then
			return (host == "discord.com" or host == "discordapp.com" or host == "canary.discord.com" or host == "ptb.discord.com") and string.match(rest, "^/api/v?%d*/?webhooks/%d+/[%w_%-]+$") ~= nil
		end
		return string.match(u, "^http://127%.0%.0%.1:%d+/webhooks/%d+/[%w_%-]+$") ~= nil      -- your own PC, for trying things out
	end

	-- pictures from Roblox, kept in the cache folder ---------------------------------------------------------------------------
	local ready = false
	local function letters()
		if ready then return end
		local f = CACHE .. "/kenan/font.bin"
		local s = read(f)
		if not s or string.sub(s, 1, 3) ~= "KF1" then
			s = game:HttpGet(FONT)
			if string.sub(s, 1, 3) ~= "KF1" then error("couldn't get the letters") end
			pcall(writefile, f, s)
		end
		D.loadFont(s)
		ready = true
	end
	local pics = {}
	local function picture(kind, id, size)                   -- "asset" or "head"
		id = string.match(tostring(id), "(%d+)%D*$")
		if not id then return nil end
		local key = kind .. "_" .. id .. "_" .. size
		if pics[key] ~= nil then return pics[key] or nil end
		local f = CACHE .. "/kenan/icons/" .. key .. ".png"
		local s = read(f)
		pcall(function()
			if not s then
				folder(CACHE .. "/kenan/icons")
				local url = kind == "head" and "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. id .. "&size=" .. size .. "&format=Png&isCircular=false"
					or "https://thumbnails.roblox.com/v1/assets?assetIds=" .. id .. "&size=" .. size .. "&format=Png"
				for _ = 1, 3 do
					local d = json(game:HttpGet(url))
					local e = d and d.data and d.data[1]
					if e and e.state == "Completed" and e.imageUrl then s = game:HttpGet(e.imageUrl) break end
					if not e or e.state ~= "Pending" then break end
					task.wait(0.7)
				end
				if s and string.sub(s, 2, 4) == "PNG" then pcall(writefile, f, s) else s = nil end
			end
		end)
		local ok, im = pcall(function() return s and D.decode(s) end)
		pics[key] = ok and im or false
		return pics[key] or nil
	end

	-- colours --------------------------------------------------------------------------------------------------------------------
	local BG, CARD, EDGE, INK, SOFT, FAINT = 0x0A0A0C, 0x141417, 0x26262C, 0xF4F4F6, 0xA3A3AD, 0x7A7A86
	local RARE = { common = { 0x9A9A9A, 0x2A2A2C }, uncommon = { 0x5BC250, 0x17301A }, rare = { 0x4B6DE0, 0x141C40 }, epic = { 0xA850C0, 0x2C1235 }, legendary = { 0xF49A09, 0x3D2606 }, ultimate = { 0xFF2A2A, 0x400A0A } }
	local DIFF = { Easy = 0x3FA34C, Medium = 0xB8922A, Hard = 0xD0682A, Insane = 0xC93A36, Nightmare = 0x8B3AD0 }
	local TODO = { worn = { 0x3DBB6B, "WEARING" }, keep = { 0x6C93F5, "KEPT" }, sell = { 0xE0A63A, "SELL" } }
	local GREEN, RED, PURPLE, GOLD = 0x4FD07A, 0xFF4B55, 0xB026FF, 0xF2C14E
	local short = E.short
	local function clock(s) s = math.floor(s + 0.5) return s >= 60 and ("%dm %02ds"):format(s // 60, s % 60) or s .. "s" end
	local function chip(cv, x, y, s, color)
		local w = math.ceil(D.width(s, 7)) + 22
		D.box(cv, x, y, w, 24, color, 1, 12)
		D.text(cv, s, x + 11, y + 3, 7, 0xFFFFFF)
		return x + w + 8
	end
	local function upper(s) return string.upper(tostring(s)) end
	local function header(cv, W, H, r, kicker, image)
		local im = image and image ~= "" and picture("asset", image, "768x432")
		if im then D.image(cv, im, 0, 0, W, H, { fill = true, dark = 0.1 }) else D.box(cv, 0, 0, W, H, 0x2A1238, 1, 0, BG) end
		for y = 0, H - 1 do D.box(cv, 0, y, W, 1, BG, math.clamp((y / H) ^ 1.5 * 1.05 + 0.1, 0, 1)) end
		D.box(cv, 0, 0, W, 4, DIFF[r.diff] or PURPLE)
		D.text(cv, "WRATH", 36, 26, 3, INK)
		D.text(cv, kicker, 36 + D.width("WRATH", 3) + 12, 31, 1, INK, nil, 0.7)
		D.text(cv, r.dungeon, 34, H - 106, 5, INK)
		local x = chip(cv, 36, H - 44, upper(r.diff), DIFF[r.diff] or PURPLE)
		if r.mod and r.mod ~= "None" then x = chip(cv, x, H - 44, upper(r.mod), 0x4660FF) end
		if r.hardcore then x = chip(cv, x, H - 44, "HARDCORE", 0xB42D2D) end
		x = chip(cv, x, H - 44, r.won and "CLEARED" or "FAILED", r.won and 0x1F7A41 or 0x8E2430)
		chip(cv, x, H - 44, clock(r.sec), 0x2B2B33)
	end

	-- who gets which kill: the same death noted by two of them goes to the one who hit it last
	local function settle(parts)
		local all = {}
		for i, p in ipairs(parts) do
			p.count, p.bosses = 0, 0
			for _, k in ipairs(p.kills or {}) do all[#all + 1] = { i = i, x = k[1], z = k[2], at = k[3], hit = k[4], boss = k[5] == 1 } end
		end
		table.sort(all, function(a, b) return a.at < b.at end)
		for i, a in ipairs(all) do
			if not a.gone then
				for j = i + 1, #all do
					local b = all[j]
					if b.at - a.at > 1.5 then break end
					if not b.gone and b.i ~= a.i and math.abs(a.x - b.x) < 6 and math.abs(a.z - b.z) < 6 then
						if b.hit > a.hit then a.i = b.i; a.hit = b.hit end
						b.gone = true
					end
				end
				local p = parts[a.i]
				p.count += 1
				if a.boss then p.bosses += 1 end
			end
		end
	end
	E.settleKills = settle

	local function drawRun(parts)
		letters()
		local W, PAD, COLS = 1000, 28, 2
		local r = parts[1]
		settle(parts)
		local CW = (W - PAD * 2 - 24 - 12 * (COLS - 1)) // COLS
		local DH, HEAD = 148, 236
		local H = HEAD + 16
		for _, p in ipairs(parts) do
			p.h = 118 + (#p.drops > 0 and math.ceil(#p.drops / COLS) * (DH + 12) or 40)
			H += p.h + 16
		end
		H += 44
		local cv = D.canvas(W, H, BG)
		header(cv, W, HEAD, r, "run report", r.image)
		-- what the whole party got
		local kills, xp, gold, items = 0, 0, 0, 0
		for _, p in ipairs(parts) do kills += p.count; xp += p.xp; gold += p.gold; items += #p.drops end
		local x = W - 36
		for _, s in ipairs({ { "DROPS", tostring(items) }, { "GOLD", short(gold) }, { "XP", short(xp) }, { "KILLS", tostring(kills) } }) do
			local w = math.max(D.width(s[2], 4), D.width(s[1], 7))
			D.text(cv, s[2], x, HEAD - 100, 4, INK, "right")
			D.text(cv, s[1], x, HEAD - 62, 7, SOFT, "right")
			x -= w + 34
		end
		local y = HEAD + 16
		for _, p in ipairs(parts) do
			D.box(cv, PAD, y, W - PAD * 2, p.h, CARD, 1, 18)
			D.frame(cv, PAD, y, W - PAD * 2, p.h, EDGE, 1, 18, 1)
			local head = picture("head", p.uid, "150x150")
			D.box(cv, PAD + 18, y + 18, 76, 76, 0x3A2150, 1, 16, 0x1A1024)
			if head then D.image(cv, head, PAD + 18, y + 18, 76, 76, { fill = true, rad = 16 }) end
			-- long names get smaller letters before anything is cut off: the end is what tells your accounts apart
			local name, big = p.shown or p.name, 4
			while big > 2 and D.width(name, big) > 252 do big -= 1 end
			D.text(cv, D.cut(name, big, 252), PAD + 110, y + (big == 4 and 14 or big == 3 and 20 or 25), big, INK)
			local e = D.text(cv, ("%s  ·  level %d"):format(p.class, p.level[1]), PAD + 111, y + 54, 1, SOFT)
			if p.level[2] > p.level[1] then D.text(cv, "  up to " .. p.level[2], e, y + 54, 2, GREEN) end
			if p.deaths and p.deaths > 0 then D.text(cv, ("died %d time%s"):format(p.deaths, p.deaths == 1 and "" or "s"), PAD + 111, y + 77, 6, RED)
			else D.text(cv, ("lowest health %d%%"):format(math.floor(p.low or 100)), PAD + 111, y + 77, 6, FAINT) end
			-- its numbers
			local nums = { { "KILLS", tostring(p.count), INK }, { "DAMAGE", short(p.dealt), INK }, { "TAKEN", short(p.taken), p.taken > 0 and RED or GREEN }, { "HEALED", short(p.healed), INK }, { "XP", short(p.xp), INK }, { "GOLD", short(p.gold), GOLD } }
			for k, v in pairs(p.money or {}) do if #nums < 7 then nums[#nums + 1] = { upper(string.sub(k, 1, 8)), short(v), 0x8FD8FF } end end
			local from = PAD + 372
			local each = (W - PAD - 18 - from) / #nums
			for i, n in ipairs(nums) do
				D.text(cv, n[2], from + each * (i - 0.5), y + 30, 3, n[3], "center")
				D.text(cv, n[1], from + each * (i - 0.5), y + 62, 7, FAINT, "center")
				if i > 1 then D.box(cv, from + each * (i - 1), y + 34, 1, 46, EDGE) end
			end
			local top = y + 110
			if #p.drops == 0 then D.text(cv, "Nothing dropped this time.", PAD + 22, top + 4, 1, FAINT) end
			for i, d in ipairs(p.drops) do
				local c = RARE[d.rarity] or RARE.common
				local X, Y = PAD + 12 + ((i - 1) % COLS) * (CW + 12), top + ((i - 1) // COLS) * (DH + 12)
				D.box(cv, X, Y, CW, DH, 0x1B1B20, 1, 14)
				-- the picture as the game shows it: on its rarity's colour
				D.box(cv, X + 10, Y + 10, 92, 92, c[1], 1, 12, c[2])
				D.frame(cv, X + 10, Y + 10, 92, 92, c[1], 1, 12, 2)
				local im = d.image ~= "" and picture("asset", d.image, "150x150")
				if im then D.image(cv, im, X + 18, Y + 18, 76, 76) else D.text(cv, "?", X + 56, Y + 34, 4, INK, "center") end
				local tx, tw = X + 112, CW - 122
				local ly = Y + 8
				for _, l in ipairs(D.wrap(d.name, 2, tw, 2)) do D.text(cv, l, tx, ly, 2, INK) ly += 20 end
				D.text(cv, upper(d.rarity) .. "  " .. d.kind, tx, ly + 1, 7, c[1])
				ly += 21
				local st = {}
				if d.pp then st[#st + 1] = short(d.pp) .. " physical" end
				if d.sp then st[#st + 1] = short(d.sp) .. " spell" end
				if d.hp then st[#st + 1] = short(d.hp) .. " health" end
				if d.max then st[#st + 1] = ("%d/%d upgrades"):format(d.up or 0, d.max) end
				if d.level then st[#st + 1] = "level " .. d.level end
				if d.sell then st[#st + 1] = "sells for " .. short(d.sell) end
				local say = table.concat(st, " · ")
				if d.kind == "ability" and d.text then say = d.text .. (d.level and " Level " .. d.level .. "." or "") end
				for _, l in ipairs(D.wrap(say, 6, tw, math.max((Y + 108 - ly) // 16, 1))) do D.text(cv, l, tx, ly, 6, SOFT) ly += 16 end
				-- and what became of it
				local t = TODO[d.todo] or TODO.keep
				D.box(cv, X + 10, Y + DH - 34, CW - 20, 25, t[1], 0.16, 8)
				D.box(cv, X + 10, Y + DH - 34, 4, 25, t[1], 1, 2)
				local ex = D.text(cv, t[2], X + 22, Y + DH - 30, 7, t[1])
				D.text(cv, D.cut(d.why, 6, X + CW - 18 - ex - 8), ex + 8, Y + DH - 30, 6, INK)
			end
			y += p.h + 16
		end
		local foot = ("Run %d of this session"):format(r.runs or 1) .. (r.next and r.next ~= "-" and "   ·   next: " .. r.next or "")
		D.text(cv, D.cut(foot, 6, W - 2 * PAD - 200), PAD + 4, H - 34, 6, FAINT)
		D.text(cv, os.date("%d %b %Y  %H:%M", r.time), W - PAD - 4, H - 34, 6, FAINT, "right")
		return cv
	end
	E.drawRun = drawRun

	-- the way it took ------------------------------------------------------------------------------------------------------------
	local HUES = { PURPLE, 0x38C6F4, 0xF4B638, 0x5BE08A, 0xFF7AC6, 0xFF6B4A, 0xA7B4FF, 0xD7F25C }
	local BLUE = 0x38C6F4
	local function floorPlan()
		local out = {}
		local d = Workspace:FindFirstChild("dungeon")
		if not d then return out end
		for i, o in ipairs(d:GetDescendants()) do
			if o:IsA("BasePart") and o.CanCollide and o.Transparency < 1 and math.max(o.Size.X, o.Size.Y, o.Size.Z) > 12 then
				local c, s = o.CFrame, o.Size
				-- whichever side lies flat; tall things are walls
				local a, b, h = c.RightVector * s.X / 2, c.LookVector * s.Z / 2, s.Y
				if math.abs(c.UpVector.Y) <= 0.7 then
					if math.abs(c.RightVector.Y) > 0.7 then a, h = c.UpVector * s.Y / 2, s.X else b, h = c.UpVector * s.Y / 2, s.Z end
				end
				local p = c.Position
				local r = { p.X + a.X + b.X, p.Z + a.Z + b.Z, p.X + a.X - b.X, p.Z + a.Z - b.Z, p.X - a.X - b.X, p.Z - a.Z - b.Z, p.X - a.X + b.X, p.Z - a.Z + b.Z }
				for k = 1, 8 do r[k] = math.floor(r[k] + 0.5) end
				out[#out + 1] = { r = r, wall = h > 6, big = a.Magnitude * b.Magnitude + a.Magnitude + b.Magnitude }
			end
			if i % 400 == 0 then D.breathe() end
		end
		-- the biggest 1200 pieces make the plan; floors go under walls
		table.sort(out, function(a, b) return a.big > b.big end)
		for i = #out, 1201, -1 do out[i] = nil end
		for i, q in ipairs(out) do q.big = nil q.n = i end
		table.sort(out, function(a, b) if a.wall ~= b.wall then return not a.wall end return a.n < b.n end)
		return out
	end
	E.floorPlan = floorPlan
	local function drawPath(parts, plan)
		letters()
		local W, HEAD, PAD = 1000, 200, 28
		local r = parts[1]
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ipairs(parts) do for _, q in ipairs(p.route) do x0, x1, z0, z1 = math.min(x0, q[1]), math.max(x1, q[1]), math.min(z0, q[2]), math.max(z1, q[2]) end end
		if x0 > x1 then x0, x1, z0, z1 = -10, 10, -10, 10 end
		x0 -= 45; x1 += 45; z0 -= 45; z1 += 45
		-- the long side lies across
		local turned = (z1 - z0) > (x1 - x0)
		local wide, tall = turned and z1 - z0 or x1 - x0, turned and x1 - x0 or z1 - z0
		local MW = W - PAD * 2
		local s = MW / wide
		local MH = math.clamp(math.floor(tall * s) + 30, 190, 560)
		s = math.min(s, (MH - 30) / tall)
		local ox, oz = PAD + (MW - wide * s) / 2, HEAD + 16 + (MH - 30 - tall * s) / 2
		local function at(x, z)
			if turned then return ox + (z - z0) * s, oz + (x - x0) * s end
			return ox + (x - x0) * s, oz + (z - z0) * s
		end
		local rows = {}
		for _, p in ipairs(parts) do for _, k in ipairs(p.stuck) do rows[#rows + 1] = { sec = k.sec, k = k, who = p.name } end end
		table.sort(rows, function(a, b) return a.sec > b.sec end)
		local hits, byWhat = 0, {}
		for _, p in ipairs(parts) do
			for _, k in ipairs(p.hurt) do
				hits += 1
				local o = byWhat[k.by] or { 0, 0 }
				o[1] += 1; o[2] += k.loss
				byWhat[k.by] = o
			end
		end
		local hl = {}
		for k, v in pairs(byWhat) do hl[#hl + 1] = { k, v[1], v[2] } end
		table.sort(hl, function(a, b) return a[3] > b[3] end)
		-- each room once, however often somebody went back and forth
		local rooms, at_ = {}, {}
		for _, o in ipairs(r.rooms or {}) do
			local k = at_[o[1]]
			if k then rooms[k][2] += o[2] else rooms[#rooms + 1] = { o[1], o[2] }; at_[o[1]] = #rooms end
		end
		local left = 46 + math.max(1, math.min(#rows, 8)) * 46
		local right = 42 + math.max(1, math.min(#rooms, 9)) * 24 + 16 + 24 + math.max(1, math.min(#hl, 5)) * 22
		local BH = math.max(left, right) + 16
		-- the names get lines of their own when there are several
		local LEG = 0
		if #parts > 1 then
			local w, lines = 0, 1
			for _, p in ipairs(parts) do local n = D.width(p.name, 7) + 34 if w + n > MW - 28 and w > 0 then w, lines = 0, lines + 1 end w += n end
			LEG = lines * 24
		end
		MH += LEG
		local H = HEAD + 16 + MH + 16 + 92 + 16 + BH + 52
		local cv = D.canvas(W, H, BG)
		header(cv, W, HEAD, r, "path report", r.image)
		D.box(cv, PAD, HEAD + 16, MW, MH, 0x101013, 1, 16)
		for _, q in ipairs(plan or {}) do
			local t = {}
			for i = 1, 7, 2 do local X, Y = at(q.r[i], q.r[i + 1]) t[#t + 1] = { math.clamp(X, PAD + 2, PAD + MW - 3), math.clamp(Y, HEAD + 18, HEAD + 13 + MH) } end
			D.quad(cv, t, q.wall and 0x4A4A55 or 0x2A2A31, q.wall and 0.55 or 0.5)
		end
		D.frame(cv, PAD, HEAD + 16, MW, MH, EDGE, 1, 16, 1)
		for i, p in ipairs(parts) do
			local c = HUES[(i - 1) % #HUES + 1]
			local lx, ly
			for _, q in ipairs(p.route) do
				local X, Y = at(q[1], q[2])
				if lx and math.abs(X - lx) + math.abs(Y - ly) < 90 then D.line(cv, lx, ly, X, Y, c, 0.9, 3) end
				lx, ly = X, Y
			end
			if lx then
				local X, Y = at(p.route[1][1], p.route[1][2])
				D.dot(cv, X, Y, 6, GREEN)
				D.dot(cv, lx, ly, 6, INK)
			end
			for _, k in ipairs(p.hurt) do local X, Y = at(k.x, k.z) D.dot(cv, X, Y, 4, RED) end
			for _, k in ipairs(p.pulls) do local X, Y = at(k.x, k.z) D.dot(cv, X, Y, 7, BLUE, 1, 2) end
		end
		for i, k in ipairs(rows) do
			local X, Y = at(k.k.x, k.k.z)
			local rad = math.clamp(8 + k.sec, 11, 30)
			D.dot(cv, X, Y, rad, GOLD, 0.25)
			D.dot(cv, X, Y, rad, GOLD, 1, 2)
			if i <= 8 then D.text(cv, tostring(i), X, Y - 10, 2, INK, "center") end
		end
		local lx = PAD + 14
		for _, l in ipairs({ { GREEN, "start" }, { INK, "end" }, { GOLD, "got stuck" }, { RED, "got hurt" }, { BLUE, "put back by the server" } }) do
			D.dot(cv, lx + 5, HEAD + MH - 2, 5, l[1])
			lx = D.text(cv, l[2], lx + 16, HEAD + MH - 11, 6, SOFT) + 18
		end
		lx = PAD + 14
		local ly_ = HEAD + MH - 2 - LEG
		for i, p in ipairs(#parts > 1 and parts or {}) do
			local n = D.width(p.name, 7) + 34
			if lx + n > PAD + MW - 14 and lx > PAD + 14 then lx = PAD + 14; ly_ += 24 end
			D.dot(cv, lx + 5, ly_, 5, HUES[(i - 1) % #HUES + 1])
			D.text(cv, p.name, lx + 16, ly_ - 9, 7, HUES[(i - 1) % #HUES + 1])
			lx += n
		end
		local y = HEAD + 16 + MH + 16
		-- numbers
		local lost, walked, plans, none, blinks, pulls, ms = 0, 0, 0, 0, 0, 0, 0
		for _, k in ipairs(rows) do lost += k.sec end
		for _, p in ipairs(parts) do walked += p.walked; plans += p.plans; none += p.noPlans; blinks += p.blinks; pulls += #p.pulls; ms = math.max(ms, p.planMs) end
		local nums = { { "STUCK", clock(lost), lost > 0 and GOLD or GREEN }, { "PLACES", tostring(#rows), #rows > 0 and GOLD or GREEN }, { "WALKED", short(walked), INK }, { "ROUTES", tostring(plans), INK }, { "NO WAY", tostring(none), none > 0 and RED or INK },
			{ "PLANNING", ms .. " ms", INK }, { "BLINKS", tostring(blinks), INK }, { "PUT BACK", tostring(pulls), pulls > 0 and RED or GREEN }, { "HITS", tostring(hits), hits > 0 and RED or GREEN } }
		D.box(cv, PAD, y, MW, 92, CARD, 1, 16)
		D.frame(cv, PAD, y, MW, 92, EDGE, 1, 16, 1)
		local each = MW / #nums
		for i, n in ipairs(nums) do
			D.text(cv, n[2], PAD + each * (i - 0.5), y + 22, 3, n[3], "center")
			D.text(cv, n[1], PAD + each * (i - 0.5), y + 55, 7, FAINT, "center")
		end
		y += 92 + 16
		-- where it got stuck
		local LW = 560
		D.box(cv, PAD, y, LW, BH, CARD, 1, 16)
		D.frame(cv, PAD, y, LW, BH, EDGE, 1, 16, 1)
		D.text(cv, "WHERE IT GOT STUCK", PAD + 20, y + 14, 7, FAINT)
		if #rows == 0 then D.text(cv, "Nowhere. It kept moving the whole way.", PAD + 20, y + 44, 1, GREEN) end
		for i = 1, math.min(#rows, 8) do
			local k, Y = rows[i].k, y + 44 + (i - 1) * 46
			D.dot(cv, PAD + 33, Y + 14, 13, GOLD, 0.2)
			D.dot(cv, PAD + 33, Y + 14, 13, GOLD, 1, 2)
			D.text(cv, tostring(i), PAD + 33, Y + 4, 2, INK, "center")
			D.text(cv, ("%s  at %d, %d"):format(k.room, k.x, k.z), PAD + 58, Y - 2, 2, INK)
			local often = (k.before or 0) > 0 and (" · %dx before%s"):format(k.before, k.ax and ", avoided now" or "") or " · first time here"
			D.text(cv, D.cut((#parts > 1 and rows[i].who .. " · " or "") .. ("after %s"):format(clock(k.t)) .. often, 6, LW - 130), PAD + 58, Y + 19, 6, SOFT)
			D.text(cv, clock(k.sec), PAD + LW - 20, Y + 3, 3, k.sec > 10 and RED or GOLD, "right")
		end
		-- time per room, and what hurt
		local RX, RW = PAD + LW + 16, MW - LW - 16
		D.box(cv, RX, y, RW, BH, CARD, 1, 16)
		D.frame(cv, RX, y, RW, BH, EDGE, 1, 16, 1)
		D.text(cv, "TIME PER ROOM", RX + 18, y + 14, 7, FAINT)
		local most = 1
		for _, o in ipairs(rooms) do most = math.max(most, o[2]) end
		for i = 1, math.min(#rooms, 9) do
			local Y = y + 42 + (i - 1) * 24
			D.text(cv, D.cut((string.gsub(rooms[i][1], "^the ", "")), 6, 96), RX + 18, Y, 6, SOFT)
			D.box(cv, RX + 122, Y + 4, RW - 206, 10, 0x24242A, 1, 5)
			D.box(cv, RX + 122, Y + 4, math.max(10, (RW - 206) * rooms[i][2] / most), 10, PURPLE, 1, 5)
			D.text(cv, clock(rooms[i][2]), RX + RW - 18, Y, 7, INK, "right")
		end
		local Y = y + 42 + math.max(1, math.min(#rooms, 9)) * 24 + 16
		D.text(cv, "WHAT HURT", RX + 18, Y, 7, FAINT)
		if #hl == 0 then D.text(cv, "Nothing at all.", RX + 18, Y + 24, 6, GREEN) end
		for i = 1, math.min(#hl, 5) do
			D.text(cv, D.cut(hl[i][1], 6, RW - 130), RX + 18, Y + 24 + (i - 1) * 22, 6, SOFT)
			D.text(cv, ("%dx  -%s"):format(hl[i][2], short(hl[i][3])), RX + RW - 18, Y + 24 + (i - 1) * 22, 7, RED, "right")
		end
		local foot = ("Walked at %s studs a second%s%s"):format(tostring(r.speed), r.grounded and ", floating was refused here" or "", (r.known or 0) > 0 and (" · %d known bad place%s avoided"):format(r.known, r.known == 1 and "" or "s") or "")
		D.text(cv, foot, PAD + 4, H - 34, 6, FAINT)
		D.text(cv, os.date("%d %b %Y  %H:%M", r.time), W - PAD - 4, H - 34, 6, FAINT, "right")
		return cv
	end
	E.drawWay = drawPath

	-- sending --------------------------------------------------------------------------------------------------------------------
	local function call(o)
		for _ = 1, 4 do
			local ok, r = pcall(ask, o)
			if not ok or type(r) ~= "table" then return nil, "no answer" end
			local code = tonumber(r.StatusCode) or 0
			if code == 429 then
				local d = json(r.Body)
				task.wait(math.clamp(tonumber(d and d.retry_after) or 2, 0.5, 30) + 0.2)
			elseif code >= 200 and code < 300 then return json(r.Body) or {}, nil
			else return nil, code == 404 and "Discord doesn't know that webhook" or code == 401 and "Discord doesn't accept that webhook" or code == 0 and "no connection" or "Discord answered " .. code end
		end
		return nil, "Discord is busy"
	end
	local function post(method, url, file, embed)
		local b = "kenan" .. string.gsub(HttpService:GenerateGUID(false), "%-", "")
		-- no embed: the message is the picture and nothing else
		local payload = { embeds = embed and { embed } or method == "PATCH" and {} or nil, attachments = { { id = 0, filename = "report.png" } }, allowed_mentions = { parse = {} } }
		if method == "POST" then payload.username = "Wrath" end
		local body = table.concat({ "--", b, "\r\nContent-Disposition: form-data; name=\"payload_json\"\r\nContent-Type: application/json\r\n\r\n", HttpService:JSONEncode(payload), "\r\n--", b,
			"\r\nContent-Disposition: form-data; name=\"files[0]\"; filename=\"report.png\"\r\nContent-Type: image/png\r\n\r\n", file, "\r\n--", b, "--\r\n" })
		return call({ Url = url, Method = method, Headers = { ["Content-Type"] = "multipart/form-data; boundary=" .. b }, Body = body })
	end
	local function embedFor(parts)                          -- for the path report; the run report says everything in its picture
		local r = parts[1]
		local lost, n = 0, 0
		for _, p in ipairs(parts) do for _, k in ipairs(p.stuck) do lost += k.sec; n += 1 end end
		return { title = ("%s · %s%s%s"):format(r.dungeon, r.diff, r.mod and r.mod ~= "None" and " · " .. r.mod or "", r.won and " · cleared in " .. clock(r.sec) or " · failed"),
			description = n == 0 and "Kept moving the whole way." or ("Got stuck in %d place%s, %s in all."):format(n, n == 1 and "" or "s", clock(lost)), color = n == 0 and GREEN or GOLD,
			image = { url = "attachment://report.png" }, footer = { text = "Wrath · path report" }, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ", r.time) }
	end
	local function union(a, b)
		local have = {}
		for _, p in ipairs(a) do have[p.uid] = true end
		for _, p in ipairs(b) do if type(p) == "table" and p.uid and not have[p.uid] then a[#a + 1] = p; have[p.uid] = true end end
		table.sort(a, function(p, q) return p.uid < q.uid end)
		return a
	end
	-- One message per run. `apart`: someone in the party isn't on this PC, so another Wrath may be reporting it too. The
	-- webhook's own name is where they find each other: it carries the run and the message that's already there. The parts
	-- travel inside the picture file itself.
	local function deliver(kind, hook, parts, plan, apart, turnNo)
		local id = string.sub((string.gsub(tostring(parts[1].id), "%W", "")), 1, 12)
		local function make()
			local cv = kind == "run" and drawRun(parts) or drawPath(parts, plan)
			return D.encode(cv, HttpService:JSONEncode(parts)), kind ~= "run" and embedFor(parts) or nil
		end
		local function merge(msg)
			local m = call({ Url = hook .. "/messages/" .. msg, Method = "GET" })
			local url = m and m.attachments and m.attachments[1] and m.attachments[1].url or m and m.embeds and m.embeds[1] and m.embeds[1].image and m.embeds[1].image.url
			local r = url and ask({ Url = url, Method = "GET" })
			local ok, note = pcall(function() return D.note(r.Body) end)
			local old = ok and note and json(note)
			if not old then return nil, "couldn't read the first report" end
			parts = union(parts, old)
			local file, embed = make()
			return post("PATCH", hook .. "/messages/" .. msg, file, embed)
		end
		local function theirs()
			local w = call({ Url = hook, Method = "GET" })
			local rid, msg = string.match(w and tostring(w.name) or "", "Wrath (%w+) (%d+)$")
			return rid == id and msg or nil
		end
		if apart then
			task.wait(turnNo * 7)
			local msg = theirs()
			if msg then return merge(msg) end
		end
		local file, embed = make()
		if apart then local msg = theirs() if msg then return merge(msg) end end          -- it may have come while this was drawn
		local m, err = post("POST", hook .. "?wait=true", file, embed)
		if m and apart and m.id then call({ Url = hook, Method = "PATCH", Headers = { ["Content-Type"] = "application/json" }, Body = HttpService:JSONEncode({ name = "Wrath " .. id .. " " .. tostring(m.id) }) }) end
		return m, err
	end
	E.deliver = deliver

	-- the accounts on this PC ----------------------------------------------------------------------------------------------------
	local me = LocalPlayer.UserId
	local function partFile(kind, id, uid) return ("%s/%s_%s_%s.json"):format(DIR, kind, id, tostring(uid)) end
	local function names()
		local ok, list = pcall(listfiles, DIR)
		local out = {}
		for _, f in ipairs(ok and type(list) == "table" and list or {}) do out[#out + 1] = string.match((string.gsub(f, "\\", "/")), "([^/]+)$") end
		return out
	end
	local function partsOf(kind, id)
		local out = {}
		for _, n in ipairs(names()) do
			if string.find(n, kind .. "_" .. id .. "_", 1, true) == 1 then
				local d = json(read(DIR .. "/" .. n))
				if d and d.uid then out[#out + 1] = d end
			end
		end
		table.sort(out, function(a, b) return a.uid < b.uid end)
		return out
	end
	local function sent(id) return read(DIR .. "/sent_" .. id .. ".txt") ~= nil end
	local function claim(id)                                  -- two clients may come at the same moment: the last to write it has it
		local f = DIR .. "/claim_" .. id .. ".txt"
		local who, at = string.match(read(f) or "", "^(%d+) (%d+)$")
		if who and tonumber(who) ~= me and os.time() - tonumber(at) < 60 then return false end
		pcall(writefile, f, me .. " " .. os.time())
		task.wait(0.4 + math.random() * 0.4)
		return string.match(read(f) or "", "^(%d+)") == tostring(me)
	end
	local function send(id, plan, apart, turnNo)
		if sent(id) or not claim(id) or sent(id) then return end
		local runs, paths = partsOf("run", id), partsOf("path", id)
		local ok = true
		if GS.sendRuns and E.goodHook(GS.hookRun) and #runs > 0 then
			GF.reportText = "drawing the run report"
			local n = #runs
			local good, m, err = pcall(deliver, "run", GS.hookRun, runs, nil, apart, turnNo)
			if not good then m, err = nil, "couldn't draw it: " .. tostring(m) end
			if not m then elog("run report: " .. tostring(err)) end
			ok = m ~= nil
			GF.reportText = m and ("sent, %d account%s"):format(n, n == 1 and "" or "s") or "not sent: " .. tostring(err)
		end
		local stuck = false
		for _, p in ipairs(paths) do if #p.stuck > 0 or #p.pulls > 0 then stuck = true end end
		if GS.sendPaths and E.goodHook(GS.hookPath) and #paths > 0 and (GS.pathWhen == "Every Run" or stuck) then
			GF.pathText = "drawing the path report"
			plan = plan or json(read(DIR .. "/plan_" .. id .. ".json") or "")
			for _, p in ipairs(paths) do p.image = runs[1] and runs[1].image; p.mod = runs[1] and runs[1].mod end
			local good, m, err = pcall(deliver, "path", GS.hookPath, paths, plan, apart, 0)
			if not good then m, err = nil, "couldn't draw it: " .. tostring(m) end
			if not m then elog("path report: " .. tostring(err)) end
			GF.pathText = m and "sent" or "not sent: " .. tostring(err)
		end
		if ok then pcall(writefile, DIR .. "/sent_" .. id .. ".txt", tostring(os.time())) end
	end
	E.sends = function() return E.goodHook(GS.hookRun) or E.goodHook(GS.hookPath) end
	E.mates = function()
		local mates, apart, order = {}, false, { me }
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				order[#order + 1] = p.UserId
				if E.party.noteOf(p.UserId) then mates[#mates + 1] = p.UserId else apart = GS.mergePCs end
			end
		end
		table.sort(order)
		return mates, apart, order
	end
	E.report = function(run, path)
		-- an account without a webhook of its own still hands in its part, for the one beside it that has one
		local can = ask ~= nil and E.sends()
		if not can and #E.mates() == 0 then return end
		run.sends, path.sends = can, can
		folder(CACHE .. "/kenan")
		folder(DIR)
		local id = string.sub((string.gsub(tostring(run.id), "%W", "")), 1, 40)
		pcall(writefile, partFile("run", id, me), HttpService:JSONEncode(run))
		pcall(writefile, partFile("path", id, me), HttpService:JSONEncode(path))
		if not can then GF.reportText = "handed in, another account sends it" return end
		local plan = GS.sendPaths and E.goodHook(GS.hookPath) and floorPlan() or nil
		if plan then pcall(writefile, DIR .. "/plan_" .. id .. ".json", HttpService:JSONEncode(plan)) end      -- in case the server closes first
		-- who else of this party is on this PC, and who isn't
		local mates, apart, order = E.mates()
		local mine = 0
		for _, u in ipairs(mates) do local n = E.party.noteOf(u, 60) if u < me and n and n.sends then mine += 1 end end
		-- the first of them sends, once the others' parts are there; the next one only if nothing came of that
		local t = os.clock()
		while os.clock() - t < (mine == 0 and 9 or 22 * mine) do
			if sent(id) then GF.reportText = "sent by another account" return end
			if mine == 0 then
				local n = 0
				for _, u in ipairs(mates) do if read(partFile("run", id, u)) then n += 1 end end
				if n == #mates then break end
			end
			task.wait(0.3)
		end
		send(id, plan, apart, math.max((table.find(order, me) or 1) - 1, 0))
	end
	-- left over from a server that was gone before its report was: sent from here
	E.sendLeft = function()
		local ids = {}
		local list = names()
		for _, n in ipairs(list) do
			local id = string.match(n, "^run_(%w+)_%d+%.json$")
			if id and not ids[id] then
				ids[id] = true
				local p = partsOf("run", id)
				local age = p[1] and os.time() - (p[1].time + p[1].sec) or 1e9
				if age > 86400 then
					for _, g in ipairs(list) do if string.find(g, id, 1, true) then pcall(delfile, DIR .. "/" .. g) end end
				elseif not sent(id) and age < 3600 then
					local k = 0
					for _, q in ipairs(p) do
						if q.uid == me then task.wait(k * 25) send(id, nil, false, 0) break end
						if q.sends ~= false then k += 1 end
					end
				end
			end
		end
	end
	task.spawn(function() task.wait(9) if E.alive() and (E.goodHook(GS.hookRun) or E.goodHook(GS.hookPath)) then pcall(E.sendLeft) end end)

	-- try it out with a made-up run, marked as a test
	E.testReport = function(kind)
		local hook = kind == "run" and GS.hookRun or GS.hookPath
		local function say(s) if kind == "run" then GF.reportText = s else GF.pathText = s end end
		if not ask then say("your executor can't send anything") return end
		if not E.goodHook(hook) then say("that's not a Discord webhook address") return end
		say("drawing a test")
		local st = E.dungeonStats("Desert Temple") or {}
		local l = {}
		for _, t in pairs(st.possibleDrops and st.possibleDrops.Insane or {}) do l[#l + 1] = t end
		table.sort(l, function(a, b) return (tonumber(a.chance) or 0) < (tonumber(b.chance) or 0) end)
		local part = { v = 1, id = "test", uid = me, name = LocalPlayer.Name, shown = LocalPlayer.DisplayName, class = E.class(), won = true, dungeon = "Desert Temple", diff = "Insane", mod = "None", image = st.imageId, sec = 94, time = os.time() }
		if kind == "run" then
			local drops = {}
			for i, t in ipairs({ { "worn", "Put on: better than what you wore" }, { "keep", "Kept until level 27: 34% better" }, { "sell", "Sold on the next lobby visit, 350 gold" }, { "keep", "Kept: your skills do more" } }) do
				local d = l[i * 4] or { name = "Test Item", rarity = "rare", itemType = "weapon", imageId = "" }
				drops[i] = { name = d.name, kind = tostring(d.itemType), rarity = string.lower(tostring(d.rarity)), image = tostring(d.imageId), sp = 12 * i, pp = 31 * i, hp = d.itemType ~= "weapon" and 65 * i or nil, up = 0, max = 4, level = 6 + i, sell = 350, todo = t[1], why = t[2], text = d.itemType == "ability" and E.saidBefore[d.name] or nil }
			end
			for k, v in pairs({ level = { E.stat("Level"), E.stat("Level") + 1 }, xp = 1840, gold = 2650, money = {}, kills = {}, drops = drops, dealt = 18400, taken = 120, healed = 0, low = 82, deaths = 0, runs = E.session.runs, next = "this is only a test" }) do part[k] = v end
		else
			local route = {}
			for i = 0, 60 do route[#route + 1] = { -i * 14, math.floor(math.sin(i / 6) * 45), i * 2 } end
			for k, v in pairs({ route = route, stuck = { { x = -420, z = 28, sec = 12, room = "room 3", t = 41, before = 2, ax = 1 }, { x = -210, z = -40, sec = 4.5, room = "room 1", t = 20, before = 0 } }, hurt = { { x = -600, z = 5, loss = 40, by = "a made-up attack", t = 70 } }, pulls = {},
				rooms = { { "room 1", 21 }, { "room 2", 26 }, { "room 3", 32 }, { "boss room", 15 } }, blinks = 2, plans = 34, planMs = 41, noPlans = 1, speed = 16, grounded = false, known = 1, idle = 3, walked = 1240 }) do part[k] = v end
		end
		local good, m, err = pcall(deliver, kind, hook, { part }, kind == "path" and floorPlan() or nil, false, 0)
		say(good and m and "test sent" or "not sent: " .. tostring(good and err or m))
	end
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
	local bind = "kenan_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Wrath listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	local bindName = "kenan_cam_" .. randomName()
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
	-- dungeons are private servers nobody can rejoin by id, so every way back goes through the lobby
	GF.rejoin = function() TeleportService:Teleport(LOBBY, LocalPlayer) end
	-- dropped from the server: rejoin. Moved or rejoined for any reason: load Wrath again on the other side.
	local queueTeleport = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	GF.canReload = queueTeleport ~= nil
	-- Every dungeon and lobby is a new server. What runs there is handed over right away, so it doesn't matter how the move
	-- comes about. It waits for the game, tries the download several times, and falls back on the copy it kept last time.
	local queued = false
	local BOOT = [[
local env = getgenv and getgenv() or _G
if game.GameId ~= 9931749389 or env.KenanBoot == game.JobId then return end
env.KenanBoot = game.JobId
if not game:IsLoaded() then game.Loaded:Wait() end
local me = game:GetService("Players").LocalPlayer
while not me do task.wait() me = game:GetService("Players").LocalPlayer end
local off = false
pcall(function() off = game:GetService("HttpService"):JSONDecode(readfile("GardenOfEden/kenan/config_" .. me.UserId .. ".json")).game.reload == false end)
if off then return end
local COPY = "GardenOfEden/kenan/last.lua"
for try = 1, 8 do
	local ok, src = pcall(function() return game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/wrath/main.lua") end)
	local fn = ok and type(src) == "string" and #src > 50000 and loadstring(src, "@GardenOfEden/wrath/main.lua")
	if fn then pcall(writefile, COPY, src) fn() return end
	if try == 4 and isfile and isfile(COPY) then
		fn = loadstring(readfile(COPY), "@GardenOfEden/wrath/main.lua")
		if fn then fn() return end
	end
	task.wait(try * 2)
end]]
	local function handOver()
		if queued or not GS.reload or not queueTeleport then return end
		queued = true
		pcall(queueTeleport, BOOT)
	end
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
				pcall(function() TeleportService:Teleport(LOBBY, LocalPlayer) end)
				task.wait(20)
			end
			rejoining = false
		end)
	end))

	-- settings: GardenOfEden/kenan/config_<your user id>.json in the executor workspace, one for each account, loaded on
	-- start, auto-saved. An account without one starts from the old shared config.json, minus what works differently now.
	local CONFIG_FILE = CACHE .. "/kenan/config_" .. tostring(LocalPlayer.UserId) .. ".json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/kenan") then makefolder(CACHE .. "/kenan") end
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(out))
	end
	GF.loadConfig = function(silent)
		local OLD = CACHE .. "/kenan/config.json"
		local from = isfile and readfile and (isfile(CONFIG_FILE) and CONFIG_FILE or isfile(OLD) and OLD)
		if not from then
			if silent then return false end
			error("no saved settings yet")
		end
		local data = HttpService:JSONDecode(readfile(from))
		if from == OLD then
			for _, k in ipairs({ "autoEquip", "dodge", "useQ", "useE", "swing", "healAt", "backOff" }) do if data.game then data.game[k] = nil end end
			if GF.markDirty then GF.markDirty() end
		end
		for k, v in pairs(data.game or {}) do
			if GS[k] ~= nil and type(GS[k]) == type(v) then GS[k] = v end
		end
		if E.loadReach then E.loadReach() end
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
-- Same tabs, sections and controls as the original ESP Suite panel.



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


-- Farm: the loop and what it earns
local function buildFarm(cols)
	local ap = Card(cols[1], "Autopilot", 1)
	ToggleRow(ap, 1, true, "Automate Everything", "Opens dungeons, clears them, replays, spends skill points and collects rewards", GS.autopilot, GF.setAutopilot, "autopilot")
	ToggleRow(ap, 2, false, "Full Auto", "Also picks the dungeon, difficulty and modifier by itself, and moves up as you level. In a party: the highest everyone can join", GS.fullAuto, GF.setFullAuto, "fullAuto")
	StatusRow(ap, 3, false, "Features", 1, GF.autoLine)
	StatusRow(ap, 4, false, "Doing", 0.5, GF.doingLine)
	SubLabel(ap, 5, "Left to you: selling, spending gold on upgrades and the bonus boss vote. Switching it off only switches off what it switched on.")

	local f = Card(cols[1], "Auto Farm", 2)
	Flag(f, 1, true, "Clear Dungeons", "Goes from room to room in any dungeon, fights everything and takes on the boss", "farm")
	StatusRow(f, 2, false, "Rooms", 0.5, GF.roomLine)
	StatusRow(f, 3, false, "Enemies", 0.5, GF.foeLine)
	Flag(f, 4, false, "Let Me Steer", "Pauses while you hold W, A, S or D", "yieldKeys")
	SubLabel(f, 5, "Works in every dungeon: it follows the rooms, doors and enemies it finds there.")

	local r = Card(cols[1], "Between Dungeons", 3)
	Flag(r, 1, true, "Auto Start", "Presses Start when you're the host", "autoStart")
	Flag(r, 2, false, "Auto Replay", "Plays the dungeon again with the game's own Auto Replay", "autoReplay")
	StatusRow(r, 3, false, "After This One", 0.5, function() return E.inLobby() and "-" or GF.replayText end)
	Flag(r, 4, false, "Auto Ready", "Readies up before a boss", "autoReady")
	Pick(r, 5, false, "Vote for the Bonus Boss", GF.VOTES, "bonusBoss", 170)
	ButtonRow(r, 6, { { "Start", "play", true, GF.startNow }, { "Replay", "rotate-ccw", false, GF.replayNow, true }, { "To Lobby", "log-out", false, GF.toLobby, true } })

	local s = Card(cols[2], "This Session", 1)
	StatusRow(s, 1, true, "Level", 1, GF.lifeLine)
	StatusRow(s, 2, false, "Next Level", 2, GF.levelEta)
	StatusRow(s, 3, false, "XP", 1, GF.xpLine)
	StatusRow(s, 4, false, "Gold", 1, GF.goldLine)
	StatusRow(s, 5, false, "Dungeons", 1, GF.runsLine)
	StatusRow(s, 6, false, "Time per Dungeon", 1, GF.timeLine)
	StatusRow(s, 7, false, "Enemies Beaten", 1, GF.killLine)
	StatusRow(s, 8, false, "Running for", 1, GF.lastedLine)
	ButtonRow(s, 9, { { "Start Over", "undo-2", false, GF.resetSession } })

	local q = Card(cols[2], "Next Dungeon", 2)
	Flag(q, 1, true, "Auto Open", "In the lobby: opens the dungeon below and starts it", "autoQueue")
	StatusRow(q, 2, false, "Would Play", 1, GF.choiceLine)
	StatusRow(q, 3, false, "Now", 0.5, function() return E.inLobby() and GF.queueText or "in a dungeon" end)
	Pick(q, 4, false, "Dungeon", GF.DUNGEONS, "dungeon", 200)
	Pick(q, 5, false, "Difficulty", GF.DIFFS, "difficulty", 200)
	Pick(q, 5, false, "Modifier", GF.MODS, "modifier", 200)
	StatusRow(q, 5, false, "Why", 1, function() return GF.whyText end)
	Num(q, 6, false, { "Stay This Many Levels Below Mine", 0, 20, GS.margin, "", 0 }, "margin")
	Flag(q, 7, false, "Private", "Nobody can join on their own", "private")
	Flag(q, 8, false, "Hardcore", "One life, better loot", "hardcore")
	Num(q, 9, false, { "Visit the Lobby Every (dungeons, 0 = never)", 0, 50, GS.lobbyEvery, "", 0 }, "lobbyEvery")
	ButtonRow(q, 10, { { "Open It Now", "play", true, GF.makeNow } })
	SubLabel(q, 11, "Full Auto goes over dungeon and difficulty: the hardest your level opens, unless its boss would nearly kill you, it was just lost twice, or an easier one earns clearly more. No Hit comes after five runs without a scratch. Without it, Best for My Level takes the hardest one your level allows. After losing twice it goes one step easier, and tries the harder one again after ten wins (three if they were easy).")
end

-- Combat: your class, how it moves and dodges, health
local function buildCombat(cols)
	local k = Card(cols[1], "Your Class", 1)
	StatusRow(k, 1, true, "Class", 2, GF.classLine)
	Pick(k, 2, false, "Play As", GF.CLASSES, "class", 170)
	StatusRow(k, 3, false, "Stance", 1, GF.styleLine)
	StatusRow(k, 3, false, "You Can", 1, GF.kitLine)
	StatusRow(k, 4, false, "Doing", 0.3, GF.doingLine)
	SubLabel(k, 5, "Auto-Detect goes by where your skill points are. It decides how you fight, which gear counts as better and where new points go.")

	local m = Card(cols[1], "Mage", 2)
	Num(m, 1, true, { "Keep Enemies Away (studs)", 6, 25, GS.keepAway, "", 0 }, "keepAway")
	SubLabel(m, 2, "Stands back at the distance your strongest ready skill needs, and moves off when something comes closer than this. Never goes in to hit with the staff.")

	local tr = Card(cols[1], "Gathering", 5)
	Flag(tr, 1, true, "Gather Enemies", "Runs past the groups until they follow in one bunch, then hits all of them. In a party the guardian does it, without one a warrior or mage", "train")
	Num(tr, 2, false, { "Gather at Most", 2, 25, GS.trainMost, "", 0 }, "trainMost")
	Num(tr, 3, false, { "Big Spells Wait for (enemies)", 1, 12, GS.bigHits, "", 0 }, "bigHits")
	StatusRow(tr, 4, false, "Right Now", 1, GF.trainLine)
	SubLabel(tr, 5, "Big spells are those with a wide area and a long cooldown, like Fire Bomb. They wait until that many can be hit, never longer than it pays off, and not for a boss. It gathers fewer after dying and more when it goes well.")

	local gu = Card(cols[1], "Guardian", 4)
	SubLabel(gu, 1, "The one in front: gathers the enemies, pulls them in with taunts, takes them off the others, and puts its barrier up when the group arrives. Gear goes by health, points go into stamina. Pick it above, or put most of your points into stamina.")

	local w = Card(cols[1], "Warrior", 4)
	Flag(w, 1, true, "Float Over Enemies", "Walks up, then rises just out of their reach once close, and swings from there", "float")
	Flag(w, 2, false, "Float Over Bosses", "Off: against a boss it stays on the ground, also when it floats over everything else", "floatBoss")
	Num(w, 3, false, { "Height (studs)", 3, 10, GS.floatHeight, "", 1 }, "floatHeight")
	SubLabel(w, 4, "When your hits don't arrive from up there it comes down bit by bit. If the server won't have it, it fights on the ground. Never over a giant boss whose body reaches up to where you stand.")

	local v = Card(cols[2], "Moving", 1)
	Num(v, 1, true, { "Walk Speed", 16, 20, GS.walkSpeed, "", 1 }, "walkSpeed")
	Num(v, 2, false, { "Blink (studs, 0 = never)", 0, 8, GS.blink, "", 0 }, "blink")
	StatusRow(v, 3, false, "Server", 1, GF.serverLine)
	SubLabel(v, 4, "16 is the game's own speed. Faster may be undone by the server; Wrath notices and goes slower by itself. A blink is a very short teleport, only for an attack it can't outrun.")

	local d = Card(cols[2], "Dodging", 2)
	Flag(d, 1, true, "Dodge Attacks", "Walks out of every marked area and out of the way of what flies, and into spots the game marks as safe", "dodge")
	Flag(d, 2, false, "Sidestep Swings", "Steps back when an enemy next to you starts its attack", "dodgeSwings")
	StatusRow(d, 3, false, "Times Hurt Here", 1, function() return tostring(GF.hurtCount) end)

	local h = Card(cols[2], "Health", 3)
	Num(h, 1, true, { "Heal Below (% health)", 0, 95, GS.healBelow, "%", 0 }, "healBelow")
	StatusRow(h, 1, false, "Healing", 1, GF.healLine)
	Num(h, 2, false, { "Back Off Below (% health)", 0, 80, GS.backOff, "%", 0 }, "backOff")
	SubLabel(h, 3, "Attacks come first. Below Heal Below, a heal goes in only while no attack is ready, with at least three attacks between two heals. Under about half of that it heals right away.")
end

-- Skills: what each one does and how it's used
local function buildSkills(cols)
	local a = Card(cols[1], "Skill in Q or E", 1)
	TextBlock(a, 1, 0.5, GF.skillLine(1))
	local b = Card(cols[1], "The Other One", 2)
	TextBlock(b, 1, 0.5, GF.skillLine(2))
	local n = Card(cols[1], "Right Now", 3)
	StatusRow(n, 1, true, "Last Choice", 0.2, function() return GF.nextText end)
	SubLabel(n, 2, "Every time something is ready, Wrath works out what each skill would really do to who's there, also how much they can still take, and how long its slot is gone afterwards. So quick ones go at few or weak enemies, big ones at groups and bosses, and a boost right before a big one.")

	local u = Card(cols[2], "Use", 1)
	Flag(u, 1, true, "Q", "Your Q skill", "useQ")
	Flag(u, 2, false, "E", "Your E skill", "useE")
	Flag(u, 3, false, "Weapon", "Warriors swing when something is close. Mages only without an attack skill", "swing")
	Flag(u, 4, false, "Both Skill Sets", "Fights with the stronger set and goes to the other for a heal, a boost that pays off, or a skill that does more to who's there right now", "useSets")

	local g = Card(cols[2], "Better Skills", 2)
	Flag(g, 1, true, "Auto Pick", "Plays whole fights through with everything you own and puts in what goes together best: alone one way, in a group another. Needs Auto Equip", "autoAbil")
	StatusRow(g, 2, false, "Last", 0.5, function() return GF.abilText end)
	TextBlock(g, 3, 1, function() return GF.loadoutText end)
	ButtonRow(g, 4, { { "Pick Now", "check", false, E.pickSkills } })

	local r = Card(cols[2], "Learned", 3)
	SubLabel(r, 1, "Wrath knows the shape and rough reach of all the game's skills, and corrects the distance, and how often each one really hits, from your own casts. All your accounts on this PC learn together.")
	ButtonRow(r, 2, { { "Forget It", "rotate-ccw", false, E.forgetReach } })
end

-- Party: who does what
local function buildParty(cols)
	local p = Card(cols[1], "The Group", 1)
	TextBlock(p, 1, 0.5, GF.partyText)

	local t = Card(cols[1], "Working Together", 2)
	Flag(t, 1, true, "Play as a Team", "Every Wrath in the group follows the same plan", "teamwork")
	Pick(t, 2, false, "Enemies", GF.SPLITS, "split", 170)
	Flag(t, 3, false, "Stay Together", "Waits for the others before the next room, and lets the warrior in front go first", "regroup")
	Flag(t, 4, false, "Heal Each Other", "Healers take turns, so two heals don't land at once", "partyHeal")
	Flag(t, 5, false, "Heal Up Before Bosses", "Everyone gathers at the best healer and gets healed before a boss, and between rooms when somebody is badly hurt", "healUp")
	SubLabel(t, 6, "Warriors in front, the one with the most stamina first. Mages spread out behind them. Automatic shares out small enemies and fights tough ones together.")

	local names = {}
	for _, q in ipairs(Players:GetPlayers()) do if q ~= LocalPlayer then names[#names + 1] = q.Name end end
	table.sort(names)
	local l = Card(cols[2], "Opening Dungeons Together", 1)
	Flag(l, 1, true, "Join the Leader", "In the lobby: goes into the leader's party by itself, from any server", "joinLeader")
	DropRow(l, 2, false, "Who Leads", E.party.pickFrom(), GS.leader ~= "" and GS.leader or E.party.AUTO, E.party.follow, 190)
	StatusRow(l, 2, false, "Leader", 1, GF.leaderLine)
	DropRow(l, 3, false, "Add a Friend", #names > 0 and names or { "nobody else here" }, nil, function(n) if n ~= "nobody else here" then E.party.add(n) end end, 190)
	StatusRow(l, 4, false, "Waits For", 1, GF.membersLine)
	Num(l, 5, false, { "Longest Wait (seconds)", 10, 180, GS.partyWait, "", 0 }, "partyWait")
	StatusRow(l, 6, false, "Now", 0.5, function() return E.inLobby() and GF.queueText or "in a dungeon" end)
	ButtonRow(l, 7, { { "Clear List", "undo-2", false, E.party.clear } })
	SubLabel(l, 8, "Automatic: of your accounts on this PC, the highest level one with Auto Open on, or with a dungeon you opened by hand, leads, and the others join it. The leader picks a dungeon everybody can enter, lets them in and starts once they're there. With friends on other PCs, they pick you under Who Leads and you add them here.")

	local c = Card(cols[2], "How They Stay in Touch", 2)
	StatusRow(c, 1, true, "Linked Clients", 1, GF.linkLine)
	SubLabel(c, 2, "The game tells everyone which skills are cast, so each Wrath knows the others' heals and cooldowns on any PC. Clients on the same PC also share a small file.")
end

-- Gear: wearing, selling, upgrading, skill points
local function buildGear(cols)
	local g = Card(cols[1], "What You Wear", 1)
	StatusRow(g, 1, true, "Weapon", 2, GF.wornLine(1))
	StatusRow(g, 2, false, "Chest", 2, GF.wornLine(2))
	StatusRow(g, 3, false, "Helmet", 2, GF.wornLine(3))
	StatusRow(g, 4, false, "Inventory", 2, GF.bagLine)
	Flag(g, 5, false, "Auto Equip Best", "Puts on anything better for your class as soon as you get it", "autoEquip")
	ButtonRow(g, 6, { { "Equip Better", "check", true, E.equipBetter }, { "Game's Pick", "undo-2", false, E.equipBest } })
	StatusRow(g, 7, false, "Last", 0.5, function() return GF.gearText end)

	local k = Card(cols[1], "Skill Points", 2)
	StatusRow(k, 1, true, "To Spend", 1, function() return tostring(E.value("skillPoints", 0)) end)
	Pick(k, 2, false, "Put Them Into", GF.SKILLS, "skillStat", 170)
	Flag(k, 3, false, "Auto Spend", "As soon as you get one", "autoSkill")
	ButtonRow(k, 4, { { "Spend Now", "check", false, E.spendPoints } })
	StatusRow(k, 5, false, "Last", 0.5, function() return GF.skillText end)
	SubLabel(k, 6, "Auto follows what you've already put your points into. Taking points back costs you in the game.")

	local s = Card(cols[2], "Selling", 1)
	Flag(s, 1, true, "Auto Sell", "In the lobby: sells what you can do without, going by what an item is without its upgrades", "sellAuto")
	Pick(s, 2, false, "Sell Up To", GF.SELL_UP_TO, "sellBelow", 150)
	Flag(s, 3, false, "Abilities Too", "Keeps only what you'd use, alone or in a group, and as many copies as that needs; skills a higher level opens if they're better. Spare copies are sold", "sellSkills")
	StatusRow(s, 4, false, "Would Sell", 0.5, function() return GF.junkText end)
	ButtonRow(s, 5, { { "Look First", "scan", false, GF.lookJunk }, { "Sell Now", "tag", true, E.sellJunk, true } })
	TextBlock(s, 6, 1, function() return GF.junkNames end)
	StatusRow(s, 7, false, "Last", 0.5, function() return GF.sellText end)
	SubLabel(s, 8, "Goes by stats, not rarity: what an item is without its upgrades and fully upgraded, against what you wear and can wear at your level. Kept: anything better, also for a higher level. Of every legendary each account keeps one; spare copies first go to one of your accounts that has none. Before anything is sold your other accounts get to ask for it, and what they ask for is traded, never sold. Sold items are gone for good.")

	local sh = Card(cols[2], "Between Your Accounts", 3)
	Flag(sh, 1, true, "Share Items", "In the lobby: an account asks another only for what it would really put on or use, and gets it in a trade", "shareItems")
	Flag(sh, 2, false, "Share Gold", "Keeps everyone's gear about equally upgraded: an account clearly ahead stops upgrading its own and gives its gold to the one furthest behind", "shareGold")
	StatusRow(sh, 3, false, "Right Now", 1, GF.shareLine)
	StatusRow(sh, 4, false, "Upgrades", 1, function() return GF.goldLine and GF.goldLine() or "-" end)
	StatusRow(sh, 5, false, "Knows", 3, GF.bagsLine)
	StatusRow(sh, 6, false, "Kept As It Is", 3, GF.promisedLine)
	TextBlock(sh, 7, 1, GF.shareLog)
	SubLabel(sh, 8, "A new piece goes to the account that gets the most out of it once fully upgraded: until then nobody wears or upgrades it. Epic and better ones for the other class also wait for somebody you play with. " .. "Only between your own accounts on this PC, standing in the same lobby. Items only when the other account would really use them (better than what it has, at its level), never something that's worn; gold only to the account whose gear is least upgraded, as much as it's short. The one who gets it accepts nothing but exactly what was agreed. Anyone else's trade request is left alone.")

	local u = Card(cols[2], "Upgrading", 2)
	Flag(u, 1, true, "Auto Upgrade", "Puts your gold into what you wear, in the power your class uses, also in dungeons. Auto Equip then picks by what a piece will be once upgraded", "upgradeGear")
	Num(u, 2, false, { "Always Keep (gold, or type it)", 0, 1000000, GS.keepGold, "", 0, onType = function() end }, "keepGold")
	ButtonRow(u, 3, { { "Upgrade Now", "gauge", false, E.upgradeWorn, true } })
	StatusRow(u, 4, false, "Last", 0.5, function() return GF.upgradeText end)
end

-- Rewards: daily reward, calendar, drops
local function buildRewards(cols)
	local d = Card(cols[1], "Daily Reward", 1)
	StatusRow(d, 1, true, "Next", 1, GF.dailyLine)
	Flag(d, 2, false, "Auto Collect", "Walks onto the pad when you're in the lobby and it's ready", "autoDaily")
	ButtonRow(d, 3, { { "Collect Now", "check", true, E.getDaily } })
	StatusRow(d, 4, false, "Last", 0.5, function() return GF.dailyText end)

	local c = Card(cols[1], "Christmas Calendar", 2)
	Flag(c, 1, true, "Auto Claim", "Today's free gift, in the lobby", "autoCalendar")
	ButtonRow(c, 2, { { "Claim Today's", "check", false, E.claimToday } })
	StatusRow(c, 3, false, "Last", 0.5, function() return GF.calendarText end)
	SubLabel(c, 4, "Missed days cost candy, so Wrath never opens those.")

	local p = Card(cols[2], "What It Can Drop", 1)
	TextBlock(p, 1, 2, function() return GF.dropsText end)
	SubLabel(p, 2, "The game's own chances for the dungeon you'd play next, rarest first.")
end

-- Display: what's drawn in the world, light, field of view, zoom
local function buildView(cols)
	local s = Card(cols[1], "Wrath's Plan", 0)
	Flag(s, 1, true, "Show the Way", "A purple neon line along the path it's walking", "showPath")
	Flag(s, 2, false, "Show Enemy Attacks", "The exact area of every attack: amber when it's announced, red when it hits", "showHits")

	local m = Card(cols[2], "Enemy Markers", 0)
	Flag(m, 1, true, "Show Enemies", "Through walls, with their health", "markers")
	Flag(m, 2, false, "Names", "Name, health and distance", "markNames")
	Flag(m, 3, false, "Glow", "An outline around them, red for the boss", "markGlow")
	Num(m, 4, false, { "Range (studs)", 50, 1000, GS.markRange, "", 0 }, "markRange")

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

-- Misc: keys, session, server and settings
local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "Farm Key", "Turns Clear Dungeons on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local af = Card(cols[1], "Away From Keyboard", 2)
	Flag(af, 1, true, "Anti-AFK", "Stops the 20 minute idle kick", "antiAfk")
	Flag(af, 2, false, "Auto Rejoin", "Goes back to the lobby when you're disconnected", "autoRejoin")
	Flag(af, 3, false, "Reload Wrath", GF.canReload and "Comes back by itself in every dungeon and lobby, with your settings" or "Your executor can't run scripts after a teleport", "reload")
	SubLabel(af, 4, "Every dungeon is a new server: without Reload Wrath the farm ends after one. It tries again when the download fails, and keeps a copy for when the site is down.")

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Wrath stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)
	ButtonRow(se, 5, { { "Rejoin Lobby", "rotate-ccw", false, GF.rejoin, true } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Every account has its own settings, and they load by themselves.")
end

-- Reports: the two webhooks
local function buildReports(cols)
	local r = Card(cols[1], "Run Report", 1)
	SecretRow(r, 1, true, "Webhook", "Where it's sent", "hookRun", E.goodHook)
	Flag(r, 2, false, "Send After Every Run", "A picture with everyone's kills, damage, XP and gold, every drop with its stats, and what was done with it", "sendRuns")
	StatusRow(r, 3, false, "Last", 0.5, function() return GF.reportText end)
	ButtonRow(r, 4, { { "Send a Test", "play", true, function() E.testReport("run") end } })
	SubLabel(r, 5, "Posts one picture with everything in it, no text. In Discord: channel settings, Integrations, Webhooks, New Webhook, Copy Webhook URL. Keep the address to yourself: anyone who has it can post there.")

	local p = Card(cols[2], "Path Report", 1)
	SecretRow(p, 1, true, "Webhook", "Can be another channel", "hookPath", E.goodHook)
	Flag(p, 2, false, "Send It", "A map of the way it took: where it got stuck and for how long, time per room, what hurt, what the server undid", "sendPaths")
	Pick(p, 3, false, "When", GF.PATHWHEN, "pathWhen", 200)
	StatusRow(p, 4, false, "Last", 0.5, function() return GF.pathText end)
	ButtonRow(p, 5, { { "Send a Test", "play", true, function() E.testReport("path") end } })
	SubLabel(p, 6, "Places it gets stuck in are remembered for all your accounts, and walked round from the third time on.")

	local m = Card(cols[1], "One Message per Run", 2)
	Flag(m, 1, true, "Merge With Other PCs", "When someone in your party plays on another PC: their Wrath adds its part to the same message", "mergePCs")
	SubLabel(m, 2, "Accounts on this PC always share one report; the address only has to be on one of them. For other PCs, use the same webhook on all of them; the webhook's name in Discord changes by itself, that's how they find the message.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "activity", name = "Farm", desc = "Open, clear and replay dungeons, and see what it earns you.", build = buildFarm },
	{ id = "combat", icon = "shield", name = "Combat", desc = "Your class, how it moves, dodges and stays alive.", build = buildCombat },
	{ id = "skills", icon = "gauge", name = "Skills", desc = "What your skills do, and how Wrath uses them.", build = buildSkills },
	{ id = "party", icon = "user", name = "Party", desc = "Who's in the group, who does what, and opening dungeons together.", build = buildParty },
	{ id = "gear", icon = "sliders-horizontal", name = "Gear", desc = "Best gear, skill points, selling and upgrading.", build = buildGear },
	{ id = "rewards", icon = "check", name = "Rewards", desc = "Daily reward, Christmas calendar and drop chances.", build = buildRewards },
	{ id = "reports", icon = "mail", name = "Reports", desc = "What every run brought, and how it went, sent to Discord.", build = buildReports },
	{ id = "view", icon = "monitor", name = "Display", desc = "The path, enemy attacks and markers, light and camera.", build = buildView },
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
	if GF.moneyLine then more[1] = { block(3, "Gold", 1)[1], GF.moneyLine } end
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
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Wrath is running"
		local d = short(doing, 52)
		if now[2].Text ~= d then now[2].Text = d end
		for _, m in pairs(more) do local v = short(tostring(m[2]() or "-"), 44) if m[1].Text ~= v then m[1].Text = v end end
		if GF.doingLine then
			local l = short(doing, 46) .. (GF.moneyLine and "    " .. short(tostring(GF.moneyLine() or "-"), 26) or "")
			if line.Text ~= l then
				line.Text = l
				css(dot, 0.4, { BackgroundColor3 = doing ~= "off" and doing ~= "in the lobby" and C.ink or C.g1 })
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
