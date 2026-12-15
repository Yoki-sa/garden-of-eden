-- Garden of Eden / Cain (Cold War shooter, PlaceId 13687899540)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Cain's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/cain/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/cain/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/cain") then makefolder(CACHE .. "/cain") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Cain started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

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
-- the game's name for the home screen (from Roblox; a plain fallback if that fails)
local GAME_TITLE = "NATO VS PACT"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = string.upper(info.Name) end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Cain] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Cain makes is placed where the game's own scripts can look.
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
if type(GENV.__cain_unload) == "function" then pcall(GENV.__cain_unload) end
do
	local function unload() root:clean() end
	GENV.__cain_unload = unload
	root:add(function() if GENV.__cain_unload == unload then GENV.__cain_unload = nil end end)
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
text({ Text = "Cain.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
	Size = UDim2.new(0, 60, 1, 0), Parent = bar })
local crumb = text({ Text = "Home", TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(78, 0), Size = UDim2.new(0, 200, 1, 0), Parent = bar })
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
local title = text({ Text = "Cain.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2 - 18), Size = UDim2.fromOffset(0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = hero })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.3, C.ink),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 138, 138)) }), Parent = title })
text({ Text = GAME_TITLE, TextSize = 12, FontFace = F(Enum.FontWeight.SemiBold), TextColor3 = C.g2, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2 + 62), Size = UDim2.fromOffset(300, 16), TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3, Parent = hero })
text({ Text = "Choose a tab to begin", TextSize = 11, TextColor3 = C.g1, Position = UDim2.new(0, 22, 1, -30), Size = UDim2.fromOffset(300, 14), Parent = hero })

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
local mini = text({ Text = "Cain.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
	Parent = tabsList })
new("UIPadding", { PaddingLeft = UDim.new(0, 4), Parent = mini })
local foot = text({ Text = "v1.0", TextSize = 11, TextColor3 = C.g1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 99,
	TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = tabsList })
new("UIPadding", { PaddingRight = UDim.new(0, 14), Parent = foot })

local tabButtons = {}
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

local function Slider(parent, def, value, onChange, maid)
	local self = {}
	local mn, mx, suffix = def[2], def[3], def[5]
	local mult, fmt = 10 ^ (def[6] or 0), "%." .. (def[6] or 0) .. "f"     -- def[6]: decimal places
	local T = 19
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Parent = parent })
	text({ Text = def[1], FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, -80, 0, 16), Parent = row })
	local out = text({ Text = string.format(fmt, value) .. suffix, TextSize = 13, TextColor3 = C.g3, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 10), Size = UDim2.fromOffset(80, 16), TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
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

	local pn = new("NumberValue", { Value = (value - mn) / (mx - mn) })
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
		local target = (v - mn) / (mx - mn)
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
-- Cain: features for this Cold War shooter (NATO vs PACT), built from a dump of it (tools/dumper.lua).
-- What the game does that matters here:
--  * Teams are ordinary Roblox teams (NATO, PACT, Zombies, Neutral) and characters are ordinary Humanoid
--    rigs, so friend or foe is simply player.Team. CharacterValues holds ClassType, Unconscious, Suppression;
--    every limb has its own Health value.
--  * Bullets (Shared.Ballistics.Trajectory): forward distance = v/k * (1 - e^(-k t)), drop = g t^2 / 2 with
--    g = the BaseGravity attribute (or Workspace.Gravity). Speed v and drag k are in each gun's config
--    (Shared.WeaponConfigManager). The barrel is tilted up by the sight's zero (ZeroController.zeroAngle).
--  * Vehicles are models in workspace.Vehicles with VehicleNetId, VehicleName, VehicleType, Team, Parked and
--    Wrecked attributes. Ammo boxes are tagged AmmoBox, sectors CaptureTrigger.
--  * Weather is drawn on your side from the Weather attribute of workspace.Match (Shared.WeatherPresets).
-- Everything here is on your side only: nothing is sent to the server and no game function is hooked.
local ContextActionService = ref(game:GetService("ContextActionService"))
local CollectionService = ref(game:GetService("CollectionService"))
local SoundService = ref(game:GetService("SoundService"))
local Lighting = ref(game:GetService("Lighting"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.L,   -- the game uses most other letters
	MenuAction = "cain_menu_" .. randomName(), ActionName = "cain_esp_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state
local STUDS = 3.57                                       -- studs per metre (the game's ZeroSolver)

-- the game's own modules, already loaded by the game itself; a feature that needs one that's missing stays idle
local function gameModule(fn)
	local ok, m = pcall(function() return require(fn()) end)
	return ok and type(m) == "table" and m or nil
end
local Weapons = gameModule(function() return ReplicatedStorage.Shared.WeaponConfigManager end)
local Zero = gameModule(function() return ReplicatedStorage.Client.Tools.Weapon.controllers.ZeroController end)
local Weather = gameModule(function() return ReplicatedStorage.Shared.WeatherPresets end)

-- keys (ContextActionService) ------------------------------------------------------------------------------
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
	GS.esp = not GS.esp
	if TOGGLES.esp then TOGGLES.esp.set(GS.esp) end
	return Enum.ContextActionResult.Sink
end
bindActionKey(CFG.MenuAction, CFG.MenuKey, handleMenuToggle)
bindActionKey(CFG.ActionName, CFG.ToggleKey, handleEspToggle)
E.setMenuKey = function(k) CFG.MenuKey = k; bindActionKey(CFG.MenuAction, k, handleMenuToggle) end
E.setToggleKey = function(k) CFG.ToggleKey = k; bindActionKey(CFG.ActionName, k, handleEspToggle) end
root:add(function()
	ContextActionService:UnbindAction(CFG.MenuAction)
	ContextActionService:UnbindAction(CFG.ActionName)
end)

------------------------------------------------------------------------------------------------ players: who, side, state
-- side: "enemy" / "ally", or nil for yourself, Neutral, or while you have no team yet
E.side = function(plr)
	local mine, theirs = LocalPlayer.Team, plr.Team
	if plr == LocalPlayer or not mine or not theirs or mine.Name == "Neutral" or theirs.Name == "Neutral" then return nil end
	return mine == theirs and "ally" or "enemy"
end
-- a living character in the world: character, humanoid, root part
E.body = function(plr)
	local ch = plr.Character
	local hum = ch and ch.Parent and ch:FindFirstChildOfClass("Humanoid")
	local rp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (hum and rp) or hum.Health <= 0 or not ch:IsDescendantOf(Workspace) then return nil end
	return ch, hum, rp
end
E.value = function(ch, name)
	local cv = ch:FindFirstChild("CharacterValues")
	local v = cv and cv:FindFirstChild(name)
	return v and v.Value
end
E.downed = function(ch) return E.value(ch, "Unconscious") == true end
E.gun = function(ch)
	local t = ch:FindFirstChildOfClass("Tool")
	return t and t.Name or nil, t
end
local LIMBS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

-- can you see a part from the camera? Ignores the game's Ignore folder, your body and your vehicle
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
local sightAt = -10
local function refreshSight()
	if os.clock() - sightAt < 1 then return end
	sightAt = os.clock()
	local list = {}
	local ign = Workspace:FindFirstChild("Ignore")
	if ign then list[#list + 1] = ign end
	local ch = LocalPlayer.Character
	if ch then
		list[#list + 1] = ch
		local id = ch:GetAttribute("SeatVehicleNetId")
		local vs = id and Workspace:FindFirstChild("Vehicles")
		if vs then for _, v in ipairs(vs:GetChildren()) do if v:GetAttribute("VehicleNetId") == id then list[#list + 1] = v end end end
	end
	sight.FilterDescendantsInstances = list
end
E.visible = function(part, model)
	refreshSight()
	local from = Workspace.CurrentCamera.CFrame.Position
	local hit = Workspace:Raycast(from, part.Position - from, sight)
	return hit == nil or hit.Instance:IsDescendantOf(model)
end

------------------------------------------------------------------------------------------------ ESP: players, vehicles, objects
GF.COLOURS = {
	{ "Red", Color3.fromRGB(255, 70, 70) }, { "Orange", Color3.fromRGB(255, 150, 40) }, { "Yellow", Color3.fromRGB(255, 225, 60) },
	{ "Green", Color3.fromRGB(70, 255, 120) }, { "Cyan", Color3.fromRGB(60, 230, 255) }, { "Blue", Color3.fromRGB(80, 150, 255) },
	{ "Magenta", Color3.fromRGB(255, 70, 230) }, { "White", Color3.new(1, 1, 1) },
}
local function colour(name)
	for _, c in ipairs(GF.COLOURS) do if c[1] == name then return c[2] end end
	return Color3.new(1, 1, 1)
end
do
	GS.esp, GS.espAllies, GS.espWalls, GS.espDowned, GS.espRange = false, false, true, true, 800
	GS.tagName, GS.tagClass, GS.tagGun, GS.tagDist, GS.tagHealth, GS.tagVehicle = true, true, true, true, true, true
	GS.visCheck, GS.colEnemy, GS.colAlly, GS.colVisible = true, "Red", "Blue", "Green"
	GS.vehEsp, GS.vehAllies, GS.vehParked, GS.vehRange = false, false, false, 1500
	GS.ammoEsp, GS.lines, GS.arrows = false, false, false
	-- Roblox draws about 31 Highlights and the game makes a few itself: 22 for players, 6 for vehicles
	local MAX_PLAYERS, MAX_VEHICLES = 22, 6
	local folder = hidden("Folder")
	root:add(folder)

	local function newEntry(height)
		local hl = Instance.new("Highlight")
		hl.OutlineColor, hl.FillTransparency, hl.OutlineTransparency, hl.Enabled = Color3.new(1, 1, 1), 0.6, 0.15, false
		hl.Parent = folder
		local bb = Instance.new("BillboardGui")
		bb.AlwaysOnTop, bb.Size, bb.StudsOffsetWorldSpace, bb.MaxDistance, bb.Enabled = true, UDim2.fromOffset(220, 50), Vector3.new(0, height, 0), 1e5, false
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency, lbl.Font, lbl.TextSize = UDim2.new(1, 0, 1, -7), 1, Enum.Font.GothamMedium, 12
		lbl.TextColor3, lbl.TextStrokeTransparency, lbl.RichText = Color3.new(1, 1, 1), 0.4, true
		lbl.TextYAlignment = Enum.TextYAlignment.Bottom
		lbl.Parent = bb
		local back = Instance.new("Frame")
		back.AnchorPoint, back.Position, back.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(54, 4)
		back.BackgroundColor3, back.BorderSizePixel, back.Visible = Color3.fromRGB(20, 20, 20), 0, false
		back.Parent = bb
		local fill = Instance.new("Frame")
		fill.BorderSizePixel, fill.Size = 0, UDim2.fromScale(1, 1)
		fill.Parent = back
		bb.Parent = folder
		return { hl = hl, bb = bb, lbl = lbl, back = back, fill = fill }
	end
	local function drop(store, key)
		local e = store[key]
		if not e then return end
		store[key] = nil
		e.hl:Destroy(); e.bb:Destroy()
	end
	local function set(o, k, v) if o[k] ~= v then o[k] = v end end
	local function escape(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

	local people, vehicles, boxes = {}, {}, {}             -- player / model -> entry
	E.people = function() return people end
	local shownPlayers, seenVehicles = 0, 0
	GF.espCount = function() return shownPlayers end
	GF.vehicleCount = function() return seenVehicles end

	local function stepPlayers(camPos)
		local list, present = {}, {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local side = E.side(plr)
			local ch, hum, rp = E.body(plr)
			if side and ch then
				local dist = (rp.Position - camPos).Magnitude / STUDS
				local down = E.downed(ch)
				local want = dist <= GS.espRange and (side == "enemy" or GS.espAllies) and (GS.espDowned or not down)
				present[plr] = true
				local e = people[plr]
				if not e then e = newEntry(3.6); people[plr] = e end
				e.side, e.dist, e.down, e.ch, e.hum, e.rp, e.want = side, dist, down, ch, hum, rp, want
				list[#list + 1] = e
				e.plr = plr
			end
		end
		for plr in pairs(people) do if not present[plr] then drop(people, plr) end end
		-- nearest enemies get the highlights first, then teammates
		table.sort(list, function(a, b)
			if a.side ~= b.side then return a.side == "enemy" end
			return a.dist < b.dist
		end)
		local used, n = 0, 0
		for _, e in ipairs(list) do
			local on = GS.esp and e.want
			-- the visible check also feeds snaplines and arrows, so it runs for every enemy in range
			e.vis = false
			if e.side == "enemy" and GS.visCheck and e.want and (GS.esp or GS.lines or GS.arrows) then
				local head = e.ch:FindFirstChild("Head") or e.rp
				e.vis = E.visible(head, e.ch)
			end
			e.col = e.vis and colour(GS.colVisible) or colour(e.side == "enemy" and GS.colEnemy or GS.colAlly)
			local hlOn = on and used < MAX_PLAYERS
			if hlOn then used += 1 end
			if on then n += 1 end
			set(e.hl, "Adornee", e.ch)
			set(e.hl, "FillColor", e.col)
			set(e.hl, "DepthMode", GS.espWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded)
			set(e.hl, "Enabled", hlOn)
			local anyTag = GS.tagName or GS.tagClass or GS.tagGun or GS.tagDist or GS.tagHealth or GS.tagVehicle
			local tagOn = on and anyTag
			set(e.bb, "Adornee", e.rp)
			set(e.bb, "Enabled", tagOn)
			if tagOn then
				local top, second = {}, {}
				if GS.tagName then top[#top + 1] = "<b>" .. escape(e.plr.DisplayName) .. "</b>" end
				if e.down then top[#top + 1] = '<font color="#FFAA28">DOWN</font>' end
				if GS.tagDist then top[#top + 1] = math.floor(e.dist) .. " m" end
				if GS.tagClass then
					local c = E.value(e.ch, "ClassType")
					if c and c ~= "" then second[#second + 1] = escape((c:gsub("(%l)(%u)", "%1 %2"))) end
				end
				if GS.tagGun then
					local g = E.gun(e.ch)
					if g then second[#second + 1] = escape(g) end
				end
				if GS.tagVehicle and e.ch:GetAttribute("InVehicle") == true then
					second[#second + 1] = "in " .. escape(e.ch:GetAttribute("SeatVehicle") or "a vehicle")
				end
				local txt = table.concat(top, "  ")
				if #second > 0 then txt = txt .. '\n<font size="11" color="#D8D8DE">' .. table.concat(second, "  ·  ") .. "</font>" end
				set(e.lbl, "Text", txt)
				set(e.lbl, "TextColor3", e.col)
				set(e.back, "Visible", GS.tagHealth)
				if GS.tagHealth then
					local f = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
					if e.hp ~= f then
						e.hp = f
						e.fill.Size = UDim2.fromScale(f, 1)
						e.fill.BackgroundColor3 = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(90, 220, 110), f)
					end
				end
			end
		end
		shownPlayers = n
	end

	local function stepVehicles(camPos)
		local vs = Workspace:FindFirstChild("Vehicles")
		local mine = LocalPlayer.Team and LocalPlayer.Team.Name
		local present, list = {}, {}
		if vs and (GS.vehEsp or E.radarOn and E.radarOn()) then
			for _, m in ipairs(vs:GetChildren()) do
				local part = m:IsA("Model") and m:GetAttribute("VehicleNetId") and (m:FindFirstChild("RootPart") or m.PrimaryPart)
				if part and part:IsA("BasePart") and not m:GetAttribute("Wrecked") then
					local e = vehicles[m]
					if not e then e = newEntry(9); vehicles[m] = e end
					present[m] = true
					local crew = m:GetAttribute("CrewTeam")
					e.team = (crew ~= nil and crew ~= "" and crew) or m:GetAttribute("Team") or m:GetAttribute("OwnerTeam")
					e.side = e.team == mine and "ally" or "enemy"
					e.part, e.m, e.dist = part, m, (part.Position - camPos).Magnitude / STUDS
					e.parked = m:GetAttribute("Parked") == true
					list[#list + 1] = e
				end
			end
		end
		for m in pairs(vehicles) do if not present[m] then drop(vehicles, m) end end
		table.sort(list, function(a, b)
			if a.side ~= b.side then return a.side == "enemy" end
			return a.dist < b.dist
		end)
		local used, n = 0, 0
		for _, e in ipairs(list) do
			local on = GS.vehEsp and e.dist <= GS.vehRange and (e.side == "enemy" or GS.vehAllies) and (GS.vehParked or not e.parked)
			if on then n += 1 end
			local hlOn = on and used < MAX_VEHICLES
			if hlOn then used += 1 end
			local col = colour(e.side == "enemy" and GS.colEnemy or GS.colAlly)
			set(e.hl, "Adornee", e.m)
			set(e.hl, "FillColor", col)
			set(e.hl, "FillTransparency", 0.8)
			set(e.hl, "DepthMode", GS.espWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded)
			set(e.hl, "Enabled", hlOn)
			set(e.bb, "Adornee", e.part)
			set(e.bb, "Enabled", on)
			if on then
				local speed = e.part.AssemblyLinearVelocity.Magnitude / STUDS * 3.6
				local line2 = { tostring(e.m:GetAttribute("VehicleType") or "Vehicle") }
				line2[#line2 + 1] = e.parked and "parked" or (math.floor(speed) .. " km/h")
				set(e.lbl, "TextColor3", col)
				set(e.lbl, "Text", "<b>" .. escape(e.m:GetAttribute("VehicleName") or e.m.Name) .. "</b>  " .. math.floor(e.dist)
					.. ' m\n<font size="11" color="#D8D8DE">' .. escape(table.concat(line2, "  ·  ")) .. "</font>")
			end
		end
		seenVehicles = n
	end
	E.vehicles = function() return vehicles end

	local function stepBoxes(camPos)
		local present = {}
		if GS.ammoEsp then
			local mine = LocalPlayer.Team and LocalPlayer.Team.Name
			for _, m in ipairs(CollectionService:GetTagged("AmmoBox")) do
				local part = m:IsA("BasePart") and m or (m:IsA("Model") and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)))
				local team = m:GetAttribute("Team")
				if part and m:IsDescendantOf(Workspace) and (team == mine or team == "" or team == nil) then
					present[m] = true
					local e = boxes[m]
					if not e then e = newEntry(2); boxes[m] = e end
					local dist = (part.Position - camPos).Magnitude / STUDS
					set(e.bb, "Adornee", part)
					set(e.bb, "Enabled", dist <= 400)
					set(e.lbl, "TextColor3", Color3.fromRGB(140, 235, 160))
					set(e.lbl, "Text", ("<b>Ammo</b>  %s left  %d m"):format(tostring(m:GetAttribute("AmmoLeft") or "?"), dist))
				end
			end
		end
		for m in pairs(boxes) do if not present[m] then drop(boxes, m) end end
	end

	-- snaplines and off-screen arrows, every frame
	local screen = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 990 })
	root:add(screen)
	local linePool, arrowPool = {}, {}
	local function pooled(pool, i, make)
		if not pool[i] then pool[i] = make(); pool[i].Parent = screen end
		return pool[i]
	end
	local function makeLine()
		local f = Instance.new("Frame")
		f.AnchorPoint, f.BorderSizePixel, f.BackgroundTransparency = Vector2.new(0.5, 0.5), 0, 0.3
		return f
	end
	local function makeArrow()
		local t = Instance.new("TextLabel")
		t.AnchorPoint, t.Size, t.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromOffset(22, 22), 1
		t.Font, t.TextSize, t.Text, t.TextStrokeTransparency = Enum.Font.GothamBold, 20, "▲", 0.4
		return t
	end
	local function drawScreen()
		local nl, na = 0, 0
		local cam = Workspace.CurrentCamera
		if cam and (GS.lines or GS.arrows) then
			local vp = cam.ViewportSize
			local from, centre = Vector2.new(vp.X / 2, vp.Y - 4), vp / 2
			for _, e in pairs(people) do
				if e.side == "enemy" and e.want and not e.down and e.rp.Parent then
					local sp, on = cam:WorldToViewportPoint(e.rp.Position)
					if on and GS.lines then
						nl += 1
						local d = Vector2.new(sp.X, sp.Y) - from
						local f = pooled(linePool, nl, makeLine)
						f.Position = UDim2.fromOffset(from.X + d.X / 2, from.Y + d.Y / 2)
						f.Size = UDim2.fromOffset(d.Magnitude, 1.5)
						f.Rotation = math.deg(math.atan2(d.Y, d.X))
						f.BackgroundColor3, f.Visible = e.col, true
					elseif not on and GS.arrows then
						na += 1
						-- direction in the camera's own space, so enemies behind you point the right way
						local l = cam.CFrame:PointToObjectSpace(e.rp.Position)
						local dir = Vector2.new(l.X, l.Z)
						dir = dir.Magnitude > 0.01 and dir.Unit or Vector2.new(0, 1)
						local r = math.min(vp.X, vp.Y) * 0.32
						local a = pooled(arrowPool, na, makeArrow)
						a.Position = UDim2.fromOffset(centre.X + dir.X * r, centre.Y + dir.Y * r)
						a.Rotation = math.deg(math.atan2(dir.Y, dir.X)) + 90
						a.TextColor3, a.Visible = e.col, true
					end
				end
			end
		end
		for i = nl + 1, #linePool do linePool[i].Visible = false end
		for i = na + 1, #arrowPool do arrowPool[i].Visible = false end
	end

	local acc, failed = 1, false
	local function step()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local p = cam.CFrame.Position
		stepPlayers(p); stepVehicles(p); stepBoxes(p)
	end
	root:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		local ok, err = pcall(step)
		if not ok and not failed then failed = true; elog("ESP error: " .. tostring(err)); notify("ESP", tostring(err)) end
	end))
	root:add(RunService.RenderStepped:Connect(function() pcall(drawScreen) end))
end

------------------------------------------------------------------------------------------------ radar and proximity
do
	GS.radar, GS.radarSize, GS.radarRange, GS.radarAllies, GS.radarVehicles = false, 190, 150, true, true
	GS.near, GS.nearRange = false, 30
	E.radarOn = function() return GS.radar and GS.radarVehicles end
	local screen = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 991 })
	root:add(screen)
	local disc = Instance.new("Frame")
	disc.AnchorPoint, disc.Position = Vector2.new(0, 0.5), UDim2.new(0, 22, 0.42, 0)
	disc.BackgroundColor3, disc.BackgroundTransparency, disc.Visible = Color3.fromRGB(8, 8, 10), 0.35, false
	disc.Parent = screen
	corner(disc, 99)
	stroke(disc, C.line2)
	for _, sz in ipairs({ UDim2.new(1, 0, 0, 1), UDim2.new(0, 1, 1, 0) }) do
		local ln = Instance.new("Frame")
		ln.AnchorPoint, ln.Position, ln.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), sz
		ln.BackgroundColor3, ln.BackgroundTransparency, ln.BorderSizePixel = Color3.new(1, 1, 1), 0.88, 0
		ln.Parent = disc
	end
	local warn = Instance.new("TextLabel")
	warn.AnchorPoint, warn.Position, warn.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.14, 0), UDim2.fromOffset(420, 24)
	warn.BackgroundTransparency, warn.Font, warn.TextSize, warn.TextStrokeTransparency = 1, Enum.Font.GothamBold, 16, 0.3
	warn.TextColor3, warn.Visible = Color3.fromRGB(255, 90, 70), false
	warn.Parent = screen
	local dots = {}
	local function dot(i)
		if not dots[i] then
			local f = Instance.new("Frame")
			f.AnchorPoint, f.BorderSizePixel = Vector2.new(0.5, 0.5), 0
			local c = Instance.new("UICorner"); c.Parent = f
			f.Parent = disc
			dots[i] = { f = f, c = c }
		end
		return dots[i]
	end
	local function draw()
		local n = 0
		local cam = Workspace.CurrentCamera
		local _, _, me = E.body(LocalPlayer)
		disc.Visible = GS.radar and me ~= nil
		if disc.Visible then
			disc.Size = UDim2.fromOffset(GS.radarSize, GS.radarSize)
			local look = cam.CFrame.LookVector
			local yaw = math.atan2(-look.X, -look.Z)
			local half = GS.radarSize / 2
			local function plot(pos, col, size, square)
				local d = (pos - me.Position) / STUDS
				-- turned with the camera, so up on the radar is where you're looking
				local x = d.X * math.cos(yaw) - d.Z * math.sin(yaw)
				local y = d.X * math.sin(yaw) + d.Z * math.cos(yaw)
				local r = math.sqrt(x * x + y * y)
				if r > GS.radarRange then return end
				n += 1
				local o = dot(n)
				o.f.Position = UDim2.fromOffset(half + x / GS.radarRange * (half - 5), half + y / GS.radarRange * (half - 5))
				o.f.Size = UDim2.fromOffset(size, size)
				o.f.BackgroundColor3, o.f.Visible = col, true
				o.c.CornerRadius = square and UDim.new(0, 1) or UDim.new(1, 0)
			end
			if GS.radarVehicles then
				for _, e in pairs(E.vehicles()) do
					if not e.parked and e.part.Parent then plot(e.part.Position, colour(e.side == "enemy" and GS.colEnemy or GS.colAlly), 9, true) end
				end
			end
			for _, e in pairs(E.people()) do
				if e.rp.Parent and not e.down and (e.side == "enemy" or GS.radarAllies) then
					plot(e.rp.Position, colour(e.side == "enemy" and GS.colEnemy or GS.colAlly), 6, false)
				end
			end
			plot(me.Position, Color3.new(1, 1, 1), 6, false)
		end
		for i = n + 1, #dots do dots[i].f.Visible = false end
		-- nearest enemy warning
		local best
		if me and GS.near then
			for _, e in pairs(E.people()) do
				if e.side == "enemy" and not e.down and e.rp.Parent then
					local d = (e.rp.Position - me.Position).Magnitude / STUDS
					if d <= GS.nearRange and (not best or d < best) then best = d end
				end
			end
		end
		warn.Visible = best ~= nil
		if best then warn.Text = ("ENEMY CLOSE  ·  %d m"):format(best) end
	end
	root:add(RunService.RenderStepped:Connect(function() pcall(draw) end))
	GF.nearest = function()
		local best, who
		for _, e in pairs(E.people()) do
			if e.side == "enemy" and not e.down and (not best or e.dist < best) then best, who = e.dist, e.plr end
		end
		return best and (math.floor(best) .. " m  ·  " .. who.DisplayName) or "none nearby"
	end
end

------------------------------------------------------------------------------------------------ guns: config, recoil, ballistics
do
	-- the config of the gun in your hands (first barrel, first bullet type)
	E.myGun = function()
		local ch = E.body(LocalPlayer)
		if not (ch and Weapons) then return nil end
		local _, tool = E.gun(ch)
		if not tool then return nil end
		local ok, cfg = pcall(function() return Weapons:GetMuzzleConfig(tool.Name, 1) end)
		local b = ok and type(cfg) == "table" and cfg.BulletSettings and cfg.BulletSettings[1]
		if not b or type(b.MuzzleVelocity) ~= "number" or b.MuzzleVelocity <= 0 then return nil end
		return { name = tool.Name, cfg = cfg, v = b.MuzzleVelocity, k = b.Drag or 0, damage = b.Damage, rpm = cfg.Firerate, mag = cfg.Ammo }
	end
	-- time for a bullet to fly a distance (Trajectory.GetTimeForDistance); nil when it can't get there
	local function flight(gun, dist)
		if gun.k > 1e-6 then
			local x = dist * gun.k / gun.v
			if x >= 1 then return nil end
			return -math.log(1 - x) / gun.k
		end
		return dist / gun.v
	end
	-- the direction to fire so the bullet meets a moving target: lead its movement, and aim above it by the
	-- drop. Solved by repeating with the corrected distance until it settles.
	E.solve = function(gun, from, target, velocity)
		local g = Workspace:GetAttribute("BaseGravity")
		g = type(g) == "number" and g or Workspace.Gravity
		local dir = target - from
		local t = 0
		for _ = 1, 6 do
			t = flight(gun, dir.Magnitude)
			if not t then return nil end
			dir = target + velocity * t + Vector3.new(0, 0.5 * g * t * t, 0) - from
		end
		return dir.Unit, t
	end
	-- the barrel sits above your line of sight by the sight's zero, so you aim that much lower
	E.zero = function()
		if not (Zero and Zero.zeroAngle) then return 0 end
		local ok, a = pcall(Zero.zeroAngle)
		return ok and type(a) == "number" and a or 0
	end

	-- recoil: the game reads a gun's Recoil numbers when you draw it. They're scaled in the gun's config for the
	-- guns you carry, and put back exactly when this is off or Cain closes.
	GS.recoilOn, GS.recoil = false, 0.3
	local FIELDS = { "CameraRecoilVertical", "CameraRecoilHorizontal", "GunRecoilVertical", "GunRecoilHorizontal", "RecoilKick" }
	local original = {}                                   -- Recoil table -> its numbers
	local function scaleTool(tool)
		if not tool:IsA("Tool") then return end
		local ok, list = pcall(function() return Weapons:MuzzleConfigsOf(tool.Name) end)
		if not ok or type(list) ~= "table" then return end
		for _, m in pairs(list) do
			local r = type(m) == "table" and m.Recoil
			if type(r) == "table" then
				if not original[r] then
					local o = {}
					for _, f in ipairs(FIELDS) do o[f] = r[f] end
					original[r] = o
				end
				for _, f in ipairs(FIELDS) do
					if type(original[r][f]) == "number" then pcall(function() r[f] = original[r][f] * GS.recoil end) end
				end
			end
		end
	end
	local function restore()
		for r, o in pairs(original) do for f, v in pairs(o) do pcall(function() r[f] = v end) end end
		table.clear(original)
	end
	GF.applyRecoil = function()
		if not Weapons then return end
		if not GS.recoilOn then restore() return end
		for _, where in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack") or false, LocalPlayer.Character or false }) do
			if where then for _, t in ipairs(where:GetChildren()) do scaleTool(t) end end
		end
	end
	GF.gunsReady = function() return Weapons ~= nil end
	local alive = true
	task.spawn(function() while alive do pcall(GF.applyRecoil); task.wait(0.5) end end)
	root:add(function() alive = false; restore() end)
end

------------------------------------------------------------------------------------------------ aim assist, lead marker, triggerbot
do
	GS.aim, GS.aimFov, GS.aimStrength, GS.aimPart, GS.aimVisible, GS.aimCircle = false, 120, 0.3, "Head", true, true
	GS.aimBallistics, GS.leadDot, GS.trigger, GS.triggerDelay, GS.crosshair = true, false, false, 0.05, false
	local screen = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 995 })
	root:add(screen)
	local circle = Instance.new("Frame")
	circle.AnchorPoint, circle.Position, circle.BackgroundTransparency, circle.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1, false
	circle.Parent = screen
	corner(circle, 99)
	stroke(circle, Color3.new(1, 1, 1), 1, 0.55)
	local lead = Instance.new("Frame")
	lead.AnchorPoint, lead.Size, lead.BackgroundColor3, lead.BorderSizePixel, lead.Visible = Vector2.new(0.5, 0.5), UDim2.fromOffset(7, 7), Color3.fromRGB(255, 225, 60), 0, false
	lead.Parent = screen
	corner(lead, 99)
	stroke(lead, Color3.new(0, 0, 0), 1, 0.3)
	local cross = Instance.new("Frame")
	cross.AnchorPoint, cross.Position, cross.Size, cross.BackgroundTransparency, cross.Visible = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(16, 16), 1, false
	cross.Parent = screen
	for _, sz in ipairs({ UDim2.fromOffset(16, 2), UDim2.fromOffset(2, 16) }) do
		local l = Instance.new("Frame")
		l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), sz
		l.BackgroundColor3, l.BorderSizePixel = Color3.new(1, 1, 1), 0
		l.Parent = cross
		stroke(l, Color3.new(0, 0, 0), 1, 0.5)
	end

	local function targetPart(ch) return ch:FindFirstChild(GS.aimPart) or ch:FindFirstChild("Head") or ch:FindFirstChild("Torso") end
	-- where you have to look to hit a part: straight at it, or with lead, drop and zero taken into account
	local function lookFor(cam, gun, part, rp)
		local from = cam.CFrame.Position
		if not (GS.aimBallistics and gun) then return (part.Position - from).Unit end
		local dir = E.solve(gun, from, part.Position, rp.AssemblyLinearVelocity)
		if not dir then return nil end
		local yaw, pitch = math.atan2(-dir.X, -dir.Z), math.asin(math.clamp(dir.Y, -1, 1)) - E.zero()
		return (CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector
	end
	local function findTarget(cam, gun)
		local centre = cam.ViewportSize / 2
		local best, bestLook, bestD = nil, nil, GS.aimFov
		for _, e in pairs(E.people()) do
			if e.side == "enemy" and not e.down and e.ch.Parent and not CollectionService:HasTag(e.ch, "Disguised") then
				local part = targetPart(e.ch)
				local look = part and lookFor(cam, gun, part, e.rp)
				if look then
					local sp, on = cam:WorldToViewportPoint(cam.CFrame.Position + look * 500)
					local d = on and (Vector2.new(sp.X, sp.Y) - centre).Magnitude
					if d and d < bestD and (not GS.aimVisible or E.visible(part, e.ch)) then best, bestLook, bestD = e, look, d end
				end
			end
		end
		return best, bestLook
	end

	-- Mouse to camera: the game uses Roblox's camera, which turns 0.5 degrees per pixel times your mouse
	-- sensitivity (0.77 of that up and down). The sensitivity factor is checked against how far the camera really turned, so
	-- it stays right if the game or your settings scale it. A turn that was sent but not applied yet is
	-- remembered, so a frame of delay never makes it double up.
	local HALF_DEG = math.rad(0.5)
	local UserGameSettings
	pcall(function() UserGameSettings = UserSettings():GetService("UserGameSettings") end)
	local scale, sentSum, turnSum = 1, 0, 0
	local pendR, pendU, lastYaw, lastPitch = 0, 0, nil, nil
	local function perPixel()
		local s = 1
		pcall(function() s = UserGameSettings.MouseSensitivity end)
		local d = UIS.MouseDeltaSensitivity
		return HALF_DEG * s * (d > 0 and d or 1) * scale
	end
	local function eat(p, turned) return 0.8 * (p > 0 and math.max(p - turned, 0) or math.min(p - turned, 0)) end
	local lastShot = 0
	local function step()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		circle.Visible = GS.aim and GS.aimCircle
		if circle.Visible then circle.Size = UDim2.fromOffset(GS.aimFov * 2, GS.aimFov * 2) end
		cross.Visible = GS.crosshair
		local l = cam.CFrame.LookVector
		local yaw, pitch = math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
		local turnedR = 0
		if lastYaw then
			turnedR = -((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi)
			pendR, pendU = eat(pendR, turnedR), eat(pendU, pitch - lastPitch)
		end
		lastYaw, lastPitch = yaw, pitch
		lead.Visible = false
		local gun = E.myGun()
		if (GS.aim or GS.leadDot) and gun and not shown then
			local target, look = findTarget(cam, gun)
			if target and GS.leadDot then
				local sp, on = cam:WorldToViewportPoint(cam.CFrame.Position + look * 500)
				lead.Visible = on
				lead.Position = UDim2.fromOffset(sp.X, sp.Y)
			end
			if target and GS.aim and mousemoverel and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
				turnSum += turnedR
				local wantYaw, wantPitch = math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
				local errR = -((wantYaw - yaw + math.pi) % (2 * math.pi) - math.pi) - pendR
				local errU = wantPitch - pitch - pendU
				local kx = perPixel()
				local ky = kx * 0.77
				local dx, dy = errR * GS.aimStrength / kx, -errU * GS.aimStrength / ky
				if math.abs(dx) < 0.5 then dx = errR / kx end          -- finish in whole pixels
				if math.abs(dy) < 0.5 then dy = -errU / ky end
				dx, dy = math.clamp(math.round(dx), -300, 300), math.clamp(math.round(dy), -300, 300)
				if dx ~= 0 or dy ~= 0 then
					mousemoverel(dx, dy)
					pendR += dx * kx
					pendU -= dy * ky
					sentSum += dx * kx
				end
				if math.abs(sentSum) > 0.12 then
					local ratio = turnSum / sentSum
					if ratio > 0.2 and ratio < 5 then scale = math.clamp(scale * (1 + (ratio - 1) * 0.3), 0.1, 10) end
					sentSum, turnSum = 0, 0
				end
			else
				sentSum, turnSum, pendR, pendU = 0, 0, 0, 0
			end
		end
		if GS.trigger and gun and mouse1click and not shown and os.clock() - lastShot > 0.12 then
			refreshSight()
			local hit = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 3000, sight)
			local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
			while model and not model:FindFirstChildOfClass("Humanoid") do model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") end
			local plr = model and Players:GetPlayerFromCharacter(model)
			if plr and E.side(plr) == "enemy" and E.body(plr) and not E.downed(model) then
				lastShot = os.clock()
				task.delay(GS.triggerDelay, function() pcall(mouse1click) end)
			end
		end
	end
	local failed = false
	root:add(RunService.RenderStepped:Connect(function()
		local ok, err = pcall(step)
		if not ok and not failed then failed = true; elog("aim error: " .. tostring(err)); notify("Aim", tostring(err)) end
	end))
end

------------------------------------------------------------------------------------------------ hitmarker and session stats
do
	-- Enemy health is visible to you, limb by limb. A drop counts as your hit when you fired in the last 1.2 s with
	-- that enemy near your crosshair; it's a kill when they go down or die. A teammate hitting the same enemy at
	-- the same moment can't be told apart.
	GS.hitmarker, GS.hitSound, GS.stats = true, true, false
	GF.stats = { hits = 0, heads = 0, kills = 0 }
	local screen = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 996 })
	root:add(screen)
	local box = Instance.new("Frame")
	box.AnchorPoint, box.Position, box.Size, box.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(44, 44), 1
	box.Parent = screen
	local grow = Instance.new("UIScale"); grow.Parent = box
	local lines, tweens = {}, {}
	for _, deg in ipairs({ 45, 135, 225, 315 }) do
		local r = math.rad(deg)
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Size, f.Rotation = Vector2.new(0.5, 0.5), UDim2.fromOffset(11, 2), deg
		f.Position = UDim2.new(0.5, math.cos(r) * 12.5, 0.5, math.sin(r) * 12.5)
		f.BorderSizePixel, f.BackgroundTransparency = 0, 1
		f.Parent = box
		lines[#lines + 1] = f
	end
	local sound = Instance.new("Sound")
	pcall(function() sound.SoundId = "rbxasset://sounds/electronicpingshort.wav" end)
	sound.Volume = 0.35
	sound.Parent = screen
	local function mark(kill)
		for _, t in ipairs(tweens) do t:Cancel() end
		table.clear(tweens)
		grow.Scale = kill and 1.45 or 1.25
		tweens[1] = TweenService:Create(grow, TweenInfo.new(0.09), { Scale = 1 })
		for _, f in ipairs(lines) do
			f.BackgroundColor3, f.BackgroundTransparency = kill and Color3.fromRGB(255, 45, 45) or Color3.new(1, 1, 1), 0
			tweens[#tweens + 1] = TweenService:Create(f, TweenInfo.new(kill and 0.45 or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, kill and 0.25 or 0.1), { BackgroundTransparency = 1 })
		end
		for _, t in ipairs(tweens) do t:Play() end
		if GS.hitSound then sound.PlaybackSpeed = kill and 0.8 or 1.6; sound:Play() end
	end
	local aimedAt = setmetatable({}, { __mode = "k" })   -- player -> when you last fired with them near the crosshair
	local known = setmetatable({}, { __mode = "k" })     -- character -> { limb healths, down, dead }
	local lastMark = 0
	local function step()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local now = os.clock()
		local firing = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and not shown
		for _, plr in ipairs(Players:GetPlayers()) do
			local ch = plr.Character
			if ch and E.side(plr) == "enemy" then
				local rp, hum = ch:FindFirstChild("HumanoidRootPart"), ch:FindFirstChildOfClass("Humanoid")
				if rp and hum then
					if firing then
						local d = rp.Position - cam.CFrame.Position
						if cam.CFrame.LookVector:Dot(d.Unit) > math.cos(math.rad(math.clamp(3 + 120 / math.max(d.Magnitude, 1), 3, 25))) then aimedAt[plr] = now end
					end
					local old, new = known[ch], { down = E.downed(ch) or hum.Health <= 0 }
					for _, n in ipairs(LIMBS) do
						local limb = ch:FindFirstChild(n)
						local h = limb and limb:FindFirstChild("Health")
						new[n] = h and h:IsA("ValueBase") and h.Value or nil
					end
					known[ch] = new
					if old and not old.down and aimedAt[plr] and now - aimedAt[plr] < 1.2 then
						local hit, head = false, false
						for _, n in ipairs(LIMBS) do
							if old[n] and new[n] and new[n] < old[n] - 0.5 then hit = true; head = head or n == "Head" end
						end
						if new.down then
							GF.stats.kills += 1
							if GS.hitmarker then mark(true) end
							lastMark = now
						elseif hit then
							GF.stats.hits += 1
							if head then GF.stats.heads += 1 end
							if GS.hitmarker and now - lastMark > 0.05 then mark(false); lastMark = now end
						end
					end
				end
			end
		end
	end
	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint, lbl.Position, lbl.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(360, 18)
	lbl.BackgroundTransparency, lbl.Font, lbl.TextSize, lbl.TextColor3, lbl.TextStrokeTransparency = 1, Enum.Font.GothamMedium, 13, Color3.fromRGB(235, 235, 240), 0.5
	lbl.Visible = false
	lbl.Parent = screen
	root:add(RunService.Heartbeat:Connect(function()
		pcall(step)
		lbl.Visible = GS.stats
		if GS.stats then lbl.Text = ("Kills %d   Hits %d   Head %d"):format(GF.stats.kills, GF.stats.hits, GF.stats.heads) end
	end))
	GF.resetStats = function() GF.stats.hits, GF.stats.heads, GF.stats.kills = 0, 0, 0 end
end

------------------------------------------------------------------------------------------------ clear vision, light, weather, foliage
do
	GS.noFlash, GS.noSuppress, GS.noPain, GS.noDeaf = false, false, false, false
	GS.fullbright, GS.noFog, GS.timeOn, GS.time, GS.weather = false, false, false, 12, "Auto"
	GS.foliage, GS.foliageAlpha = false, 0.7
	-- one property held at a value while a feature is on, and handed back when it goes off
	local held = {}                                       -- instance -> { property = the game's value }
	local function hold(o, prop, value)
		if not o then return end
		held[o] = held[o] or {}
		if held[o][prop] == nil then held[o][prop] = o[prop] end
		if o[prop] ~= value then o[prop] = value end
	end
	local function release(o, prop)
		if o and held[o] and held[o][prop] ~= nil then
			local v = held[o][prop]
			held[o][prop] = nil
			pcall(function() o[prop] = v end)
		end
	end
	local function keep(on, o, prop, value) if on then hold(o, prop, value) else release(o, prop) end end
	local function path(o, ...)
		for _, n in ipairs({ ... }) do o = o and o:FindFirstChild(n) end
		return o
	end
	local function frame()
		local fx = path(LocalPlayer:FindFirstChildOfClass("PlayerGui"), "ScreenEffects", "Frame")
		keep(GS.noFlash, path(fx, "FlashEffect"), "Visible", false)
		keep(GS.noPain, path(fx, "ShockEffect"), "Visible", false)
		keep(GS.noSuppress, Lighting:FindFirstChild("SuppressionDepthOfField"), "Enabled", false)
		local cc = Lighting:FindFirstChild("ColorCorrection")
		if GS.noSuppress and cc and cc.Saturation < 0 then cc.Saturation = 0 end     -- suppression drains the colour
		keep(GS.noDeaf, path(SoundService, "Main", "DeafeningEqualizer"), "Enabled", false)
		local ring = SoundService:FindFirstChild("EarRinging")
		if GS.noDeaf and ring and ring.Volume > 0 then ring.Volume = 0 end
		keep(GS.fullbright, Lighting, "Ambient", Color3.fromRGB(170, 170, 170))
		keep(GS.fullbright, Lighting, "OutdoorAmbient", Color3.fromRGB(170, 170, 170))
		keep(GS.fullbright, Lighting, "GlobalShadows", false)
		keep(GS.timeOn, Lighting, "ClockTime", GS.time)
		keep(GS.noFog, Lighting, "FogEnd", 1e6)
		for _, a in ipairs(Lighting:GetChildren()) do if a:IsA("Atmosphere") then
			keep(GS.noFog, a, "Density", 0)
			keep(GS.noFog, a, "Haze", 0)
		end end
	end
	local bind = "cain_look_" .. randomName()
	RunService:BindToRenderStep(bind, Enum.RenderPriority.Last.Value + 2, function() pcall(frame) end)

	-- weather: the game draws whatever workspace.Match's Weather attribute says
	GF.WEATHERS = { "Auto" }
	if Weather and type(Weather.States) == "table" then
		local names = {}
		for n, st in pairs(Weather.States) do if type(st) == "table" and st.Implemented then names[#names + 1] = n end end
		table.sort(names)
		for _, n in ipairs(names) do GF.WEATHERS[#GF.WEATHERS + 1] = n end
	end
	local serverWeather, wroteWeather
	local function applyWeather()
		local match = Workspace:FindFirstChild("Match")
		if not match then return end
		local now = match:GetAttribute("Weather")
		if now ~= wroteWeather then serverWeather = now end     -- the server's own value, also when it changes mid-match
		if GS.weather ~= "Auto" and table.find(GF.WEATHERS, GS.weather) then
			wroteWeather = GS.weather
			if now ~= GS.weather then match:SetAttribute("Weather", GS.weather) end
		elseif wroteWeather ~= nil then
			wroteWeather = nil
			if serverWeather ~= nil and now ~= serverWeather then match:SetAttribute("Weather", serverWeather) end
		end
	end
	GF.applyWorld = function() pcall(applyWeather) end

	-- see-through foliage: the leaves beside every trunk tagged Tree, and bushes, a few hundred per frame
	local faded = {}
	local function leavesOf(tagged, fn)
		local where = tagged.Parent
		if not where then return end
		for _, p in ipairs(where:GetChildren()) do
			if p:IsA("BasePart") and (string.find(string.lower(p.Name), "lea") or string.find(string.lower(p.Name), "bush")) then fn(p) end
		end
	end
	local foliageNow                                      -- the transparency currently applied, nil when off
	local alive = true
	task.spawn(function()
		while alive do
			pcall(applyWeather)
			local want = GS.foliage and GS.foliageAlpha or nil
			if want then
				local n = 0
				for _, tag in ipairs({ "Tree", "Bush" }) do
					for _, t in ipairs(CollectionService:GetTagged(tag)) do
						if not alive or not GS.foliage then break end
						leavesOf(t, function(p)
							if faded[p] ~= want then faded[p] = want; p.LocalTransparencyModifier = want end
						end)
						n += 1
						if n % 250 == 0 then task.wait() end
					end
				end
				foliageNow = want
			elseif foliageNow then
				foliageNow = nil
				local n = 0
				for p in pairs(faded) do
					pcall(function() p.LocalTransparencyModifier = 0 end)
					n += 1
					if n % 500 == 0 then task.wait() end
				end
				table.clear(faded)
			end
			task.wait(1)
		end
	end)
	root:add(function()
		alive = false
		pcall(function() RunService:UnbindFromRenderStep(bind) end)
		for o, props in pairs(held) do for prop, v in pairs(props) do pcall(function() o[prop] = v end) end end
		GS.weather = "Auto"
		pcall(applyWeather)
		for p in pairs(faded) do pcall(function() p.LocalTransparencyModifier = 0 end) end
	end)
end

------------------------------------------------------------------------------------------------ match info
do
	local function match() return Workspace:FindFirstChild("Match") end
	GF.matchMap = function()
		local m = match()
		if not m then return "-" end
		return tostring(m:GetAttribute("CurrentMap") or "-") .. "  ·  " .. tostring(m:GetAttribute("CurrentTimeOfDay") or "")
	end
	GF.alive = function(side)
		local n, total = 0, 0
		for _, p in ipairs(Players:GetPlayers()) do
			if E.side(p) == side or (side == "ally" and p == LocalPlayer) then
				total += 1
				local ch = E.body(p)
				if ch and not E.downed(ch) then n += 1 end
			end
		end
		return n .. " / " .. total
	end
	GF.sector = function(order)
		for _, t in ipairs(CollectionService:GetTagged("CaptureTrigger")) do
			if t:GetAttribute("TriggerOrder") == order or t.Name == tostring(order) then
				local function num(n) local v = t:FindFirstChild(n); return v and v.Value or 0 end
				local owner = t:FindFirstChild("CapturedTeam")
				owner = owner and owner.Value and owner.Value.Name or "nobody"
				return ("%s  ·  %d v %d"):format(owner, num("NATOPlayers"), num("PACTPlayers"))
			end
		end
		return "-"
	end
	GF.gunInfo = function()
		local g = E.myGun()
		if not g then return "no gun in hand" end
		return ("%s  ·  %d dmg"):format(g.name, g.damage or 0)
	end
	GF.gunBallistics = function()
		local g = E.myGun()
		return g and ("%d m/s  ·  %d rpm"):format(g.v / STUDS, g.rpm or 0) or "-"
	end
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Cain listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	local bindName = "cain_cam_" .. randomName()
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
	GS.antiAfk, GS.autoSave = true, true
	local VirtualUser = ref(game:GetService("VirtualUser"))
	local idled = LocalPlayer.Idled:Connect(function()
		if not GS.antiAfk then return end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end)
	root:add(idled)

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

	-- settings: GardenOfEden/cain/config.json in the executor workspace, loaded on start, auto-saved
	local CONFIG_FILE = CACHE .. "/cain/config.json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/cain") then makefolder(CACHE .. "/cain") end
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
		if GF.applyRecoil then GF.applyRecoil() end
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

local function Card(parent, titleText, order)
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card,
		LayoutOrder = order, Parent = parent })
	corner(card, 12); stroke(card, C.line)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 17), PaddingRight = UDim.new(0, 17), Parent = card })
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	text({ Text = titleText, TextSize = 11, FontFace = F(Enum.FontWeight.Medium), TextColor3 = C.g2, Size = UDim2.new(1, 0, 0, 27),
		TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = 0, Parent = card })
	return card
end
local function Row(card, height, order, first)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	if not first then new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, Parent = r }) end
	return r
end
-- a labelled toggle row; `key` registers it so a loop can switch it off
local function ToggleRow(card, order, first, label, desc, value, onChange, key)
	local r = Row(card, 52, order, first)
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, -60, 0, 18), Parent = r })
	text({ Text = desc, TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, -60, 0, 15),
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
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
	width = width or 210
	local r = Row(card, 57, order, first)
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Size = UDim2.new(1, -(width + 15), 1, 0), Parent = r })
	return Dropdown(r, options, table.find(options, current), function(k)
		if GF.markDirty then GF.markDirty() end
		onPick(options[k])
	end, panelMaid, width)
end
local function SliderRow(card, order, first, def, value, onChange)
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
	local r = Row(card, 52, order, first)
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, -150, 0, 18), Parent = r })
	text({ Text = desc, TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, -150, 0, 15),
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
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
	local r = Row(card, 52, order, first)
	text({ Text = label, FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 9), Size = UDim2.new(1, -170, 0, 18), Parent = r })
	text({ Text = desc, TextSize = 12, TextColor3 = C.g2, Position = UDim2.fromOffset(0, 27), Size = UDim2.new(1, -170, 0, 15),
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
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
local function StatusRow(card, order, first, label, every, read)
	local r = Row(card, 40, order, first)
	text({ Text = label, TextColor3 = C.g3, Size = UDim2.new(1, -140, 1, 0), Parent = r })
	local value = text({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 140, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	local acc = every
	panelMaid:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < every then return end
		acc = 0
		value.Text = read()
	end))
end


-- rows that only store a value
local function Flag(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, GS[key], function(v) GS[key] = v end)
end
local function Num(card, order, first, def, key)
	return SliderRow(card, order, first, def, GS[key], function(v) GS[key] = v end)
end
local function colourNames()
	local t = {}
	for _, c in ipairs(GF.COLOURS) do t[#t + 1] = c[1] end
	return t
end

-- Visuals: players, vehicles, objects
local function buildVisuals(cols)
	local p = Card(cols[1], "Players", 1)
	ToggleRow(p, 1, true, "Player ESP", "Highlight enemies (" .. CFG.ToggleKey.Name .. ")", GS.esp, function(v) GS.esp = v end, "esp")
	Flag(p, 2, false, "Show Teammates", "Your own team too", "espAllies")
	Flag(p, 3, false, "Through Walls", "Off: only highlight what you could see", "espWalls")
	Flag(p, 4, false, "Show Downed", "Unconscious enemies, marked DOWN", "espDowned")
	Num(p, 5, false, { "Range (m)", 50, 1500, GS.espRange, "", 0 }, "espRange")
	StatusRow(p, 6, false, "In Range", 0.5, function() return GS.esp and GF.espCount() .. " players" or "ESP off" end)

	local t = Card(cols[1], "Tag", 2)
	Flag(t, 1, true, "Name", "The player's name", "tagName")
	Flag(t, 2, false, "Health Bar", "Their health", "tagHealth")
	Flag(t, 3, false, "Distance", "In metres", "tagDist")
	Flag(t, 4, false, "Class", "Rifleman, Sniper, Medic and so on", "tagClass")
	Flag(t, 5, false, "Gun", "What they're holding", "tagGun")
	Flag(t, 6, false, "Vehicle", "Which vehicle they're in", "tagVehicle")

	local v = Card(cols[2], "Vehicles & Supplies", 1)
	Flag(v, 1, true, "Vehicle ESP", "Enemy vehicles with name, type, distance and speed", "vehEsp")
	Flag(v, 2, false, "Friendly Vehicles", "Your team's vehicles too", "vehAllies")
	Flag(v, 3, false, "Parked Vehicles", "Also empty ones", "vehParked")
	Num(v, 4, false, { "Range (m)", 100, 2500, GS.vehRange, "", 0 }, "vehRange")
	Flag(v, 5, false, "Ammo Boxes", "Boxes you can use, with how much is left", "ammoEsp")

	local s = Card(cols[2], "Screen", 2)
	Flag(s, 1, true, "Snaplines", "A line to every enemy in range", "lines")
	Flag(s, 2, false, "Off-screen Arrows", "Arrows toward enemies out of view", "arrows")

	local c = Card(cols[2], "Colours", 3)
	Flag(c, 1, true, "Visible Check", "Enemies you can see right now change colour", "visCheck")
	DropRow(c, 2, false, "Visible", colourNames(), GS.colVisible, function(x) GS.colVisible = x end, 140)
	DropRow(c, 3, false, "Enemies", colourNames(), GS.colEnemy, function(x) GS.colEnemy = x end, 140)
	DropRow(c, 4, false, "Teammates", colourNames(), GS.colAlly, function(x) GS.colAlly = x end, 140)
end

-- Combat: aiming and feedback
local function buildCombat(cols)
	local a = Card(cols[1], "Aim Assist", 1)
	ToggleRow(a, 1, true, "Aim Assist", mousemoverel and "Pulls toward the nearest enemy while you hold right mouse" or "Your executor has no mousemoverel", GS.aim, function(v) GS.aim = v end)
	DropRow(a, 2, false, "Aim At", { "Head", "Torso" }, GS.aimPart, function(v) GS.aimPart = v end, 140)
	Num(a, 3, false, { "Field of View (px)", 20, 500, GS.aimFov, "", 0 }, "aimFov")
	Num(a, 4, false, { "Strength (1 = snap)", 0.05, 1, GS.aimStrength, "", 2 }, "aimStrength")
	Flag(a, 5, false, "Visible Only", "Skip enemies behind cover", "aimVisible")
	Flag(a, 6, false, "Lead & Bullet Drop", "Uses your gun's speed, drag and sight zero", "aimBallistics")
	Flag(a, 7, false, "Show Field of View", "Draw the circle", "aimCircle")

	local t = Card(cols[1], "Triggerbot", 2)
	ToggleRow(t, 1, true, "Triggerbot", mouse1click and "Fires when an enemy is under your crosshair" or "Your executor has no mouse1click", GS.trigger, function(v) GS.trigger = v end)
	Num(t, 2, false, { "Delay (s)", 0, 0.3, GS.triggerDelay, "", 2 }, "triggerDelay")

	local g = Card(cols[2], "Gun", 1)
	ToggleRow(g, 1, true, "Less Recoil", "Takes effect the next time you draw the gun", GS.recoilOn, function(v) GS.recoilOn = v; GF.applyRecoil() end)
	SliderRow(g, 2, false, { "Recoil (1 = normal, 0 = none)", 0, 1, GS.recoil, "", 2 }, GS.recoil, function(v) GS.recoil = v; GF.applyRecoil() end)
	StatusRow(g, 3, false, "In Hand", 0.5, GF.gunInfo)
	StatusRow(g, 4, false, "Bullet", 0.5, GF.gunBallistics)
	if not GF.gunsReady() then SubLabel(g, 5, "The game's weapon list didn't load, so recoil, lead and bullet drop do nothing. Restart Cain once you've spawned.") end

	local h = Card(cols[2], "On Screen", 2)
	Flag(h, 1, true, "Lead Marker", "A dot where to aim to hit the nearest enemy", "leadDot")
	Flag(h, 2, false, "Crosshair", "A small cross in the middle", "crosshair")
	Flag(h, 3, false, "Hitmarker", "White for a hit, red for a down or kill", "hitmarker")
	Flag(h, 4, false, "Hit Sound", "A short tick with the marker", "hitSound")
	Flag(h, 5, false, "Session Stats", "Kills, hits and headshots at the top", "stats")
	ButtonRow(h, 6, { { "Reset Stats", "rotate-ccw", false, GF.resetStats } })
end

-- Awareness: radar, warning, the match
local function buildAwareness(cols)
	local r = Card(cols[1], "Radar", 1)
	Flag(r, 1, true, "Radar", "A round map on the left; up is where you look", "radar")
	Num(r, 2, false, { "Range (m)", 30, 600, GS.radarRange, "", 0 }, "radarRange")
	Num(r, 3, false, { "Size (px)", 120, 320, GS.radarSize, "", 0 }, "radarSize")
	Flag(r, 4, false, "Teammates", "Show your team", "radarAllies")
	Flag(r, 5, false, "Vehicles", "Moving vehicles, as squares", "radarVehicles")

	local w = Card(cols[1], "Enemy Close Warning", 2)
	Flag(w, 1, true, "Warning", "Text at the top when an enemy gets near", "near")
	Num(w, 2, false, { "Distance (m)", 5, 150, GS.nearRange, "", 0 }, "nearRange")
	StatusRow(w, 3, false, "Nearest Enemy", 0.3, GF.nearest)

	local m = Card(cols[2], "Match", 1)
	StatusRow(m, 1, true, "Map", 1, GF.matchMap)
	StatusRow(m, 2, false, "Your Team Up", 0.5, function() return GF.alive("ally") end)
	StatusRow(m, 3, false, "Enemies Up", 0.5, function() return GF.alive("enemy") end)
	for i = 1, 3 do StatusRow(m, 3 + i, false, "Sector " .. i, 0.5, function() return GF.sector(i) end) end
	SubLabel(m, 7, "Sectors show who holds them, then NATO against PACT players inside. Only players loaded near you (about 570 m) can be drawn or counted.")
end

-- World: what gets in the way of seeing
local function buildWorld(cols)
	local c = Card(cols[1], "Clear Vision", 1)
	Flag(c, 1, true, "No Flashbang", "Hide the white-out and afterimage", "noFlash")
	Flag(c, 2, false, "No Suppression Blur", "No blur or lost colour under fire", "noSuppress")
	Flag(c, 3, false, "No Pain Overlay", "Hide the dark edges when you're hurt", "noPain")
	Flag(c, 4, false, "No Deafening", "No ringing or muffled sound after blasts", "noDeaf")

	local f = Card(cols[1], "Foliage", 2)
	ToggleRow(f, 1, true, "See-through Leaves", "Fade trees and bushes", GS.foliage, function(v) GS.foliage = v end)
	Num(f, 2, false, { "Transparency", 0.2, 1, GS.foliageAlpha, "", 2 }, "foliageAlpha")
	SubLabel(f, 3, "This map has thousands of trees, so it takes a few seconds to spread.")

	local l = Card(cols[2], "Light & Weather", 1)
	Flag(l, 1, true, "Fullbright", "Bright everywhere, no shadows", "fullbright")
	Flag(l, 2, false, "No Fog", "Clear air to the horizon", "noFog")
	Flag(l, 3, false, "Lock Time of Day", "Keep the clock at the time below", "timeOn")
	Num(l, 4, false, { "Clock Time (0 - 24h)", 0, 24, GS.time, "", 1 }, "time")
	DropRow(l, 5, false, "Weather", GF.WEATHERS, GS.weather, function(v) GS.weather = v; GF.applyWorld() end, 160)
	SubLabel(l, 6, "Only you see these changes.")
end

-- Camera: field of view and zoom
local function buildCamera(cols)
	local fv = Card(cols[1], "Field of View", 1)
	Flag(fv, 1, true, "Set Field of View", "Keep the camera at the angle below", "fovOn")
	Num(fv, 2, false, { "Field of View (degrees)", 40, 120, GS.fov, "", 0 }, "fov")
	SubLabel(fv, 3, "This also overrides the zoom of magnified sights while it's on.")

	local zm = Card(cols[2], "Zoom", 1)
	Flag(zm, 1, true, "Zoom", "Hold the zoom key to zoom in", "zoom")
	Num(zm, 2, false, { "Zoom Amount (x)", 1.5, 8, GS.zoomAmount, "", 1 }, "zoomAmount")
	KeyRow(zm, 3, false, "Zoom Key", "Hold to zoom", function() return Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.CapsLock end,
		function(k) GS.zoomKey = k.Name end)
end

-- Misc: keys, session, server and settings
local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "ESP Key", "Turns the player ESP on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[1], "Session", 2)
	Flag(se, 1, true, "Anti-AFK", "Stops Roblox's 20-minute idle kick", "antiAfk")
	ToggleRow(se, 2, false, "Hide Game HUD", "Hide the game's screens (Cain stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 3, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 4, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 5, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)

	local sv = Card(cols[2], "Server", 1)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Saved settings load automatically every time Cain starts.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "visuals", icon = "scan", name = "Visuals", desc = "Players, vehicles and ammo boxes, with tags, lines and colours.", build = buildVisuals },
	{ id = "combat", icon = "gauge", name = "Combat", desc = "Aim assist with real bullet drop, triggerbot, recoil, lead marker and hitmarker.", build = buildCombat },
	{ id = "awareness", icon = "wifi", name = "Awareness", desc = "Radar, a warning when enemies get close, and the state of the match.", build = buildAwareness },
	{ id = "world", icon = "monitor", name = "World", desc = "Flashbangs, suppression, leaves, light, fog, time and weather, on your side only.", build = buildWorld },
	{ id = "camera", icon = "sliders-horizontal", name = "Camera", desc = "Field of view and hold-to-zoom.", build = buildCamera },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, anti-AFK, HUD, frame rate, server and saved settings.", build = buildMisc },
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
	t.build(cols)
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
local setFoot = text({ Text = "v1.0", TextSize = 11, TextColor3 = C.g1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 31, 1, -22),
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
	local btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 46), LayoutOrder = i, BackgroundColor3 = C.hover, BackgroundTransparency = 1, Parent = tabsList })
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
