-- Garden of Eden / Nightwatch (Deadline)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Nightwatch's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/eve/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/eve/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/eve") then makefolder(CACHE .. "/eve") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Nightwatch started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "nightwatch/assets/painting.jpg",
	painting_dim = "nightwatch/assets/painting-dim.jpg",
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

local GAME_TITLE = "Deadline"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Nightwatch] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Nightwatch makes is placed where the game's own scripts can look.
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
for _, n in ipairs({ "__nightwatch_unload", "__eve_unload" }) do if type(GENV[n]) == "function" then pcall(GENV[n]) end end
do
	local function unload() root:clean() end
	GENV.__nightwatch_unload = unload
	root:add(function() if GENV.__nightwatch_unload == unload then GENV.__nightwatch_unload = nil end end)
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
	local AR = 1.9819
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
	local brand = new("TextButton", { Text = "Nightwatch.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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
	local b = new("TextButton", { Text = "Nightwatch is hidden. Click here" .. (key and " or press " .. key or "") .. " to open it.", FontFace = F(SEMI), TextXAlignment = Enum.TextXAlignment.Center,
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
-- Ported from the original ESP Suite script. Everything except the ESP is the original code, nearly
-- line for line (only its UI calls were swapped for this window's). ESP changes are marked "ESP:".
local TOGGLES, S, CFG = {}, {}, nil      -- TOGGLES: key -> toggle on the open panel (to flip it from code)
local E = {}                             -- engine functions the panels call
do
local Lighting             = ref(game:GetService("Lighting"))
local ContextActionService = ref(game:GetService("ContextActionService"))
local CollectionService    = ref(game:GetService("CollectionService"))
local Workspace            = workspace
local LP                   = LocalPlayer

local PRESETS = {
	["Default"] = {
		Enemy    = Color3.fromRGB(255, 65, 65),
		Teammate = Color3.fromRGB(60, 175, 255),
	},
	["Neon Cyber"] = {
		Enemy    = Color3.fromRGB(255, 0, 140),
		Teammate = Color3.fromRGB(0, 255, 210),
	},
	["High Contrast"] = {
		Enemy    = Color3.fromRGB(255, 230, 0),
		Teammate = Color3.fromRGB(0, 140, 255),
	},
	["Stealth"] = {
		Enemy    = Color3.fromRGB(195, 70, 70),
		Teammate = Color3.fromRGB(75, 120, 170),
	},
}
local PRESET_ORDER = { "Default", "Neon Cyber", "High Contrast", "Stealth" }

local FULLBRIGHT_ORIG                        -- Lighting.Ambient before fullbright (kept here, not on Lighting)
CFG = {
	ToggleKey     = Enum.KeyCode.X,
	ShowUnknown   = true,                        -- players whose side isn't known yet: shown as Unknown
	ColorUnknown  = Color3.fromRGB(255, 170, 40),
	VisibleCheck  = false,                       -- enemies you can see right now get ColorVisible
	ColorVisible  = Color3.fromRGB(70, 255, 120),
	MenuKey       = Enum.KeyCode.RightShift,
	ActionName    = "ToggleESP",
	MenuAction    = "ToggleESPMenu",
	ShowBoxes     = true,
	ShowSkeletons = true,
	LineThickness = 1.5,

	ShowEnemies    = true,
	ShowTeammates  = true,
	ShowNames      = false,     -- ESP: each part of the overhead tag has its own toggle
	ShowTeamLabel  = false,
	ShowDistance   = true,
	ShowHealth     = true,
	ShowWeapon     = true,
	SkipSelf       = true,
	ThroughWalls   = true,
	UseTeamColor   = false,

	DistanceFilter = true,
	RangeFade      = true,
	MaxDistance    = 500,
	StrokeAlpha    = 0.20,
	FadeInTime     = 0.25,
	FadeOutTime    = 0.20,
	PulseDuration  = 3.0,

	ActivePreset   = "Default",
	ColorEnemy     = PRESETS["Default"].Enemy,
	ColorTeammate  = PRESETS["Default"].Teammate,

	TimeOverrideEnabled = false,
	ClockTime           = 14.0,
	FogOverrideEnabled  = false,
	FogEnd              = 400,
	SoundVizEnabled     = false,
	SoundVizMaxDist     = 250,

	AliveTag = "AliveCharacter",

	MiscModules = {
		{
			Name    = "Fullbright / Ambient Boost",
			Default = false,
			OnToggle = function(state)                 -- the original ambient is kept here, not on Lighting
				if state then
					if FULLBRIGHT_ORIG == nil then FULLBRIGHT_ORIG = Lighting.Ambient end
					Lighting.Ambient = Color3.fromRGB(185, 185, 185)
				elseif FULLBRIGHT_ORIG ~= nil then
					Lighting.Ambient = FULLBRIGHT_ORIG
					FULLBRIGHT_ORIG = nil
				end
			end,
		},
	},
}

local hlContainer = hidden("Folder")       -- its parent says whether Nightwatch is still running
root:add(hlContainer)
local vizFolder = hidden("Folder")         -- sound rings: adornments drawn in the world from the hidden container
root:add(vizFolder)

local enabled       = false
local pulseToken    = 0
local active        = {}
local ignoreSelf    = {}
local myUserId      = tostring(LP.UserId)
local idAttrNames   = { "userid", "UserId", "user_id", "PlayerId" }

local conns              = {}
local function syncMasterToggleUI(state)
	local tg = TOGGLES.esp
	if tg then tg.set(state) end
end

local function findAttribute(model, names)
	for i = 1, #names do
		local v = model:GetAttribute(names[i])
		if v ~= nil then return v end
	end
	for _, ch in ipairs(model:GetChildren()) do
		for i = 1, #names do
			local v = ch:GetAttribute(names[i])
			if v ~= nil then return v end
		end
	end
	return nil
end

-- ESP: cached per rig (it was looked up from scratch several times per player per frame).
-- Deadline's root part is "humanoid_root_part".
local rootCache = setmetatable({}, { __mode = "k" })
local function getModelRoot(model)
	if not model or not model:IsA("Model") then return nil end
	local r = rootCache[model]
	if r and r.Parent then return r end
	r = model.PrimaryPart
		or model:FindFirstChild("humanoid_root_part")
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Head")
		or model:FindFirstChildWhichIsA("BasePart")
		or model:FindFirstChildWhichIsA("BasePart", true)
	rootCache[model] = r
	return r
end

local function getCameraOrigin()
	local cam = Workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position
	end
	local charRoot = LP.Character and getModelRoot(LP.Character)
	return charRoot and charRoot.Position or Vector3.zero
end

local function getDistanceToModel(model)
	local root = getModelRoot(model)
	if not root then return math.huge end
	return (root.Position - getCameraOrigin()).Magnitude
end

local listedRig                                 -- set by the player registry below
local function isMyModel(model)
	if not CFG.SkipSelf or listedRig(model) then return false end     -- a rig the game lists as another player is never yours
	if ignoreSelf[model] then return true end

	if LP.Character and (model == LP.Character or model:IsDescendantOf(LP.Character)) then
		ignoreSelf[model] = true
		return true
	end

	-- ESP: Deadline's rigs are all named "StarterCharacter" and LP.Character isn't one of them, so
	-- also treat as yours the rig your camera follows, or any rig right at the camera (first person).
	local cam = Workspace.CurrentCamera
	local subj = cam and cam.CameraSubject
	if subj and (subj == model or subj:IsDescendantOf(model)) then
		return true
	end
	local root = getModelRoot(model)
	if cam and root and (root.Position - cam.CFrame.Position).Magnitude < 4 then
		return true
	end

	local uid = findAttribute(model, idAttrNames)
	if uid ~= nil and tostring(uid) == myUserId then
		ignoreSelf[model] = true
		return true
	end

	return false
end

local function resolveModelOwner(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr end

	local uid = findAttribute(model, idAttrNames)
	if uid ~= nil then
		local numId = tonumber(uid)
		if numId then
			return Players:GetPlayerByUserId(numId)
		end
	end

	return nil
end

local function safeResolveOwner(model)
	if resolveModelOwner then
		local ok, res = pcall(resolveModelOwner, model)
		if ok and res then return res end
	end

	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr end

	local byName = Players:FindFirstChild(model.Name)
	if byName and byName:IsA("Player") then return byName end

	local userIdAttr = model:GetAttribute("UserId") or model:GetAttribute("OwnerId") or model:GetAttribute("PlayerId")
	if userIdAttr then
		return Players:GetPlayerByUserId(tonumber(userIdAttr))
	end

	return nil
end

-- ESP: teams come from Deadline itself. Its client keeps a controller table per rig in script memory:
-- humanoid_root_part identifies the rig and is_player_friendly is true for your team; another table
-- pairs ingame_id (the rig's number) with its Player.
--  * Fast path: every rig has its own network channel (ReplicatedStorage.actions.replication_streams.<rig
--    number>). The game's handler for it is read with getconnections + debug.getupvalues to reach that
--    rig's controller directly - no memory scan, right when the rig appears.
--  * Fallback: a getgc() pass, at most every 5 s and only while some rig is still unknown.
--  * is_player_friendly is read live from the controller, so team scrambles show up straight away.
local rigCtl = setmetatable({}, { __mode = "k" })       -- rig model -> controller table
local rigOwner = {}                                       -- rig number (string) -> Player
local Reg                                                 -- the player registry, below
local gcBusy, gcLastFull, gcWanted = false, -100, true
local fastWorks                                           -- nil until known; printed once
local function isController(t) return type(t) == "table" and rawget(t, "is_player_friendly") ~= nil end
local function adoptController(t, chars)
	local root = rawget(t, "humanoid_root_part")
	if typeof(root) == "Instance" then
		local rig = root.Parent
		if rig and rig.Parent == chars then rigCtl[rig] = t end
	end
end
local function adoptOwner(t)
	local id, plr = rawget(t, "ingame_id"), rawget(t, "player")
	if id ~= nil and typeof(plr) == "Instance" then rigOwner[tostring(id)] = plr end
end

-- fast path ----------------------------------------------------------------------------------------
local streamsFolder
local function streamOf(model)
	if not (streamsFolder and streamsFolder.Parent) then
		local actions = ReplicatedStorage:FindFirstChild("actions")
		streamsFolder = actions and actions:FindFirstChild("replication_streams")
	end
	return streamsFolder and streamsFolder:FindFirstChild(model.Name)
end
-- look through a function's upvalues (and one level into the tables / functions they hold)
local function controllerIn(fn, depth, seen)
	if depth > 2 or seen[fn] then return nil end
	seen[fn] = true
	local ok, ups = pcall(debug.getupvalues, fn)
	if not ok or type(ups) ~= "table" then return nil end
	for _, v in pairs(ups) do
		if type(v) == "table" then
			if isController(v) then return v end
			if rawget(v, "ingame_id") ~= nil then adoptOwner(v) end
			if not seen[v] then
				seen[v] = true
				local c = 0
				for _, w in next, v do
					c += 1
					if c > 64 then break end
					if isController(w) then return w end
					if type(w) == "table" and rawget(w, "ingame_id") ~= nil then adoptOwner(w) end
				end
			end
		elseif type(v) == "function" then
			local r = controllerIn(v, depth + 1, seen)
			if r then return r end
		end
	end
	return nil
end
local nextTry = setmetatable({}, { __mode = "k" })       -- rig -> time of the next fast-path attempt
local function fastLookup(model)
	if not (getconnections and debug and debug.getupvalues) then return nil end
	local now = os.clock()
	if now < (nextTry[model] or 0) then return nil end
	nextTry[model] = now + 1
	local remote = streamOf(model)
	if not remote then return nil end
	local ok, list = pcall(getconnections, remote.OnClientEvent)
	if not ok or type(list) ~= "table" then return nil end
	for _, c in ipairs(list) do
		local fn = c.Function
		if type(fn) == "function" then
			local t = controllerIn(fn, 0, {})
			if t then return t end
		end
	end
	return nil
end

-- fallback: one getgc pass ---------------------------------------------------------------------------
local function fullMemoryScan(chars)
	local ok, objs = pcall(getgc, true)
	if not ok then return end
	for i, t in ipairs(objs) do
		if type(t) == "table" then
			if rawget(t, "is_player_friendly") ~= nil then adoptController(t, chars)
			elseif rawget(t, "ingame_id") ~= nil then adoptOwner(t) end
		end
		if i % 8000 == 0 then task.wait() end               -- spread the walk over frames
	end
	gcLastFull = os.clock()
end
task.spawn(function()
	while hlContainer.Parent do
		if enabled and gcWanted and Reg.source ~= "game registry" and not gcBusy and getgc and os.clock() - gcLastFull > 5 then
			gcBusy, gcWanted = true, false
			local chars = Workspace:FindFirstChild("characters")
			if chars then
				local missing = false
				for _, m in ipairs(chars:GetChildren()) do
					if m:IsA("Model") and not rigCtl[m] and not isMyModel(m) then missing = true; break end
				end
				if missing then pcall(fullMemoryScan, chars) end
			end
			gcBusy = false
		end
		task.wait(0.5)
	end
end)

-- PLAYER REGISTRY ----------------------------------------------------------------------------------------
-- The authoritative source: Deadline's own replicator (ReplicatedStorage.client.controller.dl_replicator).
--   * u40 = { controller, ... }        every loaded, living player. It's REPLACED by a new table on each death,
--                                      so it has to be read from the script's variable, never kept.
--   * u41 = { [UserId] = controller }  only players still loading in (they move to u40 once loaded).
--   * u43 = your own team id, set from the server's team updates.
--   * controller.character / .replicated_team / .dead / .user_id / .player_name = the rig and who it is
-- The handler for team changes captures exactly those: (LocalPlayer, u43, u40, u41). It's found once in script
-- memory by that shape, then its captured variables are read live. Friend or foe is the same comparison the game
-- makes for its own friendly tags: controller.replicated_team == u43. Read only, nothing is hooked.
Reg = { fn = nil, myTeam = nil, byRig = {}, gone = setmetatable({}, { __mode = "k" }), count = 0,
	scanning = false, nextScan = 0, scans = 0, source = "starting" }
local TEAM_PATTERN = "^%d+%.%d+$"
local function isTeamId(v) return (type(v) == "string" or type(v) == "number") and string.match(tostring(v), TEAM_PATTERN) ~= nil end
local function regCaptures(fn)
	local ok, a, b, c, d, e = pcall(function()
		local u = debug.getupvalues(fn)
		return u[1], u[2], u[3], u[4], u[5]
	end)
	if ok and a == LP and isTeamId(b) and type(c) == "table" and type(d) == "table" and e == nil then return b, c, d end
	return nil
end
local function regScan()
	if Reg.scanning or not (getgc and debug and debug.getupvalues and debug.info) then return end
	Reg.scanning = true
	Reg.scans += 1
	local ok, objs = pcall(getgc)
	if ok and type(objs) == "table" then
		for i, f in ipairs(objs) do
			if type(f) == "function" then
				local okI, src = pcall(debug.info, f, "s")
				if okI and type(src) == "string" and string.find(src, "dl_replicator", 1, true) and regCaptures(f) then
					Reg.fn = f
					elog("team registry: connected to the game's player list")
					break
				end
			end
			if i % 8000 == 0 then task.wait() end
		end
	end
	if not Reg.fn and Reg.scans == 5 then elog("team registry: the game's player list wasn't found, using the slower lookup") end
	Reg.scanning = false
end
local function regRefresh()
	local team, loaded, loading
	if Reg.fn then team, loaded, loading = regCaptures(Reg.fn) end
	if not team then
		Reg.byRig, Reg.count, Reg.myTeam = {}, 0, nil
		Reg.source = "fallback"
		return
	end
	Reg.myTeam = tostring(team)
	local byRig, n = {}, 0
	local function add(ctl)
		if type(ctl) ~= "table" then return end
		local ch = rawget(ctl, "character")
		if typeof(ch) ~= "Instance" then return end
		if rawget(ctl, "dead") then Reg.gone[ch] = true return end
		if not ch.Parent or byRig[ch] then return end
		byRig[ch] = ctl
		rigCtl[ch] = ctl
		Reg.gone[ch] = nil
		n += 1
	end
	for _, ctl in pairs(loaded) do add(ctl) end
	for _, ctl in pairs(loading) do add(ctl) end
	-- a rig that was listed and isn't any more has died: it must not linger as anyone's
	for ch in pairs(Reg.byRig) do if not byRig[ch] then Reg.gone[ch] = true end end
	Reg.byRig, Reg.count, Reg.source = byRig, n, "game registry"
end
task.spawn(function()
	while hlContainer.Parent do
		if not Reg.fn and os.clock() >= Reg.nextScan then
			Reg.nextScan = os.clock() + (Reg.scans < 5 and 3 or 15)
			local ok, err = pcall(regScan)
			if not ok then Reg.scanning = false; elog("team registry error: " .. tostring(err)) end
		end
		pcall(regRefresh)
		task.wait(0.1)
	end
end)
listedRig = function(model) return Reg.byRig[model] ~= nil or Reg.gone[model] == true end
-- side of a rig: "enemy" / "ally" / "dead" / "unknown", plus the controller when the game has one
local function regSide(model)
	local ctl = Reg.byRig[model]
	if ctl then
		if rawget(ctl, "dead") then return "dead", ctl end
		local team = rawget(ctl, "replicated_team")
		if team ~= nil and Reg.myTeam then return (tostring(team) == Reg.myTeam) and "ally" or "enemy", ctl end
		return "unknown", ctl
	end
	if Reg.gone[model] then return "dead", nil end
	return nil, nil
end

-- ESP: which team every player is on, from the game's team chat: TextChatService.TextChannels has one
-- channel per team, named by the team's id ("360420.81025792006" = ANTO, "566519.5557870505" = SYNO),
-- with a TextSource for each member. Read from instances, so it needs no memory access and follows
-- team changes within a second.
local TextChatService = ref(game:GetService("TextChatService"))
local teamOfUser, myTeamId = {}, nil
local function refreshTeams()
	local folder = TextChatService:FindFirstChild("TextChannels")
	table.clear(teamOfUser)
	if folder then
		for _, ch in ipairs(folder:GetChildren()) do
			-- team channels are named by the team id ("360420.81025792006"); other numeric channels (squads)
			-- would otherwise overwrite a player's team
			if ch:IsA("TextChannel") and string.match(ch.Name, "^%d+%.%d+$") then
				for _, src in ipairs(ch:GetChildren()) do
					if src:IsA("TextSource") then teamOfUser[src.UserId] = ch.Name end
				end
			end
		end
	end
	myTeamId = teamOfUser[LP.UserId]
end
pcall(refreshTeams)
task.spawn(function()
	while hlContainer.Parent do
		task.wait(1)
		pcall(refreshTeams)
	end
end)
-- team names from the game's own module (ANTO / SYNO), cached per id
local teamsModule, teamNameCache = nil, {}
local function teamName(id)
	if id == nil then return nil end
	local n = teamNameCache[id]
	if n then return n end
	if teamsModule == nil then
		local ok, m = pcall(function() return require(ReplicatedStorage.module.teams) end)
		teamsModule = ok and m or false
	end
	local ok, name = pcall(function() return teamsModule and teamsModule.team_name(id) end)
	n = (ok and type(name) == "string") and name or "Team"
	teamNameCache[id] = n
	return n
end
-- a rig's team id: the game's controller says which team the rig is on (replicated_team); otherwise the
-- owner's team chat channel
local function rigTeam(model, owner)
	local t = rigCtl[model]
	local team = t and rawget(t, "replicated_team")
	if team == nil then
		local uid = (t and rawget(t, "user_id")) or (owner and owner.UserId)
		if uid then team = teamOfUser[uid] end
	end
	return team ~= nil and tostring(team) or nil
end

-- the weapon a rig is holding: the controller keeps each player's loadout in worker_thread_weapons
-- (data[id].name) and the equipped id beside it; the game's own display-name rules give the shown name
local weaponNameFn, weaponNameCache = nil, {}
local function prettyWeapon(raw)
	local n = weaponNameCache[raw]
	if n then return n end
	if weaponNameFn == nil then
		local ok, m = pcall(function() return require(ReplicatedStorage.class.ItemBuild.util.get_weapon_display_name) end)
		weaponNameFn = ok and type(m) == "table" and m.get_weapon_display_name or false
	end
	local ok, name = false, nil
	if weaponNameFn then ok, name = pcall(weaponNameFn, raw, nil, raw) end
	n = (ok and type(name) == "string" and name ~= "") and name or (raw:gsub("_", " "))
	weaponNameCache[raw] = n
	return n
end
local function rigWeapon(model)
	local t = rigCtl[model]
	local w = t and rawget(t, "worker_thread_weapons")
	if type(w) ~= "table" then return nil end
	local id, data = rawget(w, "equipped"), rawget(w, "data")
	local e = id ~= nil and type(data) == "table" and data[id]
	local raw = type(e) == "table" and rawget(e, "name")
	return type(raw) == "string" and prettyWeapon(raw) or nil
end

-- your team, exactly as the game has it: dl_replicator keeps it in a local (u43, set from the server's
-- team updates) and every controller's set_tag_visible compares it with the controller's replicated_team
-- to decide friend or foe. It's one of set_tag_visible's upvalues, read with debug.getupvalues (read only,
-- nothing is hooked or changed). Re-read once a second, so team switches are picked up.
local gameTeamCache, gameTeamAt = nil, -10
local function gameLocalTeam()
	if Reg.myTeam then return Reg.myTeam end
	local now = os.clock()
	if now - gameTeamAt < 1 then return gameTeamCache end
	gameTeamAt = now
	local getups = debug and debug.getupvalues
	if not getups then return gameTeamCache end
	for _, t in pairs(rigCtl) do
		local okF, fn = pcall(function() return t.set_tag_visible end)
		if okF and type(fn) == "function" then
			local okU, ups = pcall(getups, fn)
			if okU and type(ups) == "table" then
				for _, v in pairs(ups) do
					if (type(v) == "string" or type(v) == "number") and string.match(tostring(v), "^%d+%.%d+$") then
						gameTeamCache = tostring(v)
						return gameTeamCache
					end
				end
			end
			break
		end
	end
	return gameTeamCache
end
E.localTeam = gameLocalTeam

-- true / false, or nil while this rig's side isn't known yet
-- (the game creates every controller with is_player_friendly = true and only sets the real value later,
-- so that flag is only trusted when there are no teams at all, e.g. free-for-all modes)
local function memFriendly(model, owner)
	local side, rctl = regSide(model)
	if side == "ally" then return true end
	if side == "enemy" then return false end
	if rctl or Reg.source == "game registry" then return nil end
	local t = rigCtl[model]
	if not t then
		t = fastLookup(model)
		if t then
			rigCtl[model] = t
			if fastWorks == nil then fastWorks = true; elog("team lookup: fast path (network handler)") end
		end
	end
	-- the game's own test: your team (u43) == the rig's replicated_team
	local gt = gameLocalTeam()
	local rt = t and rawget(t, "replicated_team")
	if gt and rt ~= nil then return tostring(rt) == gt end
	local team = rigTeam(model, owner)
	local mine = gt or myTeamId
	if team and mine then return team == mine end
	if t and myTeamId == nil and next(teamOfUser) == nil then
		local f = rawget(t, "is_player_friendly")
		if f ~= nil then return f == true end
	end
	if not t then gcWanted = true end
	return nil
end

-- owner / name are looked up once per rig; the side is read live
local relCache = setmetatable({}, { __mode = "k" })
local function getTeamRelation(model)
	local rctl = Reg.byRig[model]
	if rctl then
		-- the game's own record: who this is and which side, read live (nothing cached)
		local uid = rawget(rctl, "user_id")
		local plr = uid and Players:GetPlayerByUserId(uid)
		local f = memFriendly(model, plr)
		local side = (f == nil and "Unknown") or (f and "Ally" or "Enemy")
		local tn = teamName(rawget(rctl, "replicated_team") ~= nil and tostring(rawget(rctl, "replicated_team")) or nil)
		local name = (plr and plr.DisplayName) or rawget(rctl, "player_name") or (uid == nil and "Bot") or model.Name
		local tColor = plr and plr.Team and plr.TeamColor and plr.TeamColor.Color or nil
		return f == true, tColor, name, tn and (side .. " · " .. tn) or side, f ~= nil
	end
	local c = relCache[model]
	if not c then
		c = { owner = safeResolveOwner(model) }               -- never by rig number: the game reuses them
		relCache[model] = c
	end
	if not c.owner then
		local t = rigCtl[model]
		local uid = t and rawget(t, "user_id")
		if not c.owner and uid then c.owner = Players:GetPlayerByUserId(uid) end
	end
	local owner = c.owner
	local f = memFriendly(model, owner)
	local tColor = owner and owner.Team and owner.TeamColor and owner.TeamColor.Color or nil
	local side = (f == nil and "Unknown") or (f and "Ally" or "Enemy")
	local tn = teamName(rigTeam(model, owner))
	local name = (owner and owner.DisplayName) or (rigCtl[model] and rawget(rigCtl[model], "user_id") == nil and "Bot") or model.Name
	return f == true, tColor, name, tn and (side .. " · " .. tn) or side, f ~= nil
end

local function countActive()
	local n = 0
	for _ in pairs(active) do
		n += 1
	end
	return n
end

-- a block of its own: Luau allows 200 locals per function, and Potassium counts every one of them
local applyTagParts, clearAll, refreshFolders, scan, setEnabled, triggerTacticalPulse
do
local function removeESP(model)
	local entry = active[model]
	if not entry then return end
	active[model] = nil
	entry.gui:Destroy()
end

local function computeFillColor(model)
	local isTeammate, teamColor, _, _, known = getTeamRelation(model)
	if not known then return CFG.ColorUnknown end
	if CFG.UseTeamColor and teamColor then return teamColor end
	return isTeammate and CFG.ColorTeammate or CFG.ColorEnemy
end

-- ESP: can you see this rig right now? A ray from the camera to the head (or root), ignoring the effects
-- folder, your own rigs and your character. Run 8 times a second per player, not every frame.
local visParams = RaycastParams.new()
visParams.FilterType = Enum.RaycastFilterType.Exclude
local visFilterAt = -10
local function rigVisible(model, camPos, now)
	if now - visFilterAt > 1 then
		visFilterAt = now
		local list = {}
		local ign = Workspace:FindFirstChild("ignore")
		if ign then list[#list + 1] = ign end
		local chars = Workspace:FindFirstChild("characters")
		if chars then for _, m in ipairs(chars:GetChildren()) do if isMyModel(m) then list[#list + 1] = m end end end
		if LP.Character then list[#list + 1] = LP.Character end
		visParams.FilterDescendantsInstances = list
	end
	local part = model:FindFirstChild("head") or getModelRoot(model)
	if not part then return false end
	local hit = Workspace:Raycast(camPos, part.Position - camPos, visParams)
	return hit == nil or hit.Instance:IsDescendantOf(model)
end

-- ESP: the tag is drawn when any of its parts is on
local function tagsWanted()
	return CFG.ShowNames or CFG.ShowTeamLabel or CFG.ShowDistance or CFG.ShowHealth or CFG.ShowWeapon
end

-- BOXES AND SKELETONS: plain frames on the screen, so there's no limit on how many players are drawn (Roblox
-- stops at 31 Highlights). A rig has six body parts, so its skeleton is ten lines: head to neck, neck to hips,
-- and for each limb a link to its joint and the limb itself. The box fits the same points, so it follows
-- crouching, lying down and leaning.
local espGui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 980 })
root:add(espGui)
local LIMBS = { { "left_arm_vis", true }, { "right_arm_vis", true }, { "left_leg_vis", false }, { "right_leg_vis", false } }
local BONES = 10
-- half of a part along one of its axes; the longest one unless an axis is given
local function halfAxis(part, toward)
	local s, cf = part.Size, part.CFrame
	local x, y, z = cf.RightVector, cf.UpVector, cf.LookVector
	if toward then                                         -- the axis that points most at something (torso to head)
		local dx, dy, dz = x:Dot(toward), y:Dot(toward), z:Dot(toward)
		local ax, ay, az = math.abs(dx), math.abs(dy), math.abs(dz)
		if ay >= ax and ay >= az then return y * (s.Y / 2 * (dy < 0 and -1 or 1)) end
		if ax >= az then return x * (s.X / 2 * (dx < 0 and -1 or 1)) end
		return z * (s.Z / 2 * (dz < 0 and -1 or 1))
	end
	if s.Y >= s.X and s.Y >= s.Z then return y * (s.Y / 2) end
	if s.X >= s.Z then return x * (s.X / 2) end
	return z * (s.Z / 2)
end
-- the rig's points: pts[1..n] and the bones as pairs of indexes into it
local function rigPoints(entry, model)
	local parts = entry.parts
	if not parts or not (parts.head and parts.head.Parent == model and parts.torso and parts.torso.Parent == model) then
		parts = { head = model:FindFirstChild("head") or model:FindFirstChild("Head"), torso = model:FindFirstChild("torso") or model:FindFirstChild("Torso") }
		for i, l in ipairs(LIMBS) do parts[i] = model:FindFirstChild(l[1]) end
		entry.parts = parts
	end
	local head, torso = parts.head, parts.torso
	if not (head and torso) then return nil end
	local tp, hp = torso.Position, head.Position
	local up = halfAxis(torso, hp - tp)
	local neck, hips = tp + up, tp - up
	local top = hp + halfAxis(head, hp - tp)
	local pts, bones = { hp, neck, hips, top }, { 1, 2, 2, 3 }
	for i, l in ipairs(LIMBS) do
		local part = parts[i]
		if part == nil or part.Parent ~= model then part = model:FindFirstChild(l[1]); parts[i] = part end
		if part then
			local h, p = halfAxis(part), part.Position
			local a, b = p + h, p - h
			local joint = l[2] and neck or hips
			if (a - joint).Magnitude > (b - joint).Magnitude then a, b = b, a end     -- a = shoulder / hip, b = hand / foot
			local n = #pts
			pts[n + 1], pts[n + 2] = a, b
			local k = #bones
			bones[k + 1], bones[k + 2], bones[k + 3], bones[k + 4] = l[2] and 2 or 3, n + 1, n + 1, n + 2
		end
	end
	return pts, bones
end

local function label(parent, order, height, size, font, col)
	local l = Instance.new("TextLabel")
	l.Size, l.BackgroundTransparency, l.Font, l.TextSize = UDim2.new(1, 0, 0, height), 1, font, size
	l.TextColor3, l.TextStrokeTransparency, l.LayoutOrder, l.Text = col, 0.35, order, ""
	l.Parent = parent
	return l
end
local function createEntry()
	local holder = Instance.new("Folder")
	holder.Parent = espGui
	local e = { gui = holder, bones = {}, fadeFactor = 0, dist = 0 }
	local box = Instance.new("Frame")
	box.BackgroundTransparency, box.BorderSizePixel, box.Visible = 1, 0, false
	box.Parent = holder
	local st = Instance.new("UIStroke")
	st.LineJoinMode, st.ApplyStrokeMode = Enum.LineJoinMode.Miter, Enum.ApplyStrokeMode.Border
	st.Parent = box
	e.box, e.boxStroke = box, st
	for i = 1, BONES do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.BorderSizePixel, f.Visible = Vector2.new(0.5, 0.5), 0, false
		f.Parent = holder
		e.bones[i] = f
	end
	local tag = Instance.new("Frame")
	tag.AnchorPoint, tag.Size, tag.BackgroundTransparency, tag.Visible = Vector2.new(0.5, 1), UDim2.fromOffset(200, 40), 1, false
	tag.Parent = holder
	local stack = Instance.new("UIListLayout")
	stack.SortOrder, stack.Padding = Enum.SortOrder.LayoutOrder, UDim.new(0, 1)
	stack.HorizontalAlignment, stack.VerticalAlignment = Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom
	stack.Parent = tag
	e.tag = tag
	e.nameLbl = label(tag, 1, 14, 12, Enum.Font.GothamBold, Color3.new(1, 1, 1))
	e.distLbl = label(tag, 2, 12, 10, Enum.Font.GothamMedium, Color3.fromRGB(230, 235, 245))
	local back = Instance.new("Frame")
	back.Size, back.BackgroundColor3, back.BackgroundTransparency = UDim2.fromOffset(56, 4), Color3.fromRGB(20, 20, 20), 0.2
	back.BorderSizePixel, back.Visible, back.LayoutOrder = 0, false, 3
	back.Parent = tag
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(90, 220, 110), 0
	fill.Parent = back
	e.hpBack, e.hpFill = back, fill
	return e
end
function applyTagParts(e)
	e.nameLbl.Visible = CFG.ShowNames
	e.distLbl.Visible = CFG.ShowTeamLabel or CFG.ShowDistance or CFG.ShowWeapon
	if not CFG.ShowHealth then e.hpBack.Visible = false end
	e.nextText, e.lastHp = 0, nil                          -- redraw text and health bar on the next frame
end

local function shouldShowModel(model)
	if regSide(model) == "dead" then return false end
	if CFG.DistanceFilter and getDistanceToModel(model) > CFG.MaxDistance then return false end
	local isTeammate, _, _, _, known = getTeamRelation(model)
	-- ESP: a player whose side isn't known yet is shown as Unknown (its own colour), never hidden and
	-- never guessed; aim assist and the triggerbot leave them alone
	if not known then return CFG.ShowUnknown end
	if isTeammate then return CFG.ShowTeammates end
	return CFG.ShowEnemies
end

local function addOrUpdateESP(model)
	if not enabled then return end
	if not model or not model:IsA("Model") or not model.Parent then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if (hum and hum.Health <= 0) or isMyModel(model) or not shouldShowModel(model) then
		removeESP(model)
		return
	end
	local e = active[model]
	if not e then
		e = createEntry()
		active[model] = e
		applyTagParts(e)
	end
	local _, _, displayName, teamText = getTeamRelation(model)
	e.teamName, e.color = teamText, computeFillColor(model)
	if e.lastName ~= displayName then e.lastName = displayName; e.nameLbl.Text = displayName end
end

function clearAll()
	for model in pairs(active) do removeESP(model) end
	table.clear(ignoreSelf)
end

local hookedFolders = {}
local function onModelAdded(model)
	if not enabled or not model:IsA("Model") then return end
	task.defer(function()
		pcall(regRefresh)
		addOrUpdateESP(model)
	end)
end
local function onModelRemoved(model)
	removeESP(model)
	ignoreSelf[model] = nil
end
function refreshFolders()
	local folder = Workspace:FindFirstChild("characters")
	if folder and not hookedFolders[folder] then
		hookedFolders[folder] = true
		table.insert(conns, folder.ChildAdded:Connect(onModelAdded))
		table.insert(conns, folder.ChildRemoved:Connect(onModelRemoved))
		table.insert(conns, folder.Destroying:Connect(function() hookedFolders[folder] = nil end))
	end
	return folder
end
table.insert(conns, Workspace.ChildAdded:Connect(function(child)
	if child.Name == "characters" then task.defer(refreshFolders) end
end))
table.insert(conns, CollectionService:GetInstanceRemovedSignal(CFG.AliveTag):Connect(onModelRemoved))

function scan()
	pcall(regRefresh)
	local folder = refreshFolders()
	if folder then for _, m in ipairs(folder:GetChildren()) do addOrUpdateESP(m) end end
	for _, m in ipairs(CollectionService:GetTagged(CFG.AliveTag)) do if m.Parent ~= folder then addOrUpdateESP(m) end end
	for m in pairs(active) do if not m:IsDescendantOf(Workspace) then removeESP(m) end end
end

table.insert(conns, LP:GetPropertyChangedSignal("Team"):Connect(function()
	table.clear(relCache)
	if enabled then scan() end
end))

function setEnabled(state)
	pulseToken += 1
	if enabled == state then return end
	enabled = state
	if enabled then scan() else clearAll() end
	syncMasterToggleUI(enabled)
end

function triggerTacticalPulse()
	setEnabled(true)
	local myToken = pulseToken
	task.delay(CFG.PulseDuration, function()
		if pulseToken == myToken and enabled then setEnabled(false) end
	end)
end

-- hide everything an entry draws (out of view, behind you, or behind a wall with Through Walls off)
local function hideEntry(e)
	if e.hiddenNow then return end
	e.hiddenNow = true
	e.box.Visible, e.tag.Visible = false, false
	for i = 1, BONES do e.bones[i].Visible = false end
end
local function drawEntry(e, model, cam, vp, visibility, col)
	local pts, bones = rigPoints(e, model)
	if not pts then hideEntry(e) return end
	local xs, ys = {}, {}
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for i, p in ipairs(pts) do
		local sp = cam:WorldToViewportPoint(p)
		if sp.Z <= 0.1 then hideEntry(e) return end           -- partly behind the camera: the projection is meaningless
		local x, y = sp.X, sp.Y
		xs[i], ys[i] = x, y
		x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
	end
	if x1 < 0 or y1 < 0 or x0 > vp.X or y0 > vp.Y then hideEntry(e) return end
	e.hiddenNow = false
	-- the points run through the middle of each limb: pad by about half a limb, and never thinner than a third
	local pad = math.max((y1 - y0) * 0.06, 2)
	x0, x1, y0, y1 = x0 - pad, x1 + pad, y0 - pad * 0.4, y1 + pad * 0.4
	local minW = (y1 - y0) * 0.34
	if x1 - x0 < minW then local c = (x0 + x1) / 2; x0, x1 = c - minW / 2, c + minW / 2 end
	local alpha = 1 - (1 - CFG.StrokeAlpha) * visibility
	if e.lastColor ~= col then
		e.lastColor = col
		e.boxStroke.Color, e.nameLbl.TextColor3 = col, col
		for i = 1, BONES do e.bones[i].BackgroundColor3 = col end
	end
	if e.lastAlpha ~= alpha then
		e.lastAlpha = alpha
		e.boxStroke.Transparency = alpha
		for i = 1, BONES do e.bones[i].BackgroundTransparency = alpha end
	end
	if e.lastThick ~= CFG.LineThickness then e.lastThick = CFG.LineThickness; e.boxStroke.Thickness = CFG.LineThickness end
	e.box.Visible = CFG.ShowBoxes
	if CFG.ShowBoxes then
		e.box.Position, e.box.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(x1 - x0, y1 - y0)
	end
	for i = 1, BONES do
		local f, a, b = e.bones[i], bones[i * 2 - 1], bones[i * 2]
		local on = CFG.ShowSkeletons and a ~= nil
		if on then
			local dx, dy = xs[b] - xs[a], ys[b] - ys[a]
			f.Position = UDim2.fromOffset((xs[a] + xs[b]) / 2, (ys[a] + ys[b]) / 2)
			f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + CFG.LineThickness * 0.5, CFG.LineThickness)
			f.Rotation = math.deg(math.atan2(dy, dx))
		end
		f.Visible = on
	end
	local tagOn = tagsWanted() and visibility > 0.15
	e.tag.Visible = tagOn
	if tagOn then e.tag.Position = UDim2.fromOffset((x0 + x1) / 2, y0 - 3) end
end
local function updateTagText(e, model, hum, dist)
	local text
	if CFG.ShowTeamLabel then text = "[" .. e.teamName .. "]" end
	if CFG.ShowDistance then text = (text and text .. " • " or "") .. math.floor(dist) .. "m" end
	if CFG.ShowWeapon then
		local wpn = rigWeapon(model)
		if wpn then text = text and (text .. " • " .. wpn) or wpn end
	end
	text = text or ""
	if e.distLbl.Text ~= text then e.distLbl.Text = text end
	if CFG.ShowHealth and hum and hum.MaxHealth > 0 then
		local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
		if e.lastHp ~= f then
			e.lastHp = f
			e.hpBack.Visible = true
			e.hpFill.Size = UDim2.fromScale(f, 1)
			e.hpFill.BackgroundColor3 = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(90, 220, 110), f)
		end
	end
end

local lastScanCheck = 0
local reported = false
local function espStep(dt)
	if not enabled then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local camPos, vp = cam.CFrame.Position, cam.ViewportSize
	local fadeSpeed = (CFG.FadeInTime > 0) and (dt / CFG.FadeInTime) or 1
	local now = os.clock()
	lastScanCheck += dt
	if lastScanCheck >= 0.2 then                           -- sides, names and who's alive, five times a second
		lastScanCheck = 0
		scan()
	end
	for model, e in pairs(active) do
		local hum = e.hum
		if hum == nil or (hum and not hum.Parent) then          -- ESP: looked up once, not every frame
			hum = model.Parent and model:FindFirstChildOfClass("Humanoid") or false
			e.hum = hum
		end
		if not model.Parent or (hum and hum.Health <= 0) then   -- ESP: died since the last scan
			removeESP(model)
		else
			local part = getModelRoot(model)
			local dist = part and (part.Position - camPos).Magnitude or math.huge
			e.dist = dist
			if (CFG.VisibleCheck or not CFG.ThroughWalls) and now >= (e.nextVis or 0) then
				e.nextVis = now + 0.12
				e.visible = rigVisible(model, camPos, now)
			elseif not CFG.VisibleCheck and CFG.ThroughWalls then
				e.visible = nil
			end
			if (CFG.DistanceFilter and dist > CFG.MaxDistance) or (not CFG.ThroughWalls and not e.visible) then
				hideEntry(e)
			else
				e.fadeFactor = math.min(1, e.fadeFactor + fadeSpeed)
				local range = 1
				if CFG.DistanceFilter and CFG.RangeFade and CFG.MaxDistance > 0 then
					local from = CFG.MaxDistance * 0.70
					if dist > from then range = math.clamp(1 - (dist - from) / (CFG.MaxDistance - from), 0, 1) end
				end
				local col = e.color
				if CFG.VisibleCheck and e.visible and regSide(model) ~= "ally" and col == CFG.ColorEnemy then col = CFG.ColorVisible end
				drawEntry(e, model, cam, vp, e.fadeFactor * range, col)
				if e.tag.Visible and now >= (e.nextText or 0) then
					e.nextText = now + 0.1                              -- ESP: text and health bar at 10 Hz
					updateTagText(e, model, hum, dist)
				end
			end
		end
	end
end
table.insert(conns, RunService.RenderStepped:Connect(function(dt)
	local ok, err = pcall(espStep, dt)
	if not ok and not reported then        -- ESP: say what broke once instead of failing silently every frame
		reported = true
		elog("ESP error: " .. tostring(err))
		notify("ESP error", tostring(err))
	end
end))
end

local origClockTime = Lighting.ClockTime
local origFogEnd    = Lighting.FogEnd

local function applyWorldOverrides()
	if CFG.TimeOverrideEnabled then
		Lighting.ClockTime = CFG.ClockTime
	end
	if CFG.FogOverrideEnabled then
		Lighting.FogEnd = CFG.FogEnd
	end
end

table.insert(conns, Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
	if CFG.TimeOverrideEnabled and math.abs(Lighting.ClockTime - CFG.ClockTime) > 0.05 then
		Lighting.ClockTime = CFG.ClockTime
	end
end))
table.insert(conns, Lighting:GetPropertyChangedSignal("FogEnd"):Connect(function()
	if CFG.FogOverrideEnabled and math.abs(Lighting.FogEnd - CFG.FogEnd) > 1 then
		Lighting.FogEnd = CFG.FogEnd
	end
end))

local function spawnSoundRing(worldPos)
	if not CFG.SoundVizEnabled then return end
	if (worldPos - getCameraOrigin()).Magnitude > CFG.SoundVizMaxDist then return end
	-- a flat ring drawn by an adornment, not a Part in Workspace, so nothing appears in the game's world
	local ring = Instance.new("CylinderHandleAdornment")
	ring.Adornee = Workspace.Terrain
	ring.CFrame = CFrame.new(worldPos) * CFrame.Angles(math.rad(90), 0, 0)
	ring.Color3 = Color3.fromRGB(90, 220, 255)
	ring.Transparency = 0.25
	ring.Height = 0.1
	ring.Radius = 0.75
	ring.InnerRadius = 0.6
	ring.ZIndex = 1
	ring.Parent = vizFolder
	local expandTween = TweenService:Create(ring, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Radius = 7,
		InnerRadius = 6.6,
		Transparency = 1,
	})
	expandTween.Completed:Connect(function()
		if ring and ring.Parent then
			ring:Destroy()
		end
	end)
	expandTween:Play()
end

-- sound rings: only listens while they're on. The original hooked every Sound in the game at load and
-- watched every object created anywhere in the world forever, which costs even when rings are off.
local hookedSounds = setmetatable({}, { __mode = "k" })
local soundConns = {}
local function hookSoundInstance(inst)
	if not inst:IsA("Sound") or hookedSounds[inst] then return end
	hookedSounds[inst] = true
	soundConns[#soundConns + 1] = inst.Played:Connect(function()
		if not CFG.SoundVizEnabled then return end
		local p = inst.Parent
		if p and p:IsA("BasePart") then
			spawnSoundRing(p.Position)
		elseif p and p:IsA("Attachment") then
			spawnSoundRing(p.WorldPosition)
		end
	end)
end
local function setSoundHooks(on)
	for _, c in ipairs(soundConns) do c:Disconnect() end
	table.clear(soundConns); table.clear(hookedSounds)
	if not on then return end
	task.spawn(function()
		local all = Workspace:GetDescendants()
		for i, d in ipairs(all) do
			if d:IsA("Sound") then hookSoundInstance(d) end
			if i % 5000 == 0 then task.wait() end
		end
	end)
	soundConns[#soundConns + 1] = Workspace.DescendantAdded:Connect(function(desc)
		if desc:IsA("Sound") then hookSoundInstance(desc) end
	end)
end
table.insert(conns, { Connected = true, Disconnect = function() setSoundHooks(false) end })

-- keybinds (ContextActionService, as in the original)
local function bindActionKey(actionName, keyCode, handler)
	ContextActionService:UnbindAction(actionName)
	ContextActionService:BindAction(actionName, handler, false, keyCode)
end
local function handleToggle(_, inputState, _)
	if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then
		return Enum.ContextActionResult.Pass
	end
	setEnabled(not enabled)
	return Enum.ContextActionResult.Sink
end
local function handleMenuToggle(_, inputState, _)
	if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then
		return Enum.ContextActionResult.Pass
	end
	setShown(not shown)
	return Enum.ContextActionResult.Sink
end

local activeMiscCleanups = {}
local miscState = {}
local function runModuleCallback(mod, state)
	miscState[mod.Name] = state
	if type(mod.OnToggle) ~= "function" then return end
	task.spawn(function()
		local ok, err = pcall(mod.OnToggle, state)
		if not ok then
			elog("error in '" .. mod.Name .. "': " .. tostring(err))
		end
	end)
end
for _, mod in ipairs(CFG.MiscModules) do
	miscState[mod.Name] = mod.Default == true
	if mod.Default == true then
		runModuleCallback(mod, true)
	end
	table.insert(activeMiscCleanups, function()
		runModuleCallback(mod, false)
	end)
end

refreshFolders()
bindActionKey(CFG.ActionName, CFG.ToggleKey, handleToggle)
bindActionKey(CFG.MenuAction, CFG.MenuKey, handleMenuToggle)

-- closing the window (the original did this on script.Destroying)
root:add(function()
	ContextActionService:UnbindAction(CFG.ActionName)
	ContextActionService:UnbindAction(CFG.MenuAction)
	if CFG.TimeOverrideEnabled then Lighting.ClockTime = origClockTime end
	if CFG.FogOverrideEnabled then Lighting.FogEnd = origFogEnd end
	for _, cleanupFn in ipairs(activeMiscCleanups) do
		pcall(cleanupFn)
	end
	for _, c in ipairs(conns) do
		if c.Connected then
			c:Disconnect()
		end
	end
	clearAll()
	if hlContainer then hlContainer:Destroy() end
	if vizFolder then vizFolder:Destroy() end
end)

-- what the panels call (each is the body of the matching original UI callback)
CFG.PresetOrder = PRESET_ORDER
E.isEnabled = function() return enabled end
E.count = countActive
E.entries = function() return active end          -- model -> ESP entry (entry.visible when the visible check is on)
E.setVisibleCheck = function(on) CFG.VisibleCheck = on end
E.setVisibleColor = function(c) CFG.ColorVisible = c end
E.setEnabled = setEnabled
E.pulse = triggerTacticalPulse
E.setTagPart = function(key, state)      -- ShowNames / ShowTeamLabel / ShowDistance / ShowHealth / ShowWeapon
	CFG[key] = state
	for _, e in pairs(active) do applyTagParts(e) end
end
E.setFilter = function(key, state)       -- ShowEnemies / ShowTeammates / ThroughWalls / DistanceFilter / UseTeamColor
	CFG[key] = state
	if enabled then scan() end
end
E.setMaxDistance = function(val)
	CFG.MaxDistance = val
	if enabled then scan() end
end
E.setPreset = function(presetName)
	local p = PRESETS[presetName]
	if p then
		CFG.ActivePreset = presetName
		CFG.ColorEnemy = p.Enemy
		CFG.ColorTeammate = p.Teammate
		if enabled then scan() end
	end
end
E.setTimeOverride = function(state)
	CFG.TimeOverrideEnabled = state
	if state then
		origClockTime = Lighting.ClockTime
		applyWorldOverrides()
	else
		Lighting.ClockTime = origClockTime
	end
end
E.setClockTime = function(val)
	CFG.ClockTime = val
	applyWorldOverrides()
end
E.setFogOverride = function(state)
	CFG.FogOverrideEnabled = state
	if state then
		origFogEnd = Lighting.FogEnd
		applyWorldOverrides()
	else
		Lighting.FogEnd = origFogEnd
	end
end
E.setFogEnd = function(val)
	CFG.FogEnd = val
	applyWorldOverrides()
end
E.setSoundViz = function(state)
	CFG.SoundVizEnabled = state
	setSoundHooks(state)
	if not state then
		vizFolder:ClearAllChildren()
	end
end
E.setToggleKey = function(newKey)
	CFG.ToggleKey = newKey
	bindActionKey(CFG.ActionName, newKey, handleToggle)
end
E.setMenuKey = function(newKey)
	CFG.MenuKey = newKey
	bindActionKey(CFG.MenuAction, newKey, handleMenuToggle)
end
E.rescan = function()
	refreshFolders()
	if enabled then scan() end
end
E.miscModules = CFG.MiscModules
E.miscState = miscState
E.setMisc = runModuleCallback
E.findMisc = function(name)
	for _, mod in ipairs(CFG.MiscModules) do if mod.Name == name then return mod end end
	return nil
end
-- used by aim assist / triggerbot: same team and life rules as the ESP
E.relation = getTeamRelation
E.cfg = function() return CFG end
E.isMine = isMyModel
E.side = function(model)                     -- "enemy" / "ally" / "unknown" / "dead" (the game's own data first)
	local side = regSide(model)
	if side then return side end
	local isTeammate, _, _, _, known = getTeamRelation(model)
	if not known then return "unknown" end
	return isTeammate and "ally" or "enemy"
end
E.registry = function() return Reg end
E.teamName = function(id) return teamName(id) end
E.alive = function(model)
	if regSide(model) == "dead" then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return not (hum and hum.Health <= 0)
end
end

------------------------------------------------------------------------------------------------ game features
-- Built from a dump of the live match server (tools/dumper.lua). Most of these change Deadline's own
-- settings table, ReplicatedStorage.module.shared_state (SHARED_STATE): the client reads those values
-- every time it uses them (recoil per shot, spread per bullet, stamina per frame, smoke opacity per
-- puff), so changing them on this side changes how the game behaves for you. The server can push new
-- values at any time, so overridden values are put back every half second.
local GF = { state = {} }
do
local Workspace = workspace
local GS = GF.state
GS.recoil, GS.spread, GS.noSuppression, GS.infStamina = 1, 1, false, false
GS.grenadeEsp, GS.molotovEsp, GS.smokeOpacity, GS.noFlash = false, false, 1, false
GS.seeIR = false
GS.antiAfk, GS.pingWarn = false, true

local SHARED
local function shared()
	if SHARED == nil then
		local ok, m = pcall(function() return require(ReplicatedStorage.module.shared_state) end)
		SHARED = (ok and type(m) == "table" and m.SHARED_STATE) or false
		if not SHARED then elog("couldn't load the game's settings (module.shared_state)") end
	end
	return SHARED or nil
end
GF.available = function() return shared() ~= nil end

-- overrides: setting name -> value we want; originals: the game's value before we touched it
local overrides, originals = {}, {}
local function setOverride(key, value)
	local st = shared()
	local sv = st and st[key]
	if type(sv) ~= "table" then return end
	if originals[key] == nil then originals[key] = sv.value end
	if value == nil then
		overrides[key] = nil
		sv.value = originals[key]
		originals[key] = nil
	else
		overrides[key] = value
		sv.value = value
	end
end
local function reapply()
	local st = shared()
	if not st then return end
	for key, value in pairs(overrides) do
		local sv = st[key]
		if type(sv) == "table" and sv.value ~= value then
			originals[key] = sv.value                  -- the server sent a new value: remember it for later
			sv.value = value
		end
	end
end

local STAMINA_KEYS = { "plr_stamina_run_drain", "plr_stamina_jump_drain", "plr_stamina_lean_drain", "plr_vault_stamina_drain",
	"plr_arm_stamina_drain", "plr_arm_stamina_drain_hold_breath" }
GF.setRecoil = function(v)
	GS.recoil = v
	setOverride("plr_recoil", v < 1 and v or nil)
end
GF.setSpread = function(v)
	GS.spread = v
	setOverride("plr_barrel_deviation", v < 1 and v or nil)
	setOverride("plr_buck_barrel_deviation", v < 1 and v or nil)
end
GF.setNoSuppression = function(on)
	GS.noSuppression = on
	setOverride("plr_suppression", if on then false else nil)
end
GF.setInfStamina = function(on)
	GS.infStamina = on
	for _, k in ipairs(STAMINA_KEYS) do setOverride(k, on and 0 or nil) end
end
GF.setSmokeOpacity = function(v)
	GS.smokeOpacity = v
	-- the game's default is 0.55; the slider is a share of that (1 = normal smoke, 0 = none)
	local st = shared()
	local base = originals.cfg_smoke_max_opacity or (st and st.cfg_smoke_max_opacity and st.cfg_smoke_max_opacity.value) or 0.55
	setOverride("cfg_smoke_max_opacity", v < 1 and base * v or nil)
end

-- grenade / molotov ESP -------------------------------------------------------------------------------
-- A thrown grenade is an anchored copy of the weapon's "receiver" part (or a model from
-- ReplicatedStorage.data.fx.thrown) in workspace.ignore.effects; molotov fire is a copy of
-- data.fx.effect.instances.molotov_fire there too.
local markFolder = Instance.new("Folder")
markFolder.Name = randomName()
markFolder.Parent = HUI
local marks = {}                                      -- part -> { gui, label, box, kind }
local thrownNames
local function isThrowable(inst)
	if not inst:IsA("BasePart") then return nil end
	if inst.Name == "molotov_fire" then return "fire" end
	if not thrownNames then
		thrownNames = {}
		local ok, folder = pcall(function() return ReplicatedStorage.data.fx.thrown end)
		if ok and folder then for _, c in ipairs(folder:GetChildren()) do thrownNames[c.Name] = true end end
	end
	if inst.Name == "receiver" or thrownNames[inst.Name] then return "grenade" end
	return nil
end
local function unmark(part)
	local m = marks[part]
	if m then
		marks[part] = nil
		m.gui:Destroy(); m.box:Destroy()
	end
end
local function mark(part, kind)
	if marks[part] then return end
	if kind == "grenade" and not GS.grenadeEsp then return end
	if kind == "fire" and not GS.molotovEsp then return end
	local color = kind == "fire" and Color3.fromRGB(255, 140, 30) or Color3.fromRGB(255, 60, 60)
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop, gui.Size, gui.StudsOffsetWorldSpace, gui.Adornee = true, UDim2.fromOffset(120, 34), Vector3.new(0, 1.5, 0), part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size, label.Font, label.TextSize = 1, UDim2.fromScale(1, 1), Enum.Font.GothamBold, 13
	label.TextColor3, label.TextStrokeTransparency = color, 0.3
	label.Text = kind == "fire" and "FIRE" or "GRENADE"
	label.Parent = gui
	gui.Parent = markFolder
	local box = Instance.new("BoxHandleAdornment")
	box.Adornee, box.AlwaysOnTop, box.ZIndex, box.Color3 = part, true, 5, color
	box.Size = kind == "fire" and part.Size or part.Size + Vector3.new(0.4, 0.4, 0.4)
	box.Transparency = kind == "fire" and 0.65 or 0.35
	box.Parent = markFolder
	marks[part] = { gui = gui, label = label, box = box, kind = kind }
end
local effectsConn, effectsRemoving
local function effectsFolder()
	local ign = Workspace:FindFirstChild("ignore")
	return ign and ign:FindFirstChild("effects")
end
local function hookEffects()
	if effectsConn then effectsConn:Disconnect(); effectsConn = nil end
	if effectsRemoving then effectsRemoving:Disconnect(); effectsRemoving = nil end
	if not (GS.grenadeEsp or GS.molotovEsp) then
		for part in pairs(marks) do unmark(part) end
		return
	end
	local fx = effectsFolder()
	if not fx then return end
	for _, c in ipairs(fx:GetChildren()) do
		local k = isThrowable(c)
		if k then mark(c, k) end
	end
	effectsConn = fx.ChildAdded:Connect(function(c)
		task.defer(function()                         -- name and size are set right after it's parented
			local k = c.Parent and isThrowable(c)
			if k then mark(c, k) end
		end)
	end)
	effectsRemoving = fx.ChildRemoved:Connect(unmark)
end
GF.setGrenadeEsp = function(on)
	GS.grenadeEsp = on
	for part, m in pairs(marks) do if m.kind == "grenade" and not on then unmark(part) end end
	hookEffects()
end
GF.setMolotovEsp = function(on)
	GS.molotovEsp = on
	for part, m in pairs(marks) do if m.kind == "fire" and not on then unmark(part) end end
	hookEffects()
end

-- no flashbang: the flash is drawn by the game's UI in one frame named "FlashEffectContainer"
-- (black-out, white flare, afterimage). The game never sets that frame's Visible, so hiding it sticks.
local function flashContainers()
	local out = {}
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do
			if d.Name == "FlashEffectContainer" and d:IsA("GuiObject") then out[#out + 1] = d end
		end
	end
	return out
end
local flashConn
GF.setNoFlash = function(on)
	GS.noFlash = on
	if flashConn then flashConn:Disconnect(); flashConn = nil end
	for _, f in ipairs(flashContainers()) do f.Visible = not on end
	if on then
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			flashConn = pg.DescendantAdded:Connect(function(d)
				if d.Name == "FlashEffectContainer" and d:IsA("GuiObject") then d.Visible = false end
			end)
		end
	end
end

-- IR vision: IR lasers and IR flashlights are only drawn for a viewer wearing night vision. The game
-- decides that in attachment_update.compute_ir_state(enabled, vi, ir, user_in_nv, viewer_in_nv); the
-- hook says the viewer is always in night vision, so every IR beam and light shows, enemies' included.
local irOrig
GF.setSeeIR = function(on)
	GS.seeIR = on
	if not on or irOrig then return end
	if not hookfunction then error("your executor has no hookfunction") end
	local m = require(ReplicatedStorage.client.module.attachment_update)
	local fn = type(m) == "table" and m.compute_ir_state
	if type(fn) ~= "function" then error("compute_ir_state not found") end
	irOrig = hookfunction(fn, function(a, b, c, d, e, ...)
		if GS.seeIR then e = true end
		return irOrig(a, b, c, d, e, ...)
	end)
end

-- anti-AFK: Deadline's afk_reporter tells the server you're active (at most every 5 s) after any key or
-- mouse input; its on_input function is found in memory and called every few seconds, so the game
-- itself sends its normal message. Roblox's own 20-minute idle kick is covered with VirtualUser.
local afkPoke
local function findAfkPoke()
	if afkPoke ~= nil then return afkPoke end
	afkPoke = false
	if not (getgc and debug and debug.info) then return false end
	local ok, objs = pcall(getgc)
	if not ok then return false end
	for _, f in ipairs(objs) do
		if type(f) == "function" then
			local okI, src, name = pcall(debug.info, f, "sn")
			if okI and name == "on_input" and type(src) == "string" and string.find(src, "afk_reporter", 1, true) then
				afkPoke = f
				break
			end
		end
	end
	return afkPoke
end
local idledConn
GF.setAntiAfk = function(on)
	GS.antiAfk = on
	if idledConn then idledConn:Disconnect(); idledConn = nil end
	if on then
		if not findAfkPoke() then elog("anti-AFK: the game's AFK reporter wasn't found; only Roblox's idle kick is covered") end
		local okV, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)
		if okV and VirtualUser then
			idledConn = LocalPlayer.Idled:Connect(function()
				pcall(function()
					VirtualUser:CaptureController()
					VirtualUser:ClickButton2(Vector2.new())
				end)
			end)
		end
	end
end
GF.setPingWarn = function(on) GS.pingWarn = on end
GF.ping = function()
	local ok, p = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
	return ok and p or 0
end

-- more of the game's own switches ----------------------------------------------------------------------
GS.allTracers, GS.tracerSize, GS.bulletPath, GS.grenadePath, GS.noWeather = false, 1, false, false, false
GF.setAllTracers = function(on)                       -- every bullet leaves a tracer, so you see where shots come from
	GS.allTracers = on
	setOverride("sv_force_tracers", if on then true else nil)
end
GF.setTracerSize = function(v)                        -- share of the game's size (0.5)
	GS.tracerSize = v
	local st = shared()
	local base = originals.sv_tracer_size or (st and st.sv_tracer_size and st.sv_tracer_size.value) or 0.5
	setOverride("sv_tracer_size", if v ~= 1 then base * v else nil)
end
GF.setBulletPath = function(on)                       -- the game's debug lines: barrel direction and the real shot
	GS.bulletPath = on
	setOverride("dbg_show_shot_trajectory", if on then true else nil)
end
GF.setGrenadePath = function(on)                      -- the game's debug lines for grenade flights, kept 10 s
	GS.grenadePath = on
	setOverride("dbg_grenade", if on then true else nil)
end
GF.setNoWeather = function(on)
	GS.noWeather = on
	setOverride("dbg_disable_weather", if on then true else nil)
end

-- aim assist / triggerbot / crosshair -------------------------------------------------------------------
-- Targets are rigs in workspace.characters that the ESP's team check says are enemies (never unknown
-- ones). Aim assist moves the mouse toward the target while you hold right mouse (aiming down sights).
GS.aim, GS.aimFov, GS.aimSmooth, GS.aimPart, GS.aimVisible, GS.aimCircle = false, 140, 0.3, "head", true, true
GS.aimTeamCheck = true
GS.trigger, GS.triggerDelay, GS.crosshair = false, 0.05, false
local aimGui = Instance.new("ScreenGui")
aimGui.Name, aimGui.IgnoreGuiInset, aimGui.ResetOnSpawn, aimGui.DisplayOrder = randomName(), true, false, 999
aimGui.Parent = HUI
local circle = Instance.new("Frame")
circle.AnchorPoint, circle.BackgroundTransparency, circle.Visible = Vector2.new(0.5, 0.5), 1, false
circle.Parent = aimGui
local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = circle
local cs = Instance.new("UIStroke"); cs.Color, cs.Thickness, cs.Transparency = Color3.new(1, 1, 1), 1, 0.35; cs.Parent = circle
local cross = Instance.new("Frame")
cross.AnchorPoint, cross.Position, cross.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(18, 18)
cross.BackgroundTransparency, cross.Visible = 1, false
cross.Parent = aimGui
for _, sz in ipairs({ UDim2.fromOffset(18, 2), UDim2.fromOffset(2, 18) }) do
	local line = Instance.new("Frame")
	line.AnchorPoint, line.Position, line.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), sz
	line.BackgroundColor3, line.BorderSizePixel = Color3.new(1, 1, 1), 0
	local st = Instance.new("UIStroke"); st.Color, st.Thickness, st.Transparency = Color3.new(0, 0, 0), 1, 0.4; st.Parent = line
	line.Parent = cross
end
GF.setCrosshair = function(on) GS.crosshair = on; cross.Visible = on end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function rayFilter()
	local list = {}
	local ign = Workspace:FindFirstChild("ignore")
	if ign then list[#list + 1] = ign end
	local chars = Workspace:FindFirstChild("characters")
	if chars then
		for _, m in ipairs(chars:GetChildren()) do if E.isMine(m) then list[#list + 1] = m end end
	end
	if LocalPlayer.Character then list[#list + 1] = LocalPlayer.Character end
	rayParams.FilterDescendantsInstances = list
end
local function rigOf(part)
	local chars = Workspace:FindFirstChild("characters")
	local cur = part
	while cur and cur.Parent ~= chars do cur = cur.Parent end
	return cur
end
local function isEnemyRig(m)
	if not (m and m:IsA("Model")) or E.isMine(m) or not E.alive(m) then return false end
	local isTeammate, _, _, _, known = E.relation(m)
	return known and not isTeammate
end
-- aim target: nearest the crosshair (the middle of the screen; in a match the mouse is locked and hidden,
-- so its reported position is not where you're aiming)
local function aimTarget(m)
	if GS.aimTeamCheck then return isEnemyRig(m) end
	return m:IsA("Model") and not E.isMine(m) and E.alive(m)        -- team check off: anyone but you
end
local function bestTarget(cam, centre)
	local chars = Workspace:FindFirstChild("characters")
	if not chars then return nil end
	local best, bestD = nil, GS.aimFov
	for _, m in ipairs(chars:GetChildren()) do
		if aimTarget(m) then
			local part = m:FindFirstChild(GS.aimPart) or m:FindFirstChild("head")
			if part and part:IsA("BasePart") then
				local sp, onScreen = cam:WorldToViewportPoint(part.Position)
				if onScreen then
					local d = (Vector2.new(sp.X, sp.Y) - centre).Magnitude
					if d < bestD then
						local ok = true
						if GS.aimVisible then
							local origin = cam.CFrame.Position
							local hit = Workspace:Raycast(origin, part.Position - origin, rayParams)
							ok = hit ~= nil and hit.Instance:IsDescendantOf(m)
						end
						if ok then best, bestD = part, d end
					end
				end
			end
		end
	end
	return best
end
-- How the game turns the mouse into camera rotation (FirstPersonController.render_stepped):
--   mouse_delta = GetMouseDelta() * get_sensitivity() * 0.0075      (radians)
--   rot_x -= mouse_delta.X  (yaw: moving right turns right),  rot_y -= mouse_delta.Y  (moving up looks up)
-- get_sensitivity() is your look / aim / scope sensitivity setting, scaled by zoom, in the air (x0.7) and
-- while inspecting (x0.1). Nightwatch reads that value from your controller (read only), works out the angle to
-- the target and sends exactly the mouse movement that turns that far, times Strength. A turn it already
-- sent but the camera hasn't applied yet is remembered, so a frame of delay never makes it double up.
local fpCtl, fpSearchAt = nil, -10
local function findController()
	if fpCtl and not rawget(fpCtl, "broken") and rawget(fpCtl, "character") then return fpCtl end
	fpCtl = nil
	local now = os.clock()
	if not getgc or now - fpSearchAt < 2 then return nil end
	fpSearchAt = now
	for _, t in ipairs(getgc(true)) do
		if type(t) == "table" and rawget(t, "springs") ~= nil and rawget(t, "smooth_values") ~= nil and rawget(t, "character") ~= nil then
			local ok, f = pcall(function() return t.get_sensitivity end)
			if ok and type(f) == "function" and not rawget(t, "broken") then fpCtl = t; break end
		end
	end
	return fpCtl
end
local function radiansPerPixel()
	local fp = findController()
	if fp then
		local ok, sens = pcall(fp.get_sensitivity, fp)
		if ok and type(sens) == "number" and sens > 0 then return sens * 0.0075, true end
	end
	return 0.0075, false                                       -- sensitivity 1 if the controller isn't found
end
local function yawPitch(look) return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1)) end
local aimPendR, aimPendU, aimLastYaw, aimLastPitch = 0, 0, nil, nil   -- turn sent but not applied yet (right / up)
local filterAt, lastShot = 0, 0
local aimConn = RunService.RenderStepped:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local centre = cam.ViewportSize / 2
	circle.Visible = GS.aim and GS.aimCircle
	if circle.Visible then
		circle.Position = UDim2.fromOffset(centre.X, centre.Y)
		circle.Size = UDim2.fromOffset(GS.aimFov * 2, GS.aimFov * 2)
	end
	if not (GS.aim or GS.trigger) then return end
	local now = os.clock()
	if now - filterAt > 1 then filterAt = now; rayFilter() end
	-- how far the camera actually turned since last frame uses up the pending turn
	local yaw, pitch = yawPitch(cam.CFrame.LookVector)
	if aimLastYaw then
		local turnedR = -((yaw - aimLastYaw + math.pi) % (2 * math.pi) - math.pi)
		local turnedU = pitch - aimLastPitch
		aimPendR = (aimPendR > 0) and math.max(aimPendR - turnedR, 0) or math.min(aimPendR - turnedR, 0)
		aimPendU = (aimPendU > 0) and math.max(aimPendU - turnedU, 0) or math.min(aimPendU - turnedU, 0)
		aimPendR, aimPendU = aimPendR * 0.8, aimPendU * 0.8          -- don't wait on it forever
	end
	aimLastYaw, aimLastPitch = yaw, pitch
	local aiming = GS.aim and mousemoverel and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	local part = aiming and bestTarget(cam, centre) or nil
	if part then
		local d = cam.CFrame:VectorToObjectSpace(part.Position - cam.CFrame.Position)
		local errR = math.atan2(d.X, -d.Z)                         -- radians to turn right
		local errU = math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))   -- radians to turn up
		local effR, effU = errR - aimPendR, errU - aimPendU
		if math.abs(effR) + math.abs(effU) > 0.0008 then
			local k = radiansPerPixel()
			local cmdR, cmdU = effR * GS.aimSmooth, effU * GS.aimSmooth
			local dx, dy = cmdR / k, -cmdU / k
			-- the last stretch in whole pixels: with high sensitivity one pixel is a big turn, so a scaled-down
			-- step would round to nothing and stop short of the head
			if math.abs(dx) < 0.5 then dx = math.round(effR / k) end
			if math.abs(dy) < 0.5 then dy = math.round(-effU / k) end
			local mag = math.sqrt(dx * dx + dy * dy)
			if mag > 400 then dx, dy = dx / mag * 400, dy / mag * 400; cmdR, cmdU = dx * k, -dy * k end
			if math.abs(dx) >= 0.5 or math.abs(dy) >= 0.5 then
				mousemoverel(math.round(dx), math.round(dy))
				aimPendR += math.round(dx) * k
				aimPendU += -math.round(dy) * k
			end
		end
	else
		aimPendR, aimPendU = 0, 0
	end
	if GS.trigger and mouse1click and now - lastShot > 0.12 then
		local ray = cam:ViewportPointToRay(centre.X, centre.Y)
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1500, rayParams)
		local rig = hit and rigOf(hit.Instance)
		if rig and (GS.aimTeamCheck and isEnemyRig(rig) or (not GS.aimTeamCheck and aimTarget(rig))) then
			lastShot = now
			task.delay(GS.triggerDelay, function() pcall(mouse1click) end)
		end
	end
end)
GF.setAim = function(on)
	GS.aim = on
	if on and not mousemoverel then notify("Aim Assist", "Your executor has no mousemoverel, so this can't move the mouse.") end
end
GF.setTrigger = function(on)
	GS.trigger = on
	if on and not mouse1click then notify("Triggerbot", "Your executor has no mouse1click, so this can't fire.") end
end

-- hitmarker ------------------------------------------------------------------------------------------------
-- Passive: no hooks. When a bullet hits a player the game plays its own hit sound (particle_effect_emitter
-- .emit_player): an Attachment in Workspace.Terrain holding a "hitSound" with a body_hits / head_hits id.
-- That sound also plays when ANY bullet hits a ragdoll and for other players' melee shoves, which is what
-- made the old marker go off at random. So a hit only counts when
--   * you fired in the last second (bullets take time to arrive), and
--   * the hit point is on a living enemy rig in workspace.characters (not a ragdoll, teammate or you).
-- The marker is Call of Duty style: four short strokes around the crosshair with a gap; white for a hit,
-- red for a kill (the rig you hit dies or is removed within 1.5 s).
GS.hitmarker, GS.hitSound, GS.stats = true, true, false
local hmGui = Instance.new("ScreenGui")
hmGui.Name, hmGui.IgnoreGuiInset, hmGui.ResetOnSpawn, hmGui.DisplayOrder = randomName(), true, false, 998
hmGui.Parent = HUI
local hmBox = Instance.new("Frame")
hmBox.AnchorPoint, hmBox.Position, hmBox.Size, hmBox.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(44, 44), 1
hmBox.Parent = hmGui
local hmScale = Instance.new("UIScale"); hmScale.Parent = hmBox
local hmLines, hmStrokes = {}, {}
for _, deg in ipairs({ 45, 135, 225, 315 }) do
	local rad = math.rad(deg)
	local line = Instance.new("Frame")                -- a stroke along the diagonal, starting 7 px out from the centre
	line.AnchorPoint, line.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(11, 2)
	line.Position = UDim2.new(0.5, math.cos(rad) * 12.5, 0.5, math.sin(rad) * 12.5)
	line.Rotation, line.BorderSizePixel, line.BackgroundColor3, line.BackgroundTransparency = deg, 0, Color3.new(1, 1, 1), 1
	local st = Instance.new("UIStroke"); st.Color, st.Thickness, st.Transparency = Color3.new(0, 0, 0), 1, 1; st.Parent = line
	line.Parent = hmBox
	hmLines[#hmLines + 1] = line
	hmStrokes[#hmStrokes + 1] = st
end
local hmSound = Instance.new("Sound")                -- a short tick, made from the game's own head-hit sound
hmSound.SoundId, hmSound.Volume, hmSound.PlaybackSpeed = "rbxassetid://3689682801", 0.45, 1.6
hmSound.Parent = hmGui
local hmTweens = {}
local function showMarker(kind)                       -- "hit" / "kill"
	local kill = kind == "kill"
	for _, line in ipairs(hmLines) do line.BackgroundColor3 = kill and Color3.fromRGB(255, 45, 45) or Color3.new(1, 1, 1) end
	for _, t in ipairs(hmTweens) do t:Cancel() end
	table.clear(hmTweens)
	hmScale.Scale = kill and 1.45 or 1.25
	hmTweens[#hmTweens + 1] = TweenService:Create(hmScale, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
	local fade = TweenInfo.new(kill and 0.45 or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, kill and 0.25 or 0.12)
	for i, line in ipairs(hmLines) do
		line.BackgroundTransparency = 0
		hmStrokes[i].Transparency = 0.55
		hmTweens[#hmTweens + 1] = TweenService:Create(line, fade, { BackgroundTransparency = 1 })
		hmTweens[#hmTweens + 1] = TweenService:Create(hmStrokes[i], fade, { Transparency = 1 })
	end
	for _, t in ipairs(hmTweens) do t:Play() end
	if GS.hitSound then
		hmSound.PlaybackSpeed = kill and 1.15 or 1.6
		hmSound.TimePosition = 0
		hmSound:Play()
	end
end
GF.stats = { hits = 0, heads = 0, kills = 0 }
local hmPending = setmetatable({}, { __mode = "k" })   -- rig -> time its kill window ends
local HIT_IDS = {}
do
	local ok, gs = pcall(function() return require(ReplicatedStorage.module.data.sound.game_sounds) end)
	local g = ok and type(gs) == "table" and gs.general_game_sounds
	for _, list in ipairs({ g and g.body_hits or {}, g and g.head_hits or {} }) do
		for _, e in ipairs(list) do if type(e) == "table" and e.id then HIT_IDS[e.id] = true end end
	end
	if next(HIT_IDS) == nil then
		for _, n in ipairs({ 3689669503, 3689669828, 3689670131, 3689682801, 3689683132 }) do HIT_IDS["rbxassetid://" .. n] = true end
	end
end
local lastFire = -10                                  -- when you last had the fire button down
local fireConn = RunService.Heartbeat:Connect(function()
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then lastFire = os.clock() end
end)
local HIT_PARTS = { "head", "torso", "hitbox", "humanoid_root_part", "left_arm_vis", "right_arm_vis", "left_leg_vis", "right_leg_vis" }
local hmLastAt = 0
local function onHitSound(snd)
	if not GS.hitmarker or not HIT_IDS[snd.SoundId] then return end
	local att = snd.Parent
	if not (att and att:IsA("Attachment")) then return end
	local now = os.clock()
	if now - lastFire > 1 then return end                -- not your shot
	-- the living enemy rig the hit point is on: within 1.5 studs of one of its body parts
	local pos = att.WorldPosition
	local chars = Workspace:FindFirstChild("characters")
	if not chars then return end
	local rig, bestD, onHead = nil, 1.5, false
	for _, m in ipairs(chars:GetChildren()) do
		if isEnemyRig(m) then
			for _, pn in ipairs(HIT_PARTS) do
				local part = m:FindFirstChild(pn)
				if part and part:IsA("BasePart") then
					local lp = part.CFrame:PointToObjectSpace(pos)
					local half = part.Size / 2
					local out = Vector3.new(math.max(math.abs(lp.X) - half.X, 0), math.max(math.abs(lp.Y) - half.Y, 0), math.max(math.abs(lp.Z) - half.Z, 0))
					local d = out.Magnitude
					if d < bestD then rig, bestD, onHead = m, d, pn == "head" end
				end
			end
		end
	end
	if not rig then return end                          -- a ragdoll, a teammate, or not a player at all
	if now - hmLastAt < 0.05 and not onHead then return end   -- a shotgun blast is one marker
	hmLastAt = now
	GF.stats.hits += 1
	if onHead then GF.stats.heads += 1 end
	showMarker("hit")
	hmPending[rig] = now + 1.5
end
local hitSoundConn
GF.setHitmarker = function(on)
	GS.hitmarker = on
	if hitSoundConn then hitSoundConn:Disconnect(); hitSoundConn = nil end
	if on then
		hitSoundConn = Workspace.Terrain.DescendantAdded:Connect(function(d)
			if d:IsA("Sound") then
				-- the SoundId is set before the sound is parented, but check again next frame just in case
				if HIT_IDS[d.SoundId] then onHitSound(d) else task.defer(function() pcall(onHitSound, d) end) end
			end
		end)
	end
end
GF.setHitmarker(true)
local hmConn = RunService.Heartbeat:Connect(function()
	if not next(hmPending) then return end
	local chars = Workspace:FindFirstChild("characters")
	local now = os.clock()
	for rig, untilT in pairs(hmPending) do
		if not rig.Parent or rig.Parent ~= chars then
			hmPending[rig] = nil
			GF.stats.kills += 1
			showMarker("kill")
		elseif now > untilT then
			hmPending[rig] = nil
		end
	end
end)
-- session stats: a small line under the crosshair area
local statsLbl = Instance.new("TextLabel")
statsLbl.AnchorPoint, statsLbl.Position, statsLbl.Size = Vector2.new(1, 1), UDim2.new(1, -18, 1, -18), UDim2.fromOffset(260, 20)
statsLbl.BackgroundTransparency, statsLbl.Font, statsLbl.TextSize = 1, Enum.Font.GothamMedium, 13
statsLbl.TextColor3, statsLbl.TextStrokeTransparency, statsLbl.TextXAlignment = Color3.fromRGB(235, 235, 240), 0.5, Enum.TextXAlignment.Right
statsLbl.Visible = false
statsLbl.Parent = hmGui
local statsConn = RunService.Heartbeat:Connect(function()
	statsLbl.Visible = GS.stats
	if GS.stats then
		local s = GF.stats
		statsLbl.Text = ("Kills %d   Hits %d   Headshots %d"):format(s.kills, s.hits, s.heads)
	end
end)
GF.setStats = function(on) GS.stats = on end
GF.resetStats = function() GF.stats.hits, GF.stats.heads, GF.stats.kills = 0, 0, 0 end

-- zoom ------------------------------------------------------------------------------------------------------
-- Hold the zoom key to narrow the camera's field of view. In a match the game's first-person controller
-- sets camera.FieldOfView every frame from its own RenderStepped connection (FirstPersonController
-- .render_stepped -> get_fov), after anything bound with BindToRenderStep. So Nightwatch listens for the FOV
-- changing: whenever the game writes its value, the zoom is applied on top of it straight away, before the
-- frame is drawn. A render step only animates the zoom in and out (and applies it where nothing else sets
-- the FOV, e.g. the menu). Nothing is changed once the key is let go.
GS.zoom, GS.zoomAmount, GS.zoomKey = false, 3, "CapsLock"
local zoomBind = "eve" .. randomName()
local zoomCur, zoomBase, zoomSet, zoomWriting = 1, nil, nil, false
local function zoomApply(cam)
	local f = cam.FieldOfView
	if zoomSet and math.abs(f - zoomSet) < 0.01 then f = zoomBase else zoomBase = f end   -- the game's own value
	if zoomCur > 1.005 then
		zoomSet = math.clamp(zoomBase / zoomCur, 1, 120)
		zoomWriting = true
		cam.FieldOfView = zoomSet
		zoomWriting = false
	elseif zoomSet then
		zoomWriting = true
		cam.FieldOfView = zoomBase
		zoomWriting = false
		zoomSet = nil
	end
end
local zoomCam, zoomCamConn
local function watchCamera()
	local cam = Workspace.CurrentCamera
	if cam == zoomCam then return end
	if zoomCamConn then zoomCamConn:Disconnect() end
	zoomCam, zoomSet, zoomBase = cam, nil, nil
	if cam then
		zoomCamConn = cam:GetPropertyChangedSignal("FieldOfView"):Connect(function()
			if zoomWriting or (zoomCur <= 1.005 and not zoomSet) then return end
			zoomApply(cam)                             -- the game just set its FOV: put the zoom back on top
		end)
	end
end
watchCamera()
local zoomCamChanged = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
RunService:BindToRenderStep(zoomBind, Enum.RenderPriority.Last.Value + 5, function(dt)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if cam ~= zoomCam then watchCamera() end
	local key = Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock
	local want = (GS.zoom and UIS:IsKeyDown(key) and not UIS:GetFocusedTextBox()) and GS.zoomAmount or 1
	zoomCur = zoomCur + (want - zoomCur) * math.clamp(dt * 14, 0, 1)
	if zoomCur > 1.005 or zoomSet then zoomApply(cam) end
end)
GF.setZoom = function(on) GS.zoom = on end

-- snaplines and off-screen arrows -------------------------------------------------------------------------
-- Drawn for every enemy the ESP is tracking: a line from the bottom of the screen to them, and an arrow at
-- the edge of the screen for enemies behind you or out of view. Visible enemies use the visible colour.
GS.snaplines, GS.arrows = false, false
local snapGui = Instance.new("ScreenGui")
snapGui.Name, snapGui.IgnoreGuiInset, snapGui.ResetOnSpawn, snapGui.DisplayOrder = randomName(), true, false, 990
snapGui.Parent = HUI
local snapPool, arrowPool = {}, {}
local function poolItem(pool, i, make)
	local o = pool[i]
	if not o then o = make(); pool[i] = o end
	return o
end
local function makeLine()
	local f = Instance.new("Frame")
	f.AnchorPoint, f.BorderSizePixel, f.BackgroundTransparency = Vector2.new(0.5, 0.5), 0, 0.25
	f.Parent = snapGui
	return f
end
local function makeArrow()
	local t = Instance.new("TextLabel")
	t.AnchorPoint, t.Size, t.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromOffset(22, 22), 1
	t.Font, t.TextSize, t.Text, t.TextStrokeTransparency = Enum.Font.GothamBold, 20, "▲", 0.4
	t.Parent = snapGui
	return t
end
local snapConn = RunService.RenderStepped:Connect(function()
	local nl, na = 0, 0
	if GS.snaplines or GS.arrows then
		local cam = Workspace.CurrentCamera
		local cfg = E.cfg()
		local vp = cam.ViewportSize
		local from, centre = Vector2.new(vp.X / 2, vp.Y - 4), vp / 2
		for model, entry in pairs(E.entries()) do
			local root = model.Parent and (model:FindFirstChild("humanoid_root_part") or model:FindFirstChild("torso"))
			if root and isEnemyRig(model) then
				local col = entry.visible and cfg.ColorVisible or cfg.ColorEnemy
				local sp, onScreen = cam:WorldToViewportPoint(root.Position)
				if onScreen and GS.snaplines then
					nl += 1
					local to = Vector2.new(sp.X, sp.Y)
					local d = to - from
					local line = poolItem(snapPool, nl, makeLine)
					line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
					line.Size = UDim2.fromOffset(d.Magnitude, 1.5)
					line.Rotation = math.deg(math.atan2(d.Y, d.X))
					line.BackgroundColor3 = col
					line.Visible = true
				elseif not onScreen and GS.arrows then
					na += 1
					local dir = Vector2.new(sp.X, sp.Y) - centre
					if sp.Z < 0 then dir = -dir end                -- behind you: the projection is mirrored
					if dir.Magnitude < 1 then dir = Vector2.new(0, -1) end
					dir = dir.Unit
					local r = math.min(vp.X, vp.Y) * 0.32
					local a = poolItem(arrowPool, na, makeArrow)
					a.Position = UDim2.fromOffset(centre.X + dir.X * r, centre.Y + dir.Y * r)
					a.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 90
					a.TextColor3 = col
					a.Visible = true
				end
			end
		end
	end
	for i = nl + 1, #snapPool do snapPool[i].Visible = false end
	for i = na + 1, #arrowPool do arrowPool[i].Visible = false end
end)
GF.setSnaplines = function(on) GS.snaplines = on end
GF.setArrows = function(on) GS.arrows = on end

-- scope reticle ---------------------------------------------------------------------------------------------
-- Every optic draws its reticle as an image inside the sight model: glass.display.reticle_frame.reticle
-- (an ImageLabel, sometimes with ImageLabels inside it). On your own viewmodel (workspace.ignore, named
-- viewmodel_<id>_<gun> by the game's BaseItem; only your own exists on your side),
-- Nightwatch swaps that image and/or its colour; only your screen changes. The presets are every reticle the
-- game's optics offer (from their attributes modules); "Custom" takes any image id.
GS.reticleOn, GS.reticlePreset, GS.reticleCustom, GS.reticleColor = false, "Original", "", "Original"
GF.RETICLES = { { "Original", "" } }
for _, r in ipairs({
	{ "Holotec Vudu 1 6X24 #1", "rbxassetid://15244195330" },
	{ "Holotec Vudu 1 6X24 #2", "rbxassetid://15244195101" },
	{ "Holotec Vudu 1 6X24 #3", "rbxassetid://15244194772" },
	{ "Alistair Ar332 Prism 3X Si #2", "rbxassetid://102134819025409" },
	{ "Holotec Exps3 Holo Sight #1", "rbxassetid://15235559785" },
	{ "Holotec Exps3 Holo Sight #3", "rbxassetid://15235559480" },
	{ "Holotec Exps3 Holo Sight #2", "rbxassetid://15235559615" },
	{ "Holotec Exps3 Holo Sight #4", "rbxassetid://113892768825769" },
	{ "Strauss Deltapoint Pro Sig #1", "rbxassetid://12835584085" },
	{ "Strauss Deltapoint Pro Sig #2", "rbxassetid://12836624487" },
	{ "Virticon Drd Dr06 Type2 Ad #1", "rbxassetid://13930033820" },
	{ "Swampfox Kingslayer Micro  #1", "rbxassetid://15277709981" },
	{ "Swampfox Kingslayer Micro  #2", "rbxassetid://15277710193" },
	{ "Holostar Hx508T Rd X2 Refl #1", "rbxassetid://111613378746344" },
	{ "Holostar Hx508T Rd X2 Refl #2", "rbxassetid://112626385600799" },
	{ "Holostar Hx508T Rd X2 Refl #3", "rbxassetid://98312867333427" },
	{ "Virticon Arcs Ta01 4X Scop #1", "rbxassetid://16315104247" },
	{ "Virticon Arcs Ta01 4X Scop #2", "rbxassetid://16314665551" },
	{ "Virticon Arcs Ta31 Comspec #1", "rbxassetid://84374747606005" },
	{ "Virticon Arcs Ta31 Comspec #2", "rbxassetid://136039185621066" },
	{ "Virticon Arcs Ta31 Comspec #3", "rbxassetid://105934343031255" },
	{ "Gunther Mrs Red Dot Sight #1", "rbxassetid://13930275757" },
	{ "Gunther Mrs Red Dot Sight #3", "rbxassetid://13930275466" },
	{ "Gunther Mrs Red Dot Sight #2", "rbxassetid://13930275600" },
	{ "Gunther Mrs Red Dot Sight #4", "rbxassetid://13930275294" },
	{ "Pilad P1X42 #1", "rbxassetid://15276615430" },
	{ "Pilad P1X42 #2", "rbxassetid://15276615179" },
	{ "Pilad P1X42 #3", "rbxassetid://15276614922" },
	{ "Cosmotac Mark 3 Tactical G #1", "rbxassetid://15276840620" },
	{ "Cosmotac Mark 3 Tactical G #2", "rbxassetid://15276841580" },
}) do GF.RETICLES[#GF.RETICLES + 1] = r end
GF.RETICLES[#GF.RETICLES + 1] = { "Custom", "" }
GF.RETICLE_COLOURS = {
	{ "Original" }, { "Red", Color3.fromRGB(255, 45, 45) }, { "Green", Color3.fromRGB(60, 255, 100) },
	{ "Cyan", Color3.fromRGB(60, 230, 255) }, { "White", Color3.new(1, 1, 1) }, { "Yellow", Color3.fromRGB(255, 230, 60) },
	{ "Magenta", Color3.fromRGB(255, 70, 230) }, { "Orange", Color3.fromRGB(255, 150, 40) },
}
local retOriginal = setmetatable({}, { __mode = "k" })   -- ImageLabel -> { Image, ImageColor3 }
local function reticleImage()
	if GS.reticlePreset == "Custom" then
		local id = tostring(GS.reticleCustom or ""):match("%d+")
		return id and ("rbxassetid://" .. id) or nil
	end
	for _, r in ipairs(GF.RETICLES) do if r[1] == GS.reticlePreset and r[2] ~= "" then return r[2] end end
	return nil
end
local function reticleColour()
	for _, c in ipairs(GF.RETICLE_COLOURS) do if c[1] == GS.reticleColor then return c[2] end end
	return nil
end
local function reticleTargets()
	local out = {}
	local ign = Workspace:FindFirstChild("ignore")
	if not ign then return out end
	for _, m in ipairs(ign:GetChildren()) do
		if m:IsA("Model") and string.sub(m.Name, 1, 10) == "viewmodel_" then   -- your viewmodel(s)
			for _, d in ipairs(m:GetDescendants()) do
				if d.Name == "reticle_frame" then
					local ret = d:FindFirstChild("reticle")
					if ret then
						if ret:IsA("ImageLabel") then out[#out + 1] = ret end
						for _, x in ipairs(ret:GetDescendants()) do if x:IsA("ImageLabel") then out[#out + 1] = x end end
					end
				end
			end
		end
	end
	return out
end
local function applyReticle()
	local img, col = reticleImage(), reticleColour()
	for _, lbl in ipairs(reticleTargets()) do
		local o = retOriginal[lbl]
		if not o then o = { lbl.Image, lbl.ImageColor3 }; retOriginal[lbl] = o end
		local wantImg = (GS.reticleOn and img and (lbl.Image ~= "" or o[1] ~= "")) and img or o[1]
		local wantCol = (GS.reticleOn and col) or o[2]
		if lbl.Image ~= wantImg then lbl.Image = wantImg end
		if lbl.ImageColor3 ~= wantCol then lbl.ImageColor3 = wantCol end
	end
end
GF.setReticle = function(on) GS.reticleOn = on; pcall(applyReticle) end
GF.setReticlePreset = function(v) GS.reticlePreset = v; pcall(applyReticle) end
GF.setReticleCustom = function(v) GS.reticleCustom = v; pcall(applyReticle) end
GF.setReticleColor = function(v) GS.reticleColor = v; pcall(applyReticle) end
task.spawn(function()                                 -- new viewmodels (a gun switch, a respawn) get it too
	while hmGui.Parent do
		task.wait(0.4)
		if GS.reticleOn or next(retOriginal) then pcall(applyReticle) end
	end
end)

-- visible colour (the ESP engine does the check; the colour is picked by name so it can be saved)
GS.visibleColor = "Green"
GF.VISIBLE_COLOURS = {
	{ "Green", Color3.fromRGB(70, 255, 120) }, { "Yellow", Color3.fromRGB(255, 225, 60) }, { "Cyan", Color3.fromRGB(60, 230, 255) },
	{ "White", Color3.new(1, 1, 1) }, { "Orange", Color3.fromRGB(255, 150, 40) }, { "Magenta", Color3.fromRGB(255, 70, 230) },
}
GF.setVisibleColor = function(name)
	GS.visibleColor = name
	for _, c in ipairs(GF.VISIBLE_COLOURS) do if c[1] == name then E.setVisibleColor(c[2]) end end
end

-- settings auto-save: any change is saved 2 s later
GS.autoSave = true
local dirty = false
GF.markDirty = function() dirty = true end
task.spawn(function()
	while hmGui.Parent do
		task.wait(2)
		if dirty and GS.autoSave and GF.saveConfig then
			dirty = false
			pcall(GF.saveConfig)
		end
	end
end)

-- when Roblox shows a disconnect/kick, write what Nightwatch had on at that moment to the session log
do
	local GuiService = ref(game:GetService("GuiService"))
	local c = GuiService.ErrorMessageChanged:Connect(function(msg)
		local on = {}
		for k, v in pairs(GS) do if v == true then on[#on + 1] = k end end
		table.sort(on)
		elog("ROBLOX ERROR:", msg, "| Nightwatch features on:", table.concat(on, ", "), "| ping", GF.ping and math.floor(GF.ping() * 1000) .. "ms" or "?")
	end)
	root:add(c)
end
root:add(function()
	hmConn:Disconnect(); fireConn:Disconnect(); statsConn:Disconnect(); snapConn:Disconnect()
	pcall(function() RunService:UnbindFromRenderStep(zoomBind) end)
	if zoomCamConn then zoomCamConn:Disconnect() end
	zoomCamChanged:Disconnect()
	if zoomSet and Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = zoomBase end
	GS.reticleOn = false
	pcall(applyReticle)                                -- puts every reticle back
	if hitSoundConn then hitSoundConn:Disconnect() end
	hmGui:Destroy(); snapGui:Destroy()
end)

-- server -------------------------------------------------------------------------------------------------
local TeleportService = ref(game:GetService("TeleportService"))
GF.rejoin = function()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end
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

-- config: Nightwatch's settings in the executor workspace, loaded on start --------------------------------------
local CONFIG_FILE = CACHE .. "/eve/config.json"
local SETTERS = {
	recoil = GF.setRecoil, spread = GF.setSpread, noSuppression = GF.setNoSuppression, infStamina = GF.setInfStamina,
	grenadeEsp = GF.setGrenadeEsp, molotovEsp = GF.setMolotovEsp, smokeOpacity = GF.setSmokeOpacity, noFlash = GF.setNoFlash, seeIR = GF.setSeeIR,
	antiAfk = GF.setAntiAfk, pingWarn = GF.setPingWarn, allTracers = GF.setAllTracers, tracerSize = GF.setTracerSize,
	bulletPath = GF.setBulletPath, grenadePath = GF.setGrenadePath, noWeather = GF.setNoWeather,
	aim = GF.setAim, trigger = GF.setTrigger, crosshair = GF.setCrosshair, hitmarker = GF.setHitmarker, zoom = GF.setZoom, snaplines = GF.setSnaplines, arrows = GF.setArrows,
	reticleOn = GF.setReticle, reticlePreset = GF.setReticlePreset, reticleCustom = GF.setReticleCustom,
	reticleColor = GF.setReticleColor, visibleColor = GF.setVisibleColor, stats = GF.setStats,
}
local ESP_TAG = { "ShowNames", "ShowTeamLabel", "ShowDistance", "ShowHealth", "ShowWeapon" }
local ESP_FILTER = { "ShowBoxes", "ShowSkeletons", "ShowTeammates", "ThroughWalls", "DistanceFilter", "VisibleCheck", "ShowUnknown" }
local ESP_PLAIN = { "RangeFade", "LineThickness", "StrokeAlpha", "SoundVizMaxDist" }
GF.saveConfig = function()
	local cfg = E.cfg()
	local out = { game = {}, esp = {}, keys = { toggle = cfg.ToggleKey.Name, menu = cfg.MenuKey.Name } }
	for k, v in pairs(GS) do out.game[k] = v end
	for _, list in ipairs({ ESP_TAG, ESP_FILTER, ESP_PLAIN }) do for _, k in ipairs(list) do out.esp[k] = cfg[k] end end
	out.esp.MaxDistance, out.esp.ActivePreset = cfg.MaxDistance, cfg.ActivePreset
	if isfolder and makefolder then
		if not isfolder(CACHE) then makefolder(CACHE) end
		if not isfolder(CACHE .. "/eve") then makefolder(CACHE .. "/eve") end
	end
	writefile(CONFIG_FILE, HttpService:JSONEncode(out))
end
GF.loadConfig = function(silent)
	if not (isfile and readfile and isfile(CONFIG_FILE)) then
		if silent then return false end
		error("no saved config yet")
	end
	local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
	for k, v in pairs(data.game or {}) do
		if SETTERS[k] then pcall(SETTERS[k], v) elseif GS[k] ~= nil then GS[k] = v end
	end
	local cfg, esp = E.cfg(), data.esp or {}
	for _, k in ipairs(ESP_TAG) do if esp[k] ~= nil then E.setTagPart(k, esp[k]) end end
	for _, k in ipairs(ESP_FILTER) do if esp[k] ~= nil then E.setFilter(k, esp[k]) end end
	for _, k in ipairs(ESP_PLAIN) do if esp[k] ~= nil then cfg[k] = esp[k] end end
	if esp.MaxDistance then E.setMaxDistance(esp.MaxDistance) end
	if esp.ActivePreset then pcall(E.setPreset, esp.ActivePreset) end
	local keys = data.keys or {}
	if keys.toggle and Enum.KeyCode[keys.toggle] then E.setToggleKey(Enum.KeyCode[keys.toggle]) end
	if keys.menu and Enum.KeyCode[keys.menu] then E.setMenuKey(Enum.KeyCode[keys.menu]) end
	return true
end
root:add(function()
	aimConn:Disconnect()
	aimGui:Destroy()
end)

task.defer(function() pcall(GF.loadConfig, true) end)
-- one slow loop for everything that needs repeating
local alive = true
root:add(function()
	alive = false
	GS.seeIR = false                          -- the hook stays installed but passes everything through
	for key in pairs(overrides) do setOverride(key, nil) end
	if flashConn then flashConn:Disconnect() end
	for _, f in ipairs(flashContainers()) do f.Visible = true end
	if idledConn then idledConn:Disconnect() end
	if effectsConn then effectsConn:Disconnect() end
	if effectsRemoving then effectsRemoving:Disconnect() end
	markFolder:Destroy()
end)
task.spawn(function()
	local lastPoke, lastWarn, lastFx = 0, -100, nil
	while alive do
		task.wait(0.5)
		pcall(reapply)
		local now = os.clock()
		if GS.antiAfk and afkPoke and now - lastPoke > 4 then
			lastPoke = now
			pcall(afkPoke)
		end
		-- the match kicks you above 0.6 s of ping (plr_ping_limit_sec)
		if GS.pingWarn then
			local p = GF.ping()
			if p > 0.45 and now - lastWarn > 20 then
				lastWarn = now
				notify("High ping", ("%d ms - the match kicks you at %d ms"):format(math.floor(p * 1000),
					math.floor(((shared() and shared().plr_ping_limit_sec and shared().plr_ping_limit_sec.value) or 0.6) * 1000)))
			end
		end
		-- workspace.ignore.effects is created with the map; re-hook when it changes
		if GS.grenadeEsp or GS.molotovEsp then
			local fx = effectsFolder()
			if fx ~= lastFx then lastFx = fx; hookEffects() end
			for part, m in pairs(marks) do
				if not part.Parent then unmark(part)
				elseif m.kind == "grenade" then
					local cam = Workspace.CurrentCamera
					local d = cam and (cam.CFrame.Position - part.Position).Magnitude or 0
					m.label.Text = ("GRENADE  %dm"):format(math.floor(d / 3.57 + 0.5))
				end
			end
		end
	end
end)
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

local function CfgToggle(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, CFG[key], function(v) E.setFilter(key, v) end)
end

local function MiscToggle(card, order, first, name, label, desc)
	local mod = E.findMisc(name)
	if not mod then return end
	ToggleRow(card, order, first, label, desc, E.miscState[mod.Name], function(v) E.setMisc(mod, v) end)
end

-- Visuals: everything drawn on players and throwables
local function buildVisuals(cols)
	local GS = GF.state
	local vc = Card(cols[1], "Player ESP", 1)
	ToggleRow(vc, 1, true, "Enable ESP", "Draw enemies (" .. CFG.ToggleKey.Name .. ")", E.isEnabled(), E.setEnabled, "esp")
	CfgToggle(vc, 2, false, "Boxes", "A box around each player", "ShowBoxes")
	CfgToggle(vc, 3, false, "Skeletons", "Lines along the head, body, arms and legs", "ShowSkeletons")
	CfgToggle(vc, 4, false, "Show Teammates", "Also draw your own team, in blue", "ShowTeammates")
	CfgToggle(vc, 5, false, "Through Walls", "Off: only draw players you can see", "ThroughWalls")
	CfgToggle(vc, 6, false, "Show Unknown", "Players whose side the game hasn't sent yet, in orange (never aimed at)", "ShowUnknown")
	ButtonRow(vc, 7, { { "Tactical Pulse (" .. CFG.PulseDuration .. "s Scan)", "scan", true, E.pulse } })
	ToggleRow(vc, 8, false, "Visible Colour", "Enemies you can see right now change colour", CFG.VisibleCheck, function(v) E.setFilter("VisibleCheck", v) end)
	local vnames = {}
	for _, c in ipairs(GF.VISIBLE_COLOURS) do vnames[#vnames + 1] = c[1] end
	DropRow(vc, 9, false, "Visible Colour", vnames, GS.visibleColor, GF.setVisibleColor, 140)
	StatusRow(vc, 10, false, "Players Drawn", 0.3, function()
		return E.isEnabled() and tostring(E.count()) or "ESP off"
	end)

	local tg = Card(cols[1], "Overhead Tag", 2)
	ToggleRow(tg, 1, true, "Name", "The player's name (bots show as Bot)", CFG.ShowNames, function(v) E.setTagPart("ShowNames", v) end)
	ToggleRow(tg, 2, false, "Team", "Ally / Enemy and ANTO / SYNO", CFG.ShowTeamLabel, function(v) E.setTagPart("ShowTeamLabel", v) end)
	ToggleRow(tg, 3, false, "Distance", "How far away they are", CFG.ShowDistance, function(v) E.setTagPart("ShowDistance", v) end)
	ToggleRow(tg, 4, false, "Health Bar", "Their remaining health", CFG.ShowHealth, function(v) E.setTagPart("ShowHealth", v) end)
	ToggleRow(tg, 5, false, "Weapon", "The gun they're holding", CFG.ShowWeapon, function(v) E.setTagPart("ShowWeapon", v) end)

	local ds = Card(cols[2], "Range & Style", 1)
	CfgToggle(ds, 1, true, "Limit Range", "Ignore players further than the distance below", "DistanceFilter")
	SliderRow(ds, 2, false, { "Max Distance (Studs)", 50, 1500, CFG.MaxDistance, "", 0 }, CFG.MaxDistance, E.setMaxDistance)
	ToggleRow(ds, 3, false, "Fade Near the Limit", "Fade out over the last 30% of the range", CFG.RangeFade, function(v) CFG.RangeFade = v end)
	DropRow(ds, 4, false, "Colours", CFG.PresetOrder, CFG.ActivePreset, E.setPreset)
	SliderRow(ds, 5, false, { "Line Thickness (px)", 1, 4, CFG.LineThickness, "", 1 }, CFG.LineThickness, function(v) CFG.LineThickness = v end)
	SliderRow(ds, 6, false, { "Line Transparency", 0, 0.9, CFG.StrokeAlpha, "", 2 }, CFG.StrokeAlpha, function(v) CFG.StrokeAlpha = v end)

	local th = Card(cols[2], "Throwables", 2)
	ToggleRow(th, 1, true, "Grenades", "Live grenades with their distance, through walls", GS.grenadeEsp, GF.setGrenadeEsp)
	ToggleRow(th, 2, false, "Grenade Paths", "The game's own flight lines for every grenade, kept 10 s", GS.grenadePath, GF.setGrenadePath)
	ToggleRow(th, 3, false, "Molotov Fire", "Outline the burning area", GS.molotovEsp, GF.setMolotovEsp)

	local sc = Card(cols[1], "Screen", 3)
	ToggleRow(sc, 1, true, "Snaplines", "A line from the bottom of the screen to every enemy", GS.snaplines, GF.setSnaplines)
	ToggleRow(sc, 2, false, "Off-screen Arrows", "Arrows at the screen edge for enemies out of view", GS.arrows, GF.setArrows)

	local rt = Card(cols[2], "Scope Reticle", 3)
	ToggleRow(rt, 1, true, "Custom Reticle", "Swap your sight's reticle image and colour (only you see it)", GS.reticleOn, GF.setReticle)
	local rnames = {}
	for _, r in ipairs(GF.RETICLES) do rnames[#rnames + 1] = r[1] end
	DropRow(rt, 2, false, "Reticle", rnames, GS.reticlePreset, GF.setReticlePreset, 230)
	InputRow(rt, 3, false, "Custom Image", "Pick Custom above, then paste any image id", GS.reticleCustom, "rbxassetid / id", GF.setReticleCustom)
	local cnames = {}
	for _, c in ipairs(GF.RETICLE_COLOURS) do cnames[#cnames + 1] = c[1] end
	DropRow(rt, 4, false, "Reticle Colour", cnames, GS.reticleColor, GF.setReticleColor, 140)
end

-- Combat: aiming and your weapon
local function buildCombat(cols)
	local GS = GF.state
	local am = Card(cols[1], "Aim Assist", 1)
	ToggleRow(am, 1, true, "Aim Assist", "Pulls your aim to the nearest enemy while you hold right mouse", GS.aim, GF.setAim)
	DropRow(am, 2, false, "Aim At", { "Head", "Torso" }, GS.aimPart == "head" and "Head" or "Torso",
		function(v) GS.aimPart = string.lower(v) end, 140)
	SliderRow(am, 3, false, { "Field of View (px)", 30, 500, GS.aimFov, "", 0 }, GS.aimFov, function(v) GS.aimFov = v end)
	SliderRow(am, 4, false, { "Strength (1 = snap)", 0.05, 1, GS.aimSmooth, "", 2 }, GS.aimSmooth, function(v) GS.aimSmooth = v end)
	ToggleRow(am, 5, false, "Visible Only", "Skip enemies behind walls", GS.aimVisible, function(v) GS.aimVisible = v end)
	ToggleRow(am, 6, false, "Show Field of View", "Draw the circle around the crosshair", GS.aimCircle, function(v) GS.aimCircle = v end)
	ToggleRow(am, 7, false, "Team Check", "Only enemies (off: anyone but you); also used by the triggerbot", GS.aimTeamCheck, function(v) GS.aimTeamCheck = v end)

	local tb = Card(cols[1], "Triggerbot", 2)
	ToggleRow(tb, 1, true, "Triggerbot", "Fires when your crosshair is on an enemy", GS.trigger, GF.setTrigger)
	SliderRow(tb, 2, false, { "Delay (s)", 0, 0.3, GS.triggerDelay, "", 2 }, GS.triggerDelay, function(v) GS.triggerDelay = v end)

	local zm = Card(cols[1], "Zoom", 3)
	ToggleRow(zm, 1, true, "Zoom", "Hold the zoom key to zoom in", GS.zoom, GF.setZoom)
	SliderRow(zm, 2, false, { "Zoom Amount (x)", 1.5, 8, GS.zoomAmount, "", 1 }, GS.zoomAmount, function(v) GS.zoomAmount = v end)
	KeyRow(zm, 3, false, "Zoom Key", "Hold to zoom", function() return Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock end,
		function(k) GS.zoomKey = k.Name end)

	local hm = Card(cols[2], "Hitmarker", 3)
	ToggleRow(hm, 1, true, "Hitmarker", "Call of Duty style: white for a hit, red for a kill; only your own hits", GS.hitmarker, GF.setHitmarker)
	ToggleRow(hm, 2, false, "Hit Sound", "A short tick with the marker", GS.hitSound, function(v) GS.hitSound = v end)


	local wp = Card(cols[2], "Weapon", 1)
	SliderRow(wp, 1, true, { "Recoil (1 = normal, 0 = none)", 0, 1, GS.recoil, "", 2 }, GS.recoil, GF.setRecoil)
	SliderRow(wp, 2, false, { "Bullet Spread (1 = normal, 0 = none)", 0, 1, GS.spread, "", 2 }, GS.spread, GF.setSpread)
	ToggleRow(wp, 3, false, "No Suppression", "No screen shake when bullets fly past you", GS.noSuppression, GF.setNoSuppression)
	ToggleRow(wp, 4, false, "Bullet Path", "The game's debug lines: barrel direction and the real shot", GS.bulletPath, GF.setBulletPath)
	ToggleRow(wp, 5, false, "Crosshair", "A small cross in the middle of the screen", GS.crosshair, GF.setCrosshair)

	local mv = Card(cols[2], "Movement", 2)
	ToggleRow(mv, 1, true, "Infinite Stamina", "Running, jumping, leaning, vaulting and holding breath cost nothing", GS.infStamina, GF.setInfStamina)
	SubLabel(mv, 2, "The server checks movement, so speed, fly and similar aren't offered.")
	if not GF.available() then
		SubLabel(wp, 6, "The game's settings module didn't load, so the sliders and switches here have no effect.")
	end
end

-- World: lighting, weather and battlefield effects
local function buildWorld(cols)
	local GS = GF.state
	local li = Card(cols[1], "Lighting", 1)
	MiscToggle(li, 1, true, "Fullbright / Ambient Boost", "Fullbright", "Brighten dark areas")
	ToggleRow(li, 2, false, "No Weather", "Stop rain, snow and fog storms", GS.noWeather, GF.setNoWeather)
	ToggleRow(li, 3, false, "Lock Time of Day", "Keep the clock at the time below", CFG.TimeOverrideEnabled, E.setTimeOverride)
	SliderRow(li, 4, false, { "Clock Time (0 - 24h)", 0, 24, CFG.ClockTime, "", 1 }, CFG.ClockTime, E.setClockTime)
	ToggleRow(li, 5, false, "Set Fog Distance", "Push the fog back to the distance below", CFG.FogOverrideEnabled, E.setFogOverride)
	SliderRow(li, 6, false, { "Fog End Distance", 50, 5000, CFG.FogEnd, "", 0 }, CFG.FogEnd, E.setFogEnd)

	local fx = Card(cols[2], "Battlefield Effects", 1)
	SliderRow(fx, 1, true, { "Smoke Opacity (1 = normal, 0 = see-through)", 0, 1, GS.smokeOpacity, "", 2 }, GS.smokeOpacity, GF.setSmokeOpacity)
	ToggleRow(fx, 2, false, "No Flashbang", "Hide the flashbang white-out and black-out", GS.noFlash, GF.setNoFlash)
	ToggleRow(fx, 3, false, "Show Every Tracer", "Every bullet leaves a tracer, so you see where shots come from", GS.allTracers, GF.setAllTracers)
	SliderRow(fx, 4, false, { "Tracer Size (1 = normal)", 0.5, 4, GS.tracerSize, "", 1 }, GS.tracerSize, GF.setTracerSize)
	ToggleRow(fx, 5, false, "See IR Lasers & Lights", "Riskiest toggle: hooks a game function to show IR without night vision", GS.seeIR, function(v)
		local ok, err = pcall(GF.setSeeIR, v)
		if not ok then GS.seeIR = false; notify("IR vision", tostring(err)) end
	end)

	local au = Card(cols[2], "Sound", 2)
	ToggleRow(au, 1, true, "Sound Rings", "A ring wherever a sound plays, footsteps included", CFG.SoundVizEnabled, E.setSoundViz)
	SliderRow(au, 2, false, { "Sound Ring Range", 50, 600, CFG.SoundVizMaxDist, "", 0 }, CFG.SoundVizMaxDist, function(v) CFG.SoundVizMaxDist = v end)
end

-- Misc: keys, session, server and settings
local function buildMisc(cols)
	local GS = GF.state
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "ESP Key", "Turns the ESP on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[1], "Session", 2)
	ToggleRow(se, 1, true, "Anti-AFK", "Stops the match's 60 s and Roblox's 20 min idle kicks", GS.antiAfk, GF.setAntiAfk)
	ToggleRow(se, 2, false, "Ping Warning", "Warns above 450 ms (the match kicks at 600 ms)", GS.pingWarn, GF.setPingWarn)
	StatusRow(se, 3, false, "Ping", 0.5, function() return math.floor(GF.ping() * 1000) .. " ms" end)
	ToggleRow(se, 4, false, "Session Stats", "Kills, hits and headshots in the corner of the screen", GS.stats, GF.setStats)
	ButtonRow(se, 5, { { "Reset Stats", "rotate-ccw", false, GF.resetStats } })

	local sv = Card(cols[2], "Server", 1)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	ToggleRow(cf, 2, false, "Auto-save", "Save every change automatically", GS.autoSave, function(v) GS.autoSave = v end)
	SubLabel(cf, 3, "Saved settings load automatically every time Nightwatch starts.")

	local tl = Card(cols[2], "Troubleshooting", 3)
	ButtonRow(tl, 1, { { "Rescan Players", "scan", false, E.rescan } })
	StatusRow(tl, 2, false, "Team Data", 1, function()
		local r = E.registry()
		return r.source .. "  ·  " .. r.count .. " players"
	end)
	StatusRow(tl, 3, false, "Your Team", 1, function()
		local r = E.registry()
		return r.myTeam and (E.teamName(r.myTeam) or r.myTeam) or "not known yet"
	end)
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "visuals", icon = "scan", name = "Visuals", desc = "Player ESP, tags, colours, throwables, snaplines and your scope reticle.", build = buildVisuals },
	{ id = "combat", icon = "gauge", name = "Combat", desc = "Aim assist, triggerbot, zoom, weapon, hitmarker and stamina.", build = buildCombat },
	{ id = "world", icon = "monitor", name = "World", desc = "Lighting, weather, smoke, flashbangs, tracers and sound.", build = buildWorld },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, anti-AFK, ping, session stats, server and settings.", build = buildMisc },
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
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Nightwatch is running"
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
