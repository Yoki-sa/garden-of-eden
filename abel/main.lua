-- Garden of Eden / Abel (driving game, PlaceId 120511086614436)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Abel's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
-- message goes to GardenOfEden/abel/session.log in the executor workspace instead, with UTC times that line
-- up with Roblox's own log files (%LOCALAPPDATA%/Roblox/logs) when tracking down a kick.
local LOG_FILE = CACHE .. "/abel/session.log"
local function elog(...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	local line = os.date("!%Y-%m-%dT%H:%M:%SZ") .. " " .. table.concat(parts, " ") .. "\n"
	pcall(function()
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/abel") then makefolder(CACHE .. "/abel") end
		end
		if appendfile and isfile and isfile(LOG_FILE) then appendfile(LOG_FILE, line) else writefile(LOG_FILE, line) end
	end)
end
elog("---- Abel started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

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
local GAME_TITLE = "DRIVING"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = string.upper(info.Name) end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Abel] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Abel makes is placed where the game's own scripts can look.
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
if type(GENV.__abel_unload) == "function" then pcall(GENV.__abel_unload) end
do
	local function unload() root:clean() end
	GENV.__abel_unload = unload
	root:add(function() if GENV.__abel_unload == unload then GENV.__abel_unload = nil end end)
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
text({ Text = "Abel.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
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
local title = text({ Text = "Abel.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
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
local mini = text({ Text = "Abel.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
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
-- Abel: features for this driving game, built from a dump of it (tools/dumper.lua). What the game does
-- that matters here:
--  * Your car is simulated on your side (Modules.Game.Cars.CarClient). Every physics step the chassis
--    (Racer.Sim.Chassis) reads the car's tune table (tyre grip, brakeTorque, ...) and the engine
--    (Racer.Sim.Engine) reads a torque lookup table, engine.naLut, built from the tune when the car spawns.
--    The result is sent to the server as car_state. So power, grip, brakes and nitrous are changed on the
--    live car, in place, and put back exactly when a feature is switched off.
--  * Other players' cars are models tagged RacerCar with Owner (UserId) and CarId attributes.
--  * Time and weather follow workspace attributes the game itself reads (Shared.Environment): EnvDebugTime
--    (0-24) and EnvDebugWeather (clear, cloudy, overcast, drizzle, rain, storm, fog). Set on your side,
--    they change only what you see.
--  * Traffic is simulated on your side at the density in the ServerTraffic attribute (Shared.ServerRules).
--    The game pays less for driving in light traffic and nothing with none.
local ContextActionService = ref(game:GetService("ContextActionService"))
local CollectionService = ref(game:GetService("CollectionService"))
local Lighting = ref(game:GetService("Lighting"))
local Workspace = workspace
local TOGGLES, S = {}, {}
local CFG = { MenuKey = Enum.KeyCode.RightShift, ToggleKey = Enum.KeyCode.K,   -- X, C, Z and most letters are the game's own keys
	MenuAction = "abel_menu_" .. randomName(), ActionName = "abel_esp_" .. randomName() }
local E, GF = {}, { state = {} }
local GS = GF.state

-- metres per stud, from the game's own Units module (0.28 if it isn't loaded)
local M_PER_STUD = 0.28
pcall(function()
	local u = require(ReplicatedStorage.Modules.Game.Racer.Units)
	if type(u) == "table" and type(u.M_PER_STUD) == "number" then M_PER_STUD = u.M_PER_STUD end
end)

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
	if GF.setEsp then GF.setEsp(not GS.esp) end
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

------------------------------------------------------------------------------------------------ car
do
	local Car = { ctx = nil, engine = nil, tune = nil, searchAt = -10 }
	GF.car = Car
	GS.powerOn, GS.power, GS.gripOn, GS.grip, GS.brakesOn, GS.brakes, GS.nitro = false, 1.5, false, 1.3, false, 1.5, false
	GS.drift, GS.noOffroad, GS.dragOn, GS.drag, GS.downforceOn, GS.downforce = false, false, false, 0.6, false, 1.5
	GS.handbrakeOn, GS.handbrake, GS.nosPowerOn, GS.nosPower, GS.nosRefill, GS.noDamage = false, 1.5, false, 1.5, false, false
	local function anyCarFeature()
		return GS.powerOn or GS.gripOn or GS.brakesOn or GS.nitro or GS.drift or GS.noOffroad or GS.dragOn or GS.downforceOn
			or GS.handbrakeOn or GS.nosPowerOn or GS.nosRefill
	end
	local origLut = setmetatable({}, { __mode = "k" })     -- engine -> { values, the table they came from, scale applied }
	local origTyre = setmetatable({}, { __mode = "k" })    -- tune -> { original tyre, ours, scale }
	local origBrake = setmetatable({}, { __mode = "k" })   -- tune -> { original brakeTorque, ours, scale }

	local function driverSeat()
		local ch = LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		return (seat and seat.Name == "DriverSeat") and seat or nil
	end
	local function valid()
		local c = Car.ctx
		if not (c and rawget(c, "isLocalDriver")) then return false end
		local car = rawget(c, "car")
		if typeof(car) ~= "Instance" or not car.Parent then return false end
		if rawget(c, "tune") ~= Car.tune then return false end                   -- a refit gave the car a new tune
		return Car.engine == nil or rawget(Car.engine, "t") == Car.tune
	end
	-- the driving context (CarClient: isLocalDriver, car, root, tune, controls) and its engine (naLut, t = tune)
	local function find()
		Car.ctx, Car.engine, Car.tune = nil, nil, nil
		if not getgc then return end
		local ok, objs = pcall(getgc, true)
		if not ok or type(objs) ~= "table" then return end
		local ctx, engines = nil, {}
		for i, t in ipairs(objs) do
			if type(t) == "table" then
				if rawget(t, "isLocalDriver") == true and rawget(t, "tune") ~= nil then
					local car = rawget(t, "car")
					if typeof(car) == "Instance" and car.Parent then ctx = t end
				elseif rawget(t, "naLut") ~= nil and rawget(t, "t") ~= nil then
					engines[#engines + 1] = t
				end
			end
			if i % 10000 == 0 then task.wait() end
		end
		if not ctx then return end
		Car.ctx, Car.tune = ctx, rawget(ctx, "tune")
		for _, e in ipairs(engines) do
			if rawget(e, "t") == Car.tune then Car.engine = e; break end
		end
	end

	-- engine power: scale the torque lookup the engine reads every step
	local function applyPower(e)
		local lut = rawget(e, "naLut")
		if type(lut) ~= "table" then return end
		local want = GS.powerOn and GS.power or 1
		local o = origLut[e]
		if o and o.ref ~= lut then o = nil end                                    -- the game rebuilt it: those are stock values
		if not o then
			if want == 1 then return end
			o = { values = table.clone(lut), ref = lut, applied = 1 }
			origLut[e] = o
		end
		if o.applied == want then return end
		for i, v in ipairs(o.values) do lut[i] = v * want end
		o.applied = want
		if want == 1 then origLut[e] = nil end
	end
	-- grip and brakes: the chassis reads tune.tyre (muX / muY) and tune.brakeTorque every step
	local function applyTable(store, t, key, scaleOf, want)
		local cur = rawget(t, key)
		if type(cur) ~= "table" then return end
		local o = store[t]
		if o and cur ~= o.mine then o = nil; store[t] = nil end                  -- the game replaced it (a refit)
		if want == 1 then
			if o then t[key] = o.orig; store[t] = nil end
			return
		end
		if o and o.scale == want then return end
		local base = o and o.orig or cur
		local mine = scaleOf(base, want)
		t[key] = mine
		store[t] = { orig = base, mine = mine, scale = want }
	end
	local function scaleTyre(base, k)
		local m = table.clone(base)
		if type(base.muX) == "number" then m.muX = base.muX * k end
		if type(base.muY) == "number" then m.muY = base.muY * k end
		return m
	end
	local function scaleBrakes(base, k)
		local m = {}
		for i, v in ipairs(base) do m[i] = v * k end
		return m
	end
	-- More live tune values. Each override gets the stock value and returns what to use, or nil for stock,
	-- plus a signature so an unchanged setting isn't rewritten. The chassis reads all of these every step:
	--   driftMode (with the car's own drift settings), offTrackDrag / surfaceDrag (grass, gravel, off the
	--   road), aero.cdA (air drag: the main limit on top speed), aero.downforceAt200 (grip at speed),
	--   handbrakeTorque; the engine reads nitrousShotPS / nitrousMaxTorque / nitrousRefillTime.
	local function num(o, k) return type(o) == "number" and o * k or nil end
	local OVERRIDES = {
		{ "driftMode", function(o, t) if GS.drift and type(rawget(t, "drift")) == "table" then return true, "on" end end },
		{ "offTrackDrag", function(o) if GS.noOffroad and type(o) == "number" then return 0, "0" end end },
		{ "surfaceDrag", function(o) if GS.noOffroad and type(o) == "table" then return {}, "none" end end },
		{ "handbrakeTorque", function(o) if GS.handbrakeOn then return num(o, GS.handbrake), GS.handbrake end end },
		{ "nitrousShotPS", function(o) if GS.nosPowerOn then return num(o, GS.nosPower), GS.nosPower end end },
		{ "nitrousMaxTorque", function(o) if GS.nosPowerOn then return num(o, GS.nosPower), GS.nosPower end end },
		{ "nitrousRefillTime", function(o) if GS.nosRefill and type(o) == "number" then return math.min(o, 1.5), "fast" end end },
		{ "aero", function(o)
			if type(o) ~= "table" or not (GS.dragOn or GS.downforceOn) then return nil end
			local m = table.clone(o)
			if GS.dragOn and type(o.cdA) == "number" then m.cdA = o.cdA * GS.drag end
			if GS.downforceOn and type(o.downforceAt200) == "number" then m.downforceAt200 = o.downforceAt200 * GS.downforce end
			return m, (GS.dragOn and GS.drag or 1) .. "/" .. (GS.downforceOn and GS.downforce or 1)
		end },
	}
	local origOv = setmetatable({}, { __mode = "k" })    -- tune -> { key -> { orig, mine, sig } }
	local function applyOverrides(t)
		local store = origOv[t]
		for _, ov in ipairs(OVERRIDES) do
			local key = ov[1]
			local cur = rawget(t, key)
			local rec = store and store[key]
			if rec and cur ~= rec.mine then rec = nil; store[key] = nil end     -- the game set it again (a refit)
			local base = rec and rec.orig or cur
			local want, sig = ov[2](base, t)
			if want == nil then
				if rec then t[key] = rec.orig; store[key] = nil end
			elseif not rec or rec.sig ~= sig then
				if not store then store = {}; origOv[t] = store end
				t[key] = want
				store[key] = { orig = base, mine = want, sig = sig }
			end
		end
	end
	local function applyAll()
		if Car.engine then applyPower(Car.engine) end
		if Car.tune then
			applyTable(origTyre, Car.tune, "tyre", scaleTyre, GS.gripOn and GS.grip or 1)
			applyTable(origBrake, Car.tune, "brakeTorque", scaleBrakes, GS.brakesOn and GS.brakes or 1)
			applyOverrides(Car.tune)
		end
	end
	local function restoreAll()
		for e, o in pairs(origLut) do
			local lut = rawget(e, "naLut")
			if lut == o.ref then for i, v in ipairs(o.values) do lut[i] = v end end
		end
		table.clear(origLut)
		for t, o in pairs(origTyre) do if rawget(t, "tyre") == o.mine then t.tyre = o.orig end end
		table.clear(origTyre)
		for t, o in pairs(origBrake) do if rawget(t, "brakeTorque") == o.mine then t.brakeTorque = o.orig end end
		table.clear(origBrake)
		for t, store in pairs(origOv) do
			for key, rec in pairs(store) do if rawget(t, key) == rec.mine then t[key] = rec.orig end end
		end
		table.clear(origOv)
	end
	GF.applyCar = function() pcall(applyAll) end

	local alive = true
	task.spawn(function()
		while alive do
			if driverSeat() then
				if not valid() and os.clock() - Car.searchAt > 2 and anyCarFeature() then
					Car.searchAt = os.clock()
					pcall(find)
				end
				pcall(applyAll)
			elseif Car.ctx then
				Car.ctx, Car.engine, Car.tune = nil, nil, nil
			end
			task.wait(0.5)
		end
	end)
	-- infinite nitrous: keep the bottle full (engine.nos, 0..1)
	-- no visible damage: the game's own Damage.clear on your car every frame (its damage is only looks,
	-- and the levels go out in car_state, so others see a clean car too)
	local Damage
	pcall(function() Damage = require(ReplicatedStorage.Modules.Game.Racer.FX.Damage) end)
	local nosConn = RunService.Heartbeat:Connect(function()
		local e = GS.nitro and Car.engine
		if e and type(rawget(e, "nos")) == "number" and e.nos < 1 then e.nos = 1 end
		if GS.noDamage and Damage then
			local seat = driverSeat()
			local car = seat and seat.Parent
			if car then pcall(function()
				local d = Damage.of(car)
				if d and Damage.any(d) then Damage.clear(d) end
			end) end
		end
	end)
	GF.driverSeat = driverSeat
	GF.speedKmh = function()
		local c = Car.ctx
		local rootPart = c and rawget(c, "root")
		if typeof(rootPart) ~= "Instance" then
			local seat = driverSeat()
			rootPart = seat and seat.Parent and seat.Parent:FindFirstChild("Root")
		end
		if typeof(rootPart) ~= "Instance" or not rootPart:IsA("BasePart") then return nil end
		return rootPart.AssemblyLinearVelocity.Magnitude * M_PER_STUD * 3.6
	end
	GF.carName = function()
		local seat = driverSeat()
		local car = seat and seat.Parent
		local id = car and car:GetAttribute("CarId")
		return id and tostring(id) or nil
	end
	GF.carStatus = function()
		if not driverSeat() then return "not driving" end
		if not getgc then return "your executor has no getgc" end
		if not Car.ctx then return anyCarFeature() and "looking for your car..." or "ready" end
		if GS.drift and type(rawget(Car.tune, "drift")) ~= "table" then return "this car has no drift setup" end
		return Car.engine and "engine and handling found" or "handling found (engine not yet)"
	end
	root:add(function()
		alive = false
		nosConn:Disconnect()
		pcall(restoreAll)
	end)
end

------------------------------------------------------------------------------------------------ player cars ESP
do
	GS.esp, GS.espWalls, GS.espRange = false, true, 1500
	GS.espName, GS.espCar, GS.espDist, GS.espSpeed = true, true, true, true
	local MAX_HL = 30                                     -- Roblox draws about 31 Highlights; the nearest get them
	local folder = hidden("Folder")
	root:add(folder)
	local entries = {}                                    -- car model -> entry
	local ENEMY = Color3.fromRGB(255, 120, 60)
	local function pretty(id)
		id = tostring(id or "")
		return (id:sub(1, 1) .. id:sub(2):lower()):gsub("_", " ")
	end
	local function ownerOf(m)
		local uid = m:GetAttribute("Owner")
		local plr = type(uid) == "number" and Players:GetPlayerByUserId(uid) or nil
		return uid, plr
	end
	local function removeEntry(m)
		local e = entries[m]
		if not e then return end
		entries[m] = nil
		pcall(function() e.hl:Destroy() end)
		pcall(function() e.bb:Destroy() end)
	end
	local function addEntry(m)
		if entries[m] or not m:IsA("Model") or not m.Parent then return end
		local uid, plr = ownerOf(m)
		if uid == LocalPlayer.UserId then return end
		local part = m:FindFirstChild("Root") or m.PrimaryPart
		if not (part and part:IsA("BasePart")) then return end
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.OutlineColor, hl.FillTransparency, hl.OutlineTransparency = ENEMY, Color3.new(1, 1, 1), 0.6, 0.15
		hl.DepthMode = GS.espWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
		hl.Adornee, hl.Enabled = m, false
		hl.Parent = folder
		local bb = Instance.new("BillboardGui")
		bb.Adornee, bb.AlwaysOnTop, bb.Size, bb.StudsOffset, bb.MaxDistance = part, true, UDim2.fromOffset(190, 46), Vector3.new(0, 6, 0), 1e5
		bb.Enabled = false
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency, lbl.Font, lbl.TextSize = UDim2.fromScale(1, 1), 1, Enum.Font.GothamMedium, 12
		lbl.TextColor3, lbl.TextStrokeTransparency, lbl.RichText = Color3.new(1, 1, 1), 0.4, true
		lbl.TextYAlignment = Enum.TextYAlignment.Bottom
		lbl.Parent = bb
		bb.Parent = folder
		entries[m] = { hl = hl, bb = bb, lbl = lbl, part = part, uid = uid, plr = plr, lastPos = part.Position, lastT = os.clock(), speed = 0 }
	end
	for _, m in ipairs(CollectionService:GetTagged("RacerCar")) do pcall(addEntry, m) end
	local c1 = CollectionService:GetInstanceAddedSignal("RacerCar"):Connect(function(m) task.defer(function() pcall(addEntry, m) end) end)
	local c2 = CollectionService:GetInstanceRemovedSignal("RacerCar"):Connect(removeEntry)
	local acc = 0
	local hb = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		local step = acc
		acc = 0
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position
		local list = {}
		for m, e in pairs(entries) do
			if not m.Parent or not e.part.Parent then
				removeEntry(m)
			else
				local pos = e.part.Position
				local now = os.clock()
				local dtp = math.max(now - e.lastT, 1e-3)
				local v = (pos - e.lastPos).Magnitude / dtp               -- remote cars are moved by CFrame: measure it
				e.speed = e.speed + (v - e.speed) * math.clamp(step * 4, 0, 1)
				e.lastPos, e.lastT = pos, now
				e.dist = (pos - camPos).Magnitude
				list[#list + 1] = m
			end
		end
		table.sort(list, function(a, b) return entries[a].dist < entries[b].dist end)
		for i, m in ipairs(list) do
			local e = entries[m]
			local inRange = GS.esp and e.dist * M_PER_STUD <= GS.espRange
			local hlOn = inRange and i <= MAX_HL
			if e.hl.Enabled ~= hlOn then e.hl.Enabled = hlOn end
			local depth = GS.espWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
			if e.hl.DepthMode ~= depth then e.hl.DepthMode = depth end
			local tagOn = inRange and (GS.espName or GS.espCar or GS.espDist or GS.espSpeed)
			if e.bb.Enabled ~= tagOn then e.bb.Enabled = tagOn end
			if tagOn then
				if not e.plr and e.uid then e.plr = Players:GetPlayerByUserId(e.uid) end
				local lines = {}
				if GS.espName then
					local name = e.plr and e.plr.DisplayName or (string.match(m.Name, "^(.-)_[^_]+$") or m.Name)
					lines[#lines + 1] = "<b>" .. name .. "</b>"
				end
				local second = {}
				if GS.espCar then second[#second + 1] = pretty(m:GetAttribute("CarId")) end
				if GS.espDist then second[#second + 1] = math.floor(e.dist * M_PER_STUD) .. " m" end
				if GS.espSpeed then second[#second + 1] = math.floor(e.speed * M_PER_STUD * 3.6) .. " km/h" end
				if #second > 0 then lines[#lines + 1] = '<font size="11" color="#D8D8DE">' .. table.concat(second, "  ·  ") .. "</font>" end
				local txt = table.concat(lines, "\n")
				if e.lbl.Text ~= txt then e.lbl.Text = txt end
			end
		end
	end)
	GF.setEsp = function(on) GS.esp = on end
	GF.espCount = function()
		local n = 0
		for _, e in pairs(entries) do if e.hl.Enabled then n += 1 end end
		local total = 0
		for _ in pairs(entries) do total += 1 end
		return n, total
	end
	root:add(function()
		c1:Disconnect(); c2:Disconnect(); hb:Disconnect()
		for m in pairs(entries) do removeEntry(m) end
	end)
end

------------------------------------------------------------------------------------------------ world
do
	GS.timeOn, GS.time, GS.weather = false, 12, "Auto"
	GS.trafficOn, GS.traffic = false, 1
	GS.fullbright, GS.noFog = false, false
	GF.WEATHERS = { "Auto", "Clear", "Cloudy", "Overcast", "Drizzle", "Rain", "Storm", "Fog" }
	local wrote = {}                                     -- attribute -> the value we set (nil once handed back)
	local serverTraffic = Workspace:GetAttribute("ServerTraffic")
	local function setAttr(k, v)
		wrote[k] = v
		pcall(function() Workspace:SetAttribute(k, v) end)
	end
	local function handBack(k, original)
		if wrote[k] ~= nil then
			wrote[k] = nil
			pcall(function() Workspace:SetAttribute(k, original) end)
		end
	end
	-- the server can change ServerTraffic: remember its value whenever it isn't ours
	local tc = Workspace:GetAttributeChangedSignal("ServerTraffic"):Connect(function()
		local v = Workspace:GetAttribute("ServerTraffic")
		if wrote.ServerTraffic == nil or v ~= wrote.ServerTraffic then serverTraffic = v end
	end)
	local function applyWorld()
		if GS.timeOn then
			if Workspace:GetAttribute("EnvDebugTime") ~= GS.time then setAttr("EnvDebugTime", GS.time) end
		else
			handBack("EnvDebugTime", nil)
		end
		if GS.weather ~= "Auto" then
			local w = string.lower(GS.weather)
			if Workspace:GetAttribute("EnvDebugWeather") ~= w then setAttr("EnvDebugWeather", w) end
		else
			handBack("EnvDebugWeather", nil)
		end
		if GS.trafficOn then
			if Workspace:GetAttribute("ServerTraffic") ~= GS.traffic then setAttr("ServerTraffic", GS.traffic) end
		else
			handBack("ServerTraffic", serverTraffic)
		end
	end
	GF.applyWorld = function() pcall(applyWorld) end
	-- lighting: the game's day/night writes Lighting itself, so these are applied after it every frame and
	-- stop the moment they're switched off (the game puts its own values back on its next update)
	local fogSaved, atmoSaved = nil, {}
	local bindName = "abel_light_" .. randomName()
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value + 2, function()
		if GS.fullbright then
			Lighting.Ambient = Color3.fromRGB(170, 170, 170)
			Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
			if Lighting.Brightness < 2 then Lighting.Brightness = 2 end
		end
		if GS.noFog then
			if fogSaved == nil then fogSaved = Lighting.FogEnd end
			Lighting.FogEnd = 1e6
			for _, a in ipairs(Lighting:GetChildren()) do
				if a:IsA("Atmosphere") then
					if atmoSaved[a] == nil then atmoSaved[a] = a.Density end
					a.Density = 0
				end
			end
		elseif fogSaved ~= nil then
			Lighting.FogEnd = fogSaved
			fogSaved = nil
			for a, d in pairs(atmoSaved) do pcall(function() a.Density = d end) end
			table.clear(atmoSaved)
		end
	end)
	local alive = true
	task.spawn(function()
		while alive do
			pcall(applyWorld)
			task.wait(1)
		end
	end)
	root:add(function()
		alive = false
		tc:Disconnect()
		pcall(function() RunService:UnbindFromRenderStep(bindName) end)
		handBack("EnvDebugTime", nil)
		handBack("EnvDebugWeather", nil)
		handBack("ServerTraffic", serverTraffic)
		if fogSaved ~= nil then Lighting.FogEnd = fogSaved end
		for a, d in pairs(atmoSaved) do pcall(function() a.Density = d end) end
	end)
end

------------------------------------------------------------------------------------------------ camera
-- Field of view and hold-to-zoom. The game's cameras set camera.FieldOfView themselves (often every frame),
-- so Abel listens for the FOV changing and puts its value on top straight away, and a render step animates
-- the zoom. With both off, the camera is left alone.
do
	GS.fovOn, GS.fov, GS.zoom, GS.zoomAmount, GS.zoomKey = false, 90, false, 3, "B"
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
	local bindName = "abel_cam_" .. randomName()
	RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value + 5, function(dt)
		local cam = Workspace.CurrentCamera
		if not cam then return end
		if cam ~= camRef then watch() end
		local key = Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.B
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

------------------------------------------------------------------------------------------------ traffic, HUD, FPS
do
	-- drive through traffic: traffic cars (tagged RacerTraffic) are simulated on your side, so turning off
	-- their collision on your side lets your car pass through them. Put back when switched off.
	GS.ghostTraffic, GS.hideHud, GS.fpsCapOn, GS.fpsCap = false, false, false, 144
	local ghosted = setmetatable({}, { __mode = "k" })   -- part -> its CanCollide before
	local hudOff = setmetatable({}, { __mode = "k" })    -- ScreenGui -> true while we hid it
	local fpsSet = false
	local function step()
		if GS.ghostTraffic then
			for _, m in ipairs(CollectionService:GetTagged("RacerTraffic")) do
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") and d.CanCollide then ghosted[d] = true; d.CanCollide = false end
				end
			end
		elseif next(ghosted) then
			for d in pairs(ghosted) do pcall(function() d.CanCollide = true end) end
			table.clear(ghosted)
		end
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
		GS.ghostTraffic, GS.hideHud, GS.fpsCapOn = false, false, false
		pcall(step)
	end)
end

------------------------------------------------------------------------------------------------ players
-- Every player carries public stats as attributes: HwCash, OwnedCars, RaceTier, HwDistance (m), HwTime (s),
-- HwLaps, and Where - their live position, even when they're too far away to be loaded in.
do
	GS.espFar = true
	local markGui = hidden("ScreenGui", { IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 985 })
	root:add(markGui)
	local marks = {}
	local function label(i)
		local l = marks[i]
		if not l then
			l = Instance.new("TextLabel")
			l.AnchorPoint, l.Size, l.BackgroundTransparency = Vector2.new(0.5, 1), UDim2.fromOffset(200, 30), 1
			l.Font, l.TextSize, l.TextColor3, l.TextStrokeTransparency, l.RichText = Enum.Font.GothamMedium, 12, Color3.fromRGB(255, 190, 140), 0.45, true
			l.Parent = markGui
			marks[i] = l
		end
		return l
	end
	-- far players: a marker on screen at their reported position when their car isn't loaded near you
	local hb = RunService.RenderStepped:Connect(function()
		local n = 0
		if GS.esp and GS.espFar then
			local cam = Workspace.CurrentCamera
			local near = {}
			for _, m in ipairs(CollectionService:GetTagged("RacerCar")) do
				local uid = m:GetAttribute("Owner")
				if uid then near[uid] = true end
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LocalPlayer and not near[plr.UserId] then
					local where = plr:GetAttribute("Where")
					if typeof(where) == "Vector3" then
						local d = (where - cam.CFrame.Position).Magnitude * M_PER_STUD
						if d <= GS.espRange * 4 then
							local sp, on = cam:WorldToViewportPoint(where)
							if on then
								n += 1
								local l = label(n)
								l.Position = UDim2.fromOffset(sp.X, sp.Y)
								l.Text = "<b>" .. plr.DisplayName .. "</b>\n" .. (d >= 1000 and string.format("%.1f km", d / 1000) or (math.floor(d) .. " m"))
								l.Visible = true
							end
						end
					end
				end
			end
		end
		for i = n + 1, #marks do marks[i].Visible = false end
	end)
	root:add(hb)

	GF.playerNames = function()
		local out = {}
		for _, plr in ipairs(Players:GetPlayers()) do if plr ~= LocalPlayer then out[#out + 1] = plr.Name end end
		table.sort(out, function(a, b) return a:lower() < b:lower() end)
		return out
	end
	GF.selected = nil
	local function sel() return GF.selected and Players:FindFirstChild(GF.selected) end
	local function money(v) return type(v) == "number" and ("$" .. tostring(math.floor(v)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) or "-" end
	GF.money = money
	GF.statOf = function(plr, what)
		if not plr then return "-" end
		local a = function(k) return plr:GetAttribute(k) end
		if what == "cash" then return money(a("HwCash")) end
		if what == "cars" then
			local c = a("OwnedCars")
			if type(c) ~= "string" or c == "" then return "-" end
			local list = string.split(c, ",")
			return #list .. ": " .. table.concat(list, ", "):lower()
		end
		if what == "tier" then return tostring(a("RaceTier") or "-") end
		if what == "dist" then local v = a("HwDistance"); return type(v) == "number" and string.format("%.1f km", v / 1000) or "-" end
		if what == "time" then local v = a("HwTime"); return type(v) == "number" and string.format("%dh %02dm", v // 3600, (v % 3600) // 60) or "-" end
		if what == "laps" then return tostring(a("HwLaps") or "-") end
		if what == "where" then
			local w = a("Where")
			local cam = Workspace.CurrentCamera
			if typeof(w) ~= "Vector3" or not cam then return "-" end
			local d = (w - cam.CFrame.Position).Magnitude * M_PER_STUD
			return (d >= 1000 and string.format("%.1f km", d / 1000) or (math.floor(d) .. " m")) .. (a("WhereSeated") and " · driving" or " · on foot")
		end
		return "-"
	end
	GF.selStat = function(what) return GF.statOf(sel(), what) end

	-- spectate: the camera follows their car (or them on foot) while they're loaded near you
	local spectating
	GF.spectate = function()
		local plr = sel()
		if not plr then error("pick a player first") end
		local cam = Workspace.CurrentCamera
		local subject
		for _, m in ipairs(CollectionService:GetTagged("RacerCar")) do
			if m:GetAttribute("Owner") == plr.UserId then subject = m:FindFirstChild("Root") or m.PrimaryPart end
		end
		if not subject and plr.Character then subject = plr.Character:FindFirstChildOfClass("Humanoid") end
		if not subject then error(plr.DisplayName .. " isn't loaded near you - teleport closer first") end
		spectating = spectating or cam.CameraSubject
		cam.CameraSubject = subject
	end
	GF.stopSpectate = function()
		if spectating then
			local cam = Workspace.CurrentCamera
			local ch = LocalPlayer.Character
			cam.CameraSubject = (spectating.Parent and spectating) or (ch and ch:FindFirstChildOfClass("Humanoid")) or cam.CameraSubject
			spectating = nil
		end
	end
	root:add(function() pcall(GF.stopSpectate) end)
end

------------------------------------------------------------------------------------------------ teleport
-- Moves your car if you're driving (the car is simulated on your side and the game sends its position),
-- otherwise your character. The server may pull you back from a long jump.
do
	local function moveTo(pos)
		local seat = GF.driverSeat and GF.driverSeat()
		local car = seat and seat.Parent
		local target = pos + Vector3.new(0, 4, 0)
		if car and car:IsA("Model") then
			local rootPart = car:FindFirstChild("Root") or car.PrimaryPart
			if rootPart then
				rootPart.AssemblyLinearVelocity = Vector3.zero
				rootPart.AssemblyAngularVelocity = Vector3.zero
			end
			local look = rootPart and rootPart.CFrame.LookVector or Vector3.new(0, 0, -1)
			car:PivotTo(CFrame.lookAt(target, target + Vector3.new(look.X, 0, look.Z)))
			return
		end
		local ch = LocalPlayer.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if not hrp then error("no character") end
		hrp.CFrame = CFrame.new(target)
	end
	GF.teleportTo = moveTo
	-- the game's own places, by tag
	GF.SITES = { { "Highway", "HighwayPad" }, { "Garage", "GarageSite" }, { "Hub", "HubSite" }, { "Warehouse", "WarehouseSite" } }
	GF.goSite = function(tag)
		local list = CollectionService:GetTagged(tag)
		local obj = list[1]
		if not obj then error("not loaded yet - try again closer to it") end
		local pos = obj:IsA("BasePart") and obj.Position or (obj:IsA("Model") and obj:GetPivot().Position) or nil
		if not pos then error("can't find where it is") end
		moveTo(pos)
	end
	GF.goPlayer = function()
		local plr = GF.selected and Players:FindFirstChild(GF.selected)
		if not plr then error("pick a player first") end
		local where = plr:GetAttribute("Where")
		if typeof(where) ~= "Vector3" then error("their position isn't known") end
		moveTo(where + Vector3.new(8, 0, 8))
	end
	-- your own waypoints (saved with your settings)
	GS.wp1, GS.wp2, GS.wp3 = "", "", ""
	local function here()
		local seat = GF.driverSeat and GF.driverSeat()
		local p = seat and seat.Parent and seat.Parent:GetPivot().Position
		if not p then
			local ch = LocalPlayer.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			p = hrp and hrp.Position
		end
		return p
	end
	GF.saveWaypoint = function(i)
		local p = here()
		if not p then error("no position") end
		GS["wp" .. i] = string.format("%.1f,%.1f,%.1f", p.X, p.Y, p.Z)
		if GF.markDirty then GF.markDirty() end
	end
	GF.goWaypoint = function(i)
		local v = GS["wp" .. i]
		local x, y, z = string.match(v or "", "^(-?[%d%.]+),(-?[%d%.]+),(-?[%d%.]+)$")
		if not x then error("waypoint " .. i .. " is empty - save one first") end
		moveTo(Vector3.new(tonumber(x), tonumber(y), tonumber(z)))
	end
	GF.waypointText = function(i)
		local v = GS["wp" .. i]
		return (v and v ~= "") and v or "empty"
	end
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

	-- settings: GardenOfEden/abel/config.json in the executor workspace, loaded on start, auto-saved
	local CONFIG_FILE = CACHE .. "/abel/config.json"
	GF.saveConfig = function()
		local out = { game = {}, keys = { menu = CFG.MenuKey.Name, esp = CFG.ToggleKey.Name } }
		for k, v in pairs(GS) do
			if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out.game[k] = v end
		end
		if isfolder and makefolder then
			if not isfolder(CACHE) then makefolder(CACHE) end
			if not isfolder(CACHE .. "/abel") then makefolder(CACHE .. "/abel") end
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
		if GF.applyCar then GF.applyCar() end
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


-- Car: engine power, grip, brakes and nitrous on the car you're driving
local function buildCar(cols)
	local eh = Card(cols[1], "Engine & Handling", 1)
	ToggleRow(eh, 1, true, "Engine Power", "More torque at every rpm (the engine's own torque table)", GS.powerOn,
		function(v) GS.powerOn = v; GF.applyCar() end)
	SliderRow(eh, 2, false, { "Power (x)", 1, 3, GS.power, "", 2 }, GS.power, function(v) GS.power = v; GF.applyCar() end)
	ToggleRow(eh, 3, false, "Grip", "More tyre grip, for corners and launches", GS.gripOn, function(v) GS.gripOn = v; GF.applyCar() end)
	SliderRow(eh, 4, false, { "Grip (x)", 1, 2, GS.grip, "", 2 }, GS.grip, function(v) GS.grip = v; GF.applyCar() end)
	ToggleRow(eh, 5, false, "Brakes", "Stronger brakes", GS.brakesOn, function(v) GS.brakesOn = v; GF.applyCar() end)
	SliderRow(eh, 6, false, { "Brakes (x)", 1, 3, GS.brakes, "", 2 }, GS.brakes, function(v) GS.brakes = v; GF.applyCar() end)
	ToggleRow(eh, 7, false, "Infinite Nitrous", "The bottle never empties (cars that have nitrous)", GS.nitro, function(v) GS.nitro = v end)

	local hx = Card(cols[1], "Handling Extras", 2)
	ToggleRow(hx, 1, true, "Drift Mode", "The car's own drift setup (cars that have one)", GS.drift, function(v) GS.drift = v; GF.applyCar() end)
	ToggleRow(hx, 2, false, "No Off-road Slowdown", "Grass, gravel and leaving the road don't slow you", GS.noOffroad, function(v) GS.noOffroad = v; GF.applyCar() end)
	ToggleRow(hx, 3, false, "Handbrake", "Stronger handbrake for slides", GS.handbrakeOn, function(v) GS.handbrakeOn = v; GF.applyCar() end)
	SliderRow(hx, 4, false, { "Handbrake (x)", 1, 3, GS.handbrake, "", 2 }, GS.handbrake, function(v) GS.handbrake = v; GF.applyCar() end)

	local ae = Card(cols[2], "Aero & Nitrous", 2)
	ToggleRow(ae, 1, true, "Air Drag", "Less drag = a higher top speed", GS.dragOn, function(v) GS.dragOn = v; GF.applyCar() end)
	SliderRow(ae, 2, false, { "Drag (x, lower = faster)", 0.2, 1, GS.drag, "", 2 }, GS.drag, function(v) GS.drag = v; GF.applyCar() end)
	ToggleRow(ae, 3, false, "Downforce", "More grip at speed", GS.downforceOn, function(v) GS.downforceOn = v; GF.applyCar() end)
	SliderRow(ae, 4, false, { "Downforce (x)", 1, 4, GS.downforce, "", 2 }, GS.downforce, function(v) GS.downforce = v; GF.applyCar() end)
	ToggleRow(ae, 5, false, "Nitrous Power", "A stronger shot", GS.nosPowerOn, function(v) GS.nosPowerOn = v; GF.applyCar() end)
	SliderRow(ae, 6, false, { "Nitrous Power (x)", 1, 3, GS.nosPower, "", 2 }, GS.nosPower, function(v) GS.nosPower = v; GF.applyCar() end)
	ToggleRow(ae, 7, false, "Fast Nitrous Refill", "The bottle refills in about a second", GS.nosRefill, function(v) GS.nosRefill = v; GF.applyCar() end)
	ToggleRow(ae, 8, false, "No Visible Damage", "Keep the car clean (damage is only looks)", GS.noDamage, function(v) GS.noDamage = v end)

	local st = Card(cols[2], "Your Car", 1)
	StatusRow(st, 1, true, "Car", 0.5, function() return GF.carName() or "not driving" end)
	StatusRow(st, 2, false, "Speed", 0.2, function()
		local k = GF.speedKmh()
		if type(k) ~= "number" then return "-" end
		return math.floor(k) .. " km/h  ·  " .. math.floor(k / 1.609) .. " mph"
	end)
	StatusRow(st, 3, false, "Status", 0.5, function() return GF.carStatus() end)
	SubLabel(st, 4, "Changes apply to the car you're driving, within half a second, and again after a respawn or a tune change. Switching one off puts the stock value back. The car is simulated on your side and sent to the server, which may check what's believable, so big numbers are the riskier ones.")
end

-- Visuals: other players' cars
local function buildVisuals(cols)
	local pc = Card(cols[1], "Player Cars", 1)
	ToggleRow(pc, 1, true, "Car ESP", "Highlight other players' cars (" .. CFG.ToggleKey.Name .. ")", GS.esp, GF.setEsp, "esp")
	ToggleRow(pc, 2, false, "Through Walls", "Off: only where you could see them", GS.espWalls, function(v) GS.espWalls = v end)
	SliderRow(pc, 3, false, { "Range (m)", 100, 5000, GS.espRange, "", 0 }, GS.espRange, function(v) GS.espRange = v end)
	StatusRow(pc, 4, false, "Highlighted", 0.5, function()
		local n, total = GF.espCount()
		return GS.esp and (n .. " / " .. total .. " cars") or ("off  ·  " .. total .. " cars")
	end)

	local tg = Card(cols[2], "Tag", 1)
	ToggleRow(tg, 1, true, "Name", "The driver's name", GS.espName, function(v) GS.espName = v end)
	ToggleRow(tg, 2, false, "Car", "Which car it is", GS.espCar, function(v) GS.espCar = v end)
	ToggleRow(tg, 3, false, "Distance", "How far away, in metres", GS.espDist, function(v) GS.espDist = v end)
	ToggleRow(tg, 4, false, "Speed", "How fast they're going, in km/h", GS.espSpeed, function(v) GS.espSpeed = v end)
end

-- World: time, weather, traffic and lighting (only what you see)
local function buildWorld(cols)
	local tw = Card(cols[1], "Time & Weather", 1)
	ToggleRow(tw, 1, true, "Lock Time of Day", "Keep the clock at the time below", GS.timeOn, function(v) GS.timeOn = v; GF.applyWorld() end)
	SliderRow(tw, 2, false, { "Clock Time (0 - 24h)", 0, 24, GS.time, "", 1 }, GS.time, function(v) GS.time = v; GF.applyWorld() end)
	DropRow(tw, 3, false, "Weather", GF.WEATHERS, GS.weather, function(v) GS.weather = v; GF.applyWorld() end, 160)
	SubLabel(tw, 4, "These use the game's own time and weather switches, set on your side: nobody else sees the change.")

	local li = Card(cols[1], "Lighting", 2)
	ToggleRow(li, 1, true, "Fullbright", "Bright everywhere, even at night", GS.fullbright, function(v) GS.fullbright = v end)
	ToggleRow(li, 2, false, "No Fog", "See all the way to the horizon", GS.noFog, function(v) GS.noFog = v end)

	local tr = Card(cols[2], "Traffic", 1)
	ToggleRow(tr, 1, true, "Set Traffic", "Change how much traffic you drive through", GS.trafficOn, function(v) GS.trafficOn = v; GF.applyWorld() end)
	SliderRow(tr, 2, false, { "Traffic Density (0 - 1)", 0, 1, GS.traffic, "", 2 }, GS.traffic, function(v) GS.traffic = v; GF.applyWorld() end)
	ToggleRow(tr, 3, false, "Drive Through Traffic", "Traffic cars don't collide with you (only on your side)", GS.ghostTraffic, function(v) GS.ghostTraffic = v; GF.applyMisc() end)
	SubLabel(tr, 4, "Traffic is simulated on your side. The game pays less for driving in light traffic and nothing with none, so lowering it may cost you cash and level progress.")
end

-- Camera: field of view and zoom
local function buildCamera(cols)
	local fv = Card(cols[1], "Field of View", 1)
	ToggleRow(fv, 1, true, "Set Field of View", "Keep the camera at the angle below", GS.fovOn, function(v) GS.fovOn = v end)
	SliderRow(fv, 2, false, { "Field of View (degrees)", 40, 120, GS.fov, "", 0 }, GS.fov, function(v) GS.fov = v end)

	local zm = Card(cols[2], "Zoom", 1)
	ToggleRow(zm, 1, true, "Zoom", "Hold the zoom key to zoom in", GS.zoom, function(v) GS.zoom = v end)
	SliderRow(zm, 2, false, { "Zoom Amount (x)", 1.5, 8, GS.zoomAmount, "", 1 }, GS.zoomAmount, function(v) GS.zoomAmount = v end)
	KeyRow(zm, 3, false, "Zoom Key", "Hold to zoom", function() return Enum.KeyCode[GS.zoomKey] or Enum.KeyCode.B end,
		function(k) GS.zoomKey = k.Name end)
end

-- Misc: keys, session, server and settings
local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "Car ESP Key", "Turns the car ESP on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[1], "Session", 2)
	ToggleRow(se, 1, true, "Anti-AFK", "Stops Roblox's 20-minute idle kick", GS.antiAfk, function(v) GS.antiAfk = v end)
	ToggleRow(se, 2, false, "Hide Game HUD", "Hide the game's screens (Abel stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 3, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 4, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)

	local me = Card(cols[1], "You", 3)
	StatusRow(me, 1, true, "Cash", 1, function() return GF.statOf(LocalPlayer, "cash") end)
	StatusRow(me, 2, false, "Distance Driven", 2, function() return GF.statOf(LocalPlayer, "dist") end)
	StatusRow(me, 3, false, "Time Driving", 2, function() return GF.statOf(LocalPlayer, "time") end)
	StatusRow(me, 4, false, "Daily Bonus", 2, function() return LocalPlayer:GetAttribute("DailyBonusReady") and "ready to claim" or "not yet" end)
	StatusRow(me, 5, false, "Challenges", 2, function() return LocalPlayer:GetAttribute("ChallengesClaimable") and "rewards to claim" or "nothing to claim" end)

	local sv = Card(cols[2], "Server", 1)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local cf = Card(cols[2], "Settings", 2)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	ToggleRow(cf, 2, false, "Auto-save", "Save every change automatically", GS.autoSave, function(v) GS.autoSave = v end)
	SubLabel(cf, 3, "Saved settings load automatically every time Abel starts.")
end

-- Players: who's here, their stats, spectate and teleport to them
local function buildPlayers(cols)
	local names = GF.playerNames()
	if not GF.selected or not table.find(names, GF.selected) then GF.selected = names[1] end
	local pk = Card(cols[1], "Player", 1)
	if #names == 0 then
		SubLabel(pk, 1, "Nobody else is in this server.")
	else
		DropRow(pk, 1, true, "Player", names, GF.selected, function(v) GF.selected = v end, 210)
		ButtonRow(pk, 2, { { "Spectate", "play", true, GF.spectate }, { "Stop", "x", false, GF.stopSpectate } })
		ButtonRow(pk, 3, { { "Teleport to Them", "user", true, GF.goPlayer } })
		SubLabel(pk, 4, "The list is read when you open this tab. Spectate needs them loaded near you; teleport uses their live position.")
	end
	local ps = Card(cols[2], "Their Stats", 1)
	StatusRow(ps, 1, true, "Cash", 1, function() return GF.selStat("cash") end)
	StatusRow(ps, 2, false, "Where", 0.5, function() return GF.selStat("where") end)
	StatusRow(ps, 3, false, "Race Tier", 2, function() return GF.selStat("tier") end)
	StatusRow(ps, 4, false, "Distance Driven", 2, function() return GF.selStat("dist") end)
	StatusRow(ps, 5, false, "Time Driving", 2, function() return GF.selStat("time") end)
	StatusRow(ps, 6, false, "Laps", 2, function() return GF.selStat("laps") end)
	StatusRow(ps, 7, false, "Cars", 2, function() return GF.selStat("cars") end)

	local fp = Card(cols[1], "Map Markers", 2)
	ToggleRow(fp, 1, true, "Far Players", "With the car ESP on: a marker for players too far away to be loaded", GS.espFar, function(v) GS.espFar = v end)
end

-- Teleport: the game's places and your own waypoints
local function buildTeleport(cols)
	local pl = Card(cols[1], "Places", 1)
	local defs = {}
	for _, site in ipairs(GF.SITES) do defs[#defs + 1] = { site[1], "server", false, function() GF.goSite(site[2]) end } end
	ButtonRow(pl, 1, { defs[1], defs[2] })
	ButtonRow(pl, 2, { defs[3], defs[4] })
	SubLabel(pl, 3, "Moves your car if you're driving, otherwise you. A place has to be loaded (drive towards it once). The server may pull you back from a long jump.")

	local wp = Card(cols[2], "Waypoints", 1)
	for i = 1, 3 do
		ButtonRow(wp, i * 2 - 1, { { "Save " .. i, "save", false, function() GF.saveWaypoint(i) end }, { "Go to " .. i, "play", true, function() GF.goWaypoint(i) end } })
		StatusRow(wp, i * 2, false, "Waypoint " .. i, 1, function() return GF.waypointText(i) end)
	end
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "car", icon = "gauge", name = "Car", desc = "Power, grip, brakes, drift, top speed, downforce, nitrous and damage on the car you're driving.", build = buildCar },
	{ id = "visuals", icon = "scan", name = "Visuals", desc = "Other players' cars: highlight, name, car, distance and speed.", build = buildVisuals },
	{ id = "players", icon = "user", name = "Players", desc = "Everyone's stats, spectate them, teleport to them, far-player markers.", build = buildPlayers },
	{ id = "teleport", icon = "server", name = "Teleport", desc = "The game's places and your own saved waypoints.", build = buildTeleport },
	{ id = "world", icon = "monitor", name = "World", desc = "Time, weather, traffic, drive-through traffic and lighting, on your side only.", build = buildWorld },
	{ id = "camera", icon = "sliders-horizontal", name = "Camera", desc = "Field of view and hold-to-zoom.", build = buildCamera },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, anti-AFK, HUD, frame rate, your stats, server and saved settings.", build = buildMisc },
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
