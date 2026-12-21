-- Garden of Eden / Seth (Ghost Driver, PlaceId 137228775845999)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Seth's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/seth/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/seth/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/seth") then makefolder(CACHE .. "/seth") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Seth started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
	painting = "seth/assets/painting.jpg",
	painting_dim = "seth/assets/painting-dim.jpg",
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
local GAME_TITLE = "Ghost Driver"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = info.Name end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT, HEAD, TABFONT = {}, nil, nil, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Seth] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Seth makes is placed where the game's own scripts can look.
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
if type(GENV.__seth_unload) == "function" then pcall(GENV.__seth_unload) end
do
	local function unload() root:clean() end
	GENV.__seth_unload = unload
	root:add(function() if GENV.__seth_unload == unload then GENV.__seth_unload = nil end end)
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
	local AR = 1.9785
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
	local brand = new("TextButton", { Text = "Seth.", FontFace = SCRIPT, TextSize = 40, BackgroundTransparency = 1, Position = UDim2.fromOffset(32, 17),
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

------------------------------------------------------------------------------------------------ engine
-- Seth: driving aids for Ghost Driver (traffic weaving), built from a dump of it (tools/dumper.lua).
-- What the game does that matters here:
--  * Traffic is drawn on your side: models in workspace.TrafficFolder with a Body and an invisible CoreHitbox
--    that faces along the road. Their speed isn't stored anywhere, so it's measured from how they move.
--  * Player cars are tagged PlayerCar (OwnerName, CarName), police cars PoliceAI; roadside patrols are models in
--    workspace.RoadsidePatrols and go after anyone above 126 mph.
--  * 1 stud a second is 0.49 mph (Shared.SpeedUnits).
--  * Weather and sky are picked through Remotes.WeatherBridge / SkyboxBridge, the events its own settings use.
-- Crashes, near misses and points are decided by the game's own protected script. Seth never touches that script or
-- sends scores: the only thing it sends is the claim button's requests. The Car tab changes your own car's physics
-- and the traffic's hitboxes, on your side.
local ContextActionService = ref(game:GetService("ContextActionService"))
local CollectionService = ref(game:GetService("CollectionService"))
local Lighting = ref(game:GetService("Lighting"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.U,   -- the game uses most other letters
	MenuAction = "seth_menu_" .. randomName(), ActionName = "seth_guide_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state
local MPH, METRES = 0.49, 0.49 / 2.236936                -- per stud a second / per stud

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
	local function handleGuideToggle(_, inputState)
		if inputState ~= Enum.UserInputState.Begin or KEYCAP.active then return Enum.ContextActionResult.Pass end
		GS.guide = not GS.guide
		if TOGGLES.guide then TOGGLES.guide.set(GS.guide) end
		return Enum.ContextActionResult.Sink
	end
	E.setMenuKey = function(k) CFG.MenuKey = k; bindActionKey(CFG.MenuAction, k, handleMenuToggle) end
	E.setToggleKey = function(k) CFG.ToggleKey = k; bindActionKey(CFG.ActionName, k, handleGuideToggle) end
	E.setMenuKey(CFG.MenuKey)
	E.setToggleKey(CFG.ToggleKey)
	root:add(function()
		ContextActionService:UnbindAction(CFG.MenuAction)
		ContextActionService:UnbindAction(CFG.ActionName)
	end)
end

------------------------------------------------------------------------------------------------ your car, traffic, units
do
	local UP = Vector3.new(0, 1, 0)
	E.metric = function() return LocalPlayer:GetAttribute("UseKMH") == true end
	E.speedText = function(studs)
		if E.metric() then return math.floor(studs * MPH * 1.609 + 0.5) .. " km/h" end
		return math.floor(studs * MPH + 0.5) .. " mph"
	end
	E.distText = function(studs)
		if E.metric() then return math.floor(studs * METRES + 0.5) .. " m" end
		return math.floor(studs * METRES * 3.28084 + 0.5) .. " ft"
	end
	local function flat(v)
		local f = Vector3.new(v.X, 0, v.Z)
		return f.Magnitude > 1e-3 and f.Unit or nil
	end
	-- the car you're driving: centre, velocity, heading and half sizes. Its box is measured every few seconds,
	-- relative to the seat.
	local boxes = setmetatable({}, { __mode = "k" })
	E.me = function()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if not (seat and seat.Name == "DriveSeat") then return nil end
		local car = seat.Parent
		local fwd = flat(seat.CFrame.LookVector)
		if not (car and car:IsA("Model") and fwd) then return nil end
		local b = boxes[car]
		if not b or os.clock() - b.at > 5 then
			local cf, size = car:GetBoundingBox()
			b = { offset = seat.CFrame:PointToObjectSpace(cf.Position), at = os.clock(),
				hw = math.clamp(size.X / 2, 2, 5), hl = math.clamp(size.Z / 2, 4, 14) }
			boxes[car] = b
		end
		local vel = seat.AssemblyLinearVelocity
		return { car = car, seat = seat, pos = seat.CFrame:PointToWorldSpace(b.offset), vel = vel, fwd = fwd, hw = b.hw, hl = b.hl,
			speed = Vector3.new(vel.X, 0, vel.Z).Magnitude }
	end
	-- the road, learnt from the traffic: every car leaves its heading behind in a coarse grid, so the road's
	-- direction where you are is known even while you're steering across it
	local CELL, prints, count = 40, {}, 0
	local function cellOf(x, y, z) return math.floor(x / CELL) .. "," .. math.floor(y / CELL) .. "," .. math.floor(z / CELL) end
	E.learn = function(pos, fwd)
		local key = cellOf(pos.X, pos.Y, pos.Z)
		if not prints[key] then
			if count > 6000 then table.clear(prints); count = 0 end
			count += 1
		end
		prints[key] = { pos = pos, fwd = fwd }
	end
	E.roadAt = function(pos, heading)
		local best, bestD = nil, 70
		for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
			local p = prints[cellOf(pos.X + dx * CELL, pos.Y + dy * CELL, pos.Z + dz * CELL)]
			local d = p and (p.pos - pos).Magnitude
			if d and d < bestD then best, bestD = p, d end
		end end end
		if not best then return heading end
		local f = best.fwd:Dot(heading) < 0 and -best.fwd or best.fwd
		return f:Dot(heading) > 0.8 and f or heading             -- far off your heading: another road, or you're turning round
	end
	-- traffic near you, with its measured velocity. Models are reused for new cars, so a jump or a new id starts over.
	local known = setmetatable({}, { __mode = "k" })
	E.traffic, E.trafficAt = {}, -1
	E.velOf = function(m) return known[m] and known[m].vel end
	E.readTraffic = function(now)
		E.trafficAt = now
		local out = {}
		local folder = Workspace:FindFirstChild("TrafficFolder")
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			local k = known[m]
			if not k then k = {}; known[m] = k end
			if k.box == nil or k.box.Parent ~= m then k.box, k.body, k.hw = m:FindFirstChild("CoreHitbox"), m:FindFirstChild("Body"), nil end
			local box = k.box
			local fwd = box and flat(box.CFrame.LookVector)
			if fwd then
				local pos, id = box.Position, m:GetAttribute("TrafficId")
				if k.id ~= id or not k.p0 or (pos - k.p0).Magnitude > 120 then
					k.id, k.p0, k.t0, k.vel = id, pos, now, nil
				elseif now - k.t0 >= 0.1 then
					local v = (pos - k.p0) / (now - k.t0)
					k.vel = k.vel and k.vel + (v - k.vel) * 0.5 or v
					k.p0, k.t0 = pos, now
				end
				-- the visible body's size along and across the road (the hitbox itself is smaller than the car)
				if not k.hw then
					local part = k.body and k.body:IsA("BasePart") and k.body or box
					local cf, s = part.CFrame, part.Size
					local function half(axis)
						return (math.abs(cf.RightVector:Dot(axis)) * s.X + math.abs(cf.UpVector:Dot(axis)) * s.Y + math.abs(cf.LookVector:Dot(axis)) * s.Z) / 2
					end
					k.hw, k.hl, k.hh = half(fwd:Cross(UP)), half(fwd), half(UP)
				end
				E.learn(pos, fwd)
				if k.vel then out[#out + 1] = { model = m, pos = pos, fwd = fwd, vel = k.vel, hw = k.hw, hl = k.hl, hh = k.hh } end
			end
		end
		E.traffic = out
		return out
	end
	-- how you'll pass one car, measured along the road, so it holds in bends: on a curve the straight line between
	-- two cars in the same lane points halfway between the road's direction at each of them
	--   along  distance ahead (negative: behind)        lat   how far to your right it is
	--   gap    space between the two bodies sideways (negative: you'd hit it)
	--   time   seconds until you're alongside (0: already), nil if you aren't catching it
	E.pass = function(me, c)
		local look = c.fwd
		local road = me.road or me.fwd
		if look:Dot(road) < 0 then look = -look end
		local rel, mid = c.pos - me.pos, (look + road).Unit
		local along, lat = rel:Dot(mid), rel:Dot(mid:Cross(UP))
		local closing = me.vel:Dot(road) - c.vel:Dot(look)
		local reach = me.hl + c.hl
		local time
		if math.abs(along) < reach then time = 0
		elseif along > 0 and closing > 4 then time = (along - reach) / closing end
		return { along = along, lat = lat, gap = math.abs(lat) - me.hw - c.hw, time = time, closing = closing, car = c }
	end
	-- for each sideways shift, how long that path stays clear (capped at `horizon` seconds)
	E.paths = function(me, passes, shifts, horizon, margin)
		local out = {}
		for i, s in ipairs(shifts) do
			local t = horizon
			for _, p in ipairs(passes) do
				if p.time and p.time < t and math.abs(p.lat - s) < me.hw + p.car.hw + margin then t = p.time end
			end
			out[i] = t
		end
		return out
	end
	-- the best path: the longest clear time, less a little for every stud you'd have to move, and never one you'd
	-- have to cross a car alongside you (or the edge of the road) to reach
	E.best = function(shifts, times, left, right)
		local mid = (#shifts + 1) / 2
		local best, score = mid, times[mid] + 0.4               -- staying put wins ties
		for _, dir in ipairs({ -1, 1 }) do
			local i = mid + dir
			while shifts[i] and shifts[i] >= -left and shifts[i] <= right and times[i] > 0.15 do
				local sc = times[i] - math.abs(shifts[i]) * 0.035
				if sc > score then best, score = i, sc end
				i += dir
			end
		end
		return best
	end

	-- frames and labels that are reused every frame
	E.pool = function(parent, make)
		local items, n = {}, 0
		return {
			next = function()
				n += 1
				if not items[n] then items[n] = make(); items[n].Parent = parent end
				items[n].Visible = true
				return items[n]
			end,
			done = function()
				for i = n + 1, #items do items[i].Visible = false end
				n = 0
			end,
		}
	end
	E.makeBox = function()
		local f = Instance.new("Frame")
		f.BackgroundTransparency, f.BorderSizePixel = 1, 0
		local s = Instance.new("UIStroke")
		s.Name, s.Thickness, s.LineJoinMode = "Line", 1.5, Enum.LineJoinMode.Miter
		s.Parent = f
		return f
	end
	E.makeLabel = function()
		local l = Instance.new("TextLabel")
		l.AnchorPoint, l.Size, l.BackgroundTransparency = Vector2.new(0.5, 1), UDim2.fromOffset(220, 30), 1
		l.Font, l.TextSize, l.TextStrokeTransparency, l.RichText = Enum.Font.GothamMedium, 12, 0.35, true
		l.TextYAlignment = Enum.TextYAlignment.Bottom
		return l
	end
	-- the screen rectangle around a box standing on the road; nil when any of it is behind you or it's out of view
	E.rect = function(cam, pos, fwd, hw, hh, hl)
		local right = fwd:Cross(UP)
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		for i = 0, 7 do
			local a, b, c = i % 2 * 2 - 1, math.floor(i / 2) % 2 * 2 - 1, math.floor(i / 4) * 2 - 1
			local p = cam:WorldToViewportPoint(pos + right * (a * hw) + UP * (b * hh) + fwd * (c * hl))
			if p.Z <= 0.5 then return nil end
			x0, y0, x1, y1 = math.min(x0, p.X), math.min(y0, p.Y), math.max(x1, p.X), math.max(y1, p.Y)
		end
		local vp = cam.ViewportSize
		if x1 < 0 or y1 < 0 or x0 > vp.X or y0 > vp.Y then return nil end
		return x0, y0, x1, y1
	end
	E.RED, E.YELLOW, E.GREEN = Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 205, 60), Color3.fromRGB(80, 230, 120)
	E.blend = function(t)                                   -- 0 = red, 0.5 = yellow, 1 = green
		t = math.clamp(t, 0, 1)
		if t < 0.5 then return E.RED:Lerp(E.YELLOW, t * 2) end
		return E.YELLOW:Lerp(E.GREEN, t * 2 - 1)
	end
end

------------------------------------------------------------------------------------------------ traffic guide
do
	GS.guide, GS.boxes, GS.labels, GS.strip, GS.warnHit, GS.beep = false, true, true, true, true, false
	GS.guideRange, GS.closeGap, GS.warnTime = 150, 4, 1.2
	local gui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 985 })
	root:add(gui)
	local boxes, labels = E.pool(gui, E.makeBox), E.pool(gui, E.makeLabel)

	-- the path strip: one cell for every 4 studs left and right of you
	local SHIFTS, HORIZON = {}, 5
	for i = -8, 8 do SHIFTS[#SHIFTS + 1] = i * 4 end
	local strip = Instance.new("Frame")
	strip.AnchorPoint, strip.Position, strip.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.12, 0), UDim2.fromOffset(#SHIFTS * 24, 26)
	strip.BackgroundTransparency, strip.Visible = 1, false
	strip.Parent = gui
	local cells = {}
	for i in ipairs(SHIFTS) do
		local c = Instance.new("Frame")
		c.Position, c.Size, c.BorderSizePixel = UDim2.fromOffset((i - 1) * 24 + 1, 8), UDim2.fromOffset(22, 10), 0
		c.Parent = strip
		corner(c, 2)
		cells[i] = c
	end
	local you = Instance.new("Frame")
	you.AnchorPoint, you.Position, you.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 21), UDim2.fromOffset(22, 3)
	you.BackgroundColor3, you.BorderSizePixel = Color3.new(1, 1, 1), 0
	you.Parent = strip
	local arrow = Instance.new("TextLabel")
	arrow.AnchorPoint, arrow.Size, arrow.BackgroundTransparency = Vector2.new(0.5, 1), UDim2.fromOffset(22, 14), 1
	arrow.Font, arrow.TextSize, arrow.Text, arrow.TextColor3, arrow.TextStrokeTransparency = Enum.Font.GothamBold, 14, "▼", Color3.new(1, 1, 1), 0.4
	arrow.Parent = strip
	local warn = Instance.new("TextLabel")
	warn.AnchorPoint, warn.Position, warn.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.12, 34), UDim2.fromOffset(500, 30)
	warn.BackgroundTransparency, warn.Font, warn.TextSize, warn.TextColor3, warn.TextStrokeTransparency = 1, Enum.Font.GothamBold, 22, E.RED, 0.2
	warn.Visible = false
	warn.Parent = gui
	local beep = Instance.new("Sound")
	pcall(function() beep.SoundId = "rbxasset://sounds/electronicpingshort.wav" end)
	beep.Volume, beep.PlaybackSpeed = 0.4, 1.3
	beep.Parent = gui

	-- how far the road goes to each side: a ray to the barrier, ignoring cars and traffic
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	local edge = { at = -1, left = 32, right = 32 }
	local function edges(me, look, now)
		if now - edge.at < 0.15 then return edge.left, edge.right end
		edge.at = now
		local skip = { me.car }
		if LocalPlayer.Character then skip[#skip + 1] = LocalPlayer.Character end
		for _, n in ipairs({ "TrafficFolder", "RoadsidePatrols", "VanishingTrafficFolder", "TrafficBoxes" }) do
			local f = Workspace:FindFirstChild(n)
			if f then skip[#skip + 1] = f end
		end
		for _, t in ipairs({ "PlayerCar", "PoliceAI" }) do for _, c in ipairs(CollectionService:GetTagged(t)) do skip[#skip + 1] = c end end
		ray.FilterDescendantsInstances = skip
		local right = look:Cross(Vector3.new(0, 1, 0))
		local from = me.pos + Vector3.new(0, 1, 0)
		local function side(dir)
			local hit = Workspace:Raycast(from, dir * 40, ray)
			return hit and math.max((hit.Position - from).Magnitude - me.hw, 0) or 32
		end
		edge.left, edge.right = side(-right), side(right)
		return edge.left, edge.right
	end

	local lastBeep, failed = 0, false
	local function step()
		local now = os.clock()
		local cam = Workspace.CurrentCamera
		local me = (GS.guide or GS.radar) and cam and E.me()
		if me then E.readTraffic(now) end
		if not (GS.guide and me) then
			boxes.done(); labels.done()
			strip.Visible, warn.Visible = false, false
			return
		end
		local passes = {}
		me.road = E.roadAt(me.pos, me.fwd)
		for _, c in ipairs(E.traffic) do
			local p = E.pass(me, c)
			if p.along > -(me.hl + c.hl) and p.along * METRES <= GS.guideRange then passes[#passes + 1] = p end
		end
		table.sort(passes, function(a, b) return a.along < b.along end)
		local hit
		for i, p in ipairs(passes) do
			local hitting = p.gap < 0 and p.time ~= nil and p.time > 0
			if hitting and (not hit or p.time < hit.time) then hit = p end
			if i <= 40 and (GS.boxes or GS.labels) then
				local x0, y0, x1, y1 = E.rect(cam, p.car.pos, p.car.fwd, p.car.hw, p.car.hh, p.car.hl)
				if x0 then
					local col = hitting and E.RED or (p.gap < GS.closeGap and E.YELLOW or E.GREEN)
					if GS.boxes then
						local f = boxes.next()
						f.Position, f.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(x1 - x0, y1 - y0)
						f.Line.Color = col
					end
					if GS.labels and p.time and p.time > 0 and i <= 14 then
						local l = labels.next()
						l.Position, l.TextColor3 = UDim2.fromOffset((x0 + x1) / 2, y0 - 3), col
						l.Text = hitting and ("<b>%.1f s</b>"):format(p.time) or ("%.1f s  ·  %s"):format(p.time, E.distText(math.max(p.gap, 0)))
					end
				end
			end
		end
		boxes.done(); labels.done()
		strip.Visible = GS.strip and me.speed * MPH > 20
		if strip.Visible then
			local left, right = edges(me, me.road, now)
			local times = E.paths(me, passes, SHIFTS, HORIZON, 0.5)
			local best = E.best(SHIFTS, times, left, right)
			for i, s in ipairs(SHIFTS) do
				local inside = s >= -left and s <= right
				cells[i].BackgroundColor3 = inside and E.blend((times[i] - 0.5) / (HORIZON - 1.5)) or Color3.fromRGB(30, 30, 34)
				cells[i].BackgroundTransparency = inside and 0.1 or 0.6
			end
			arrow.Position = UDim2.fromOffset((best - 1) * 24 + 12, 8)
		end
		warn.Visible = GS.warnHit and hit ~= nil and hit.time <= GS.warnTime
		if warn.Visible then
			warn.Text = ("CAR AHEAD  %.1f s"):format(hit.time)
			if GS.beep and now - lastBeep > 0.18 + hit.time * 0.25 then lastBeep = now; beep:Play() end
		end
	end
	root:add(RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok and not failed then failed = true; elog("traffic guide error: " .. tostring(err)); notify("Traffic guide", tostring(err)) end
	end))
end

------------------------------------------------------------------------------------------------ police and players
do
	GS.copEsp, GS.copWarn, GS.trapWarn = false, true, true
	GS.carEsp, GS.carCombo, GS.carSpeed, GS.carRange = false, true, true, 1000
	local LIMIT = 126                                          -- mph, RoadsidePolice.SpeedLimitMph
	local gui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 984 })
	root:add(gui)
	local labels = E.pool(gui, E.makeLabel)
	local warn = Instance.new("TextLabel")
	warn.AnchorPoint, warn.Position, warn.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.07, 0), UDim2.fromOffset(520, 22)
	warn.BackgroundTransparency, warn.Font, warn.TextSize, warn.TextStrokeTransparency, warn.Visible = 1, Enum.Font.GothamBold, 16, 0.3, false
	warn.Parent = gui
	local COP, PATROL = Color3.fromRGB(90, 150, 255), Color3.fromRGB(150, 190, 255)
	local function escape(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local function main(o)
		local part = o:IsA("BasePart") and o or o:FindFirstChild("CollisionShell") or o:FindFirstChild("DriveSeat")
			or (o:IsA("Model") and o.PrimaryPart) or o:FindFirstChildWhichIsA("BasePart", true)
		return part and part:IsA("BasePart") and part or nil
	end
	local function readCops()
		local out = {}
		for _, o in ipairs(CollectionService:GetTagged("PoliceAI")) do
			local part = o:IsDescendantOf(Workspace) and main(o)
			if part then out[#out + 1] = { pos = part.Position, part = part, kind = "Police" } end
		end
		for _, n in ipairs({ { "RoadsidePatrols", "Patrol" }, { "PoliceHelicopters", "Helicopter" } }) do
			local f = Workspace:FindFirstChild(n[1])
			for _, o in ipairs(f and f:GetChildren() or {}) do
				local part = main(o)
				if part then out[#out + 1] = { pos = part.Position, part = part, kind = n[2] } end
			end
		end
		return out
	end
	local function readCars()
		local out = {}
		for _, car in ipairs(CollectionService:GetTagged("PlayerCar")) do
			local id = car:GetAttribute("OwnerUserId")
			local part = id and id ~= LocalPlayer.UserId and car:IsDescendantOf(Workspace) and main(car)
			if part then out[#out + 1] = { pos = part.Position, part = part, car = car, plr = Players:GetPlayerByUserId(id) } end
		end
		return out
	end
	E.cops, E.cars = {}, {}
	local function tag(cam, pos, col, txt)
		local sp, on = cam:WorldToViewportPoint(pos + Vector3.new(0, 6, 0))
		if not on then return end
		local l = labels.next()
		l.Position, l.TextColor3, l.Text = UDim2.fromOffset(sp.X, sp.Y), col, txt
	end
	local acc, failed = 1, false
	local function step(dt)
		acc += dt
		if acc >= 0.2 then
			acc = 0
			E.cops = readCops()
			E.cars = (GS.carEsp or GS.radar) and readCars() or {}
		end
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local me = E.me()
		local from = me and me.pos or cam.CFrame.Position
		local nearD, trapD = math.huge, math.huge
		for _, c in ipairs(E.cops) do
			if c.part.Parent then
				c.pos = c.part.Position
				local d = (c.pos - from).Magnitude
				if c.kind == "Patrol" then trapD = math.min(trapD, d) else nearD = math.min(nearD, d) end
				if GS.copEsp then tag(cam, c.pos, c.kind == "Patrol" and PATROL or COP, ("<b>%s</b>  %s"):format(string.upper(c.kind), E.distText(d))) end
			end
		end
		if GS.carEsp then
			for _, c in ipairs(E.cars) do
				if c.part.Parent then
					c.pos = c.part.Position
					local d = (c.pos - from).Magnitude
					if d * METRES <= GS.carRange then
						local name = c.plr and c.plr.DisplayName or c.car:GetAttribute("OwnerName") or "Player"
						local two = { escape(c.car:GetAttribute("CarName") or "Car") }
						if GS.carSpeed then two[#two + 1] = E.speedText(c.part.AssemblyLinearVelocity.Magnitude) end
						local combo = c.plr and c.plr:GetAttribute("DrivingCombo")
						if GS.carCombo and type(combo) == "number" and combo > 0 then two[#two + 1] = combo .. "x combo" end
						tag(cam, c.pos, Color3.new(1, 1, 1), ("<b>%s</b>  %s\n<font size=\"11\" color=\"#D8D8DE\">%s</font>"):format(escape(name), E.distText(d), table.concat(two, "  ·  ")))
					end
				end
			end
		end
		labels.done()
		local text, col
		if me and GS.copWarn and nearD * METRES < 250 then text, col = "POLICE  " .. E.distText(nearD), COP end
		if me and GS.trapWarn and trapD * METRES < 200 then
			local fast = me.speed * MPH > LIMIT
			if fast or not text then
				text = ("PATROL  %s  ·  limit %s"):format(E.distText(trapD), E.speedText(LIMIT / MPH))
				col = fast and E.RED or E.YELLOW
			end
		end
		warn.Visible = text ~= nil
		if text then warn.Text, warn.TextColor3 = text, col end
	end
	root:add(RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok and not failed then failed = true; elog("police / players error: " .. tostring(err)); notify("Players", tostring(err)) end
	end))
	GF.chase = function()
		if LocalPlayer:GetAttribute("PoliceStatus") ~= "CHASE" then return "not chased" end
		local ev = tonumber(LocalPlayer:GetAttribute("PoliceEvadeProgress")) or 0
		return ("%s stars  ·  %d%% escaped"):format(tostring(LocalPlayer:GetAttribute("Wanted") or 0), math.floor((ev <= 1 and ev * 100 or ev) + 0.5))
	end
	GF.chaseCash = function() return "$" .. GF.comma(tonumber(LocalPlayer:GetAttribute("PoliceChaseCash")) or 0) end
	GF.nearestCop = function()
		local me, best = E.me(), nil
		if not me then return "get in a car" end
		for _, c in ipairs(E.cops) do
			local d = (c.pos - me.pos).Magnitude
			if not best or d < best then best = d end
		end
		return best and E.distText(best) or "none nearby"
	end
end

------------------------------------------------------------------------------------------------ radar
do
	GS.radar, GS.radarSize, GS.radarRange = false, 190, 150
	local gui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 983 })
	root:add(gui)
	local disc = Instance.new("Frame")
	disc.AnchorPoint, disc.Position = Vector2.new(0, 0.5), UDim2.new(0, 22, 0.42, 0)
	disc.BackgroundColor3, disc.BackgroundTransparency, disc.Visible = Color3.fromRGB(8, 8, 10), 0.35, false
	disc.Parent = gui
	corner(disc, 99)
	stroke(disc, C.line2)
	local dots = E.pool(disc, function()
		local f = Instance.new("Frame")
		f.AnchorPoint, f.BorderSizePixel = Vector2.new(0.5, 0.5), 0
		corner(f, 1)
		return f
	end)
	-- a point on the disc (-1 to 1), turned so your heading is up; nil when it's out of range
	E.onRadar = function(me, pos, range)
		local d = (pos - me.pos) * METRES
		local x = d:Dot(me.fwd:Cross(Vector3.new(0, 1, 0))) / range
		local y = -d:Dot(me.fwd) / range
		if x * x + y * y > 1 then return nil end
		return x, y
	end
	local function draw()
		local me = GS.radar and E.me() or nil
		disc.Visible = me ~= nil
		if me then
			disc.Size = UDim2.fromOffset(GS.radarSize, GS.radarSize)
			local half = GS.radarSize / 2
			local function plot(pos, col, w, h)
				local x, y = E.onRadar(me, pos, GS.radarRange)
				if not x then return end
				local f = dots.next()
				f.Position, f.Size = UDim2.fromOffset(half + x * (half - 5), half + y * (half - 5)), UDim2.fromOffset(w, h)
				f.BackgroundColor3 = col
			end
			for _, c in ipairs(E.traffic) do plot(c.pos, Color3.fromRGB(190, 190, 198), 4, 7) end
			for _, c in ipairs(E.cars) do plot(c.part.Position, Color3.fromRGB(90, 220, 255), 5, 8) end
			for _, c in ipairs(E.cops) do plot(c.pos, math.floor(os.clock() * 4) % 2 == 0 and E.RED or Color3.fromRGB(70, 110, 255), 6, 9) end
			plot(me.pos, Color3.new(1, 1, 1), 5, 9)
		end
		dots.done()
	end
	root:add(RunService.RenderStepped:Connect(function() pcall(draw) end))
end

------------------------------------------------------------------------------------------------ timers and session
do
	GS.timerHud = false
	local s = { topSpeed = 0, bestCombo = 0, bestRun = 0, crashes = 0 }
	GF.session = s
	local crash0 = tonumber(LocalPlayer:GetAttribute("TrafficCrashSerial"))
	-- acceleration: starts when you pull away from a standstill
	local MARKS = { 60, 100, 150 }
	local run = { armed = false, on = false, t0 = 0, dist = 0, times = {}, best = {} }
	E.run = run
	E.runStep = function(mph, studs, now)
		if mph < 1 then
			run.armed, run.on = true, false
		elseif run.armed then
			run.armed, run.on, run.t0, run.dist, run.times, run.quarter = false, true, now, 0, {}, nil
		end
		if not run.on then return end
		run.dist += studs
		for _, m in ipairs(MARKS) do
			if mph >= m and not run.times[m] then
				run.times[m] = now - run.t0
				run.best[m] = math.min(run.best[m] or math.huge, run.times[m])
			end
		end
		if not run.quarter and run.dist * METRES >= 402.336 then
			run.quarter = now - run.t0
			run.best.quarter = math.min(run.best.quarter or math.huge, run.quarter)
		end
		if now - run.t0 > 60 then run.on = false end
	end
	GF.bestTime = function(k) return run.best[k] and ("%.2f s"):format(run.best[k]) or "-" end
	GF.resetSession = function()
		s.topSpeed, s.bestCombo, s.bestRun, s.crashes = 0, 0, 0, 0
		crash0 = tonumber(LocalPlayer:GetAttribute("TrafficCrashSerial"))
		table.clear(run.best)
	end
	local gui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 982 })
	root:add(gui)
	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint, lbl.Position, lbl.Size, lbl.BackgroundTransparency = Vector2.new(1, 0.5), UDim2.new(1, -24, 0.36, 0), UDim2.fromOffset(240, 110), 1
	lbl.Font, lbl.TextSize, lbl.TextColor3, lbl.TextStrokeTransparency = Enum.Font.GothamMedium, 14, Color3.fromRGB(235, 235, 240), 0.4
	lbl.TextXAlignment, lbl.Visible = Enum.TextXAlignment.Right, false
	lbl.Parent = gui
	local function t(v) return v and ("%.2f"):format(v) or "-" end
	local function step(dt)
		local me = E.me()
		if me then
			E.runStep(me.speed * MPH, me.speed * dt, os.clock())
			s.topSpeed = math.max(s.topSpeed, me.speed)
		end
		s.bestCombo = math.max(s.bestCombo, tonumber(LocalPlayer:GetAttribute("DrivingCombo")) or 0)
		s.bestRun = math.max(s.bestRun, tonumber(LocalPlayer:GetAttribute("TrafficRunPoints")) or 0)
		local n = tonumber(LocalPlayer:GetAttribute("TrafficCrashSerial"))
		if n then
			crash0 = crash0 or n
			s.crashes = math.max(n - crash0, 0)
		end
		lbl.Visible = GS.timerHud and me ~= nil
		if lbl.Visible then
			lbl.Text = ("0-60   %s\n0-100   %s\n0-150   %s\n1/4 mile   %s\nTop   %s"):format(t(run.times[60]), t(run.times[100]), t(run.times[150]),
				t(run.quarter), E.speedText(s.topSpeed))
		end
	end
	root:add(RunService.Heartbeat:Connect(function(dt) pcall(step, dt) end))
end

------------------------------------------------------------------------------------------------ car finder and rewards
do
	-- name, price, horsepower, top speed (mph), 0-60 (s), drivetrain: the game's catalogue (Shared.Menu.CarCatalog,
	-- 12 Dec 2026), without hidden cars and the limited ones that come and go
	local CARS = {
		{ "Ravenwing Blackhawk", 185000, 700, 207, 3.5, "RWD" },
		{ "Yokoshiro Tsurugi GT-6", 65000, 434, 180, 4.1, "RWD" },
		{ "Wulfbrecht RZ7", 0, 310, 168, 4.6, "AWD" },
		{ "Kitsuni LX", 40000, 450, 165, 3.1, "AWD" },
		{ "Weinchen V20", 85000, 460, 177, 3.9, "RWD" },
		{ "Rangy Helly", 120000, 710, 180, 3.5, "AWD" },
		{ "Trailhawk Helly", 160000, 707, 180, 3.5, "AWD" },
		{ "Eisenhardt G43", 200000, 603, 186, 3.1, "AWD" },
		{ "Weinchen V80", 240000, 503, 180, 3.2, "RWD" },
		{ "Bullseye Helly", 280000, 717, 204, 3.6, "RWD" },
		{ "Shelly LZ1", 360000, 755, 212, 2.9, "RWD" },
		{ "Reinhardt RT32", 560000, 520, 210, 2.9, "RWD" },
		{ "Voss RT10 TT", 760000, 750, 215, 2.6, "AWD" },
		{ "Voss RT8", 260000, 780, 205, 3, "AWD" },
		{ "Novis N55", 55000, 465, 175, 3.9, "AWD" },
		{ "Saleen S7 Twin Turbo", 1200000, 750, 248, 2.7, "RWD" },
		{ "Weinchen XV30", 80000, 1300, 177, 3.5, "RWD" },
		{ "Kaiju S35", 500000, 480, 193, 3.5, "AWD" },
		{ "Yokoshiro RG", 70000, 300, 155, 4.9, "AWD" },
		{ "Shelly Exorcist", 220000, 1000, 223, 3, "RWD" },
		{ "Helly Mamba", 450000, 645, 177, 3.4, "RWD" },
		{ "Voss RT6", 450000, 780, 205, 3, "AWD" },
		{ "Hoshida Kaze R", 70000, 315, 155, 5, "FWD" },
		{ "Reinhardt Tyvan XT", 320000, 750, 155, 2.7, "AWD" },
		{ "Voss SW5", 70000, 349, 202, 4.2, "AWD" },
	}
	GS.budget, GS.sortBy, GS.drive = 250, "Fastest", "Any"      -- budget in thousands
	GF.SORTS = { "Fastest", "Quickest 0-60", "Most Power", "Best Value" }
	GF.comma = function(n)
		local t = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (t:gsub("^,", ""))
	end
	local KEYS = {
		["Fastest"] = function(c) return -c[4] end,
		["Quickest 0-60"] = function(c) return c[5] end,
		["Most Power"] = function(c) return -c[3] end,
		-- value: how much better than a basic car it is for the money
		["Best Value"] = function(c) return -((c[4] - 150) + (5 - c[5]) * 12) / math.sqrt(math.max(c[2], 10000)) end,
	}
	GF.finder = function()
		local list, key = {}, KEYS[GS.sortBy] or KEYS.Fastest
		for _, c in ipairs(CARS) do
			if c[2] <= GS.budget * 1000 and (GS.drive == "Any" or c[6] == GS.drive) then list[#list + 1] = c end
		end
		table.sort(list, function(a, b)
			local x, y = key(a), key(b)
			if x ~= y then return x < y end
			if a[2] ~= b[2] then return a[2] < b[2] end
			return a[1] < b[1]
		end)
		return list
	end
	GF.finderLine = function(i)
		local c = GF.finder()[i]
		if not c then return "-" end
		local price = c[2] == 0 and "free" or "$" .. (c[2] >= 1e6 and ("%.2fM"):format(c[2] / 1e6) or math.floor(c[2] / 1000) .. "K")
		return ("%s  ·  %s  ·  %s  ·  %.1fs"):format(c[1], price, E.speedText(c[4] / MPH), c[5])
	end

	-- rewards you've already earned, claimed the way the game's own buttons do
	GF.rewardText = "press the button"
	local busy = false
	local function claimAll()
		local got = 0
		local get, claim = ReplicatedStorage:FindFirstChild("GetQuestsByScope"), ReplicatedStorage:FindFirstChild("ClaimQuestByScope")
		if get and claim then
			for _, scope in ipairs({ "Daily", "Weekly" }) do
				local res = get:InvokeServer(scope)
				for i, q in ipairs(type(res) == "table" and res.Quests or {}) do
					if not q.Claimed and (q.Progress or 0) >= (q.Max or math.huge) then
						claim:InvokeServer(scope, i)
						got += 1
						task.wait(0.4)
					end
				end
			end
		end
		local net = ReplicatedStorage
		for _, n in ipairs({ "Packages", "Remotes", "Networking" }) do net = net and net:FindFirstChild(n) end
		local status, login = net and net:FindFirstChild("RF/DailyLoginStatus"), net and net:FindFirstChild("RF/DailyLoginClaim")
		if status and login then
			local res = status:InvokeServer()
			if type(res) == "table" and res.CanClaim and res.Day then
				login:InvokeServer(res.Day)
				got += 1
			end
		end
		return got
	end
	GF.claimRewards = function()
		if busy then return end
		busy, GF.rewardText = true, "checking..."
		task.spawn(function()
			local ok, got = pcall(claimAll)
			busy = false
			if not ok then elog("rewards error: " .. tostring(got)) end
			GF.rewardText = not ok and "failed, see the log" or (got == 0 and "nothing ready yet" or "claimed " .. got)
		end)
	end
end

------------------------------------------------------------------------------------------------ your car
-- The car's physics run on your side. Its drive script (A-Chassis) reads the car's tune table again every frame, so
-- changed numbers work at once; tyres and drag are handled by two small scripts beside it:
--   Horsepower, BrakeForce, Ratios (gears 1 and up start at index 3), ShiftUpTime / ShiftDnTime   in the tune
--   TireGripMult, HandbrakeKick                                   attributes on the car, read when they change
--   Body["Hinge (Body)"].Drag.T.Force                             air drag, written by the car every frame
-- The garage rewrites the tune when you change parts. A number that isn't the one Seth wrote is therefore the
-- game's, and becomes the new stock value. Everything goes back when a feature is off or Seth closes.
do
	GS.powerOn, GS.power, GS.topOn, GS.top, GS.gripOn, GS.grip, GS.brakesOn, GS.brakes = false, 2, false, 1.3, false, 1.5, false, 2
	GS.dragOn, GS.drag, GS.slideOn, GS.slide, GS.fastShift = false, 0.3, false, 0.5, false
	GS.boost, GS.boostPower, GS.boostMax, GS.boostKey = false, 40, 250, "LeftAlt"
	GS.ghost, GS.ghostMode = false, "Keep Scoring"
	GF.GHOST_MODES = { "Keep Scoring", "Everything" }
	GF.avoided = 0
	local stock = setmetatable({}, { __mode = "k" })       -- tune / car -> { key -> { base, mine } }
	-- want(base) returns the number to use, or nil for the game's own
	local function apply(o, key, get, set, want)
		local cur = get(o, key)
		local s = stock[o]
		local rec = s and s[key]
		if rec and (type(cur) ~= "number" or math.abs(cur - rec.mine) > 1e-6) then rec = nil; s[key] = nil end
		if type(cur) ~= "number" then return end
		local base = rec and rec.base or cur
		local v = want and want(base)
		if v == nil then
			if rec then set(o, key, base); s[key] = nil end
			return
		end
		if rec and rec.mine == v then return end
		if not s then s = {}; stock[o] = s end
		set(o, key, v)
		s[key] = { base = base, mine = get(o, key), get = get, set = set }
	end
	local function tGet(t, k) return t[k] end
	local function tSet(t, k, v) t[k] = v end
	local function aGet(o, k) return o:GetAttribute(k) end
	local function aSet(o, k, v) o:SetAttribute(k, v) end
	local function times(on, k) return on and function(b) return b * k end or nil end

	local car, tune, why
	local function findTune(c)
		local m = c:FindFirstChild("A-Chassis Tune")
		if not m then return nil, "this car has no tune" end
		if c:GetAttribute("BaseHorsepower") == nil then return nil, "waiting for the game to set the car up" end
		local ok, t = pcall(require, m)
		if not ok or type(t) ~= "table" or type(t.Ratios) ~= "table" then return nil, "couldn't read this car's tune" end
		return t
	end
	local function applyTune(t)
		apply(t, "Horsepower", tGet, tSet, times(GS.powerOn, GS.power))
		apply(t, "BrakeForce", tGet, tSet, times(GS.brakesOn, GS.brakes))
		local quick = GS.fastShift and function(b) return math.min(b, 0.03) end or nil
		apply(t, "ShiftUpTime", tGet, tSet, quick)
		apply(t, "ShiftDnTime", tGet, tSet, quick)
		-- top speed: first gear stays as it is, each gear after it is stretched a bit more, the last one fully
		local n = #t.Ratios - 2
		for i = 1, n do
			local k = GS.topOn and GS.top ^ (n > 1 and (i - 1) / (n - 1) or 1) or 1
			apply(t.Ratios, i + 2, tGet, tSet, k ~= 1 and function(b) return b / k end or nil)
		end
	end
	local function applyCar(c)
		apply(c, "TireGripMult", aGet, aSet, times(GS.gripOn, GS.grip))
		apply(c, "HandbrakeKick", aGet, aSet, GS.slideOn and function() return GS.slide end or nil)
	end
	local function putBack(o)
		local s = stock[o]
		if not s then return end
		stock[o] = nil
		for key, rec in pairs(s) do pcall(function()
			local cur = rec.get(o, key)
			if type(cur) == "number" and math.abs(cur - rec.mine) < 1e-6 then rec.set(o, key, rec.base) end
		end) end
	end
	local function leave()
		if tune then putBack(tune); putBack(tune.Ratios) end
		if car then putBack(car) end
		car, tune = nil, nil
	end
	local failed = false
	GF.applyCar = function()
		local me = E.me()
		local c = me and me.car
		if c ~= car then leave(); car = c end
		if not c then why = "get in a car" return end
		if not tune then tune, why = findTune(c) end
		if tune then
			applyTune(tune)
			applyCar(c)
			why = nil
		end
	end
	GF.carStatus = function()
		if why then return why end
		if not tune then return "get in a car" end
		if tune.Engine == false then return "electric: power won't change, use Boost" end
		return ("%s hp"):format(GF.comma(tune.Horsepower or 0))
	end

	-- the fastest the game says this car should ever go (CarSpeedLimits.ceilingFor)
	local Limits
	pcall(function() Limits = require(ReplicatedStorage.CarSpeedLimits) end)
	GF.speedCeiling = function()
		if not (car and Limits) then return "-" end
		local ok, v = pcall(Limits.ceilingFor, car)
		return ok and type(v) == "number" and E.speedText(v) or "-"
	end

	local acc = 1
	root:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		local ok, err = pcall(GF.applyCar)
		if not ok and not failed then failed = true; elog("car error: " .. tostring(err)); notify("Car", tostring(err)) end
	end))

	-- air drag: the car writes the force on Heartbeat, so it's scaled once, just before the next physics step
	local wrote
	root:add(RunService.Stepped:Connect(function()
		if not (GS.dragOn and car) then wrote = nil return end
		pcall(function()
			local f = car.Body["Hinge (Body)"].Drag.T
			if wrote and f.Force == wrote then return end
			f.Force = f.Force * GS.drag
			wrote = f.Force
		end)
	end))

	-- boost: pushes every loose part of the car forward together while the key is held, so nothing is pulled apart
	local parts, partsOf, partsAt = {}, nil, 0
	E.boost = function(me, dt)
		if partsOf ~= me.car or os.clock() - partsAt > 3 then
			parts, partsOf, partsAt = {}, me.car, os.clock()
			for _, p in ipairs(me.car:GetDescendants()) do
				if p:IsA("BasePart") and not p.Anchored and p.AssemblyRootPart == p then parts[#parts + 1] = p end
			end
		end
		local dir = me.seat.CFrame.LookVector
		local room = GS.boostMax / MPH - me.vel:Dot(dir)
		if room <= 0 then return end
		local push = dir * math.min(GS.boostPower / MPH * dt, room)
		for _, p in ipairs(parts) do
			if p.Parent and not p.Anchored then p.AssemblyLinearVelocity = p.AssemblyLinearVelocity + push end
		end
	end
	root:add(RunService.Heartbeat:Connect(function(dt)
		if not GS.boost or shown or KEYCAP.active or UIS:GetFocusedTextBox() then return end
		if not UIS:IsKeyDown(Enum.KeyCode[GS.boostKey] or Enum.KeyCode.LeftAlt) then return end
		local me = E.me()
		if me then pcall(E.boost, me, math.min(dt, 0.05)) end
	end))

	-- drive through traffic: the same thing the game does for a moment after a restart (RaceTrafficGhostController).
	-- Traffic has no solid parts; hits are found by asking what's at a place, so a hitbox that can't be asked for
	-- isn't there. A car you're inside of only comes back once you're clear of it.
	-- Keep Scoring: your car has crash sensors (TrafficCollisionFront / Rear / Left / Right) and, beside them, wider
	-- near-miss boxes (TrafficHitboxLeft / Right). Traffic stays normal, so passes count as always, and one car is
	-- switched off only while a crash sensor is about to touch it (LEAD seconds ahead) or has just been through it.
	-- The game stretches each sensor back over the last 0.1 to 0.2 s of travel (TrafficVanishController), so a car
	-- you've cleared still counts as hit until that stretch has passed it: BACK covers it with room to spare.
	local LEAD, BACK, MARGIN = 0.25, 0.26, 0.35
	local SENSORS = { "TrafficCollisionFront", "TrafficCollisionRear", "TrafficCollisionLeft", "TrafficCollisionRight" }
	local sensors, sensorsOf = {}, nil
	local trail = {}                                        -- sensor -> { { time, position }, ... }, oldest first
	-- the sensor's box stretched over everywhere it has been in the last BACK seconds, along its own axes
	E.stretch = function(p, now)
		local q, cf, pos, size = trail[p], p.CFrame, p.Position, p.Size
		if not q then q = {}; trail[p] = q end
		local last = q[#q]
		if last and (now - last[1] > 0.5 or (pos - last[2]).Magnitude > 400) then q = {}; trail[p] = q end    -- respawned
		q[#q + 1] = { now, pos }
		while q[2] and now - q[2][1] >= BACK do table.remove(q, 1) end
		local axes, lo, hi = { cf.RightVector, cf.UpVector, cf.LookVector }, { 0, 0, 0 }, { 0, 0, 0 }
		for _, e in ipairs(q) do
			local w = e[2] - pos
			for i, a in ipairs(axes) do
				local x = w:Dot(a)
				lo[i], hi[i] = math.min(lo[i], x), math.max(hi[i], x)
			end
		end
		-- turning swings the far end sideways: by next frame it's this much further over
		local swing = 0
		if q.look then swing = math.abs(q.look:Dot(axes[1])) * (hi[3] - lo[3]) * 1.5 end
		q.look = axes[3]
		return { CFrame = cf, Size = Vector3.new(size.X + hi[1] - lo[1] + swing * 2, size.Y + hi[2] - lo[2], size.Z + hi[3] - lo[3]),
			Position = pos + axes[1] * ((lo[1] + hi[1]) / 2) + axes[2] * ((lo[2] + hi[2]) / 2) + axes[3] * ((lo[3] + hi[3]) / 2) }
	end
	local function findSensors(c)
		if sensorsOf == c and #sensors > 0 then return sensors end
		sensors, sensorsOf, trail = {}, c, {}
		for _, n in ipairs(SENSORS) do
			local p = c:FindFirstChild(n, true)
			if p and p:IsA("BasePart") then sensors[#sensors + 1] = p end
		end
		return sensors
	end
	-- does `box`, moving at `rel` as seen from the sensor, touch it within `lead` seconds? (a moving point against the
	-- sensor grown by the box's size, one axis at a time)
	E.touches = function(sensor, box, rel, lead)
		local a, b = sensor.CFrame, box.CFrame
		local d, sa, sb = box.Position - sensor.Position, sensor.Size, box.Size
		local t0, t1 = 0, lead
		for i, axis in ipairs({ a.RightVector, a.UpVector, a.LookVector }) do
			local half = (i == 1 and sa.X or i == 2 and sa.Y or sa.Z) / 2 + MARGIN
				+ (math.abs(b.RightVector:Dot(axis)) * sb.X + math.abs(b.UpVector:Dot(axis)) * sb.Y + math.abs(b.LookVector:Dot(axis)) * sb.Z) / 2
			local p, v = d:Dot(axis), rel:Dot(axis)
			if math.abs(v) < 1e-4 then
				if math.abs(p) > half then return false end
			else
				local x, y = (-half - p) / v, (half - p) / v
				t0, t1 = math.max(t0, math.min(x, y)), math.min(t1, math.max(x, y))
				if t0 > t1 then return false end
			end
		end
		return true
	end
	local ghosts, inside = {}, {}
	local function hide(m, box)
		ghosts[m] = box
		if box.CanQuery then box.CanQuery = false end
		if m:GetAttribute("RaceGhost") ~= true then m:SetAttribute("RaceGhost", true) end
	end
	local function solid(m)
		local box = ghosts[m]
		ghosts[m], inside[m] = nil, nil
		if box and box.Parent then box.CanQuery = true end
		m:SetAttribute("RaceGhost", nil)
	end
	E.ghosts = function()
		local folder = Workspace:FindFirstChild("TrafficFolder")
		local untilT = LocalPlayer:GetAttribute("TrafficGhostUntil")
		local gameGhosts = type(untilT) == "number" and Workspace:GetServerTimeNow() < untilT
		local me = (GS.ghost or next(ghosts)) and E.me() or nil
		local marks = GS.ghost and GS.ghostMode == "Keep Scoring" and me and findSensors(me.car) or nil
		if marks and #marks > 0 then
			if gameGhosts then return end
			local now = os.clock()
			if now - E.trafficAt > 0.02 then E.readTraffic(now) end
			local zones = {}
			for i, p in ipairs(marks) do zones[i] = E.stretch(p, now) end
			local near = 250 + me.speed
			for _, m in ipairs(folder and folder:GetChildren() or {}) do
				local box = m:FindFirstChild("CoreHitbox")
				if box and box:IsA("BasePart") and (box.CanQuery or ghosts[m]) then
					local hit = false
					if (box.Position - me.pos).Magnitude < near then
						-- a car that just appeared has no measured speed yet: the game assumes 77 studs a second too
						local rel = (E.velOf(m) or box.CFrame.LookVector * 77) - me.vel
						for i, p in ipairs(marks) do
							if E.touches(zones[i], box, rel, LEAD) then
								hit = true
								if not inside[m] and E.touches(p, box, rel, 0) then inside[m] = true; GF.avoided += 1 end
								break
							end
						end
					end
					if hit then hide(m, box) elseif ghosts[m] then solid(m) end
				end
			end
		elseif GS.ghost and me then
			for _, m in ipairs(folder and folder:GetChildren() or {}) do
				local box = m:FindFirstChild("CoreHitbox")
				if box and box:IsA("BasePart") and (box.CanQuery or ghosts[m]) then hide(m, box) end
			end
		elseif next(ghosts) then
			if gameGhosts then return end
			for m, box in pairs(ghosts) do
				if not (me and box.Parent) or (box.Position - me.pos).Magnitude > me.hl + 16 + me.speed * BACK then solid(m) end
			end
		end
		-- the game keeps cars that drove off and uses them again: hand them back switched on
		for m in pairs(ghosts) do if not m.Parent then solid(m) end end
	end
	-- a crash that still gets through is written to the log with what was around, so the cause can be seen
	GF.crashReport = function()
		local me = E.me()
		if not me then return "crash, not in a car" end
		local right, rows = me.fwd:Cross(Vector3.new(0, 1, 0)), {}
		local function row(kind, pos, extra)
			local d = pos - me.pos
			rows[#rows + 1] = { d.Magnitude, ("%s ahead %.0f right %.1f up %.1f %s"):format(kind, d:Dot(me.fwd), d:Dot(right), d.Y, extra) }
		end
		local folder = Workspace:FindFirstChild("TrafficFolder")
		for _, m in ipairs(folder and folder:GetChildren() or {}) do
			local box = m:FindFirstChild("CoreHitbox")
			if box then row("traffic", box.Position, box.CanQuery and "ON" or "off") end
		end
		for _, c in ipairs(CollectionService:GetTagged("PlayerCar")) do
			local seat = c ~= me.car and c:FindFirstChild("DriveSeat")
			if seat then row("player car", seat.Position, "") end
		end
		for _, c in ipairs(E.cops) do row(c.kind, c.pos, "") end
		table.sort(rows, function(a, b) return a[1] < b[1] end)
		local out = {}
		for i = 1, math.min(#rows, 5) do out[i] = rows[i][2] end
		return ("crash at %.0f mph, through traffic %s (%s), %d sensors, half width %.1f | %s"):format(me.speed * MPH, GS.ghost and "on" or "off",
			GS.ghostMode, #sensors, me.hw, table.concat(out, " ; "))
	end
	local crashAt = -10
	local function crashed(from)
		if os.clock() - crashAt < 1 then return end
		crashAt = os.clock()
		local ok, text = pcall(GF.crashReport)
		elog(from .. ": " .. tostring(text))
	end
	pcall(function() root:add(ReplicatedStorage.CrashUIBridge.Event:Connect(function() crashed("client") end)) end)
	pcall(function() root:add(LocalPlayer:GetAttributeChangedSignal("TrafficCrashSerial"):Connect(function() crashed("serial") end)) end)
	GF.ghostStatus = function()
		if GS.ghost and GS.ghostMode == "Keep Scoring" and car and sensorsOf == car and #sensors == 0 then return "no sensors on this car: all traffic off" end
		return tostring(GF.avoided)
	end
	root:add(RunService.Heartbeat:Connect(function() pcall(E.ghosts) end))
	root:add(function()
		leave()
		for m in pairs(ghosts) do pcall(solid, m) end
	end)
end

------------------------------------------------------------------------------------------------ light, weather, sky
do
	GS.fullbright, GS.noFog, GS.timeOn, GS.time, GS.weather, GS.sky = false, false, false, 12, "Game", "Game"
	GF.WEATHERS = { "Game", "Clear", "LightRain", "Storm", "StormLightning" }
	GF.SKIES = { "Game", "Sunny", "Morning", "Sunset", "Galaxy", "Galaxy2", "Cloudy", "Night", "Aurora", "LosAngeles", "Halloween" }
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
	local bind = "seth_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)

	local function bridge(name)
		local r = ReplicatedStorage:FindFirstChild("Remotes")
		r = r and r:FindFirstChild(name)
		return r and r:IsA("BindableEvent") and r or nil
	end
	local sky0 = Lighting:FindFirstChildOfClass("Sky")
	sky0 = sky0 and table.find(GF.SKIES, sky0.Name) and sky0.Name or "Sunny"
	local sentW, sentS = "Game", "Game"
	GF.applyWorld = function()
		if GS.weather ~= sentW then
			local b = bridge("WeatherBridge")
			local w = GS.weather ~= "Game" and GS.weather or LocalPlayer:GetAttribute("SavedWeather") or "Clear"
			if b and table.find(GF.WEATHERS, w) then b:Fire(w); sentW = GS.weather end
		end
		if GS.sky ~= sentS then
			local b = bridge("SkyboxBridge")
			local k = GS.sky ~= "Game" and GS.sky or sky0
			if b and table.find(GF.SKIES, k) then b:Fire(k); sentS = GS.sky end
		end
	end
	root:add(function()
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
		GS.weather, GS.sky = "Game", "Game"
		pcall(GF.applyWorld)
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Seth listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	local bindName = "seth_cam_" .. randomName()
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
	GS.autoSave = true
	local TeleportService = ref(game:GetService("TeleportService"))
	GF.rejoin = function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end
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

	-- settings: GardenOfEden/seth/config.json in the executor workspace, loaded on start, auto-saved
	local CONFIG_FILE = CACHE .. "/seth/config.json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/seth") then makefolder(CACHE .. "/seth") end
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
local building = { threads = setmetatable({}, { __mode = "k" }), titles = setmetatable({}, { __mode = "k" }), numbers = {}, resets = {} }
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
-- a setting that can go back to what it was before anything was saved: how to read its default is the project's business
function building.reset(key, put)
	local d = view.defaults and key ~= nil and view.defaults[key]
	if d ~= nil and not building.index then building.resets[#building.resets + 1] = { value = d, put = put } end
end
-- a section: a hairline, its name and its number, then its rows
local function Card(parent, titleText, order)
	building.breathe()
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = parent })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 35), BackgroundTransparency = 1, LayoutOrder = -1, Parent = card })
	new("Frame", { Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, Parent = head })
	text({ Text = titleText, TextSize = 12, FontFace = F(SEMI), TextColor3 = C.g2, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, -40, 0, 15), Parent = head })
	building.numbers[#building.numbers + 1] = { col = parent, order = order or 0, label = text({ Text = "", TextSize = 12, FontFace = F(SEMI), TextColor3 = C.g1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 14), Size = UDim2.fromOffset(36, 15), TextXAlignment = Enum.TextXAlignment.Right, Parent = head }) }
	building.titles[card] = titleText
	building.note(card, titleText)
	return card
end
local function Row(card, height, order)
	return new("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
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
-- Returns the frame the control goes in: as tall as a one-line row, so the control stays beside the name.
local function NamedRow(card, order, _, label, desc, right)
	building.note(card, label, desc)
	local r = Row(card, 0, order)
	r.AutomaticSize = Enum.AutomaticSize.Y
	text({ Text = label, FontFace = F(SEMI), Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, -right, 0, 18), Parent = r })
	local d = text({ Text = desc, TextSize = 13, LineHeight = 1.21, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, -right, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	new("UIPadding", { PaddingBottom = UDim.new(0, 13), Parent = d })
	fitText(d)
	return new("Frame", { Size = UDim2.new(1, 0, 0, 65), BackgroundTransparency = 1, Parent = r })
end
-- a labelled toggle row; `key` registers it so a loop can switch it off
local function ToggleRow(card, order, first, label, desc, value, onChange, key)
	local r = NamedRow(card, order, first, label, desc, 62)
	local function change(v, ...)
		elog("toggle", label, v and "ON" or "off")
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end
	local tg = Toggle(r, value, change)
	if key then
		TOGGLES[key] = tg
		building.reset(key, function(v) if type(v) == "boolean" and tg.on ~= v then tg.set(v) change(v) end end)
	end
	return tg
end
local function StateToggle(card, order, first, label, desc, key, setter)
	return ToggleRow(card, order, first, label, desc, S[key], setter or function(v) S[key] = v end, key)
end
-- a choice: two to four short ones lie side by side, more or longer ones go in a menu
local function DropRow(card, order, first, label, options, current, onPick, width, key)
	building.note(card, label)
	local letters = 0
	for _, o in ipairs(options) do letters += ulen(tostring(o)) end
	local at = table.find(options, current)
	local function change(k)
		if GF.markDirty then GF.markDirty() end
		onPick(options[k])
	end
	local box
	if #options >= 2 and #options <= 4 and letters <= 34 then
		local r = Row(card, 98, order, first)
		text({ Text = label, FontFace = F(SEMI), Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 18), Parent = r })
		box = Segment(new("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = r }), options, at, change)
	else
		width = math.max(width or 210, 200)
		local r = Row(card, 65, order, first)
		text({ Text = label, FontFace = F(SEMI), Size = UDim2.new(1, -(width + 16), 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		box = Dropdown(r, options, at, change, panelMaid, width)
	end
	building.reset(key, function(v)
		local k = table.find(options, v)
		if k and k ~= box.idx then if box.choose then box.choose(k) else box.set(k) change(k) end end
	end)
	return box
end
local function SliderRow(card, order, _, def, value, onChange, key)
	building.note(card, def[1])
	local pending                                  -- log where a drag ends, not every step of it
	local s = Slider(Row(card, 78, order), def, value, function(v, ...)
		if not pending then
			pending = true
			task.delay(1, function() pending = nil; elog("slider", def[1], "=", def.__last) end)
		end
		def.__last = v
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end, panelMaid)
	building.reset(key, function(v) if type(v) == "number" then s.set(v) end end)
	return s
end
local function ButtonRow(card, order, defs)
	for _, d in ipairs(defs) do building.note(card, d[1]) end
	local r = Row(card, 65, order)
	new("UIPadding", { PaddingTop = UDim.new(0, 16), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 11), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	local n = #defs
	for i, d in ipairs(defs) do Button(r, d, i, UDim2.new(1 / n, -11 * (n - 1) / n, 0, 46)) end
	return r
end
local function SubLabel(card, order, txt)
	local t = text({ Text = txt, TextSize = 13, LineHeight = 1.3, TextColor3 = C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8), Parent = t })
	fitText(t)
end
-- an underlined box to type in; the line runs in white from the left while you're in it
function building.box(parent, width, props)
	local wrap = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(width, 38), BackgroundTransparency = 1, Parent = parent })
	local under = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, Parent = wrap })
	local lit = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, hair()), BackgroundColor3 = C.ink, ZIndex = 2, Parent = wrap })
	props.Size, props.FontFace, props.Parent = UDim2.fromScale(1, 1), F(SEMI), wrap
	props.PlaceholderColor3, props.TextTruncate, props.ClipsDescendants = C.g1, Enum.TextTruncate.AtEnd, true
	if props.ClearTextOnFocus == nil then props.ClearTextOnFocus = false end
	local box = new("TextBox", props)
	wrap.MouseEnter:Connect(function() css(under, 0.2, { BackgroundTransparency = 0.55 }) end)
	wrap.MouseLeave:Connect(function() css(under, 0.2, { BackgroundTransparency = 0.78 }) end)
	box.Focused:Connect(function() css(lit, 0.45, { Size = UDim2.new(1, 0, 0, hair()) }, curve.ease) end)
	box.FocusLost:Connect(function() css(lit, 0.45, { Size = UDim2.new(0, 0, 0, hair()) }, curve.ease) end)
	-- something's wrong with what was typed: the box shakes
	return box, function()
		task.spawn(function()
			for _, x in ipairs({ -4, 4, -4, 4, 0 }) do css(wrap, 0.08, { Position = UDim2.new(1, x, 0.5, 0) }); task.wait(0.08) end
		end)
	end
end
-- keybind row: click, then press a key (Escape cancels)
local function KeyRow(card, order, first, label, desc, get, set)
	local r = NamedRow(card, order, first, label, desc, 150)
	local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(130, 38),
		BackgroundColor3 = C.ink, BackgroundTransparency = 1, Text = get().Name, TextXAlignment = Enum.TextXAlignment.Center, FontFace = F(SEMI), Parent = r })
	corner(b, 99)
	local bs = rim(b, 1, 0.62)
	local conn
	local function paint(on) css(b, 0.2, { BackgroundTransparency = on and 0 or 1, TextColor3 = on and C.night or C.ink }); css(bs, 0.2, { Transparency = on and 0 or 0.62 }) end
	local function stop()
		if conn then conn:Disconnect(); conn = nil end
		task.defer(function() KEYCAP.active = false end)   -- the press that sets the key mustn't also trigger it
	end
	b.MouseEnter:Connect(function() if not conn then css(bs, 0.2, { Transparency = 0 }) end end)
	b.MouseLeave:Connect(function() if not conn then css(bs, 0.2, { Transparency = 0.62 }) end end)
	b.MouseButton1Click:Connect(function()
		if conn then return end
		KEYCAP.active = true
		b.Text = "Press a key"; paint(true)
		conn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			stop()
			if i.KeyCode ~= Enum.KeyCode.Escape then
				set(i.KeyCode)
				if GF.markDirty then GF.markDirty() end
			end
			if b.Parent then b.Text = get().Name; paint(false) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end
local function InputRow(card, order, first, label, desc, value, placeholder, onDone)
	local r = NamedRow(card, order, first, label, desc, 180)
	local box = building.box(r, 160, { Text = value or "", PlaceholderText = placeholder or "" })
	box.FocusLost:Connect(function()
		if GF.markDirty then GF.markDirty() end
		onDone(box.Text)
	end)
	return box
end
-- a block of text that grows with what's in it
local function TextBlock(card, order, every, read)
	local ok0, first = pcall(read)
	local t = text({ Text = ok0 and tostring(first) or "-", RichText = true, TextSize = 13, LineHeight = 1.3, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = t })
	fitText(t)
	onClock(every, function() local v = read() if v ~= t.Text then t.Text = v end end, panelMaid)
end
local function StatusRow(card, order, _, label, every, read)
	building.note(card, label)
	local r = Row(card, 0, order)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local nameW = math.min(ulen(label) * 8 + 20, 240)
	text({ Text = label, FontFace = F(SEMI), TextColor3 = C.g2, Size = UDim2.fromOffset(nameW, 43), Parent = r })
	local value = text({ Text = "", FontFace = F(SEMI), LineHeight = 1.21, Position = UDim2.fromOffset(nameW, 0), Size = UDim2.new(1, -nameW, 0, 43), AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = value })
	onClock(every, function()
		local ok, v = pcall(read)
		local now = ok and tostring(v or "-") or "-"
		if now ~= value.Text then value.Text = now end
	end, panelMaid)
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

-- Traffic: the guide, the warning, the radar
local function buildTraffic(cols)
	local g = Card(cols[1], "Traffic Guide", 1)
	ToggleRow(g, 1, true, "Traffic Guide", "Everything on this card (" .. CFG.ToggleKey.Name .. ")", GS.guide, function(v) GS.guide = v end, "guide")
	Flag(g, 2, false, "Path Strip", "Green stays clear, red is blocked, the arrow is the best path", "strip")
	Flag(g, 3, false, "Car Boxes", "Red: you'll hit it. Yellow: tight. Green: clear", "boxes")
	Flag(g, 4, false, "Time & Gap", "Seconds until you pass, and the space beside you", "labels")
	Num(g, 5, false, { "Look Ahead (m)", 40, 170, GS.guideRange, "", 0 }, "guideRange")
	Num(g, 6, false, { "Tight Below (studs)", 1, 12, GS.closeGap, "", 1 }, "closeGap")
	SubLabel(g, 7, "Only shows while you're driving. The game draws traffic up to about 170 m away.")

	local w = Card(cols[2], "Crash Warning", 1)
	Flag(w, 1, true, "Warning", "Red text when you're about to hit a car (needs the guide)", "warnHit")
	Flag(w, 2, false, "Beep", "Faster the closer you get", "beep")
	Num(w, 3, false, { "Warn Before (s)", 0.4, 3, GS.warnTime, "", 1 }, "warnTime")

	local r = Card(cols[2], "Radar", 2)
	Flag(r, 1, true, "Radar", "Traffic, players and police around you; up is ahead", "radar")
	Num(r, 2, false, { "Range (m)", 40, 190, GS.radarRange, "", 0 }, "radarRange")
	Num(r, 3, false, { "Size (px)", 120, 320, GS.radarSize, "", 0 }, "radarSize")
end

-- Car: how it drives. A switch with its amount under it, so off always means stock
local function buildCar(cols)
	local e = Card(cols[1], "Engine & Gears", 1)
	Flag(e, 1, true, "More Power", "Multiplies your engine's horsepower", "powerOn")
	Num(e, 2, false, { "Power (x)", 1, 6, GS.power, "", 1 }, "power")
	Flag(e, 3, false, "Higher Top Speed", "Longer gears; needs power to pull them", "topOn")
	Num(e, 4, false, { "Gearing (x)", 1, 3, GS.top, "", 2 }, "top")
	Flag(e, 5, false, "Less Air Drag", "Air holds you back less at speed", "dragOn")
	Num(e, 6, false, { "Drag Left (0 = none)", 0, 1, GS.drag, "", 2 }, "drag")
	Flag(e, 7, false, "Instant Shifts", "No pause between gears", "fastShift")
	StatusRow(e, 8, false, "Your Car", 0.5, GF.carStatus)
	StatusRow(e, 9, false, "Game's Limit for It", 1, GF.speedCeiling)
	SubLabel(e, 10, "The game lists a highest believable speed for every car. Going past it is the easiest thing for the server to notice.")

	local h = Card(cols[2], "Handling", 1)
	Flag(h, 1, true, "More Grip", "Tyres hold harder in corners and off the line", "gripOn")
	Num(h, 2, false, { "Grip (x)", 0.5, 3, GS.grip, "", 2 }, "grip")
	Flag(h, 3, false, "Stronger Brakes", "Stops shorter; works best with more grip", "brakesOn")
	Num(h, 4, false, { "Brakes (x)", 1, 5, GS.brakes, "", 1 }, "brakes")
	Flag(h, 5, false, "Sliding Handbrake", "Rear tyres let go when you pull it", "slideOn")
	Num(h, 6, false, { "Slide", 0.1, 0.9, GS.slide, "", 2 }, "slide")

	local b = Card(cols[2], "Boost", 2)
	Flag(b, 1, true, "Boost", "Hold the key to be pushed forward; works on electric cars too", "boost")
	Num(b, 2, false, { "Push (mph per second)", 10, 150, GS.boostPower, "", 0 }, "boostPower")
	Num(b, 3, false, { "Stops At (mph)", 50, 600, GS.boostMax, "", 0 }, "boostMax")
	KeyRow(b, 4, false, "Boost Key", "Hold to boost", function() return Enum.KeyCode[GS.boostKey] or Enum.KeyCode.LeftAlt end,
		function(k) GS.boostKey = k.Name end)

	local t = Card(cols[1], "Traffic", 2)
	Flag(t, 1, true, "Drive Through Traffic", "Traffic can't hit you", "ghost")
	DropRow(t, 2, false, "Mode", GF.GHOST_MODES, GS.ghostMode, function(v) GS.ghostMode = v end, 160)
	StatusRow(t, 3, false, "Crashes Avoided", 0.5, GF.ghostStatus)
	SubLabel(t, 4, "Keep Scoring only lets a car through when you'd hit it, so close passes still count. A car you drive straight through doesn't.")
end

-- Police & players
local function buildPolice(cols)
	local p = Card(cols[1], "Police", 1)
	Flag(p, 1, true, "Police Markers", "Patrols, chase cars and helicopters, through walls", "copEsp")
	Flag(p, 2, false, "Police Warning", "Text at the top when a chase car is near", "copWarn")
	Flag(p, 3, false, "Patrol Warning", "Turns red if you're over their 126 mph limit", "trapWarn")
	StatusRow(p, 4, false, "Nearest", 0.3, GF.nearestCop)
	StatusRow(p, 5, false, "Chase", 0.3, GF.chase)
	StatusRow(p, 6, false, "Chase Cash", 0.5, GF.chaseCash)

	local c = Card(cols[2], "Other Drivers", 1)
	Flag(c, 1, true, "Driver Tags", "Name, car and distance over every player's car", "carEsp")
	Flag(c, 2, false, "Speed", "How fast they're going", "carSpeed")
	Flag(c, 3, false, "Combo", "Their current combo", "carCombo")
	Num(c, 4, false, { "Range (m)", 100, 3000, GS.carRange, "", 0 }, "carRange")
end

-- Garage: which car to buy, timers, your session
local function buildGarage(cols)
	local f = Card(cols[1], "Car Finder", 1)
	Num(f, 1, true, { "Budget ($ thousand)", 40, 3500, GS.budget, "", 0 }, "budget")
	DropRow(f, 2, false, "Sort By", GF.SORTS, GS.sortBy, function(v) GS.sortBy = v end, 160)
	DropRow(f, 3, false, "Drivetrain", { "Any", "RWD", "AWD", "FWD" }, GS.drive, function(v) GS.drive = v end, 120)
	for i = 1, 5 do StatusRow(f, 3 + i, false, "#" .. i, 0.4, function() return GF.finderLine(i) end) end
	SubLabel(f, 9, "Stock price, top speed and 0-60, from the game's own list. Limited cars are left out.")

	local t = Card(cols[2], "Acceleration", 1)
	Flag(t, 1, true, "Timer on Screen", "Starts by itself when you pull away from a stop", "timerHud")
	StatusRow(t, 2, false, "Best 0-60 mph", 0.5, function() return GF.bestTime(60) end)
	StatusRow(t, 3, false, "Best 0-100 mph", 0.5, function() return GF.bestTime(100) end)
	StatusRow(t, 4, false, "Best Quarter Mile", 0.5, function() return GF.bestTime("quarter") end)

	local s = Card(cols[2], "This Session", 2)
	StatusRow(s, 1, true, "Top Speed", 0.5, function() return E.speedText(GF.session.topSpeed) end)
	StatusRow(s, 2, false, "Best Combo", 0.5, function() return tostring(GF.session.bestCombo) end)
	StatusRow(s, 3, false, "Best Run", 0.5, function() return GF.comma(GF.session.bestRun) .. " pts" end)
	StatusRow(s, 4, false, "Crashes", 0.5, function() return tostring(GF.session.crashes) end)
	ButtonRow(s, 5, { { "Reset", "rotate-ccw", false, GF.resetSession } })

	local r = Card(cols[1], "Rewards", 2)
	ButtonRow(r, 1, { { "Claim What's Ready", "check", true, GF.claimRewards } })
	StatusRow(r, 2, false, "Result", 0.3, function() return GF.rewardText end)
	SubLabel(r, 3, "Finished daily and weekly quests, and today's login reward.")
end

-- View: weather, light, camera
local function buildView(cols)
	local l = Card(cols[1], "Weather & Light", 1)
	DropRow(l, 1, true, "Weather", GF.WEATHERS, GS.weather, function(v) GS.weather = v; GF.applyWorld() end, 160)
	DropRow(l, 2, false, "Sky", GF.SKIES, GS.sky, function(v) GS.sky = v; GF.applyWorld() end, 160)
	Flag(l, 3, false, "Fullbright", "Bright everywhere, no shadows", "fullbright")
	Flag(l, 4, false, "No Fog", "Clear air to the horizon", "noFog")
	Flag(l, 5, false, "Lock Time of Day", "Keep the clock at the time below", "timeOn")
	Num(l, 6, false, { "Clock Time (0 - 24h)", 0, 24, GS.time, "", 1 }, "time")
	SubLabel(l, 7, "Only you see these changes.")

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
	KeyRow(kb, 1, true, "Traffic Guide Key", "Turns the traffic guide on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[1], "Session", 2)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Seth stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)

	local sv = Card(cols[2], "Server", 1)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Saved settings load automatically every time Seth starts.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "traffic", icon = "gauge", name = "Traffic", desc = "See which path is clear, what you're about to hit, and everything around you.", build = buildTraffic },
	{ id = "car", icon = "sliders-horizontal", name = "Car", desc = "Power, top speed, grip, brakes, boost, and driving through traffic.", build = buildCar },
	{ id = "police", icon = "shield", name = "Police", desc = "Patrols and chase cars before you reach them, and the other drivers.", build = buildPolice },
	{ id = "garage", icon = "activity", name = "Garage", desc = "The best car for your money, acceleration times, your session and rewards.", build = buildGarage },
	{ id = "view", icon = "monitor", name = "View", desc = "Weather, sky, light, field of view and zoom, on your side only.", build = buildView },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, HUD, frame rate, server and saved settings.", build = buildMisc },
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
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromRGB(38, 38, 38),
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = group })
	pages.scroll = scroll
	-- what scrolls up dissolves before it reaches the title bar
	local top = new("Frame", { Position = UDim2.fromOffset(290, 0), Size = UDim2.new(1, -290, 0, 96), BackgroundColor3 = C.night, ZIndex = 3, Parent = panel })
	corner(top, 14)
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
	function pages.build(t)
		panelMaid:clean()
		table.clear(TOGGLES)
		table.clear(building.numbers); table.clear(building.resets)
		scroll.CanvasPosition = Vector2.zero
		local content = panelMaid:add(new("Frame", { Position = UDim2.fromOffset(17, 0), Size = UDim2.fromOffset(1074, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll }))
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
		new("UIPadding", { PaddingTop = UDim.new(0, 103), PaddingBottom = UDim.new(0, 26), Parent = content })
		local h2 = text({ Text = t.name .. ".", TextSize = 116, FontFace = HEAD, Size = UDim2.new(1, 0, 0, 107), LayoutOrder = 1, Parent = content })
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.4, C.ink),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(154, 154, 154)) }), Parent = h2 })
		local lede = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Parent = content })
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = lede })
		new("UIPadding", { PaddingTop = UDim.new(0, 26), PaddingBottom = UDim.new(0, 41), Parent = lede })
		local says = text({ Text = t.desc or "", TextSize = 28, LineHeight = 1.02, FontFace = F(BOLD), TextWrapped = true, Size = UDim2.new(0, ulen(t.desc or "") <= 64 and 453 or 700, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = lede })
		fitText(says)
		local reset = new("TextButton", { Text = "Reset to defaults.", TextSize = 28, FontFace = F(BOLD), TextColor3 = Color3.fromRGB(125, 125, 125), BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 29), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Visible = false, Parent = lede })
		reset.MouseEnter:Connect(function() css(reset, 0.2, { TextColor3 = C.ink }) end)
		reset.MouseLeave:Connect(function() css(reset, 0.2, { TextColor3 = Color3.fromRGB(125, 125, 125) }) end)
		local armed = false
		reset.MouseButton1Click:Connect(function()
			if not armed then
				armed = true; reset.Text = "Click again to reset."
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
			local m = UIS:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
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
	local cover = new("ImageLabel", { Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Color3.fromRGB(21, 21, 21), BackgroundTransparency = 0, ScaleType = Enum.ScaleType.Crop, LayoutOrder = 1, Parent = cap })
	corner(cover, 4)
	pcall(function() cover.Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150" end)
	local function block(order, k, lines)
		local b = new("Frame", { Size = UDim2.fromOffset(0, 50), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, LayoutOrder = order, Parent = cap })
		new("UIPadding", { PaddingRight = UDim.new(0, 16), Parent = b })
		new("UISizeConstraint", { MaxSize = Vector2.new(380, 50), Parent = b })
		local out = {}
		for i = 0, lines do
			out[i] = text({ Text = i == 0 and k or "", TextSize = 13, FontFace = F(SEMI), TextColor3 = i == 1 and C.ink or C.g2, AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.fromOffset(0, i * 16.5 + (lines == 1 and 8 or 0)),
				Size = UDim2.fromOffset(0, 16), Parent = b })
		end
		return out
	end
	local now = block(2, "Now playing", 2)
	now[1].Text = tostring(GAME_TITLE)
	-- three little bars, up and down
	local eq = {}
	for i = 1, 3 do eq[i] = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(1, 2 + i * 4, 0.5, 4), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = C.ink, Parent = now[0] }) end
	local more = {}
	if GF.moneyLine then more[1] = { block(3, "Money", 1)[1], GF.moneyLine } end
	if GF.lifeLine then more[2] = { block(4, "Level", 1)[1], GF.lifeLine } end
	root:add(RunService.RenderStepped:Connect(function()
		if pages.mode ~= "home" or not holder.Visible then return end
		for i, b in ipairs(eq) do
			local t = (os.clock() + (i == 2 and 0.4 or i == 3 and 0.7 or 0)) % 1
			b.Size = UDim2.fromOffset(2, 9 * (0.3 + 0.7 * curve.inout(t < 0.5 and t * 2 or 2 - t * 2)))
		end
	end))
	-- the same line, small, in the title bar of the pages
	local small = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -140, 0, 37), Size = UDim2.fromOffset(520, 20), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = bar })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = small })
	local dot = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.g1, LayoutOrder = 1, ZIndex = 11, Parent = small })
	corner(dot, 99)
	local line = text({ Text = "", TextSize = 13, FontFace = F(SEMI), TextColor3 = C.g2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 2, ZIndex = 11, Parent = small })
	local function short(s, n) return utf8.len(s) and utf8.len(s) > n and string.sub(s, 1, utf8.offset(s, n - 1) - 1) .. "…" or s end
	onClock(1, function()
		local doing = GF.doingLine and tostring(GF.doingLine() or "-") or "Seth is running"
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
	local wrap = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(307, 37), Size = UDim2.fromOffset(250, 34), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = bar })
	local glass = icon("search", 16, C.g2, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), ZIndex = 12, Parent = wrap })
	local gs = new("UIScale", { Parent = glass })
	new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, hair()), BackgroundColor3 = C.ink, BackgroundTransparency = 0.78, ZIndex = 11, Parent = wrap })
	local lit = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0, 0, 0, hair()), BackgroundColor3 = C.ink, ZIndex = 12, Parent = wrap })
	local field = new("TextBox", { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 1, 0), Text = "", PlaceholderText = "Search settings", ClearTextOnFocus = false,
		PlaceholderColor3 = C.g2, TextSize = 13, FontFace = F(SEMI), ZIndex = 12, Parent = wrap })
	pages.searchBox = function(on) wrap.Visible = on end
	local pop = new("Frame", { Position = UDim2.fromOffset(307, 62), Size = UDim2.fromOffset(420, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.card, Visible = false, ZIndex = 70, Parent = overlay }, {
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }) })
	corner(pop, 16); stroke(pop, C.ink, 1, 0.78)
	local rows, found = {}, {}
	local function choose(e)
		pop.Visible = false
		field.Text = ""
		field:ReleaseFocus()
		pages.go(e.tab.id)
		task.spawn(function()
			for _ = 1, 40 do
				task.wait(0.1)
				if pages.current == e.tab.id then
					for card, name in pairs(building.titles) do
						if name == e.card and card:IsDescendantOf(pages.scroll) then
							local y = (card.AbsolutePosition.Y - pages.scroll.AbsolutePosition.Y) / math.max(uiScale.Scale, 0.01) + pages.scroll.CanvasPosition.Y - 110
							css(pages.scroll, 0.5, { CanvasPosition = Vector2.new(0, math.max(y, 0)) }, curve.ease)
							local head = card:FindFirstChildOfClass("Frame")
							local l = head and head:FindFirstChildOfClass("Frame")
							if l then l.BackgroundTransparency = 0; css(l, 1.4, { BackgroundTransparency = 0.78 }, nil, 0.6) end
							return
						end
					end
				end
			end
		end)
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
			local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.ink, BackgroundTransparency = i == 1 and 0.92 or 1, LayoutOrder = i, ZIndex = 71, Parent = pop })
			corner(b, 11)
			text({ Text = e.label, FontFace = F(SEMI), Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			text({ Text = e.tab.name .. "  \u{203A}  " .. e.card, TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -24, 0, 15),
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			b.MouseEnter:Connect(function() css(b, 0.15, { BackgroundTransparency = 0.92 }) end)
			b.MouseLeave:Connect(function() if i ~= 1 then css(b, 0.15, { BackgroundTransparency = 1 }) end end)
			b.MouseButton1Click:Connect(function() choose(e) end)
			rows[#rows + 1] = b
		end
		if #found == 0 then
			rows[1] = text({ Text = "Nothing by that name", TextSize = 13, TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, 38), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 72, Parent = pop })
		end
		pop.Visible = true
	end
	field.Focused:Connect(function()
		css(lit, 0.45, { Size = UDim2.new(1, 0, 0, hair()) }, curve.ease)
		css(glass, 0.2, { ImageColor3 = C.ink }); css(gs, 0.35, { Scale = 1.12 }, curve.spring)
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
		css(lit, 0.45, { Size = UDim2.new(0, 0, 0, hair()) }, curve.ease)
		css(glass, 0.2, { ImageColor3 = C.g2 }); css(gs, 0.35, { Scale = 1 }, curve.spring)
		if enter and found[1] then choose(found[1].e) return end
		task.delay(0.2, function() if not field:IsFocused() then pop.Visible = false end end)
	end)
end
view.pages, view.tabs = pages, tabs

end -- main

main()
