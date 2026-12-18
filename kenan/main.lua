--!optimize 2
-- Garden of Eden / Kenan (Dungeon Quest, GameId 9931749389: lobby 77649408247578, dungeons 85776757589518)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Kenan's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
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
elog("---- Kenan started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow = "shared/assets/glow.png",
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
local GAME_TITLE = "DUNGEON QUEST"

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Kenan] your executor is missing " .. name, 0) end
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
			if ok and type(body) == "string" and string.sub(body, 2, 4) == "PNG" then
				ensureDir((string.match(CACHE .. "/" .. path, "^(.*)/[^/]+$")))
				writefile(CACHE .. "/" .. path, body)
			else
				elog("couldn't download " .. path)
			end
			left -= 1
		end)
	end
	while left > 0 do task.wait() end
	for key, path in pairs(ASSETS) do
		IMG[key] = exists(CACHE .. "/" .. path) and getcustomasset(CACHE .. "/" .. path) or ""
	end
end

-- fonts
local function loadFamily(family, faces)
	local list = {}
	for _, f in ipairs(faces) do
		local path = FONTS .. "/" .. f.file
		if not exists(path) then writefile(path, httpGet(f.url)) end
		table.insert(list, { name = f.name, weight = f.weight, style = "normal", assetId = getcustomasset(path) })
	end
	local json = FONTS .. "/" .. family .. ".json"
	writefile(json, HttpService:JSONEncode({ name = family, faces = list }))
	return getcustomasset(json)
end
local INTER, PINYON
if CONFIG.CustomFonts then
	pcall(function()
		local base = "https://raw.githubusercontent.com/rsms/inter/v3.19/docs/font-files/"
		INTER = loadFamily("EdenInter", {
			{ name = "Regular",  weight = 400, file = "Inter-Regular.otf",  url = base .. "Inter-Regular.otf" },
			{ name = "Medium",   weight = 500, file = "Inter-Medium.otf",   url = base .. "Inter-Medium.otf" },
			{ name = "SemiBold", weight = 600, file = "Inter-SemiBold.otf", url = base .. "Inter-SemiBold.otf" },
		})
	end)
	pcall(function()
		PINYON = loadFamily("EdenPinyon", {
			{ name = "Regular", weight = 400, file = "PinyonScript-Regular.ttf",
			  url = "https://raw.githubusercontent.com/google/fonts/main/ofl/pinyonscript/PinyonScript-Regular.ttf" },
		})
	end)
end
F = function(weight)
	if INTER then return Font.new(INTER, weight or Enum.FontWeight.Regular) end
	return Font.new("rbxasset://fonts/families/GothamSSm.json", weight or Enum.FontWeight.Regular)
end
SCRIPT = PINYON and Font.new(PINYON) or Font.fromEnum(Enum.Font.Fondamento)
end

------------------------------------------------------------------------------------------------ helpers
local C = {
	night = Color3.fromRGB(5, 5, 5),      bar = Color3.fromRGB(7, 7, 7),     card = Color3.fromRGB(17, 17, 17),
	line = Color3.fromRGB(29, 29, 29),    line2 = Color3.fromRGB(42, 42, 42), g1 = Color3.fromRGB(58, 58, 58),
	g2 = Color3.fromRGB(110, 110, 110),   g3 = Color3.fromRGB(163, 163, 163), ink = Color3.new(1, 1, 1),
	field = Color3.fromRGB(11, 11, 11),   hover = Color3.fromRGB(18, 18, 18), sel = Color3.fromRGB(22, 22, 22),
	track = Color3.fromRGB(26, 26, 26),   focus = Color3.fromRGB(16, 16, 16), light = Color3.fromRGB(239, 239, 239),
	bubble = Color3.fromRGB(242, 242, 242), knobDot = Color3.fromRGB(13, 13, 13), ghostHover = Color3.fromRGB(18, 18, 18),
}

local function new(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("GuiButton") then o.AutoButtonColor = false end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.Text = ""; o.FontFace = F(); o.TextSize = 14; o.TextColor3 = C.ink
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
local function tween(o, t, props, style, dir, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play(); return tw
end
local function spring(o, t, props) return tween(o, t, props, Enum.EasingStyle.Back, Enum.EasingDirection.Out) end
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
local function hgrad(p, a, b) return new("UIGradient", { Color = ColorSequence.new(a, b), Parent = p }) end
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
local W, H, BAR = 1280, 720, 45
local HOME_TABS_W, SET_TABS_W = 238, 217
local root = Maid()

-- low footprint: nothing Kenan makes is placed where the game's own scripts can look.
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
if type(GENV.__kenan_unload) == "function" then pcall(GENV.__kenan_unload) end
do
	local function unload() root:clean() end
	GENV.__kenan_unload = unload
	root:add(function() if GENV.__kenan_unload == unload then GENV.__kenan_unload = nil end end)
end
local guiParent = HUI
local gui = new("ScreenGui", { ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
gui.Name = randomName()
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = guiParent
root:add(gui)

local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = gui })
local uiScale = new("UIScale", { Parent = holder })
-- the window's shadow reaches past its edges: it must let clicks through to the game's own buttons beneath
local winGlow = new("ImageLabel", { Image = IMG.glow, ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.15,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30), Size = UDim2.new(1, 260, 1, 260),
	ScaleType = Enum.ScaleType.Stretch, Parent = holder })
if not pcall(function() winGlow.Interactable = false end) then winGlow.Visible = false end
local win = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.night, ClipsDescendants = true, Parent = holder })
corner(win, 14); stroke(win, C.line2)

-- 60% of the screen by default, so the game's own buttons around it stay reachable; the square button makes it big
local zoom = 0.6
local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.min(vp.X * zoom / W, vp.Y * zoom / H)
end
fit()
root:add(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit))

-- title bar
local bar = new("Frame", { Size = UDim2.new(1, 0, 0, BAR), BackgroundColor3 = C.bar, Parent = win })
corner(bar, 14)
new("Frame", { Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = C.bar, Parent = bar })
new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, Parent = bar })
text({ Text = "Kenan.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
	Size = UDim2.new(0, 70, 1, 0), Parent = bar })
local crumb = text({ Text = "Home", TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(88, 0), Size = UDim2.new(0, 76, 1, 0), Parent = bar })
local barStatus, barDot
do
	local box = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -134, 0.5, 0), Size = UDim2.fromOffset(560, 20),
		BackgroundTransparency = 1, Parent = bar }, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder }) })
	barDot = new("Frame", { Size = UDim2.fromOffset(6, 6), BackgroundColor3 = C.g1, LayoutOrder = 1, Parent = box })
	corner(barDot, 99)
	barStatus = text({ Text = "", TextSize = 12, TextColor3 = C.g2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20),
		LayoutOrder = 2, Parent = box })
end
local ctl = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(3 * 34 + 8, 28),
	BackgroundTransparency = 1, Parent = bar }, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4),
	HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center }) })
local function winButton(name)
	local b = new("TextButton", { Size = UDim2.fromOffset(34, 28), BackgroundColor3 = C.sel, BackgroundTransparency = 1, Parent = ctl })
	corner(b, 6)
	local ic = icon(name, 15, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = b })
	b.MouseEnter:Connect(function() tween(b, 0.15, { BackgroundTransparency = 0 }); tween(ic, 0.15, { ImageColor3 = C.ink }) end)
	b.MouseLeave:Connect(function() tween(b, 0.15, { BackgroundTransparency = 1 }); tween(ic, 0.15, { ImageColor3 = C.g2 }) end)
	return b
end
local bMin, bMax, bClose = winButton("minus"), winButton("square"), winButton("x")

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

local body = new("Frame", { Position = UDim2.fromOffset(0, BAR), Size = UDim2.new(1, 0, 1, -BAR), BackgroundTransparency = 1, Parent = win })

local function veil(parent, props)
	local p = props or {}
	p.Size = p.Size or UDim2.fromScale(1, 1); p.BackgroundColor3 = C.night; p.BackgroundTransparency = 1
	p.ZIndex = 40; p.Visible = false; p.Parent = parent
	return new("Frame", p)
end
local function fade(v, to, t, delay)
	v.Visible = true
	tween(v, t, { BackgroundTransparency = to }, nil, nil, delay)
	if to >= 1 then task.delay(t + (delay or 0) + 0.02, function() if v.BackgroundTransparency >= 0.999 then v.Visible = false end end) end
end

local sideBg = new("Frame", { Size = UDim2.new(0, 217, 1, 0), BackgroundColor3 = C.bar, BackgroundTransparency = 1, Parent = body })
corner(sideBg, 14)
local sideParts = { sideBg,
	new("Frame", { Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = C.bar, BackgroundTransparency = 1, Parent = sideBg }),
	new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 14, 1, 0),
		BackgroundColor3 = C.bar, BackgroundTransparency = 1, Parent = sideBg }) }
local function sideFade(to, t, delay)
	for _, f in ipairs(sideParts) do tween(f, t, { BackgroundTransparency = to }, nil, nil, delay) end
end
local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50, Parent = win })

-- minimise / maximise / close / toggle key
local shown = true
bMax.MouseButton1Click:Connect(function()
	zoom = (zoom < 0.9) and 0.92 or 0.6
	if zoom > 0.9 then holder.Position = UDim2.fromScale(0.5, 0.5) end
	local vp = workspace.CurrentCamera.ViewportSize
	tween(uiScale, 0.45, { Scale = math.min(vp.X * zoom / W, vp.Y * zoom / H) })
end)
bClose.MouseButton1Click:Connect(function()
	tween(uiScale, 0.2, { Scale = uiScale.Scale * 0.96 })
	for _, o in ipairs(holder:GetDescendants()) do
		if o:IsA("GuiObject") then tween(o, 0.2, { BackgroundTransparency = 1 }) end
	end
	task.delay(0.2, function() root:clean() end)
end)
local function setShown(v)
	shown = v
	if v then
		holder.Visible = true; fit()
		local target = uiScale.Scale; uiScale.Scale = target * 0.96; tween(uiScale, 0.3, { Scale = target })
	else
		local s = uiScale.Scale
		tween(uiScale, 0.2, { Scale = s * 0.96 })
		task.delay(0.2, function() if not shown then holder.Visible = false end end)
	end
end
bMin.MouseButton1Click:Connect(function() setShown(false) end)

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
local toastHolder = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), Size = UDim2.fromOffset(300, 400),
	BackgroundTransparency = 1, ZIndex = 60, Parent = overlay }, { new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom,
	Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
local toastN = 0
local function toast(title, msg)
	if not toastHolder.Parent then return end
	toastN += 1
	local g = new("CanvasGroup", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(18, 18, 18),
		GroupTransparency = 1, LayoutOrder = toastN, ZIndex = 60, Parent = toastHolder })
	corner(g, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 11), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = g })
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = g })
	text({ Text = tostring(title), TextSize = 13, FontFace = F(Enum.FontWeight.SemiBold), Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, ZIndex = 61, Parent = g })
	text({ Text = tostring(msg), TextSize = 12, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 61, Parent = g })
	tween(g, 0.2, { GroupTransparency = 0 })
	task.delay(3, function()
		if g.Parent then tween(g, 0.3, { GroupTransparency = 1 }); task.wait(0.32); g:Destroy() end
	end)
end
local function notify(title, msg)
	if toastHolder.Parent then toast(title, msg) else elog(("%s: %s"):format(tostring(title), tostring(msg))) end
end

------------------------------------------------------------------------------------------------ hero (home)
local hero = new("Frame", { Size = UDim2.new(1, -HOME_TABS_W, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = body })
local heroVeil = veil(hero)
local HERO_W, HERO_H = W - HOME_TABS_W, H - BAR

-- soft glow behind the title; embers drift up through it
local heroGlow = new("ImageLabel", { Image = IMG.glow, ImageTransparency = 0.9, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2), Size = UDim2.fromOffset(760, 760), ScaleType = Enum.ScaleType.Stretch, Parent = hero })
local particleLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = hero })
local title = text({ Text = "Kenan.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2 - 18), Size = UDim2.fromOffset(0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = hero })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.3, C.ink),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 138, 138)) }), Parent = title })
text({ Text = GAME_TITLE, TextSize = 12, FontFace = F(Enum.FontWeight.SemiBold), TextColor3 = C.g2, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2 + 62), Size = UDim2.fromOffset(300, 16), TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3, Parent = hero })

local pool, live = {}, {}
for i = 1, 120 do
	local p = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.ink, Visible = false, Parent = particleLayer })
	corner(p, 99); pool[i] = p
end

------------------------------------------------------------------------------------------------ tabs column
local tabs = new("Frame", { Position = UDim2.new(1, -HOME_TABS_W, 0, 0), Size = UDim2.new(0, HOME_TABS_W, 1, 0),
	BackgroundTransparency = 1, Parent = body })
local tabsVeil = veil(tabs)
local tabsEdge = new("Frame", { Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.line, Parent = tabs })
local tabsList = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = tabs }, {
	new("UIPadding", { PaddingTop = UDim.new(0, 22), PaddingBottom = UDim.new(0, 22), PaddingLeft = UDim.new(0, 17), PaddingRight = UDim.new(0, 17) }) })
local tabsLayout = new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Center, Parent = tabsList })
local mini = text({ Text = "Kenan.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
	Parent = tabsList })
new("UIPadding", { PaddingLeft = UDim.new(0, 4), Parent = mini })
local foot = text({ Text = "v2.0", TextSize = 11, TextColor3 = C.g1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 99,
	TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = tabsList })
new("UIPadding", { PaddingRight = UDim.new(0, 14), Parent = foot })

local tabButtons = {}
-- every tab has to fit under the small title and above the version line, however many there are
local function tabHeight(n)
	local room = H - BAR - 22 - 58 - 46              -- the padding on top, the small title, the version line
	return math.clamp(math.floor(room / n) - 5, 24, 46)
end
local function paintTab(tb, selected, hovered)
	tween(tb.btn, 0.2, { BackgroundTransparency = (selected and 0) or (hovered and 0) or 1,
		BackgroundColor3 = selected and C.sel or C.hover })
	tween(tb.stroke, 0.2, { Transparency = selected and 0 or 1 })
	tween(tb.label, 0.2, { TextColor3 = (selected or hovered) and C.ink or C.g3 })
	tween(tb.icon, 0.2, { ImageColor3 = (selected or hovered) and C.ink or C.g3 })
end
local function layoutTab(tb, mode)
	if mode == "home" then
		tb.icon.AnchorPoint = Vector2.new(1, 0.5); tb.icon.Position = UDim2.new(1, -14, 0.5, 0)
		tb.label.AnchorPoint = Vector2.new(1, 0.5); tb.label.Position = UDim2.new(1, -44, 0.5, 0)
		tb.label.TextXAlignment = Enum.TextXAlignment.Right
	else
		tb.icon.AnchorPoint = Vector2.new(0, 0.5); tb.icon.Position = UDim2.new(0, 14, 0.5, 0)
		tb.label.AnchorPoint = Vector2.new(0, 0.5); tb.label.Position = UDim2.new(0, 44, 0.5, 0)
		tb.label.TextXAlignment = Enum.TextXAlignment.Left
	end
end

------------------------------------------------------------------------------------------------ controls
local spinners = {}

local function Toggle(parent, on, onChange)
	local self = { on = on }
	local track = new("TextButton", { Size = UDim2.fromOffset(41, 23), BackgroundColor3 = C.track, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0), Parent = parent })
	corner(track, 99)
	local st = stroke(track, on and Color3.fromRGB(233, 233, 233) or C.line2)
	local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = track })
	corner(ring, 99)
	local rs = stroke(ring, C.ink, 0, 1)
	local fill = new("Frame", { Size = UDim2.fromScale(on and 1 or 0, 1), BackgroundColor3 = C.ink, Parent = track })
	corner(fill, 99); hgrad(fill, Color3.fromRGB(189, 189, 189), Color3.fromRGB(242, 242, 242))
	local thumb = new("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = on and C.night or C.g2,
		Position = UDim2.new(0, on and 22 or 3, 0.5, 0), ZIndex = 2, Parent = track })
	corner(thumb, 99)
	local pressed, hovered = false, false
	local function paint(t)
		if not track.Parent then return end
		local w = pressed and 21 or 16
		tween(thumb, t, { Position = UDim2.new(0, self.on and (41 - 3 - w) or 3, 0.5, 0), Size = UDim2.fromOffset(w, 16),
			BackgroundColor3 = self.on and C.night or (hovered and C.g3 or C.g2) }, Enum.EasingStyle.Back)
		tween(fill, t, { Size = UDim2.fromScale(self.on and 1 or 0, 1) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		tween(st, 0.3, { Color = self.on and Color3.fromRGB(233, 233, 233) or C.line2 })
	end
	local function pulse()
		if not track.Parent then return end
		rs.Thickness = 0; rs.Transparency = 0.65
		tween(rs, 0.5, { Thickness = 8, Transparency = 1 }, Enum.EasingStyle.Quad)
	end
	track.MouseButton1Down:Connect(function() pressed = true; paint(0.2) end)
	track.MouseButton1Up:Connect(function() pressed = false end)
	track.MouseEnter:Connect(function() hovered = true; paint(0.2) end)
	track.MouseLeave:Connect(function() hovered = false; pressed = false; paint(0.2) end)
	track.Activated:Connect(function()
		pressed = false; self.on = not self.on; paint(0.38); pulse(); onChange(self.on)
	end)
	function self.set(v) if v ~= self.on then self.on = v; paint(0.38); pulse() end end
	return self
end

-- a typed whole number of 1 or more ("2500", "2,500"), or nil
local function typedNumber(t)
	local n = tonumber((string.gsub(tostring(t), "[,%s]", "")))
	if not n or n ~= n or n < 1 or n > 1e9 then return nil end
	return math.floor(n + 0.5)
end
local function Slider(parent, def, value, onChange, maid)
	local self = {}
	local mn, mx, suffix = def[2], def[3], def[5]
	local mult, fmt = 10 ^ (def[6] or 0), "%." .. (def[6] or 0) .. "f"     -- def[6]: decimal places
	local T = 19
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Parent = parent })
	text({ Text = def[1], FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, -80, 0, 16), Parent = row })
	local out = text({ Text = string.format(fmt, value) .. suffix, TextSize = 13, TextColor3 = C.g3, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 10), Size = UDim2.fromOffset(80, 16), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
	-- def.onType: the number is a box you can click and type any whole number into, past the slider's ends too
	if def.onType then
		out:Destroy()
		out = new("TextBox", { Text = string.format(fmt, value) .. suffix, TextSize = 13, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 5),
			Size = UDim2.fromOffset(84, 25), BackgroundTransparency = 0, BackgroundColor3 = C.field, ClearTextOnFocus = false, ZIndex = 3,
			TextXAlignment = Enum.TextXAlignment.Center, Parent = row })
		corner(out, 7); stroke(out, C.line2)
	end
	local rng = new("TextButton", { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Parent = row })
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Color3.fromRGB(27, 27, 27), Parent = rng })
	corner(track, 99); stroke(track, Color3.fromRGB(34, 34, 34))
	for i = 1, 9 do
		new("Frame", { Position = UDim2.new(i / 10, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.ink, BackgroundTransparency = 0.91, Parent = track })
	end
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ink, ZIndex = 2, Parent = track })
	corner(fill, 99)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 60, 60)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(207, 207, 207)), ColorSequenceKeypoint.new(1, C.ink) }), Parent = fill })
	local shine = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.ink, BackgroundTransparency = 1, ZIndex = 3, Parent = fill })
	corner(shine, 99)
	local shineGrad = new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = shine })
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(T, T), BackgroundColor3 = C.ink, ZIndex = 4, Parent = rng })
	corner(knob, 99)
	stroke(knob, C.card, 4)
	local kScale = new("UIScale", { Parent = knob })
	local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36, 0.36),
		BackgroundColor3 = C.knobDot, ZIndex = 5, Parent = knob })
	corner(dot, 99)
	local bubble = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -9), Size = UDim2.fromOffset(46, 26),
		BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 6, Parent = knob })
	local bScale = new("UIScale", { Scale = 0.6, Parent = bubble })
	local bBox = new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = C.bubble, Parent = bubble })
	corner(bBox, 6)
	local bText = text({ Text = "", TextSize = 10, FontFace = F(Enum.FontWeight.SemiBold), TextColor3 = C.night, Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center, Parent = bBox })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 20), Size = UDim2.fromOffset(7, 7), Rotation = 45,
		BackgroundColor3 = C.bubble, Parent = bubble })

	local function place(v) return math.clamp((v - mn) / (mx - mn), 0, 1) end
	local pn = new("NumberValue", { Value = place(value) })
	maid:add(pn)
	local function render()
		local v = pn.Value
		fill.Size = UDim2.new(v, T / 2 - T * v, 1, 0)
		knob.Position = UDim2.new(v, T / 2 - T * v, 0.5, 0)
	end
	pn.Changed:Connect(render); render()
	local current = value
	local function show(v)
		local r = math.floor(v * mult + 0.5) / mult
		if r ~= current then current = r; onChange(r) end
		out.Text = string.format(fmt, r) .. suffix; bText.Text = out.Text
		bubble.Size = UDim2.fromOffset(math.max(34, ulen(out.Text) * 6.4 + 16), 26)
	end
	show(value)
	local active
	local function to(v, t)
		if active then active:Cancel() end
		local target = place(v)
		if t and t > 0 then active = tween(pn, t, { Value = target }) else pn.Value = target end
		show(v)
	end
	local dragging, last, glideUntil = false, value, 0
	local function fromX(x)
		local s = uiScale.Scale
		local a, w = rng.AbsolutePosition.X, rng.AbsoluteSize.X
		local f = math.clamp((x - a - T * s / 2) / (w - T * s), 0, 1)
		last = mn + f * (mx - mn)
		return last
	end
	local hovered = false
	local function knobState()
		spring(kScale, 0.25, { Scale = dragging and 1.22 or (hovered and 1.08 or 1) })
		spring(dot, 0.25, { Size = dragging and UDim2.fromScale(0.2, 0.2) or UDim2.fromScale(0.36, 0.36) })
		tween(bubble, 0.18, { GroupTransparency = dragging and 0 or 1 })
		spring(bScale, 0.25, { Scale = dragging and 1 or 0.6 })
		tween(shine, 0.2, { BackgroundTransparency = dragging and 0 or 1 })
	end
	rng.MouseEnter:Connect(function() hovered = true; knobState() end)
	rng.MouseLeave:Connect(function() hovered = false; knobState() end)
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
	maid:add(RunService.RenderStepped:Connect(function()
		if dragging then shineGrad.Offset = Vector2.new(((os.clock() % 1) * 2) - 1, 0) end
	end))
	function self.set(v) last = v; to(v, 0.5) end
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

-- dropdown with a scrolling menu (handles long pet / trail lists)
local openMenu
local function Dropdown(parent, options, idx, onChange, maid, width)
	local self = { idx = idx }
	width = width or 200
	local ROW, MAXROWS = 34, 8
	local btn = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(width, 37),
		BackgroundColor3 = C.field, ClipsDescendants = true, Parent = parent })
	corner(btn, 9)
	local bs = stroke(btn, C.line2)
	local empty = #options == 0
	local val = text({ Text = empty and "None found" or (idx and options[idx] or "Choose…"), TextColor3 = idx and C.ink or C.g2,
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -42, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
	local chevBox = new("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -11, 0.5, 0), Size = UDim2.fromOffset(15, 15),
		BackgroundTransparency = 1, Parent = btn })                    -- lets the chevron rotate inside the scrolling panel
	local chev = icon("chevron-down", 15, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = chevBox })
	local menu, items, list, hi, overBtn, overMenu = nil, {}, nil, idx or 1, false, false
	btn.MouseEnter:Connect(function() overBtn = true; if not menu then tween(bs, 0.2, { Color = C.g1 }); tween(btn, 0.2, { BackgroundColor3 = C.focus }) end end)
	btn.MouseLeave:Connect(function() overBtn = false; if not menu then tween(bs, 0.2, { Color = C.line2 }); tween(btn, 0.2, { BackgroundColor3 = C.field }) end end)

	local function highlight(k, scroll)
		hi = k
		for j, it in ipairs(items) do
			tween(it.row, 0.15, { BackgroundTransparency = (j == k) and 0 or 1 })
			tween(it.label, 0.15, { TextColor3 = (j == k or j == self.idx) and C.ink or C.g3 })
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
		if openMenu == self then openMenu = nil end
		spring(chev, 0.35, { Rotation = 0 }); tween(chev, 0.2, { ImageColor3 = C.g2 })
		tween(bs, 0.2, { Color = overBtn and C.g1 or C.line2 }); tween(btn, 0.2, { BackgroundColor3 = overBtn and C.focus or C.field })
		tween(m:FindFirstChildOfClass("UIStroke"), 0.16, { Transparency = 1 })
		tween(m:FindFirstChildOfClass("CanvasGroup"), 0.16, { GroupTransparency = 1 })
		tween(m:FindFirstChildOfClass("UIScale"), 0.2, { Scale = 0.96 })
		task.delay(0.2, function() m:Destroy() end)
	end
	local function choose(k)
		if k ~= self.idx then
			self.idx = k; onChange(k)
			val.Text = options[k]; val.TextColor3 = C.ink; val.Position = UDim2.fromOffset(12, 7); val.TextTransparency = 1
			tween(val, 0.3, { Position = UDim2.fromOffset(12, 0), TextTransparency = 0 })
		end
		close()
	end
	local function open()
		if empty then return end
		if openMenu then openMenu.close() end
		openMenu = self
		local s = uiScale.Scale
		local pos = (btn.AbsolutePosition - overlay.AbsolutePosition) / s
		local bw = btn.AbsoluteSize.X / s
		local mw = bw
		for _, o in ipairs(options) do mw = math.max(mw, math.min(ulen(o) * 7.6 + 64, 340)) end
		local rowsShown = math.min(#options, MAXROWS)
		local scrolls = #options > MAXROWS
		local hgt = rowsShown * ROW + 8
		local up = pos.Y + 37 + 6 + hgt > (H - 14) and pos.Y - 6 - hgt > BAR
		menu = new("Frame", { AnchorPoint = Vector2.new(1, up and 1 or 0), BackgroundTransparency = 1, ZIndex = 55,
			Position = UDim2.fromOffset(pos.X + bw, up and (pos.Y - 6 + 8) or (pos.Y + 37 + 6 - 8)),
			Size = UDim2.fromOffset(mw, hgt), Parent = overlay })
		corner(menu, 11)
		local mst = stroke(menu, C.line2, 1, 1)
		local ms = new("UIScale", { Scale = 0.96, Parent = menu })
		local inner = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 18, 18),
			BackgroundTransparency = 0, GroupTransparency = 1, ZIndex = 55, Parent = menu })
		corner(inner, 11)
		list = new("ScrollingFrame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1,
			CanvasSize = UDim2.fromOffset(0, #options * ROW), ScrollBarThickness = scrolls and 3 or 0, ScrollBarImageColor3 = Color3.fromRGB(70, 70, 70),
			ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 55, Parent = inner })
		menu.MouseEnter:Connect(function() overMenu = true end)
		menu.MouseLeave:Connect(function() overMenu = false end)
		for k, o in ipairs(options) do
			local row = new("TextButton", { Position = UDim2.fromOffset(0, (k - 1) * ROW - 4), Size = UDim2.new(1, scrolls and -6 or 0, 0, ROW),
				BackgroundColor3 = Color3.fromRGB(30, 30, 30), BackgroundTransparency = 1, ZIndex = 56, Parent = list })
			corner(row, 7)
			local lab = text({ Text = o, TextColor3 = (k == self.idx) and C.ink or C.g3, Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(1, -40, 1, 0), TextTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 57, Parent = row })
			local chk = icon("check", 14, C.ink, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
				ImageTransparency = (k == self.idx) and 0 or 1, ZIndex = 57, Parent = row })
			if k == self.idx then
				local cs = new("UIScale", { Scale = 0.5, Parent = chk }); spring(cs, 0.3, { Scale = 1 })
			end
			local d = math.min(k - 1, 10) * 0.028
			tween(row, 0.3, { Position = UDim2.fromOffset(0, (k - 1) * ROW) }, nil, nil, d)
			tween(lab, 0.2, { TextTransparency = 0 }, nil, nil, d)
			row.MouseEnter:Connect(function() highlight(k) end)
			row.MouseButton1Click:Connect(function() choose(k) end)
			items[k] = { row = row, label = lab }
		end
		if self.idx then
			list.CanvasPosition = Vector2.new(0, math.max(0, (self.idx - 1) * ROW - (hgt - ROW) / 2))
		end
		highlight(self.idx or 1)
		spring(chev, 0.35, { Rotation = 180 }); tween(chev, 0.2, { ImageColor3 = C.ink })
		tween(bs, 0.2, { Color = C.g2 }); tween(btn, 0.2, { BackgroundColor3 = Color3.fromRGB(20, 20, 20) })
		tween(mst, 0.16, { Transparency = 0 }); tween(inner, 0.16, { GroupTransparency = 0 })
		tween(ms, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(menu, 0.28, { Position = UDim2.fromOffset(pos.X + bw, up and (pos.Y - 6) or (pos.Y + 37 + 6)) })
	end
	self.close = close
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
	local b = new("TextButton", { Size = size or UDim2.new(1, 0, 0, 41), LayoutOrder = order,
		BackgroundColor3 = pri and C.light or C.field, Parent = parent })
	corner(b, 10)
	local bst = stroke(b, pri and C.light or C.line2)
	local sc = new("UIScale", { Parent = b })
	-- the sliding label layers and the click ripple are clipped by this CanvasGroup (not ClipsDescendants),
	-- because Roblox won't render Rotation under a clipping ancestor and the busy icon has to spin
	local ripLayer = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
	corner(ripLayer, 10)
	local function layer(icName, lbl, y, spinning)
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, y), BackgroundTransparency = 1, Parent = ripLayer },
			{ new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7) }) })
		local ic = icon(icName, 16, fg, { LayoutOrder = 1, Parent = f })
		if spinning then spinners[ic] = true end
		local t = text({ Text = lbl, FontFace = F(Enum.FontWeight.Medium), TextColor3 = fg, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 41), LayoutOrder = 2, Parent = f })
		return f, t, ic
	end
	local idle, idleLbl = layer(iconName, label, 0)
	local busy = layer("loader-circle", "Working…", 1, true)
	local done, doneLbl, doneIc = layer("circle-check", "Done", 1)
	local st, armed = "idle", false
	local function move(f, y) tween(f, 0.35, { Position = UDim2.fromScale(0, y) }, Enum.EasingStyle.Back) end
	b.MouseEnter:Connect(function()
		if pri then tween(b, 0.2, { BackgroundColor3 = C.ink }) else tween(b, 0.2, { BackgroundColor3 = C.ghostHover }); tween(bst, 0.2, { Color = C.g2 }) end
	end)
	b.MouseLeave:Connect(function()
		spring(sc, 0.15, { Scale = 1 })
		if pri then tween(b, 0.2, { BackgroundColor3 = C.light }) else tween(b, 0.2, { BackgroundColor3 = C.field }); tween(bst, 0.2, { Color = C.line2 }) end
	end)
	b.MouseButton1Down:Connect(function()
		spring(sc, 0.15, { Scale = 0.96 })
		local s = uiScale.Scale
		local m = (UIS:GetMouseLocation() - b.AbsolutePosition) / s
		local z = math.max(b.AbsoluteSize.X, b.AbsoluteSize.Y) / s * 2.2
		local rip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(m.X, m.Y), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = pri and Color3.new(0, 0, 0) or C.ink, BackgroundTransparency = 0.82, Parent = ripLayer })
		corner(rip, 99)
		tween(rip, 0.6, { Size = UDim2.fromOffset(z, z), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(0.62, function() rip:Destroy() end)
	end)
	b.MouseButton1Up:Connect(function() spring(sc, 0.15, { Scale = 1 }) end)
	b.Activated:Connect(function()
		if st ~= "idle" then return end
		if confirm and not armed then
			armed = true; idleLbl.Text = "Click again to confirm"
			task.delay(2.5, function() if armed and b.Parent then armed = false; idleLbl.Text = label end end)
			return
		end
		armed = false; idleLbl.Text = label
		st = "busy"; move(idle, -1); move(busy, 0)
		task.spawn(function()
			local t0 = os.clock()
			local ok, res = pcall(fn)
			if not ok then notify("Error", tostring(res)) end
			local good = ok and res ~= false
			local left = 0.35 - (os.clock() - t0)
			if left > 0 then task.wait(left) end
			if not b.Parent then return end
			doneLbl.Text = good and "Done" or "Failed"
			doneIc.Image = IMG[good and "icon_circle_check" or "icon_circle_alert"]
			st = "done"; move(busy, -1); move(done, 0)
			task.wait(1.1)
			if not b.Parent then return end
			st = "idle"; busy.Position = UDim2.fromScale(0, 1); move(done, 1); move(idle, 0)
		end)
	end)
	return b
end

------------------------------------------------------------------------------------------------ engine
-- Kenan: Dungeon Quest (lobby 77649408247578, dungeons 85776757589518), built from dumps of both places
-- (tools/dumper.lua) and checked against the running game. What the game does that matters here:
--  * Hits are worked out by the server from where your character stands and looks: a weapon's swing event and an
--    ability's event are sent without any arguments. So fighting well means standing in the right place.
--  * The server also checks how far you move. Teleports, and walking much faster than the normal 16, are undone about
--    every three seconds and nothing you hit meanwhile counts. Kenan never moves faster than that, on foot or in the air.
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
	E.owner = function()
		if #Players:GetPlayers() == 1 then return true end
		if placeManager == nil then
			local ok, m = pcall(function() return require(ReplicatedStorage.Utility.PlaceManager) end)
			placeManager = ok and type(m) == "table" and m or false
		end
		local id
		if placeManager then pcall(function() id = placeManager.GetPublishedOwnerId() or placeManager.GetDungeonOwnerId() end) end
		return id == LocalPlayer.UserId
	end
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

------------------------------------------------------------------------------------------------ walking
do
	E.ray = RaycastParams.new()
	E.ray.FilterType = Enum.RaycastFilterType.Exclude
	E.ray.RespectCanCollide = true
	E.refreshRay = function()
		local skip = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then skip[#skip + 1] = p.Character end end
		for _, n in ipairs({ "enemies", "enemyPool", "abilities", "sfxPool", "vfxPool", "stunParts" }) do
			local f = Workspace:FindFirstChild(n)
			if f and not f:IsA("ValueBase") then skip[#skip + 1] = f end
		end
		for _, r in ipairs(E.rooms()) do if r.foes then skip[#skip + 1] = r.foes end end
		E.ray.FilterDescendantsInstances = skip
	end
	-- nothing solid between two points, at body height
	E.sees = function(a, b)
		local d = b - a
		return d.Magnitude < 0.5 or Workspace:Raycast(a, d, E.ray) == nil
	end
	local flat = Vector3.new(1, 0, 1)
	-- room for the whole body to walk straight there, with a floor all the way
	E.open = function(a, b)
		local d = (b - a) * flat
		if d.Magnitude < 1 then return true end
		if math.abs(b.Y - a.Y) > 6 then return false end
		local side = Vector3.new(-d.Z, 0, d.X).Unit * 1.4
		local low = Vector3.new(0, -1.2, 0)
		if Workspace:Raycast(a + side + low, d, E.ray) or Workspace:Raycast(a - side + low, d, E.ray) then return false end
		for s = 5, d.Magnitude, 5 do
			if not Workspace:Raycast(a + d.Unit * s, Vector3.new(0, -10, 0), E.ray) then return false end
		end
		return true
	end
	local path, busy, noWay = nil, false, 0
	E.noWay = function() return noWay end                  -- how many plans in a row found no way
	local lastPos, lastMove, hopped = nil, 0, 0
	local goalAt, lookAt
	E.halt = function()
		path, lastPos, goalAt = nil, nil, nil
		local _, hum, hrp = E.me()
		if hum then hum:MoveTo(hrp.Position) end
	end
	local function compute(from, goal)
		busy = true
		task.spawn(function()
			local best
			for _, r in ipairs({ 2.5, 1.5 }) do
				local p = PathfindingService:CreatePath({ AgentRadius = r, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
				local ok = pcall(function() p:ComputeAsync(from, goal) end)
				if ok and p.Status == Enum.PathStatus.Success then best = p:GetWaypoints(); break end
			end
			path = { goal = goal, pts = best, i = 2, at = os.clock() }
			noWay = best and 0 or noWay + 1
			busy = false
		end)
	end
	-- the next point on the way to a place, along the ground; nil while it's being worked out or when there's no way
	E.route = function(goal)
		local _, _, hrp = E.me()
		if not hrp then return nil end
		local pos, now = hrp.Position, os.clock()
		if not busy and (not path or (path.goal - goal).Magnitude > 9 or now - path.at > 5 or (path.pts and path.i > #path.pts)) then compute(pos, goal) end
		if not (path and path.pts) then return nil end
		local w = path.pts[path.i]
		while w and ((w.Position - pos) * flat).Magnitude < 3 do path.i += 1; w = path.pts[path.i] end
		return w and w.Position or nil
	end
	-- Flying: the body only gets a speed, the physics does the moving, and never faster than you walk: that's all the server
	-- allows. (Setting its place as well moves it twice, and the server takes all of it back.) Being put back is noticed, and
	-- every time makes it slower; if that doesn't help, it goes on foot for the rest of the dungeon.
	GS.pace = 15
	E.pulls, E.grounded = 0, false
	local was, wasV, wasOf, pulledAt, recent = nil, Vector3.zero, nil, -100, 0
	E.fly = function(goal, look)
		if not goalAt then                                    -- taking off: the walk you were on ends here
			local _, hum, hrp = E.me()
			if hum then hum:MoveTo(hrp.Position) end
			was = nil
		end
		goalAt, lookAt = goal, look
	end
	E.land = function()
		if goalAt then
			local _, _, hrp = E.me()
			if hrp then hrp.AssemblyLinearVelocity = Vector3.new(0, -10, 0) end
		end
		goalAt = nil
	end
	E.flying = function() return goalAt ~= nil end
	local function pulled(far)
		local now = os.clock()
		recent = now - pulledAt < 20 and recent + 1 or 1
		pulledAt = now
		E.pulls += 1
		GS.pace = math.max(GS.pace - 1.5, 9)
		elog(("pulled back %d studs in the air, now at %.1f"):format(far, GS.pace))
		if recent >= 5 and GS.pace <= 9 and not E.grounded then
			E.grounded = true
			E.land()
			notify("Fight From the Air", "The server keeps pulling you back, so it's fighting on foot in this dungeon.")
		end
	end
	root:add(RunService.Heartbeat:Connect(function(dt)
		if not goalAt then return end
		local _, hum, hrp = E.me()
		if not hum then was = nil return end
		local pos = hrp.Position
		if was and wasOf == hrp then                          -- a new body starts somewhere else: that's no pull-back
			local off = (pos - was - wasV * dt).Magnitude
			if off > 4 + wasV.Magnitude * 0.15 then pulled(off) end
			if not goalAt then return end
		end
		local speed = math.min(hum.WalkSpeed > 0 and hum.WalkSpeed or 16, GS.pace)
		local d = goalAt - pos
		local v = d.Magnitude > 0.15 and d.Unit * math.min(speed, d.Magnitude * 6) or Vector3.zero
		if v.Magnitude > 0.5 and Workspace:Raycast(pos, v.Unit * 2.2, E.ray) then
			-- something solid ahead: slide along it
			local up, side = Vector3.new(0, v.Y, 0), v * flat
			if side.Magnitude > 0.5 and not Workspace:Raycast(pos, side.Unit * 2.2, E.ray) then v = side
			elseif up.Magnitude > 0.5 and not Workspace:Raycast(pos, up.Unit * 3.5, E.ray) then v = up
			else v = Vector3.zero end
		end
		local eye = lookAt and lookAt - pos or v * flat
		if eye.Magnitude > 0.1 and (eye * flat).Magnitude > 0.05 then hrp.CFrame = CFrame.lookAt(pos, pos + eye) end
		hrp.AssemblyLinearVelocity = v + Vector3.new(0, Workspace.Gravity * math.min(dt, 0.05), 0)      -- carries its own weight
		hrp.AssemblyAngularVelocity = Vector3.zero
		was, wasV, wasOf = pos, v, hrp
	end))
	-- how far up there's room above a point, up to `most`
	E.headroom = function(p, most)
		local hit = Workspace:Raycast(p, Vector3.new(0, most + 3, 0), E.ray)
		return hit and math.max(hit.Distance - 3.5, 0) or most
	end
	-- one step towards a place; true once within `near` studs of it
	E.walk = function(goal, near)
		local _, hum, hrp = E.me()
		if not hum then return false end
		goalAt = nil
		local pos = hrp.Position
		if ((goal - pos) * flat).Magnitude <= (near or 3) then return true end
		-- stuck: hop first, then plan again
		local now = os.clock()
		if not lastPos or ((pos - lastPos) * flat).Magnitude > 1.2 or now - lastMove > 4 then lastPos, lastMove = pos, now end
		local stuck = now - lastMove
		if stuck > 0.8 and now - hopped > 1 then hopped = now; hum.Jump = true end
		if stuck > 2.4 and path and now - path.at > 1.5 then path = nil end
		if stuck < 0.8 and E.open(pos, goal) then
			path = nil
			hum:MoveTo(Vector3.new(goal.X, pos.Y, goal.Z))
			return false
		end
		if not busy and (not path or (path.goal - goal).Magnitude > 7 or now - path.at > 6 or (path.pts and path.i > #path.pts)) then compute(pos, goal) end
		if path and path.pts then
			local w = path.pts[path.i]
			while w and ((w.Position - pos) * flat).Magnitude < 2.6 do path.i += 1; w = path.pts[path.i] end
			if w then
				if w.Action == Enum.PathWaypointAction.Jump and now - hopped > 0.5 then hopped = now; hum.Jump = true end
				hum:MoveTo(w.Position)
			end
		elseif path then
			-- no way found: try the straight line; the next plan may find one once a barrier opens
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
				bodies[m] = nil
			elseif part then
				local was = health[m]
				if was and hum.Health < was then
					E.hurtAt = os.clock()
					b.hurtAt = os.clock()
					if hum.Health <= 0 and was > 0 then E.kills += 1 end
				end
				health[m] = hum.Health
				if hum.Health > 0 and m:IsDescendantOf(Workspace) and not m:FindFirstChildOfClass("ForceField") then
					foes[#foes + 1] = { m = m, hum = hum, part = part, pos = part.Position, boss = b.boss, hurtAt = b.hurtAt or -100 }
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
		add(room.model:FindFirstChild("checkPoint"))
		add(room.model:FindFirstChild("endPart"))
		if room.boss then
			if room.foes then add(room.foes:FindFirstChild("spawn")) end
			add(room.model:FindFirstChild("bossSpawn", true))
		end
		return v
	end
	local done, skipped = setmetatable({}, { __mode = "k" }), 0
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
		local p = v[v.i]
		if not p then done[target.model] = true return nil end
		-- there, or no way to get there: on to the next point
		local stuck = E.noWay() >= 3 and os.clock() - skipped > 6
		if stuck then skipped = os.clock() end
		if stuck or ((p - pos) * flat).Magnitude < 7 then
			v.i += 1
			if v.i > #v then v.i = 1; done[target.model] = true end
			p = v[v.i]
		end
		return p, target.boss and "the boss room" or ("room " .. tostring(target.order))
	end

	-- attacks ------------------------------------------------------------------------------------------------------
	local enemyMade, mine = {}, {}                          -- names of enemy attacks; names of players' own effects
	task.spawn(function()
		local function names(folder, into)
			if not folder then return end
			for _, o in ipairs(folder:GetDescendants()) do
				if o:IsA("Model") and not o:FindFirstAncestorOfClass("Accessory") and not o:FindFirstAncestorOfClass("Tool") then into[o.Name] = true end
			end
		end
		pcall(names, ReplicatedStorage:FindFirstChild("projectiles"), mine)
		pcall(names, ReplicatedStorage:FindFirstChild("enemyProjectiles"), enemyMade)
		pcall(names, ReplicatedStorage:FindFirstChild("enemyAssets"), enemyMade)
	end)
	local marks, zones = {}, {}                             -- part -> when it came; places the game calls safe
	local function size2(o)
		local s = { o.Size.X, o.Size.Y, o.Size.Z }
		table.sort(s)
		return s[2], s[3]
	end
	local function watch(o)
		if not o:IsA("BasePart") or not o.Parent then return end
		local n, holder = string.lower(o.Name), o.Parent
		local hn = holder == Workspace and "" or holder.Name
		if string.find(string.lower(hn), "safe", 1, true) then
			if n == "precast" or n == "primarypart" then zones[o] = os.clock() end
			return
		end
		local ch = LocalPlayer.Character
		if ch and o:IsDescendantOf(ch) then return end
		local hit = n == "hitbox"
		if hit or n == "precast" then
			-- players' attacks have such parts too: yours comes right after you cast
			if not enemyMade[hn] and (mine[hn] or os.clock() - (E.lastCast and E.lastCast() or 0) < 0.6) then return end
			marks[o] = { at = os.clock(), exact = hit, pos = o.Position, seen = os.clock(), v = Vector3.zero }
		elseif holder == Workspace and o.Anchored and not o.CanCollide and o.Material == Enum.Material.Neon then
			local a, b = size2(o)
			if a >= 6 and b <= 160 then marks[o] = { at = os.clock(), exact = false, pos = o.Position, seen = os.clock(), v = Vector3.zero } end
		end
	end
	root:add(Workspace.DescendantAdded:Connect(function(o) if o:IsA("BasePart") then task.defer(function() pcall(watch, o) end) end end))
	local function inside(p, k, pos)
		local l, s = p.CFrame:PointToObjectSpace(pos), p.Size
		local axes = { { l.X, s.X / 2, p.CFrame.RightVector }, { l.Y, s.Y / 2, p.CFrame.UpVector }, { l.Z, s.Z / 2, p.CFrame.LookVector * -1 } }
		for _, a in ipairs(axes) do
			-- a mark on the floor counts as high as a person; a hit box only as high as it is
			a[4] = math.abs(a[3].Y) > 0.7
			a[2] += a[4] and (k.exact and 3.5 or 8) or 2.5
			if math.abs(a[1]) > a[2] then return nil end
		end
		return axes
	end
	local function live(p, k)
		if p.Parent and p:IsDescendantOf(Workspace) and os.clock() - k.at < 12 then return true end
		marks[p] = nil
		return false
	end
	-- is a point inside an attack, now or within the next half second?
	E.hot = function(pos)
		for p, k in pairs(marks) do
			if live(p, k) then
				local now = os.clock()
				if now - k.seen > 0.05 then
					k.v = (p.Position - k.pos) / (now - k.seen)
					if k.v.Magnitude > 150 then k.v = Vector3.zero end
					k.pos, k.seen = p.Position, now
				end
				for _, t in ipairs(k.v.Magnitude > 2 and { 0, 0.25, 0.5 } or { 0 }) do
					local axes = inside(p, k, pos - k.v * t)
					if axes then return axes, k end
				end
			end
		end
		return nil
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
					if k.v.Magnitude > 2 and math.abs(go.Unit:Dot(k.v.Unit)) > 0.7 then c += 25 end
					if not best or c < cost then best, cost = to, c end
				end
			end
		end
		return best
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
end

------------------------------------------------------------------------------------------------ fighting
do
	GS.farm, GS.style, GS.keepFar, GS.healAt, GS.backOff, GS.dodge, GS.useQ, GS.useE, GS.swing, GS.yieldKeys =
		false, "Auto", true, 60, 35, true, true, true, true, true
	GS.reachData = ""
	-- Out of Reach: fight from the air, above what the enemies can hit. safeHigh is how high that is, learned from getting hurt.
	GS.air, GS.safeHigh, GS.restAt = true, 12, 60
	GF.STYLES = { "Auto", "Keep Distance", "Up Close" }
	GF.farmText = "off"
	local flat = Vector3.new(1, 0, 1)
	-- How far away each ability still hits, learned from your own casts. A cast only teaches something when nothing else
	-- of yours could have done the damage, so one that's still unknown is cast on its own, with nothing 1.5 s either side.
	-- The same goes for how far up it still hits, found out again in every dungeon so one mistake doesn't stick.
	local reach, up = {}, {}
	E.loadReach = function()
		for name, r in string.gmatch(GS.reachData, "([^=;]+)=(%d+)") do reach[name] = tonumber(r) end
		GS.safeHigh = math.max(GS.safeHigh - 1, 12)        -- a little lower every time, in case it went up for nothing
	end
	E.forgetReach = function()
		table.clear(reach) table.clear(up)
		GS.reachData, GS.safeHigh, GS.pace = "", 12, 15
		E.grounded = false
		if GF.markDirty then GF.markDirty() end
	end
	local function saveReach()
		local t = {}
		for n, r in pairs(reach) do t[#t + 1] = n .. "=" .. math.floor(r) end
		GS.reachData = table.concat(t, ";")
		if GF.markDirty then GF.markDirty() end
	end
	local function num(o, name)
		local v = o:FindFirstChild(name)
		return v and v:IsA("ValueBase") and tonumber(v.Value) or nil
	end
	-- your two ability slots, what they are and whether they're ready
	E.abilities = function()
		local out = {}
		for _, box in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			for _, t in ipairs(box:GetChildren()) do
				if t:IsA("Tool") then
					local slot = t:FindFirstChild("abilitySlot")
					slot = slot and slot.Value
					if (slot == "q" and GS.useQ) or (slot == "e" and GS.useE) then
						local kind = t:FindFirstChild("abilityType")
						kind = kind and kind.Value or "spell"
						local dmg = num(t, "damage")
						if t:FindFirstChild("buffPower") then kind = "buff"
						elseif kind == "heal" or kind == "shield" or t:FindFirstChild("healAmount") or t:FindFirstChild("heal") then kind = "heal"
						elseif dmg and dmg <= 50 then kind = "heal"     -- heals that name their amount "damage": 10 to 50
						elseif not dmg then kind = "help" end           -- taunts, blessings
						out[#out + 1] = { tool = t, name = t.Name, slot = slot, kind = kind, left = num(t, "cooldown") or 0 }
					end
				end
			end
		end
		table.sort(out, function(a, b) return a.slot > b.slot end)
		return out
	end
	E.weapon = function()
		local ch = LocalPlayer.Character
		for _, c in ipairs(ch and ch:GetChildren() or {}) do
			if c:IsA("Accessory") and c:FindFirstChild("Weapon") then return c, c:FindFirstChildOfClass("RemoteEvent") end
		end
		return nil
	end
	E.isMage = function()
		if GS.style == "Keep Distance" then return true end
		if GS.style == "Up Close" then return false end
		local w = E.weapon()
		if w then return (num(w, "spellPower") or 0) >= (num(w, "physicalDamage") or 0) end
		return E.value("spellPower", 0) >= E.value("physicalPower", 0)
	end
	local function busyCasting(ch) local b = ch:FindFirstChild("busyCasting") return b ~= nil and b.Value == true end

	local faceAt, faceUntil, swungAt, castAt, pendingCast, retreating = nil, 0, 0, 0, nil, false
	local aim = { m = nil, since = 0, shots = 0 }            -- who's being fought, and how many attacks without hurting them
	local missedOn = setmetatable({}, { __mode = "k" })      -- enemy -> misses on it before anything ever hurt it
	local misses = {}                                      -- ability -> misses in a row from the air
	local hitAt, learning = -10, {}                        -- your last attack of any kind; what's known so far of new abilities
	local function unknown(name)
		if reach[name] == nil and not learning[name] then learning[name] = { n = 0, lo = 0, hi = 41 } end
		return learning[name] ~= nil and #Players:GetPlayers() == 1
	end
	E.lastCast = function() return castAt end
	local function face(hrp, p)
		local from = hrp.Position
		if E.flying() then return end                         -- flying looks where it's told by itself
		local d = (p - from) * flat
		if d.Magnitude > 0.5 then hrp.CFrame = CFrame.lookAt(from, from + d) end
	end
	local function cast(a, hrp, target, dist, high)
		if target then
			faceAt, faceUntil = target, os.clock() + 0.35
			face(hrp, target.part.Position)
			if high then hrp.CFrame = CFrame.lookAt(hrp.Position, target.part.Position) end
		end
		if a.weapon then
			a.weapon:FireServer()
			E.fire("weaponUsed")
			swungAt = os.clock()
		else
			local ev = a.tool:FindFirstChild("localEvent")
			if not ev then return false end
			ev:Fire()
			E.fire("abilityUsed", a.slot, a.tool)
		end
		castAt = os.clock()
		if a.kind == "spell" and target then
			if pendingCast then pendingCast = nil
			elseif #Players:GetPlayers() == 1 and castAt - hitAt > 1.5 then pendingCast = { name = a.name, d = dist, h = high, at = castAt, m = target.m } end
			hitAt = castAt
			if aim.m == target.m then aim.shots += 1 end
		end
		return true
	end
	-- did the last cast hurt anything? Move its known reach out or in accordingly
	local function judgeCast()
		local c = pendingCast
		if not c or os.clock() - c.at < 2 then return end
		pendingCast = nil
		local hit = E.hurtAt > c.at
		local k = learning[c.name]
		if hit then missedOn[c.m] = nil else
			-- an enemy nothing can hurt says nothing about your abilities
			missedOn[c.m] = (missedOn[c.m] or 0) + 1
			if missedOn[c.m] > 2 then
				if k then
					k.n += 1
					if k.n >= 5 then learning[c.name] = nil; reach[c.name] = reach[c.name] or 15 end
				end
				return
			end
		end
		if c.h and c.h > 3.6 then
			if hit then
				if up[c.name] and c.h > up[c.name] - 2 then up[c.name] = math.ceil(math.max(up[c.name], c.h)) + 2 end   -- try a little higher next time
			elseif (k and not k.above) or not k then
				-- missed from up here, never having hit from here: the height is to blame before the distance is
				if (misses[c.name] or 0) >= (k and 1 or 2) then
					up[c.name] = math.max(math.floor(c.h / 2), 3)
					misses[c.name] = 0
				else
					misses[c.name] = (misses[c.name] or 0) + 1
				end
				if k then k.n += 0.4 end
				saveReach()
				return
			end
			if hit and k then k.above = true end
			if hit then misses[c.name] = 0 end
		end
		if k then
			-- new: close in on the limit from both sides, five tries at most
			k.n += 1
			if hit then k.lo = math.max(k.lo, c.d); if k.hi <= k.lo then k.hi = k.lo + 4 end
			else k.hi = math.min(k.hi, c.d); if k.lo >= k.hi then k.lo = math.max(k.hi - 3, 0) end end
			local r = k.lo > 0 and math.min(k.lo + 3, k.hi - 1) or k.hi - 3
			reach[c.name] = math.clamp(math.floor(r), 6, 40)
			if k.lo >= 17 or (k.lo > 0 and k.hi - k.lo <= 4) or k.n >= 5 then learning[c.name] = nil end
		else
			local r = reach[c.name] or 20
			reach[c.name] = hit and (c.d > r - 3 and math.min(math.max(r, math.ceil(c.d) + 1), 40) or r) or math.max(r - 2, 6)
		end
		saveReach()
	end
	GF.reachLine = function(i)
		return function()
			local a = E.abilities()[i]
			if not a then return "-" end
			return ("%s (%s), %s"):format(a.name, string.upper(a.slot), a.kind == "spell" and ("hits from " .. (reach[a.name] or 20) .. " studs" .. (up[a.name] and ", " .. up[a.name] .. " up" or "")) or a.kind)
		end
	end
	-- the direction with the most room away from everything that's after you
	local function away(hrp, list)
		local pos, best, score = hrp.Position, nil, -1e9
		for k = 0, 11 do
			local a = k * math.pi / 6
			local p = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * 9
			if E.open(pos, p) then
				local near = 60
				for _, f in ipairs(list) do near = math.min(near, ((f.pos - p) * flat).Magnitude) end
				if near > score then best, score = p, near end
			end
		end
		return best
	end
	local airStep
	local function pick(list, hrp)
		local pos = hrp.Position
		for _, f in ipairs(list) do f.d = ((f.pos - pos) * flat).Magnitude end
		table.sort(list, function(a, b) return a.d < b.d end)
		local best, score
		for i = 1, math.min(#list, 10) do
			local f = list[i]
			f.seen = E.sees(pos, f.pos)
			local group = 0
			for j = 1, math.min(#list, 24) do if ((list[j].pos - f.pos) * flat).Magnitude < 9 then group += 1 end end
			local s = f.d + (f.seen and 0 or 25) - math.min(group, 6) * 2
			if not score or s < score then best, score = f, s end
		end
		return best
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
	local rayAt = -10
	local lastHp, raised, hotAt, quietAt, resting, onFoot, topHigh = nil, -10, -10, nil, false, false, 30
	GF.hurtCount = 0

	-- Fighting from the air ------------------------------------------------------------------------------------
	-- Where to hang: around the target at the height that's out of reach, close enough for the ability that's next.
	-- If that ability doesn't hit from up there, Kenan stays high while it cools down and only dips to cast it.
	local ignored = setmetatable({}, { __mode = "k" })       -- enemies nothing hurts right now -> until when
	local spin = 0
	local homes = setmetatable({}, { __mode = "k" })         -- enemy -> where it stood when first seen: fights stay around there
	local UP = Vector3.new(0, 1, 0)
	local function goTo(goal, look)
		local _, _, hrp = E.me()
		if not hrp then return end
		moving = true
		local pos = hrp.Position
		local d = goal - pos
		if d.Magnitude < 1.5 or not Workspace:Raycast(pos, d + d.Unit * 1.5, E.ray) then E.fly(goal, look) return end
		-- walls in between: up first if that clears them, otherwise along the ground's way, as high as there's room
		local over = Vector3.new(pos.X, goal.Y, pos.Z)
		if goal.Y - pos.Y > 2 and E.sees(pos, over) and E.sees(over, goal) then E.fly(over, look) return end
		local w = E.route(goal - UP * math.max(goal.Y - pos.Y, 0))
		if w then
			local h = E.headroom(w + UP * 3, GS.safeHigh)
			local at = w + UP * (3 + h)
			E.fly(E.sees(pos, at) and at or w + UP * 3, look)
		elseif E.noWay() >= 2 then
			E.fly(goal, look)
		end
	end
	airStep = function(ch, hum, hrp, list, abil, casting, frac)
		local now, pos = os.clock(), hrp.Position
		-- everything that can be cast, the weapon included when it's what you fight with
		local attacks = {}
		for _, a in ipairs(abil) do if a.kind == "spell" then attacks[#attacks + 1] = a end end
		local _, swing = E.weapon()
		if swing and GS.swing and (#attacks == 0 or not E.isMage()) then
			attacks[#attacks + 1] = { name = "Weapon", kind = "spell", weapon = swing, left = math.max(0, swungAt + 0.35 - now) }
		end
		-- who: the closest one that can be hurt
		local t, best
		for _, f in ipairs(list) do
			f.d = (f.pos - pos).Magnitude
			local style = f.m:FindFirstChild("enemyStyle")
			homes[f.m] = homes[f.m] or f.pos
			f.shoots = style ~= nil and style:IsA("StringValue") and style.Value ~= "melee"
			local c = f.d + (f.m == aim.m and -6 or 0)
			if not best or c < best then t, best = f, c end
		end
		if aim.m ~= t.m then aim.m, aim.since, aim.shots = t.m, now, 0 end
		if t.hurtAt > aim.since then aim.since, aim.shots = now, 0 end
		if not t.boss and aim.shots >= 5 and now - aim.since > 9 then ignored[t.m] = now + 25; aim.since, aim.shots = now, 0 end
		local name = t.m.Name

		-- hurt: up and away until nearly full again. What's on the ground follows, but can't reach.
		if frac * 100 < (onFoot and GS.backOff or GS.restAt) then resting = true elseif frac >= (onFoot and 0.75 or 0.95) then resting = false end
		-- attacks come first when choosing where to be; whatever can be cast from there still is
		local must, why
		if GS.dodge then
			must = E.wayOut(pos, true)
			if must then hotAt = now; why = "dodging" else
				local zone, zd = E.safeZone(pos)
				if zone and zd < 120 then must, why = zone + UP * 3, "going to the safe spot" end
			end
		end
		local roof = math.max(E.headroom(Vector3.new(pos.X, t.pos.Y + 1, pos.Z), GS.safeHigh + 8), 3)
		if resting and not must then
			GF.farmText = ("recovering, %d%%"):format(math.floor(frac * 100))
			local from, n = Vector3.zero, 0
			for _, f in ipairs(list) do if f.d < 60 then from += f.pos n += 1 end end
			local dir = n > 0 and (pos - from / n) * flat or Vector3.zero
			if quietAt and ((quietAt - pos) * flat).Magnitude > 8 and (n == 0 or ((quietAt - from / n) * flat).Magnitude > 25) then
				goTo(Vector3.new(quietAt.X, t.pos.Y + math.min(GS.safeHigh + 4, roof), quietAt.Z))
			else
				dir = dir.Magnitude > 1 and dir.Unit or Vector3.new(1, 0, 0)
				local to = Vector3.new(pos.X, t.pos.Y + math.min(GS.safeHigh + 4, roof), pos.Z) + dir * 8
				goTo(E.sees(pos, to) and to or Vector3.new(pos.X, to.Y, pos.Z))
			end
			return true
		end

		-- the attack to set up for: one that's ready, else the one that will be soonest
		local pending = pendingCast ~= nil and unknown(pendingCast.name)
		local next_
		for _, a in ipairs(attacks) do
			a.r = reach[a.name] or (a.weapon and 7 or 15)
			a.u = math.max(math.min(up[a.name] or 99, a.r * 0.85), 3)
			a.new = unknown(a.name)
			a.low = a.u < GS.safeHigh - 0.5
			-- one that hits from up here always goes before one that makes you dip
			if not next_ or (next_.low and not a.low) or (a.low == next_.low and a.left < next_.left) then next_ = a end
		end
		if not next_ then GF.farmText = "no attack to use" if must then E.fly(must, t.pos) end return must ~= nil end
		-- nothing that hits from any height: fight on foot, and only recover up here
		onFoot = next_.u < 6.5
		topHigh = math.clamp(math.floor(next_.r * 0.85) - 1, 12, 30)      -- never learn to stay so high that nothing hits
		if onFoot and not must then E.land() return false end
		local high = math.min(GS.safeHigh, math.max(E.headroom(t.pos + UP, GS.safeHigh + 2), 3))
		local dips = next_.u < high - 0.5
		-- no room overhead to be out of reach, or low anyway: distance has to do it, so no staying put
		local cramped = high < GS.safeHigh - 2
		local h = high
		if dips and next_.left <= 0.35 and not pending and not casting then h = math.max(next_.u - 0.5, 1) end
		local ring = math.sqrt(math.max((next_.r * 0.9) ^ 2 - h * h, dips and h == high and 100 or 4))
		-- the point on that ring that's nearest, in sight of the target and clear of attacks and of the others
		local back = (pos - t.pos) * flat
		local a0 = back.Magnitude > 0.5 and math.atan2(back.Z, back.X) or spin
		local goal, cost
		for k = 0, 11 do
			local a = a0 + (k % 2 == 0 and 1 or -1) * math.ceil(k / 2) * math.pi / 6
			local p = t.pos + Vector3.new(math.cos(a) * ring, h, math.sin(a) * ring)
			local c = (p - pos).Magnitude
			local off = ((p - homes[t.m]) * flat).Magnitude       -- don't get pushed all over the place
			if off > 25 and not (cramped or dips) then c += (off - 25) * 1.5 end
			if not E.sees(p, t.pos) then c += 60 end
			if E.hot(p) then c += 80 end
			if h < high then
				for _, f in ipairs(list) do if f.m ~= t.m and ((f.pos - p) * flat).Magnitude < 8 then c += 15 end end
			elseif cramped then
				for _, f in ipairs(list) do local x = ((f.pos - p) * flat).Magnitude if x < 10 then c += (10 - x) * 4 end end
			end
			if not cost or c < cost then goal, cost = p, c end
			if k == 0 and c < 12 then break end
		end
		-- good where you are, or nothing better while an attack is still on its way: stay
		local here = pos.Y - t.pos.Y
		if E.hot(goal) and not E.hot(pos) then goal = pos
		elseif h == high and not cramped and math.abs(here - h) < 1.5 and t.d <= next_.r * 0.9 and ((pos - t.pos) * flat).Magnitude > 7 and E.sees(pos, t.pos) then goal = Vector3.new(pos.X, t.pos.Y + h, pos.Z) end
		spin = a0
		GF.farmText = ("%s %s from the air (%d left)"):format(t.d < next_.r + 6 and "fighting" or "flying to", name, #list)
		if why == "dodging" then GF.farmText = why moving = true E.fly(must, t.pos)
		elseif must then GF.farmText = why goTo(must, t.pos)
		else goTo(goal, t.pos) end

		-- cast
		local over = pos.Y - t.pos.Y
		if casting or pending or now - castAt < 0.25 then return true end
		local sees = E.sees(pos, t.pos)
		local ready, buff, wait
		for _, a in ipairs(abil) do if a.kind == "buff" and a.left <= 0 then buff = a end end
		for _, a in ipairs(attacks) do
			if a.left <= 0 and sees and t.d <= a.r and over <= a.u + 0.5 then
				if not a.new then ready = ready or a
				elseif now - hitAt > 1.5 then ready = a break
				else wait = true end
			end
		end
		if not ready or (wait and not ready.new) then return true end
		if buff then cast(buff, hrp) return true end
		cast(ready, hrp, t, t.d, math.max(over, 0))
		return true
	end

	local function step()
		if not GS.farm then GF.farmText = "off" stop() return end
		if E.inLobby() then GF.farmText = "waiting for a dungeon" return end
		if not E.inDungeon() then GF.farmText = "waiting for the dungeon to start" stop() return end
		local ch, hum, hrp = E.me()
		if not ch then GF.farmText = "waiting to respawn" moving = false return end
		if steering() then GF.farmText = "you're steering" moving = false return end
		if os.clock() - rayAt > 1 then rayAt = os.clock(); E.refreshRay() end
		local list = E.foes()
		judgeCast()
		local now, pos = os.clock(), hrp.Position
		if faceAt and now < faceUntil and faceAt.part.Parent then face(hrp, faceAt.part.Position) end

		-- what's in the way of a body: hurt by something that isn't an attack on the floor means they can still reach this high
		if hum.Health < (lastHp or 0) - 0.5 then
			E.gotHurt = now
			GF.hurtCount += 1
			if GS.air and E.flying() and now - raised > 1 and not E.hot(pos) and now - hotAt > 1 then
				for _, f in ipairs(list) do
					if ((f.pos - pos) * flat).Magnitude < 14 and pos.Y - f.pos.Y > GS.safeHigh - 4 and not f.shoots then
						raised = now
						GS.safeHigh = math.min(GS.safeHigh + 3, math.max(topHigh, GS.safeHigh))
						if GF.markDirty then GF.markDirty() end
						break
					end
				end
			end
		end
		lastHp = hum.Health
		-- leave out for a while what nothing hurts
		if next(ignored) then
			local keep = {}
			for _, f in ipairs(list) do if (ignored[f.m] or 0) <= now then keep[#keep + 1] = f end end
			list = keep
		end

		if #list == 0 then
			retreating = false
			quietAt = pos
			if E.flying() then E.land() end
			if E.world("dungeonProgress", "") == "bossKilled" then GF.farmText = "dungeon cleared" stop() return end
			local p, name = E.nextPlace(pos)
			if not p then GF.farmText = "looking for enemies" stop() return end
			GF.farmText = "walking to " .. name
			moving = true
			E.walk(p, 2)
			return
		end

		local abil = E.abilities()
		local casting = busyCasting(ch)
		local frac = hum.Health / math.max(hum.MaxHealth, 1)
		local t = pick(list, hrp)
		local nearest = list[1]

		-- heal when it's needed and the heal is ready
		if frac * 100 < GS.healAt and not casting and now - castAt > 0.25 then
			for _, a in ipairs(abil) do
				if a.kind == "heal" and a.left <= 0 then cast(a, hrp) casting = true break end
			end
		end
		if GS.air and not E.grounded and airStep(ch, hum, hrp, list, abil, casting, frac) then return end
		-- get out of marked attacks first
		if GS.dodge then
			local out = E.wayOut(pos)
			if out then
				GF.farmText = "dodging"
				moving = true
				hum:MoveTo(out)
				return
			end
		end
		-- too hurt to keep fighting: make room until there's some health back
		if frac * 100 < GS.backOff then retreating = true elseif frac > math.min(0.9, GS.backOff / 100 + 0.3) then retreating = false end

		local mage = E.isMage()
		-- attack with whatever is ready and reaches
		local testing = pendingCast ~= nil and unknown(pendingCast.name)
		if not casting and not testing and now - castAt > 0.25 then
			local ready, buff, wait
			for _, a in ipairs(abil) do
				if a.left <= 0 then
					if a.kind == "buff" then buff = a
					elseif a.kind == "spell" and t.seen and t.d <= (reach[a.name] or 20) then
						if not unknown(a.name) then ready = ready or a
						elseif not wait and now - hitAt > 1.5 then ready = a break
						else wait = true end                  -- its turn comes once everything else has been quiet
					elseif a.kind == "help" and t.d < 12 then ready = ready or a end
				end
			end
			if buff and (ready or t.d < 14) then cast(buff, hrp) casting = true
			elseif ready and (not wait or unknown(ready.name)) then cast(ready, hrp, t, t.d) casting = true end
			testing = testing or wait == true or (ready ~= nil and unknown(ready.name))
		end
		if GS.swing and not casting and not testing and nearest.d < 11 and now - swungAt > 0.25 then
			local _, ev = E.weapon()
			if ev then
				swungAt, hitAt, pendingCast = now, now, nil
				if now > faceUntil then faceAt, faceUntil = nearest, now + 0.2; face(hrp, nearest.part.Position) end
				ev:FireServer()
				E.fire("weaponUsed")
			end
		end

		-- where to stand
		-- in reach of your abilities, but a short one doesn't pull you in while you have a long one
		local far, near
		for _, a in ipairs(abil) do
			if a.kind == "spell" then
				local r = reach[a.name] or 20
				if r >= 12 then far = math.min(far or 40, r) else near = math.max(near or 0, r) end
			end
		end
		local keep = far or near or (mage and 8 or 20)
		keep = mage and math.max(keep - 2, 6) or 4
		local name = t.m.Name
		if retreating or (mage and GS.keepFar and nearest.d < math.min(10, keep * 0.6)) then
			GF.farmText = (retreating and "hurt, backing off from " or "keeping distance from ") .. name
			local p = away(hrp, list)
			if p then moving = true hum:MoveTo(p) return end
		end
		GF.farmText = ("fighting %s (%d left)"):format(name, #list)
		if t.d > keep or not t.seen then
			moving = true
			E.walk(t.pos, t.seen and keep - 1 or 2)
		else
			stop()
		end
	end
	local why
	task.spawn(function()
		while E.alive() do
			local ok, err = pcall(step)
			if not ok and err ~= why then why = err; elog("farm step failed: " .. tostring(err)) end
			task.wait(GS.farm and 0.03 or 0.25)
		end
	end)
	root:add(function() GS.farm = false pcall(stop) end)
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
	-- the dungeon and difficulty your settings ask for at your level right now
	E.choice = function()
		local level = math.max(E.stat("Level") - GS.margin, 1)
		local names = {}
		if GS.dungeon == BEST then
			for i = #LIST, 1, -1 do
				if LIST[i][2] <= level and #names < 2 then names[#names + 1] = LIST[i][1] end
			end
		else
			names[1] = GS.dungeon
		end
		local all = {}
		for k = #names, 1, -1 do
			local st = E.dungeonStats(names[k])
			for _, d in ipairs(ORDER) do
				local s = st and st[d]
				local req = type(s) == "table" and tonumber(s.levelReq)
				if req and (GS.difficulty == BEST or GS.difficulty == d) and req <= level then
					all[#all + 1] = { name = names[k], diff = d, req = req }
				end
			end
		end
		if #all == 0 then return nil end
		-- after losing the same choice twice Kenan goes one step easier, and tries the harder one again after ten wins
		return all[math.max(1, #all - (GS.difficulty == BEST and GS.stepDown or 0))]
	end
	local shownChoice = "-"
	GF.choiceLine = function() return shownChoice end
	E.job(5, function()
		local c = E.choice()
		shownChoice = c and ("%s, %s (level %d)"):format(c.name, c.diff, c.req) or "nothing open at your level"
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
		if not GS.autoReplay then GF.replayText = "back to the lobby" return end
		if not E.owner() then GF.replayText = "only the host can replay" return end
		local info = E.runInfo()
		local want, reason = true, "replaying this one"
		if GS.autoQueue and info then
			local c = E.choice()
			if c and (c.name ~= info.dungeonName or c.diff ~= info.difficulty) then want, reason = false, ("lobby, then %s, %s"):format(c.name, c.diff)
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
	E.makeDungeon = function()
		if not E.inLobby() then GF.queueText = "only in the lobby" return false end
		local c = E.choice()
		if not c then GF.queueText = "nothing open at your level" return false end
		GF.queueText = ("opening %s, %s"):format(c.name, c.diff)
		local ok = E.ask("createLobby", c.name, c.diff, 0, GS.hardcore, GS.private, false, "None")
		if ok ~= true then GF.queueText = "the game didn't open it (" .. tostring(ok) .. ")" return false end
		task.wait(1.2)
		E.fire("startDungeon")
		GF.queueText = ("starting %s, %s"):format(c.name, c.diff)
		elog(GF.queueText)
		return true
	end
	GF.makeNow = E.makeDungeon
	local tried = -100
	E.job(1, function()
		if not E.inLobby() then return end
		if not GS.autoQueue then GF.queueText = "off" return end
		if E.value("teleporting", false) then GF.queueText = "teleporting" return end
		local busy = E.lobbyBusy and E.lobbyBusy()
		if busy then GF.queueText = busy return end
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
-- They carry over from place to place: every dungeon is a new server, and Kenan starts again in each.
do
	local FILE = CACHE .. "/kenan/session.json"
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
			if E.world("dungeonProgress", "") == "bossKilled" and not counted then
				counted = true
				s.runs += 1
				s.sinceLobby += 1
				local t = runFrom and math.floor(os.clock() - runFrom) or 0
				s.runTime += t
				if t > 20 and (s.best == 0 or t < s.best) then s.best = t end
				GS.winsSince += 1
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
		if E.inLobby() then return GS.autoQueue and GF.queueText or "in the lobby" end
		return GF.farmText
	end
end

------------------------------------------------------------------------------------------------ gear
do
	GS.autoEquip, GS.autoSell, GS.sellUpTo, GS.sellAbilities, GS.autoUpgrade, GS.keepGold, GS.autoSkill, GS.skillStat =
		false, false, "uncommon", false, false, 0, false, "Auto"
	GF.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
	GF.SKILLS = { "Auto", "Spell Power", "Physical Power", "Stamina" }
	GF.gearText, GF.sellText, GF.upgradeText, GF.skillText, GF.junkText = "-", "-", "-", "-", "press Look First"
	local RANK = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, ultimate = 6 }
	local bag, bagAt = nil, -100
	E.bag = function(fresh)
		if fresh or not bag or os.clock() - bagAt > 60 then
			local r = E.ask("reloadInvy")
			if type(r) == "table" and type(r.weapons) == "table" then bag, bagAt = r, os.clock() end
		end
		return bag
	end
	local KINDS = { { "weapons", "weapon" }, { "chests", "chest" }, { "helmets", "helmet" } }
	local function power(it, mage) return tonumber(mage and it.spellPower or (it.physicalDamage or it.physicalPower)) or 0 end
	local function rank(it) return RANK[string.lower(tostring(it.rarity))] or 9 end
	local function id(key) return tonumber(string.match(key, "(%d+)$")) end
	local function worn(list)
		for k, it in pairs(list or {}) do if it.equipped == true then return it, k end end
		return nil
	end
	-- is something you can already wear stronger than what you have on?
	E.gearWaiting = function()
		if not GS.autoEquip then return false end
		local b = E.bag()
		if not b then return false end
		local mage, level = E.isMage(), E.stat("Level")
		for _, k in ipairs(KINDS) do
			local on = worn(b[k[1]])
			local best = on and power(on, mage) or 0
			for _, it in pairs(b[k[1]] or {}) do
				if it.equipped ~= true and (tonumber(it.levelReq) or 0) <= level and power(it, mage) > best then return true end
			end
		end
		return false
	end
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

	-- what Auto Sell would sell: not worn, at or below the chosen rarity, and not stronger than what you wear
	E.junk = function()
		local b = E.bag(true)
		local out, n, gold = { weapon = {}, ability = {}, chest = {}, helmet = {} }, 0, 0
		if not b then return out, 0, 0 end
		local limit, mage = RANK[GS.sellUpTo] or 1, E.isMage()
		local function add(kind, key, it)
			table.insert(out[kind], id(key))
			n += 1
			gold += tonumber(it.sellPrice) or 0
		end
		for _, k in ipairs(KINDS) do
			local on = worn(b[k[1]])
			for key, it in pairs(b[k[1]] or {}) do
				-- kept if it beats what you wear for the way you play, even when you can't wear it yet
				if it.equipped == false and on and rank(it) <= limit and id(key) and power(it, mage) <= power(on, mage) then add(k[2], key, it) end
			end
		end
		if GS.sellAbilities then
			for key, it in pairs(b.abilities or {}) do
				local used = type(it.equipped) ~= "table"
				if not used then for _, v in pairs(it.equipped) do if v ~= false then used = true end end end
				if not used and rank(it) <= limit and id(key) then add("ability", key, it) end
			end
		end
		return out, n, gold
	end
	GF.lookJunk = function()
		local _, n, gold = E.junk()
		GF.junkText = n == 0 and "nothing to sell" or ("%d item(s) for %s gold"):format(n, E.short(gold))
	end
	E.sellJunk = function()
		local list, n = E.junk()
		if n == 0 then GF.sellText, GF.junkText = "nothing to sell", "nothing to sell" return true end
		if E.value("busyTrading", false) then GF.sellText = "not while you're trading" return false end
		local before = E.stat("Gold")
		if not E.fire("sellItemEvent", list) then GF.sellText = "can't sell here" return false end
		task.wait(1.5)
		local _, left = E.junk()
		if left < n then
			GF.sellText = ("sold %d item(s), +%s gold"):format(n - left, E.short(math.max(E.stat("Gold") - before, 0)))
			GF.junkText = left == 0 and "nothing to sell" or (left .. " item(s)")
			elog(GF.sellText)
			return true
		end
		GF.sellText = "the game didn't take them here; try next to the seller in the lobby"
		return false
	end

	-- what the next upgrade of an item costs, as the blacksmith works it out
	local function upgradeCost(level)
		if level > 466 then return 100000 end
		local c = 100
		for _ = 1, level do c = (c * 1.06 + 50 - c > 220) and c + 220 or c * 1.06 + 50 end
		return math.floor(math.min(c, 100000))
	end
	E.upgradeWorn = function()
		local b = E.bag(true)
		if not b then return false end
		local did, full = {}, true
		for _, k in ipairs(KINDS) do
			local it, key = worn(b[k[1]])
			local from, most = it and it.currentUpgrade or 0, it and it.maxUpgrades or 0
			if from < most then
				full = false
				local have, n, cost = E.stat("Gold") - GS.keepGold, 0, 0
				while from + n < most do
					local c = upgradeCost(from + n)
					if cost + c > have then break end
					cost += c
					n += 1
				end
				if n > 0 then
					E.fire("upgradeItem", k[2], id(key), E.isMage() and "spell" or "physical", n, "amount")
					task.wait(1)
					local now = (E.bag(true) or b)[k[1]][key]
					local got = now and (now.currentUpgrade or 0) - from or 0
					if got > 0 then did[#did + 1] = it.name .. " +" .. got end
				end
			end
		end
		GF.upgradeText = #did > 0 and table.concat(did, ", ") or full and "everything you wear is fully upgraded" or "nothing upgraded: not enough gold, or not here"
		return full or #did > 0
	end

	local STAT = { ["Spell Power"] = "spellPower", ["Physical Power"] = "physicalPower", Stamina = "stamina" }
	E.spendPoints = function()
		local n = E.value("skillPoints", 0)
		if n <= 0 then GF.skillText = "no points to spend" return end
		local sp, pp = E.value("spellPower", 0), E.value("physicalPower", 0)
		local stat = STAT[GS.skillStat] or (sp > pp and "spellPower" or pp > sp and "physicalPower" or E.isMage() and "spellPower" or "physicalPower")
		E.fire("spendSkillPoint", stat, n)
		GF.skillText = ("%d point(s) into %s"):format(n, stat == "spellPower" and "spell power" or stat == "physicalPower" and "physical power" or "stamina")
	end
	E.job(5, function() if GS.autoSkill and E.value("skillPoints", 0) > 0 then E.spendPoints() end end)

	-- once per visit to the lobby, before the next dungeon opens
	local did, doing = false, nil
	E.lobbyBusy = function()
		if doing then return doing end
		if not did and (GS.autoEquip or GS.autoSell or GS.autoUpgrade) then return "sorting your gear" end
		return E.rewardBusy and E.rewardBusy() or nil
	end
	E.job(2, function()
		if did or not E.inLobby() or os.clock() - E.startedAt < 6 then return end
		doing = "sorting your gear"
		if GS.autoEquip then pcall(E.equipBest) end
		if GS.autoUpgrade then pcall(E.upgradeWorn) end
		if GS.autoSell then pcall(E.sellJunk) end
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
-- One switch for the whole loop. Left to you: selling, spending gold on upgrades, the bonus boss vote.
do
	GS.autopilot, GS.autoSet = false, ""
	local LIST = { "farm", "autoStart", "autoReplay", "autoQueue", "autoReady", "autoEquip", "autoSkill", "autoDaily", "autoCalendar" }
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
-- so Kenan listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	-- dropped from the server: rejoin. Moved or rejoined for any reason: load Kenan again on the other side.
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
				pcall(function() TeleportService:Teleport(LOBBY, LocalPlayer) end)
				task.wait(20)
			end
			rejoining = false
		end)
	end))

	-- settings: GardenOfEden/kenan/config.json in the executor workspace, loaded on start, auto-saved
	local CONFIG_FILE = CACHE .. "/kenan/config.json"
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
		if not (isfile and readfile and isfile(CONFIG_FILE)) then
			if silent then return false end
			error("no saved settings yet")
		end
		local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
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
local panel = new("Frame", { Position = UDim2.fromOffset(SET_TABS_W, 0), Size = UDim2.new(1, -SET_TABS_W, 1, 0),
	BackgroundTransparency = 1, Visible = false, Parent = body })
local panelVeil = veil(panel, { Position = UDim2.fromOffset(-28, -20), Size = UDim2.new(1, 56, 1, 40) })
new("UIPadding", { PaddingTop = UDim.new(0, 20), PaddingBottom = UDim.new(0, 20), PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 28), Parent = panel })
local panelMaid = Maid()
root:add(function() panelMaid:clean() end)

-- a tab being built: if it has taken 6 ms of this frame, the rest waits for the next; a tab left meanwhile stops building
local building = { threads = setmetatable({}, { __mode = "k" }), titles = setmetatable({}, { __mode = "k" }) }   -- thread -> { at, content }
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
local function Card(parent, titleText, order)
	building.breathe()
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card,
		LayoutOrder = order, Parent = parent })
	corner(card, 12); stroke(card, C.line)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 17), PaddingRight = UDim.new(0, 17), Parent = card })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	text({ Text = titleText, TextSize = 11, FontFace = F(Enum.FontWeight.Medium), TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, 27),
		TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = 0, Parent = card })
	building.titles[card] = titleText
	building.note(card, titleText)
	return card
end
local function Row(card, height, order, first)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	-- under full size one unit is less than a pixel, and some of the lines would vanish
	if not first then new("Frame", { Size = UDim2.new(1, 0, 0, uiScale.Scale < 0.99 and 2 or 1), BackgroundColor3 = C.line, Parent = r }) end
	return r
end
-- a row with a name, a description that wraps instead of being cut off, and a control on the right.
-- Returns the frame the control goes in: as tall as a one-line row, so the control stays beside the name.
local function NamedRow(card, order, first, label, desc, right)
	building.note(card, label, desc)
	local r = Row(card, 52, order, first)
	r.AutomaticSize = Enum.AutomaticSize.Y
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, -right, 0, 18), Parent = r })
	local d = text({ Text = desc, TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, -right, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	new("UIPadding", { PaddingBottom = UDim.new(0, 11), Parent = d })
	return new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Parent = r })
end
-- a labelled toggle row; `key` registers it so a loop can switch it off
local function ToggleRow(card, order, first, label, desc, value, onChange, key)
	local r = NamedRow(card, order, first, label, desc, 60)
	local tg = Toggle(r, value, function(v, ...)
		elog("toggle", label, v and "ON" or "off")
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end)
	if key then TOGGLES[key] = tg end
	return tg
end
local function StateToggle(card, order, first, label, desc, key, setter)
	return ToggleRow(card, order, first, label, desc, S[key], setter or function(v) S[key] = v end, key)
end
local function DropRow(card, order, first, label, options, current, onPick, width)
	building.note(card, label)
	width = width or 210
	local r = Row(card, 57, order, first)
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Size = UDim2.new(1, -(width + 15), 1, 0), Parent = r })
	return Dropdown(r, options, table.find(options, current), function(k)
		if GF.markDirty then GF.markDirty() end
		onPick(options[k])
	end, panelMaid, width)
end
local function SliderRow(card, order, first, def, value, onChange)
	building.note(card, def[1])
	local r = Row(card, 64, order, first)
	local pending                                  -- log where a drag ends, not every step of it
	return Slider(new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = r }), def, value, function(v, ...)
		if not pending then
			pending = true
			task.delay(1, function() pending = nil; elog("slider", def[1], "=", def.__last) end)
		end
		def.__last = v
		if GF.markDirty then GF.markDirty() end
		return onChange(v, ...)
	end, panelMaid)
end
local function ButtonRow(card, order, defs)
	for _, d in ipairs(defs) do building.note(card, d[1]) end
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 55), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 5), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	local n = #defs
	for i, d in ipairs(defs) do Button(r, d, i, UDim2.new(1 / n, -10 * (n - 1) / n, 0, 41)) end
	return r
end
local function SubLabel(card, order, txt)
	local t = text({ Text = txt, TextSize = 12, TextColor3 = C.g2, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingBottom = UDim.new(0, 10), Parent = t })
end

------------------------------------------------------------------------------------------------ tab contents
-- Same tabs, sections and controls as the original ESP Suite panel.

-- keybind row: click, then press a key (Escape cancels) - like the original's AddKeybind
local function KeyRow(card, order, first, label, desc, get, set)
	local r = NamedRow(card, order, first, label, desc, 150)
	local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(130, 34),
		BackgroundColor3 = C.field, Text = get().Name, TextXAlignment = Enum.TextXAlignment.Center, FontFace = F(Enum.FontWeight.Medium),
		Parent = r })
	corner(b, 8)
	local bs = stroke(b, C.line2)
	local conn
	local function stop()
		if conn then conn:Disconnect(); conn = nil end
		task.defer(function() KEYCAP.active = false end)   -- the press that sets the key mustn't also trigger it
	end
	b.MouseEnter:Connect(function() if not conn then tween(bs, 0.2, { Color = C.g1 }) end end)
	b.MouseLeave:Connect(function() if not conn then tween(bs, 0.2, { Color = C.line2 }) end end)
	b.MouseButton1Click:Connect(function()
		if conn then return end
		KEYCAP.active = true
		b.Text = "[ Press Key ]"; tween(bs, 0.2, { Color = C.g3 })
		conn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			stop()
			if i.KeyCode ~= Enum.KeyCode.Escape then
				set(i.KeyCode)
				if GF.markDirty then GF.markDirty() end
			end
			if b.Parent then b.Text = get().Name; tween(bs, 0.2, { Color = C.line2 }) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end
local function InputRow(card, order, first, label, desc, value, placeholder, onDone)
	local r = NamedRow(card, order, first, label, desc, 170)
	local box = new("TextBox", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(160, 34),
		BackgroundColor3 = C.field, Text = value or "", PlaceholderText = placeholder or "", ClearTextOnFocus = false,
		TextColor3 = C.ink, PlaceholderColor3 = C.g1, FontFace = F(Enum.FontWeight.Medium), TextSize = 13, Parent = r })
	corner(box, 8)
	stroke(box, C.line2)
	box.FocusLost:Connect(function()
		if GF.markDirty then GF.markDirty() end
		onDone(box.Text)
	end)
	return box
end
-- a block of text that grows with what's in it
local function TextBlock(card, order, every, read)
	local ok0, first = pcall(read)
	local t = text({ Text = ok0 and tostring(first) or "-", RichText = true, TextSize = 12, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10), Parent = t })
	onClock(every, function() local v = read() if v ~= t.Text then t.Text = v end end, panelMaid)
end
local function StatusRow(card, order, first, label, every, read)
	building.note(card, label)
	local r = Row(card, 40, order, first)
	r.AutomaticSize = Enum.AutomaticSize.Y
	local nameW = math.min(ulen(label) * 7 + 18, 230)
	text({ Text = label, TextColor3 = C.g3, Size = UDim2.fromOffset(nameW, 40), Parent = r })
	local value = text({ Text = "", Position = UDim2.fromOffset(nameW, 0), Size = UDim2.new(1, -nameW, 0, 40), AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = value })
	onClock(every, function()
		local ok, v = pcall(read)
		local now = ok and tostring(v or "-") or "-"
		if now ~= value.Text then value.Text = now end
	end, panelMaid)
end


-- rows that only store a value
local function Flag(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, GS[key], function(v) GS[key] = v end, key)
end
local function Num(card, order, first, def, key)
	return SliderRow(card, order, first, def, GS[key], function(v) GS[key] = v end)
end
local function Pick(card, order, first, label, options, key, width)
	return DropRow(card, order, first, label, options, GS[key], function(v) GS[key] = v end, width)
end

-- Farm: the loop and what it earns
local function buildFarm(cols)
	local ap = Card(cols[1], "Autopilot", 1)
	ToggleRow(ap, 1, true, "Automate Everything", "Opens dungeons, clears them, replays, wears your best gear and collects rewards", GS.autopilot, GF.setAutopilot, "autopilot")
	StatusRow(ap, 2, false, "Features", 1, GF.autoLine)
	StatusRow(ap, 3, false, "Doing", 0.5, GF.doingLine)
	SubLabel(ap, 4, "Left to you: selling, spending gold on upgrades and the bonus boss vote. Switching it off only switches off what it switched on.")

	local f = Card(cols[1], "Auto Farm", 2)
	Flag(f, 1, true, "Clear Dungeons", "Goes from room to room in any dungeon, fights everything and takes on the boss", "farm")
	StatusRow(f, 2, false, "Rooms", 0.5, GF.roomLine)
	StatusRow(f, 3, false, "Enemies", 0.5, GF.foeLine)
	Flag(f, 4, false, "Let Me Steer", "Pauses while you hold W, A, S or D", "yieldKeys")
	SubLabel(f, 5, "It never moves faster than you walk: this game's server undoes teleports and faster moving, and hits made meanwhile don't count.")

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
	Num(q, 6, false, { "Stay This Many Levels Below Mine", 0, 20, GS.margin, "", 0 }, "margin")
	Flag(q, 7, false, "Private", "Nobody can join on their own", "private")
	Flag(q, 8, false, "Hardcore", "One life, better loot", "hardcore")
	Num(q, 9, false, { "Visit the Lobby Every (dungeons, 0 = never)", 0, 50, GS.lobbyEvery, "", 0 }, "lobbyEvery")
	ButtonRow(q, 10, { { "Open It Now", "play", true, GF.makeNow } })
	SubLabel(q, 11, "Best for My Level takes the hardest one your level allows. After losing twice it goes one step easier, and tries the harder one again after ten wins.")
end

-- Fight: how it plays
local function buildFight(cols)
	local o = Card(cols[1], "Out of Reach", 1)
	Flag(o, 1, true, "Fight From the Air", "Hangs above the enemies where they can't hit you, and casts down at them", "air")
	Num(o, 2, false, { "Height (studs)", 8, 30, GS.safeHigh, "", 0 }, "safeHigh")
	Num(o, 3, false, { "Recover Below (% health)", 0, 95, GS.restAt, "%", 0 }, "restAt")
	Flag(o, 4, false, "Dodge Attacks", "Moves out of every attack shape, and into the spots the game marks as safe", "dodge")
	StatusRow(o, 5, false, "Times Hurt in This Dungeon", 1, function() return tostring(GF.hurtCount) end)
	StatusRow(o, 6, false, "Pulled Back by the Server", 1, function()
		return ("%d time%s%s"):format(E.pulls, E.pulls == 1 and "" or "s", E.grounded and ", on foot now" or (", speed %.1f"):format(GS.pace))
	end)
	ButtonRow(o, 7, { { "Forget What It Learned", "rotate-ccw", false, E.forgetReach } })
	SubLabel(o, 8, "Gets hurt up there: it stays higher from then on. When nothing you have hits from above, like a sword, it fights on foot and only recovers in the air, so you will take hits then.")

	local s = Card(cols[1], "On Foot", 3)
	Pick(s, 1, true, "Fight", GF.STYLES, "style", 170)
	Flag(s, 2, false, "Back Away From Enemies", "When keeping distance: step back when something gets close", "keepFar")
	SubLabel(s, 3, "Auto keeps its distance with a spell weapon and goes up close with a physical one.")

	local a = Card(cols[1], "Attacks", 2)
	Flag(a, 1, true, "Use Q", "Cast your Q ability when it's ready and in reach", "useQ")
	Flag(a, 2, false, "Use E", "Cast your E ability when it's ready and in reach", "useE")
	Flag(a, 3, false, "Swing Weapon", "Attack with your weapon when something is close", "swing")

	local h = Card(cols[2], "Health", 1)
	Num(h, 1, true, { "Heal Below (% health)", 0, 95, GS.healAt, "%", 0 }, "healAt")
	Num(h, 2, false, { "On Foot: Back Off Below (% health)", 0, 80, GS.backOff, "%", 0 }, "backOff")
	SubLabel(h, 3, "Healing uses a heal or shield in your Q or E slot. Buffs are always cast before your damage.")

	local r = Card(cols[2], "Your Abilities", 2)
	StatusRow(r, 1, true, "First", 1, GF.reachLine(1))
	StatusRow(r, 2, false, "Second", 1, GF.reachLine(2))
	SubLabel(r, 3, "How far each one hits is learned from your own casts while you play alone, and remembered.")

	local m = Card(cols[2], "Enemy Markers", 3)
	Flag(m, 1, true, "Show Enemies", "Through walls, with their health", "markers")
	Flag(m, 2, false, "Names", "Name, health and distance", "markNames")
	Flag(m, 3, false, "Glow", "An outline around them, red for the boss", "markGlow")
	Num(m, 4, false, { "Range (studs)", 50, 1000, GS.markRange, "", 0 }, "markRange")
end

-- Gear: wearing, selling, upgrading, skill points
local function buildGear(cols)
	local g = Card(cols[1], "What You Wear", 1)
	StatusRow(g, 1, true, "Weapon", 2, GF.wornLine(1))
	StatusRow(g, 2, false, "Chest", 2, GF.wornLine(2))
	StatusRow(g, 3, false, "Helmet", 2, GF.wornLine(3))
	StatusRow(g, 4, false, "Inventory", 2, GF.bagLine)
	Flag(g, 5, false, "Auto Equip Best", "Every time you're in the lobby, and goes there when something better dropped", "autoEquip")
	ButtonRow(g, 6, { { "Equip Best", "check", true, E.equipBest } })
	StatusRow(g, 7, false, "Last", 0.5, function() return GF.gearText end)

	local k = Card(cols[1], "Skill Points", 2)
	StatusRow(k, 1, true, "To Spend", 1, function() return tostring(E.value("skillPoints", 0)) end)
	Pick(k, 2, false, "Put Them Into", GF.SKILLS, "skillStat", 170)
	Flag(k, 3, false, "Auto Spend", "As soon as you get one", "autoSkill")
	ButtonRow(k, 4, { { "Spend Now", "check", false, E.spendPoints } })
	StatusRow(k, 5, false, "Last", 0.5, function() return GF.skillText end)
	SubLabel(k, 6, "Auto follows what you've already put your points into. Taking points back costs you in the game.")

	local s = Card(cols[2], "Selling", 1)
	Flag(s, 1, true, "Auto Sell", "Every time you're in the lobby", "autoSell")
	Pick(s, 2, false, "Sell Up To", GF.RARITIES, "sellUpTo", 150)
	Flag(s, 3, false, "Abilities Too", "Also sell abilities that aren't in a slot", "sellAbilities")
	StatusRow(s, 4, false, "Would Sell", 0.5, function() return GF.junkText end)
	ButtonRow(s, 5, { { "Look First", "scan", false, GF.lookJunk }, { "Sell Now", "tag", true, E.sellJunk, true } })
	StatusRow(s, 6, false, "Last", 0.5, function() return GF.sellText end)
	SubLabel(s, 7, "Never sells what you're wearing, anything stronger for the way you play, or anything rarer than you picked. Sold items are gone for good.")

	local u = Card(cols[2], "Upgrading", 2)
	Flag(u, 1, true, "Auto Upgrade", "Upgrade what you wear, every time you're in the lobby", "autoUpgrade")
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
	SubLabel(c, 4, "Missed days cost candy, so Kenan never opens those.")

	local p = Card(cols[2], "What It Can Drop", 1)
	TextBlock(p, 1, 2, function() return GF.dropsText end)
	SubLabel(p, 2, "The game's own chances for the dungeon you'd play next, rarest first.")
end

-- View: light, field of view, zoom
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

-- Misc: keys, session, server and settings
local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "Farm Key", "Turns Clear Dungeons on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local af = Card(cols[1], "Away From Keyboard", 2)
	Flag(af, 1, true, "Anti-AFK", "Stops the 20 minute idle kick", "antiAfk")
	Flag(af, 2, false, "Auto Rejoin", "Goes back to the lobby when you're disconnected", "autoRejoin")
	Flag(af, 3, false, "Reload Kenan", GF.canReload and "Loads Kenan again in every dungeon and lobby" or "Your executor can't run scripts after a teleport", "reload")
	SubLabel(af, 4, "Every dungeon is a new server: without Reload Kenan the farm ends after one.")

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Kenan stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)
	ButtonRow(se, 5, { { "Rejoin Lobby", "rotate-ccw", false, GF.rejoin, true } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Saved settings load automatically every time Kenan starts.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "activity", name = "Farm", desc = "Open, clear and replay dungeons, and see what it earns you.", build = buildFarm },
	{ id = "fight", icon = "shield", name = "Fight", desc = "How it fights: from the air or on foot, abilities, healing, dodging, enemy markers.", build = buildFight },
	{ id = "gear", icon = "sliders-horizontal", name = "Gear", desc = "Best gear, skill points, selling and upgrading.", build = buildGear },
	{ id = "rewards", icon = "check", name = "Rewards", desc = "Daily reward, Christmas calendar and drop chances.", build = buildRewards },
	{ id = "view", icon = "monitor", name = "View", desc = "Light, field of view and zoom.", build = buildView },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, idle kick, HUD, frame rate and saved settings.", build = buildMisc },
}


local function buildPanel(t)
	panelMaid:clean()
	table.clear(TOGGLES)
	local content = panelMaid:add(new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = panel }))

	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Parent = content })
	text({ Text = t.name, TextSize = 29, FontFace = F(Enum.FontWeight.Medium), Size = UDim2.new(1, 0, 0, 32), Parent = head })
	text({ Text = t.desc, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 18), Parent = head })

	local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 52 + 17), Size = UDim2.new(1, 0, 1, -(52 + 17)), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = Color3.fromRGB(38, 38, 38),
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = content })
	local cols = {}
	for c = 1, 2 do
		local col = new("Frame", { Position = UDim2.new((c - 1) * 0.5, (c - 1) * 10, 0, 10), Size = UDim2.new(0.5, -10, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll })
		new("UIListLayout", { Padding = UDim.new(0, 17), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col })
		new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6), Parent = col })
		cols[c] = col
		tween(col, 0.5, { Position = UDim2.new((c - 1) * 0.5, (c - 1) * 10, 0, 0) }, nil, nil, 0.06 * (c - 1))
	end
	local me = coroutine.running()
	building.threads[me] = { at = os.clock(), content = content }
	local ok, err = pcall(t.build, cols)
	building.threads[me] = nil
	if not ok and err ~= "left the tab" then elog("tab " .. tostring(t.id) .. " failed to build: " .. tostring(err)) end
end

------------------------------------------------------------------------------------------------ tab switching
local current = "home"
local function setMode(mode)
	local home = mode == "home"
	mini.Visible = not home
	tabsLayout.VerticalAlignment = home and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top
	foot.Visible = home
	tabsEdge.Position = home and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -1, 0, 0)
	for _, tb in pairs(tabButtons) do layoutTab(tb, mode) end
end
local setFoot = text({ Text = "v2.0", TextSize = 11, TextColor3 = C.g1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 31, 1, -22),
	Size = UDim2.fromOffset(100, 14), Visible = false, Parent = tabs })

local function go(id)
	if id == current then return end
	local prev = current; current = id
	for tid, tb in pairs(tabButtons) do paintTab(tb, tid == id, false) end
	local t
	for _, x in ipairs(TABS) do if x.id == id then t = x end end
	crumb.Text = t.name
	if openMenu then openMenu.close() end
	if id == "home" then
		fade(panelVeil, 0, 0.25)
		task.delay(0.26, function() if current == "home" then panel.Visible = false; panelMaid:clean(); table.clear(TOGGLES) end end)
		sideFade(1, 0.3)
		tween(tabs, 0.55, { Position = UDim2.new(1, -HOME_TABS_W, 0, 0), Size = UDim2.new(0, HOME_TABS_W, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		fade(tabsVeil, 0.15, 0.27)
		task.delay(0.27, function()
			if current ~= "home" then return end
			setMode("home"); setFoot.Visible = false
			fade(tabsVeil, 1, 0.28)
		end)
		hero.Visible = true
		heroVeil.BackgroundTransparency = 0; fade(heroVeil, 1, 0.45, 0.2)
	elseif prev == "home" then
		fade(heroVeil, 0, 0.25)
		task.delay(0.26, function() if current ~= "home" then hero.Visible = false end end)
		tween(tabs, 0.55, { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, SET_TABS_W, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		fade(tabsVeil, 0.15, 0.27)
		task.delay(0.27, function()
			if current == "home" then return end
			setMode("settings"); setFoot.Visible = true
			fade(tabsVeil, 1, 0.28)
		end)
		sideFade(0, 0.3, 0.25)
		task.delay(0.3, function()
			if current ~= id then return end
			panelVeil.BackgroundTransparency = 0; panelVeil.Visible = true
			buildPanel(t); panel.Visible = true
			fade(panelVeil, 1, 0.35)
		end)
	else
		fade(panelVeil, 0, 0.12)
		task.delay(0.13, function()
			if current ~= id then return end
			buildPanel(t)
			fade(panelVeil, 1, 0.3)
		end)
	end
end

for i, t in ipairs(TABS) do
	if tabButtons[t.id] then elog("tab listed twice: " .. t.id) continue end
	local btn = new("TextButton", { Size = UDim2.new(1, 0, 0, tabHeight(#TABS)), LayoutOrder = i, BackgroundColor3 = C.hover, BackgroundTransparency = 1, Parent = tabsList })
	corner(btn, 10)
	local st = stroke(btn, C.line2, 1, 1)
	local ic = icon(t.icon, 18, C.g3, { Parent = btn })
	local lb = text({ Text = t.name, TextColor3 = C.g3, Size = UDim2.new(1, -58, 1, 0), Parent = btn })
	local tb = { btn = btn, stroke = st, icon = ic, label = lb }
	tabButtons[t.id] = tb
	layoutTab(tb, "home")
	btn.MouseEnter:Connect(function() if current ~= t.id then paintTab(tb, false, true) end end)
	btn.MouseLeave:Connect(function() if current ~= t.id then paintTab(tb, false, false) end end)
	btn.MouseButton1Click:Connect(function() go(t.id) end)
end
paintTab(tabButtons.home, true, false)

-- Search: type part of a setting's name in the title bar and pick it; its tab opens and its card lights up. The list is made
-- the first time the box is clicked, by building each tab once out of sight (nothing in them runs, and nothing is kept).
do
	local index
	local function makeIndex()
		local list = {}
		local savedToggles = table.clone(TOGGLES)
		for _, t in ipairs(TABS) do
			if t.build then
				local own, tmp = panelMaid, Maid()
				panelMaid = tmp
				local cols = { new("Frame", { BackgroundTransparency = 1 }), new("Frame", { BackgroundTransparency = 1 }) }
				building.index, building.tab = list, t
				pcall(t.build, cols)
				building.index, building.tab = nil, nil
				panelMaid = own
				tmp:clean()
				for _, c in ipairs(cols) do c:Destroy() end
				table.clear(TOGGLES)
				for k, v in pairs(savedToggles) do TOGGLES[k] = v end
				task.wait()
			end
		end
		return list
	end
	local field = new("TextBox", { Position = UDim2.new(0, 168, 0.5, -14), Size = UDim2.fromOffset(230, 28), BackgroundColor3 = C.field,
		Text = "", PlaceholderText = "Search settings", ClearTextOnFocus = false, TextColor3 = C.ink, PlaceholderColor3 = C.g1, TextSize = 12,
		FontFace = F(Enum.FontWeight.Medium), Parent = bar })
	corner(field, 8)
	local fst = stroke(field, C.line2)
	new("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11), Parent = field })
	local pop = new("Frame", { Position = UDim2.fromOffset(168, BAR - 4), Size = UDim2.fromOffset(420, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.card, Visible = false, ZIndex = 70, Parent = overlay }, {
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }) })
	corner(pop, 10); stroke(pop, C.line2)
	local rows, found = {}, {}
	local function light(card)
		local st = card:FindFirstChildOfClass("UIStroke")
		if not st then return end
		st.Color = C.g3
		tween(st, 1.4, { Color = C.line }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.5)
	end
	local function choose(e)
		pop.Visible = false
		field.Text = ""
		field:ReleaseFocus()
		go(e.tab.id)
		task.spawn(function()
			for _ = 1, 30 do
				task.wait(0.1)
				for _, d in ipairs(panel:GetDescendants()) do
					if d:IsA("TextLabel") and d.Text == e.card and d.TextSize == 11 and d.LayoutOrder == 0 and d.Parent and d.Parent:IsA("Frame") then
						local card = d.Parent
						local scroll = card:FindFirstAncestorOfClass("ScrollingFrame")
						if scroll then
							local y = (card.AbsolutePosition.Y - scroll.AbsolutePosition.Y) / math.max(uiScale.Scale, 0.01) + scroll.CanvasPosition.Y - 8
							tween(scroll, 0.45, { CanvasPosition = Vector2.new(0, math.max(y, 0)) })
						end
						light(card)
						return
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
			local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.sel, BackgroundTransparency = i == 1 and 0 or 1, LayoutOrder = i,
				ZIndex = 71, Parent = pop })
			corner(b, 7)
			text({ Text = e.label, FontFace = F(Enum.FontWeight.Medium), TextSize = 13, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 18),
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			text({ Text = e.tab.name .. "  \u{203A}  " .. e.card, TextSize = 11, TextColor3 = C.g2, Position = UDim2.fromOffset(10, 21), Size = UDim2.new(1, -20, 0, 14),
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72, Parent = b })
			b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundTransparency = 0 }) end)
			b.MouseLeave:Connect(function() if i ~= 1 then tween(b, 0.12, { BackgroundTransparency = 1 }) end end)
			b.MouseButton1Click:Connect(function() choose(e) end)
			rows[#rows + 1] = b
		end
		if #found == 0 then
			rows[1] = text({ Text = "Nothing by that name", TextSize = 12, TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, 34),
				TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 72, Parent = pop })
		end
		pop.Visible = true
	end
	field.Focused:Connect(function()
		tween(fst, 0.2, { Color = C.g2 })
		if not index then
			index = {}
			field.PlaceholderText = "Getting ready..."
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
		tween(fst, 0.2, { Color = C.line2 })
		if enter and found[1] then choose(found[1].e) return end
		task.delay(0.2, function() if not field:IsFocused() then pop.Visible = false end end)
	end)
end

-- the title bar's status and the home page's figures: here, once everything they read from exists
do
	local function statusNow()
		local doing = GF.doingLine and GF.doingLine() or "-"
		local money = GF.moneyLine and GF.moneyLine() or "-"
		return doing, money
	end
	onClock(1, function()
		local doing, money = statusNow()
		if utf8.len(doing) and utf8.len(doing) > 70 then doing = string.sub(doing, 1, utf8.offset(doing, 68) - 1) .. "..." end
		local t = doing .. "    " .. money
		if barStatus.Text ~= t then
			barStatus.Text = t
			local active = doing ~= "off" and doing ~= "in the lobby"
			tween(barDot, 0.4, { BackgroundColor3 = active and C.light or C.g1 })
		end
	end, root)
end
do
	local strip = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.fromOffset(HERO_W - 120, 58),
		BackgroundTransparency = 1, ZIndex = 3, Parent = hero }, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }) })
	local function stat(label, read)
		local f = new("Frame", { Size = UDim2.fromOffset(228, 58), BackgroundColor3 = C.card, BackgroundTransparency = 0.25, ZIndex = 3, Parent = strip })
		corner(f, 10); stroke(f, C.line)
		text({ Text = label, TextSize = 11, FontFace = F(Enum.FontWeight.Medium), TextColor3 = C.g2, Position = UDim2.fromOffset(14, 9),
			Size = UDim2.new(1, -28, 0, 14), ZIndex = 4, Parent = f })
		local v = text({ Text = "-", TextSize = 14, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(14, 27), Size = UDim2.new(1, -28, 0, 20),
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = f })
		onClock(1, function() if hero.Visible then local t = tostring(read() or "-") if v.Text ~= t then v.Text = t end end end, root)
	end
	stat("GOLD", function() return GF.moneyLine and GF.moneyLine() end)
	stat("LEVEL", function() return GF.lifeLine and GF.lifeLine() end)
	stat("DOING", function() return GF.doingLine and GF.doingLine() end)
end

------------------------------------------------------------------------------------------------ animation loop
local t0 = os.clock()
root:add(RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - t0
	for img in pairs(spinners) do
		if img.Parent then img.Rotation = (t * 514) % 360 else spinners[img] = nil end
	end
	if not (hero.Visible and holder.Visible) then return end

	-- embers rise from the bottom, swaying, and fade in and out
	local k60 = math.min(dt * 60, 3)
	if math.random() < 0.3 * k60 and #pool > 0 then
		local f = table.remove(pool)
		f.Visible = true
		live[#live + 1] = { f = f, x = HERO_W * (0.15 + math.random() * 0.7), y = HERO_H + 10, vy = 16 + math.random() * 28,
			ph = math.random() * 6.283, amp = 6 + math.random() * 16, r = 1 + math.random() * 2.2, b = 0.25 + math.random() * 0.6,
			life = 0, max = 7 + math.random() * 7 }
	end
	for i = #live, 1, -1 do
		local p = live[i]
		p.life += dt; p.y -= p.vy * dt
		if p.life >= p.max or p.y < -10 then
			p.f.Visible = false; pool[#pool + 1] = p.f; table.remove(live, i)
		else
			local a = math.min(1, p.life / 0.8) * math.min(1, (p.max - p.life) / 1.5) * p.b
			p.f.Position = UDim2.fromOffset(p.x + math.sin(t * 0.8 + p.ph) * p.amp, p.y)
			p.f.Size = UDim2.fromOffset(p.r, p.r)
			p.f.BackgroundTransparency = 1 - a * 0.8
		end
	end
	heroGlow.ImageTransparency = 0.9 - 0.025 * math.sin(t * 1.2)
end))

end -- main

main()
