-- Garden of Eden / Enos (ore tycoon, PlaceId 126642046443487)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Enos's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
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
elog("---- Enos started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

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
local GAME_TITLE = "ORE TYCOON"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = string.upper(info.Name) end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Enos] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Enos makes is placed where the game's own scripts can look.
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
if type(GENV.__enos_unload) == "function" then pcall(GENV.__enos_unload) end
do
	local function unload() root:clean() end
	GENV.__enos_unload = unload
	root:add(function() if GENV.__enos_unload == unload then GENV.__enos_unload = nil end end)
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
text({ Text = "Enos.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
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
local title = text({ Text = "Enos.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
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
local mini = text({ Text = "Enos.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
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
-- Enos: an ore-factory tycoon (droppers, upgraders, furnaces; Reincarnate / Ascend), built from a dump of it
-- (tools/dumper.lua). What the game does that matters here:
--  * Everything the client asks the server goes through one module, ReplicatedStorage.Libraries.Communicator,
--    by name ("Reincarnate", "LoadBlueprint", "OpenGift"...). Each request carries the next number of a random
--    sequence the server checks, and the module refuses callers it doesn't like. So Enos never fires the remotes
--    itself: it asks the game's own Communicator, from its own worker thread, exactly as the game's buttons do.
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
		return math.floor(s / 86400) .. " days"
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
-- The game's Communicator only works for callers it trusts and for calls made in order, so every request goes
-- through one worker thread started now. Buttons in the window only put a job on its list.
do
	local jobs = {}
	-- How requests are sent. The game's Communicator runs a check (badCaller) on whoever calls its functions: it loads
	-- the module again with the game's own require and looks at the calling function's source. From an executor thread
	-- that check fails, and when it fails it skips a number of the request sequence the client shares with the server
	-- and silently kills the call. From then on every request carries a wrong number, the game's own buttons
	-- (Appraise...) included, and the server ignores them or moves you to another server. So Enos never calls the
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
	-- Game code that Enos runs on its own threads (the minigame start) still sends through the Communicator's check.
	-- That works only if the game's require works from an executor thread, which is tried here once (a harmless load
	-- of an already loaded module). Unknown counts as no.
	local commScript
	pcall(function() commScript = ReplicatedStorage.Libraries.Communicator end)
	E.threadCanRequire = (function()
		local okEnv, env = pcall(function() return getrenv and getrenv() end)
		local req = okEnv and type(env) == "table" and rawget(env, "require")
		if type(req) ~= "function" or not commScript then return nil end
		return (pcall(req, commScript))
	end)()
	elog("game code from Enos's threads can send: " .. tostring(E.threadCanRequire))
	E.safeToCall = function()
		if not E.Net.ok then return false, E.Net.why end
		return true
	end
	-- called on the worker only
	E.call = function(name, ...)
		local r1, r2 = E.Net.invoke(name, ...)
		return r1, r2
	end
	-- ids of everything on your base (or your event-world plot), as the game's Withdraw button collects them
	E.baseItemIds = function()
		local folder
		local okW, plot = pcall(function()
			local W = require(game:GetService("ReplicatedFirst").Client.Libraries.Worlds)
			return W.Current() and W.CurrentPlot() or nil
		end)
		if okW and plot then folder = plot:FindFirstChild("Items")
		else
			local b = E.base()
			folder = b and b:FindFirstChild("Items")
		end
		local out = {}
		for _, c in ipairs(folder and folder:GetChildren() or {}) do
			local v = c:GetAttribute("Id")
			if v ~= nil then out[#out + 1] = v end
		end
		return out
	end
	-- Automatic requests are paced (one a second at most, 20 a minute), a request the game keeps refusing waits
	-- longer each time (up to 5 minutes), and nothing automatic runs in the first 15 seconds after loading.
	-- Button presses (jobs) skip the pacing and back-off.
	local startedAt, lastSent, recent, backoff = os.clock(), -10, {}, {}
	E.manual = false
	-- requests that are a timed exchange with the server keep their own pace (fishing: cast, hook, sell)
	local TIMED = { WinterFish = true }
	E.quiet = function() return os.clock() - startedAt < 15 end
	GF.netText = "-"
	E.request = function(name, ...)
		if not E.Comm then return false, "the game's network module wasn't found" end
		local now = os.clock()
		local paced = not (E.manual or TIMED[name])
		if paced then
			local b = backoff[name]
			if E.quiet() or (b and now < b.at) or now - lastSent < 1 then return false, "waiting" end
			while recent[1] and now - recent[1] > 60 do table.remove(recent, 1) end
			if #recent >= 20 then GF.netText = "paused: 20 automatic requests this minute" return false, "waiting" end
		end
		local safe, why = E.safeToCall()
		if not safe then GF.netText = "requests off: " .. why; elog("request skipped (" .. name .. "): " .. why) return false, why end
		lastSent = now
		recent[#recent + 1] = now
		local ok, a, b = pcall(E.call, name, ...)
		if not ok then elog(name .. " failed: " .. tostring(a)) end
		if paced then
			if ok and a then backoff[name] = nil
			else
				local wait = math.min(((backoff[name] and backoff[name].wait) or 2.5) * 2, 300)
				backoff[name] = { wait = wait, at = now + wait }
			end
		end
		GF.netText = ("%d automatic request%s in the last minute"):format(#recent, #recent == 1 and "" or "s")
		return ok and a, ok and b or a
	end
	GF.queue = function(fn) jobs[#jobs + 1] = fn end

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

	E.ticks = {}                                          -- functions the worker runs every second
	local alive = true
	task.spawn(function()
		while alive do
			local now = os.clock()
			pcall(E.sample, now)
			while jobs[1] and alive do
				local job = table.remove(jobs, 1)
				E.manual = true
				local ok, err = pcall(job)
				E.manual = false
				if not ok then elog("job failed: " .. tostring(err)) end
			end
			for _, t in ipairs(E.quiet() and {} or E.ticks) do
				local ok, err = pcall(t, now)
				if not ok then elog("auto failed: " .. tostring(err)) end
			end
			task.wait(1)
		end
	end)
	root:add(function() alive = false end)
end

------------------------------------------------------------------------------------------------ farming: reincarnate, blueprint, ascend
do
	GS.autoRein, GS.minSkips, GS.loadBp, GS.bpSlot, GS.autoAscend, GS.bpBuy = false, 0, true, 1, false, true
	GF.reinText, GF.reinCount = "-", 0
	local lastTry = -100
	E.canReincarnate = function()
		local money, price = E.money(), E.price()
		local lm, lp = E.lg(money), E.lg(price)
		return lm ~= nil and lp ~= nil and lm >= lp, price
	end
	E.reincarnate = function(why)
		lastTry = os.clock()
		local before = E.life()
		local ok = E.request("Reincarnate")
		if not ok then GF.reinText = "the game said no"; return false end
		GF.reinCount += 1
		GF.reinText = ("%s: life %s to %s"):format(why, E.short(before), E.short(E.life()))
		if GS.loadBp then
			task.wait(2)
			if GS.bpBuy then E.request("PurchaseBlueprintItems", math.floor(GS.bpSlot)) end
			local got = E.request("LoadBlueprint", math.floor(GS.bpSlot))
			GF.reinText ..= got and (", blueprint " .. math.floor(GS.bpSlot) .. " loaded") or ", blueprint didn't load"
		end
		return true
	end
	table.insert(E.ticks, function(now)
		if not (E.Data and E.Prog and E.base()) then return end
		if GS.autoRein and now - lastTry > 6 then
			local can = E.canReincarnate()
			if can and E.skips() >= math.min(GS.minSkips, E.skipCap()) then E.reincarnate("auto") end
		end
		if GS.autoAscend and now - lastTry > 6 and E.life() >= E.ascendPrice() then
			lastTry = now
			local ok = E.request("Ascend")
			GF.reinText = ok and ("ascended to " .. E.ascension()) or "ascend refused"
		end
	end)
	GF.reincarnateNow = function() GF.queue(function()
		if not E.canReincarnate() then GF.reinText = "not enough money yet" return end
		E.reincarnate("by hand")
	end) end
	GF.buyBlueprintNow = function() GF.queue(function()
		local got = E.request("PurchaseBlueprintItems", math.floor(GS.bpSlot))
		GF.reinText = got and ("bought what blueprint " .. math.floor(GS.bpSlot) .. " was missing") or "nothing bought (nothing missing, or not enough money)"
	end) end
	GF.withdrawBase = function() GF.queue(function()
		local ids = E.baseItemIds()
		if #ids == 0 then GF.reinText = "nothing on your base to withdraw" return end
		local safe, why = E.safeToCall()
		if not safe then GF.reinText = "requests off: " .. why return end
		E.Net.send("WithdrawItem", ids)
		GF.reinText = ("%d item%s withdrawn to your inventory"):format(#ids, #ids == 1 and "" or "s")
	end) end
	GF.loadBlueprintNow = function() GF.queue(function()
		local got = E.request("LoadBlueprint", math.floor(GS.bpSlot))
		GF.reinText = got and ("blueprint " .. math.floor(GS.bpSlot) .. " loaded") or "blueprint didn't load (empty slot, or not on your base)"
	end) end
	GF.lifeLine = function()
		if not E.Data then return "-" end
		return ("Life %s  ·  Ascension %s"):format(E.short(E.life()), E.short(E.ascension()))
	end
	GF.moneyLine = function()
		local r = E.rate()
		return E.short(E.money()) .. (r and r > 0 and ("  ·  %s/s"):format(E.short(r)) or "")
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
	GS.autoGift, GS.autoBoxes = false, false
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
		local b = E.boxes()[1]
		if not b then return false end
		boxTry = os.clock()
		local ok = E.request("Unbox", b.name)
		GF.rewardText = ok and ("opened a %s box"):format(tostring(b.name)) or ("couldn't open %s"):format(tostring(b.name))
		return ok
	end
	table.insert(E.ticks, function(now)
		if not (E.Data and E.base()) then return end
		if GS.autoGift and now - giftTry > 60 and E.giftReady() then E.claimGift() end
		if GS.autoBoxes and now - boxTry > 3 then E.openOne() end
	end)
	GF.claimGiftNow = function() GF.queue(function()
		if not E.giftReady() then GF.rewardText = "today's gift is already claimed" return end
		E.claimGift()
	end) end
	GF.openAllNow = function() GF.queue(function()
		local n = 0
		while n < 100 and E.openOne() do n += 1; task.wait(1.5) end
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
		if currency == "Money" then return GS.upgMoney end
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
	E.buyUpgrade = function()
		for _, u in ipairs(E.upgrades()) do
			if u.afford and u.allowed then
				lastBuy = os.clock()
				local ok = E.request("Upgrades", u.id)
				GF.upgText = (ok and "bought " or "refused: ") .. u.title .. " " .. (u.level + 1)
				return ok
			end
		end
		return false
	end
	table.insert(E.ticks, function(now)
		if GS.autoUpg and E.Upgrades and E.base() and now - lastBuy > 1.5 then E.buyUpgrade() end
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
	GF.walletLine = function(currency) return function() return E.short(E.wallet(currency)) end end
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
	GF.boxCostLine = function()
		local ok, b = pcall(function() return E.Boxes.GetBoxMap()[GS.boxPick] end)
		return ok and type(b) == "table" and b.Cost and (E.short(b.Cost) .. " Cosmite") or "-"
	end
end

------------------------------------------------------------------------------------------------ crafting, salvage
-- Libraries.Recipes: item -> { Recipe = { { item, how many } } }. Craft(item, count) is the craft button.
-- SalvageAll() is the game's salvage-everything: one of each and anything placed is kept.
do
	GS.autoCraft, GS.craftNewOnly, GS.salvageArmed = false, true, false
	GF.craftText, GF.salvageText = "-", "-"
	E.craftable = function()
		local out = {}
		for id, r in pairs(E.Recipes or {}) do
			if type(r) == "table" and type(r.Recipe) == "table" and #r.Recipe > 0 then
				local n = math.huge
				for _, need in ipairs(r.Recipe) do
					local want = tonumber(need[2]) or 1
					n = math.min(n, math.floor(E.owned(tostring(need[1])) / math.max(want, 1)))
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
	local lastCraft = -100
	E.craftOne = function()
		local c = E.craftable()[1]
		if not c then return false end
		lastCraft = os.clock()
		local ok = E.request("Craft", c.id, 1)
		GF.craftText = (ok and "crafted " or "couldn't craft ") .. name(c.id)
		return ok
	end
	table.insert(E.ticks, function(now)
		if GS.autoCraft and E.Recipes and E.base() and now - lastCraft > 2 then E.craftOne() end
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
		if GS.autoMile and E.Milestones and now - lastTry > 3 then E.claimMilestone(now) end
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
	GS.stormGifts, GS.autoHandIn = false, false
	GF.eventText = "-"
	-- storm gifts open by themselves once you're within 7 studs (Storm.lua): visit each, then go back
	E.stormGifts = function()
		local f = Workspace:FindFirstChild("GiftStorm")
		return f and f:GetChildren() or {}
	end
	local home, visited = nil, setmetatable({}, { __mode = "k" })
	local lastVisit, lastHandIn = -100, -100
	table.insert(E.ticks, function(now)
		local rootPart, ch = E.root()
		if GS.stormGifts and rootPart and now - lastVisit > 1.2 then
			local nextGift
			for _, g in ipairs(E.stormGifts()) do
				if not visited[g] or now - visited[g] > 8 then nextGift = g; break end
			end
			local p = nextGift and E.partOf(nextGift)
			if p then
				home = home or rootPart.CFrame
				visited[nextGift], lastVisit = now, now
				ch:PivotTo(CFrame.new(p.Position + Vector3.new(0, 3, 0)))
				GF.eventText = "opening a storm gift"
			elseif home then
				ch:PivotTo(home)
				home = nil
				GF.eventText = "storm gifts done, back where you were"
			end
		end
		if GS.autoHandIn and now - lastHandIn > 30 and bit32.band(tonumber(E.getU("Winter", "NotebookFound")) or 0, bit32.bnot(tonumber(E.getU("Winter", "NotebookGiven")) or 0)) ~= 0 then
			lastHandIn = now
			local r = E.request("NotebookHandIn")
			if type(r) == "table" and tonumber(r.Given) and r.Given ~= 0 then GF.eventText = "handed in found presents" end
		end
	end)
	GF.claimTrophy = function() GF.queue(function()
		local ok = E.request("WinterCollectionClaim")
		GF.eventText = ok and "collection trophy claimed" or "trophy not ready"
	end) end
	GF.handInNow = function() GF.queue(function()
		local r = E.request("NotebookHandIn")
		GF.eventText = type(r) == "table" and tonumber(r.Given) and r.Given ~= 0 and "handed in" or "nothing to hand in"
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
-- Enos plays it: it presses each note at its real moment, never early and never with a made-up time.
-- The game's tackle shop asks WinterFish("Sell", "All"), ("Upgrade", id) and ("Rod", n) the same way.
do
	local CollectionService = ref(game:GetService("CollectionService"))
	GS.autoFish, GS.fishGo, GS.fishSell, GS.fishUpg, GS.fishRod = false, true, true, false, false
	GF.fishText, GF.fishStats = "-", { casts = 0, caught = 0, crit = 0, basic = 0, miss = 0 }
	local IceFishing
	pcall(function() IceFishing = require(ReplicatedStorage.Libraries.IceFishing) end)
	E.IceFishing = IceFishing

	-- What the server says during a catch comes on the WinterFishing channel. Enos's handler joins the game's own
	-- handlers for it (nothing of the game's is replaced). The channel exists once the game's fishing script has
	-- started, in the fishing area, and the game re-making it drops Enos's handler, so it's re-added before every cast.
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
	-- Auto Fish steps aside: while Santa's sack is full (so the appraisal, yours or Enos's, isn't made in the middle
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

	-- one whole catch; returns a word for the status line
	E.fishOnce = function()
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
		if GS.fishSell then task.wait(0.3); ask("Sell", "All") end
		return (type(r) == "table" and r.Landed == false and "it got away: " or "caught ") .. name
	end

	-- the tackle shop: rods and upgrades, paid in Ice Chips
	E.fishShop = function()
		if not IceFishing then return end
		local function level(id) return math.floor(E.count(E.getU("Winter", "FishUp" .. id))) end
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
			local owned = math.floor(E.count(E.getU("Winter", "FishRods")))
			for i = #IceFishing.Rods, 2, -1 do
				local r = IceFishing.Rods[i]
				if not IceFishing.Owns(math.max(owned, 1), i) and E.affords("Ice Chips", r.Cost) then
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
				local ok, res = pcall(E.fishOnce)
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
	E.claimChoice = function()
		local ids = E.itemsIn(E.group("Choices"))
		local best = ids[#ids]
		if not best then return false end
		local ok = E.request("ClaimItem", best)
		GF.choiceText = (ok and "kept " or "the game refused ") .. E.nameOf(best)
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
			if GS.rerollWant == "" then want = offered[#offered] end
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
	GS.reigName = ""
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
		if GS.autoChoice and now - lastChoice > 3 then lastChoice = now; E.claimChoice() end
		if GS.rerollOn then E.rerollStep() end
		if GS.autoPick then E.pickStep() end
		if (GS.autoTree or GS.autoGiftMile) and now - lastTree > 60 then
			lastTree = now
			if GS.autoTree then E.treeStep() end
			if GS.autoGiftMile then E.giftMileStep() end
		end
	end)
end

------------------------------------------------------------------------------------------------ Christmas minigames
-- The workshop's minigames (Snowball, Shuffle, Sorting) report a log of play when they end: picks, sorts, hits,
-- each with its time. The server replays that log against the round's seed (Libraries.Minigames schedules) and
-- refuses runs it can't verify, so a made-up log doesn't work. Instead Enos plays: it finds the running game's own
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
	local inst, instAt = nil, -10
	E.findGame = function()
		if not getgc then return nil end
		local ok, objs = pcall(getgc, true)
		if not ok or type(objs) ~= "table" then return nil end
		for _, t in ipairs(objs) do
			if type(t) == "table" then
				local ctx = rawget(t, "Context")
				if type(ctx) == "table" and rawget(t, "Rules") ~= nil and type(rawget(ctx, "Clock")) == "function"
					and table.find(GF.MINIGAMES, rawget(ctx, "Minigame")) and rawget(t, "Janitor") ~= nil then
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

	local failed, lastPlaying, lastStart, sawGame = false, false, -100, false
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
				inst, lastPlaying, sawGame = nil, false, false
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
			local f = PLAY[inst.Context.Minigame]
			if f then f(inst, inst.Context.Clock()) end
		end)
		if not ok and not failed then failed = true; elog("minigame error: " .. tostring(err)); notify("Minigames", tostring(err)) end
	end))
	-- play again: a new ticketed run once the last one is over (the server refuses when you're out of tickets)
	GF.miniStart = function()
		if not (E.Minigame and E.Minigame.Play) then GF.miniText = "the game's minigame module isn't loaded" return end
		if E.Minigame.IsPlaying() then GF.miniText = "a minigame is already running" return end
		-- Play runs the game's own start code on this thread, and its requests go through the Communicator's caller
		-- check. Only when that check would pass here (see E.threadCanRequire); otherwise you start it, Enos plays.
		if E.threadCanRequire ~= true then GF.miniText = "start the minigame yourself: Enos plays it once it's running" return end
		lastStart = os.clock()
		GF.miniText = E.Minigame.Play(GS.miniGame, "Ticketed") and ("starting " .. GS.miniGame) or "the game won't start it right now"
	end
	table.insert(E.ticks, function()
		if GS.miniPlay and GS.miniAgain and E.threadCanRequire == true and E.Minigame and not E.Minigame.IsPlaying() and os.clock() - lastStart > 12 then
			pcall(GF.miniStart)
		end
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
--     degrees for 5 s, and the game's own NorthStar script claims it. Enos only sets up the standing and looking.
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

------------------------------------------------------------------------------------------------ click tracer
-- For the first 40 clicks after loading, the session log gets what was under the mouse: the topmost objects in the
-- game's screens (PlayerGui) and in Enos's (CoreGui), whether the game said it had handled the click, and whether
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
-- Everything Enos depends on, tested on load and with the Check Everything button. Each line goes to the session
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
		line("Game code from Enos", E.threadCanRequire == true, E.threadCanRequire and "can send (minigame start works)"
			or "can't send from Enos's threads: start minigames yourself, Enos still plays them")
		local okData, loaded = pcall(function() return E.Data and E.Data:IsLoaded() end)
		line("Your data", okData and loaded == true, okData and loaded and "loaded" or "not loaded yet")
		line("Your base", E.base() ~= nil, E.base() and E.base().Name or "the game hasn't given you a base")
		local world = LocalPlayer:GetAttribute("World")
		line("World", true, world and tostring(world) or "main world")
		line("Executor", getgc ~= nil and firetouchinterest ~= nil,
			("getgc %s, firetouchinterest %s"):format(getgc and "yes" or "NO", firetouchinterest and "yes" or "NO"))
		local net = E.fishNet and E.fishNet()
		line("Fishing channel", net == true, net and "found" or (E.Net.ok and "appears once you're in the fishing area" or E.Net.why))
		line("Fishing rod", E.rod and E.rod() ~= nil, E.rod and E.rod() and "in your backpack" or "none: the tackle shop by the ice hole gives one")
		local xmas = Workspace:FindFirstChild("Christmas World")
		local hole = xmas and xmas:FindFirstChild("Ice Fishing")
		line("Ice hole", hole ~= nil, hole and "loaded" or (xmas and "not loaded: go through the Fishing Portal" or "the Christmas world isn't loaded"))
		line("Minigames", E.Minigame ~= nil and E.MiniLib ~= nil, (E.Minigame and E.MiniLib) and "ready" or "the game's minigame modules aren't loaded")
		local okT, open = pcall(function() return E.Winter.TreeOpen(Workspace:GetServerTimeNow()) end)
		line("Christmas event", E.Winter ~= nil, E.Winter and (okT and open and "running" or "library loaded, tree closed") or "not loaded")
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
	-- Enos and from the game share one numbering sequence, so if this one is answered the server is accepting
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

------------------------------------------------------------------------------------------------ places, codes, your base
do
	GF.placeText, GF.codeText = "-", "-"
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
				GF.placeText = "went to " .. p.name
				return
			end
		end
		GF.placeText = GS.place .. " isn't here right now"
	end) end
	GF.redeem = function() GF.queue(function()
		local code = (tostring(GS.code):gsub("^%s+", ""):gsub("%s+$", ""))
		if code == "" then GF.codeText = "type a code first" return end
		local r = E.request("RedeemCode", code)
		GF.codeText = r == true and ("redeemed " .. code) or ("not redeemed (" .. tostring(r) .. ")")
	end) end
	GF.oreLine = function()
		local base = E.base()
		local ores = base and base:FindFirstChild("Ores")
		return ores and tostring(#ores:GetChildren()) or "-"
	end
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
-- so Enos listens for the FOV changing and puts its value on top straight away, and a render step animates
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
	return ToggleRow(card, order, first, label, desc, GS[key], function(v) GS[key] = v end, key)
end
local function Num(card, order, first, def, key)
	return SliderRow(card, order, first, def, GS[key], function(v) GS[key] = v end)
end

-- Farm: reincarnating, blueprints, ascending
local function buildFarm(cols)
	local s = Card(cols[1], "Your Progress", 1)
	StatusRow(s, 1, true, "Life", 1, GF.lifeLine)
	StatusRow(s, 2, false, "Money", 1, GF.moneyLine)
	StatusRow(s, 3, false, "Reincarnation", 1, GF.priceLine)
	StatusRow(s, 4, false, "Ascension", 2, GF.ascendLine)
	StatusRow(s, 5, false, "Ores on Your Base", 1, GF.oreLine)
	StatusRow(s, 6, false, "Game Link", 5, GF.ready)

	local r = Card(cols[1], "Auto Reincarnate", 2)
	Flag(r, 1, true, "Auto Reincarnate", "As soon as you can afford it", "autoRein")
	Num(r, 2, false, { "Wait to Skip (lives)", 0, 50, GS.minSkips, "", 0 }, "minSkips")
	StatusRow(r, 3, false, "Most You Can Skip", 5, GF.skipCapLine)
	ButtonRow(r, 4, { { "Reincarnate Now", "rotate-ccw", true, GF.reincarnateNow } })
	StatusRow(r, 5, false, "Last", 0.5, function() return GF.reinText end)
	SubLabel(r, 6, "Waiting lets money pile up past the price, so one reincarnation skips several lives.")

	local b = Card(cols[2], "Rebuild After", 1)
	Flag(b, 1, true, "Load a Blueprint", "Rebuild your base right after reincarnating", "loadBp")
	Flag(b, 2, false, "Buy What's Missing", "Buy the blueprint's missing shop items first", "bpBuy")
	Num(b, 3, false, { "Blueprint Slot", 1, 10, GS.bpSlot, "", 0 }, "bpSlot")
	ButtonRow(b, 4, { { "Load It", "undo-2", true, GF.loadBlueprintNow }, { "Buy Missing", "tag", false, GF.buyBlueprintNow } })
	ButtonRow(b, 5, { { "Withdraw Whole Base", "log-out", false, GF.withdrawBase } })
	SubLabel(b, 6, "Save your layout in the game's Blueprints menu first. Withdraw puts every placed item back in your inventory.")

	local a = Card(cols[2], "Ascend", 2)
	Flag(a, 1, true, "Auto Ascend", "Ascend once you have enough lives", "autoAscend")
	SubLabel(a, 2, "Ascending resets your lives and puts some items into escrow, like the game's own button.")

	local c = Card(cols[1], "Reincarnation Choices", 3)
	Flag(c, 1, true, "Auto Keep the Best", "Take the best card offered after reincarnating", "autoChoice")
	StatusRow(c, 2, false, "Offered", 1, GF.choiceLine)
	ButtonRow(c, 3, { { "Keep the Best Now", "check", false, GF.claimChoiceNow } })
	StatusRow(c, 4, false, "Last", 0.5, function() return GF.choiceText end)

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
	for _, c in ipairs({ "Money", "Cosmite", "Reincarnites", "Rocoin", "Ice Chips", "Candy", "Lucky Clover" }) do
		StatusRow(w, order, order == 1, c, 1, GF.walletLine(c))
		order += 1
	end

	local x = Card(cols[2], "Box Shop", 2)
	DropRow(x, 1, true, "Box", #GF.BOXES > 0 and GF.BOXES or { "-" }, GS.boxPick, function(v) GS.boxPick = v end, 160)
	StatusRow(x, 2, false, "Price", 1, GF.boxCostLine)
	Num(x, 3, false, { "How Many", 1, 50, GS.boxQty, "", 0 }, "boxQty")
	ButtonRow(x, 4, { { "Buy Boxes", "tag", true, GF.buyBoxes } })
	StatusRow(x, 5, false, "Last", 0.5, function() return GF.boxShopText end)
end

-- Items: boxes you own, crafting, salvage
local function buildItems(cols)
	local x = Card(cols[1], "Boxes", 1)
	Flag(x, 1, true, "Auto Open", "Open boxes you own, one every few seconds", "autoBoxes")
	ButtonRow(x, 2, { { "Open All Now", "check", true, GF.openAllNow } })
	StatusRow(x, 3, false, "Boxes Owned", 2, GF.boxLine)
	StatusRow(x, 4, false, "Last", 0.5, function() return GF.rewardText end)

	local c = Card(cols[1], "Crafting", 2)
	Flag(c, 1, true, "Auto Craft", "Craft whatever your materials allow", "autoCraft")
	Flag(c, 2, false, "Only New Items", "Skip things you already own", "craftNewOnly")
	ButtonRow(c, 3, { { "Craft All Now", "check", false, GF.craftNow } })
	StatusRow(c, 4, false, "Craftable", 2, GF.craftLine)
	StatusRow(c, 5, false, "Last", 0.5, function() return GF.craftText end)

	local s = Card(cols[2], "Salvage", 1)
	Flag(s, 1, true, "Allow Salvage", "Switch on, then press the button; it switches off again", "salvageArmed")
	ButtonRow(s, 2, { { "Salvage Everything", "trash-2", false, GF.salvageAll } })
	StatusRow(s, 3, false, "Last", 0.5, function() return GF.salvageText end)
	SubLabel(s, 4, "The game's own salvage-all: one of each item and anything placed is kept, and ascension-proof items aren't touched.")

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
	StatusRow(g, 4, false, "Last", 0.5, function() return GF.reigText end)
	SubLabel(g, 5, "Puts the item back in your reincarnation pool for some lives. Uses a reignition slot from the upgrade tree.")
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

	local c = Card(cols[2], "Crates", 1)
	Flag(c, 1, true, "Auto Collect", "Every crate and lucky block that drops, wherever it lands", "crates")
	StatusRow(c, 2, false, "Collected", 1, function() return tostring(GF.crateCount) end)
	SubLabel(c, 3, "Crates fall on your side and are yours when you touch them; Enos brings each one to you.")

	local k = Card(cols[2], "Codes", 2)
	InputRow(k, 1, true, "Code", "Type a code from the game's socials", GS.code, "CODE", function(t) GS.code = t end)
	ButtonRow(k, 2, { { "Redeem", "check", true, GF.redeem } })
	StatusRow(k, 3, false, "Last", 0.5, function() return GF.codeText end)
	SubLabel(k, 4, "The game only takes codes once you've liked it (its own Rewards menu checks that too).")

	local x = Card(cols[1], "More Rewards", 3)
	Flag(x, 1, true, "Auto Gifting Milestones", "Claim each gifting milestone you've reached", "autoGiftMile")
	ButtonRow(x, 2, { { "Claim Group, Plus & Referral", "check", false, GF.claimExtras } })
	StatusRow(x, 3, false, "Last", 0.5, function() return GF.claimText end)
	SubLabel(x, 4, "The server checks each one (group membership, Plus, referrals); anything you don't qualify for is just refused.")
end

-- Event: Christmas
local function buildEvent(cols)
	local m = Card(cols[1], "Markers", 1)
	Flag(m, 1, true, "Markers", "Labels through walls (" .. CFG.ToggleKey.Name .. ")", "markers")
	Flag(m, 2, false, "Crates", "Crates and lucky blocks", "markCrates")
	Flag(m, 3, false, "Lost Items", "The notebook's missing presents", "markLost")
	Flag(m, 4, false, "Wisps", "Notebook wisps", "markWisps")

	local s = Card(cols[1], "Gift Storm", 2)
	Flag(s, 1, true, "Collect Storm Gifts", "Visit every storm gift, then go back", "stormGifts")
	StatusRow(s, 2, false, "Gifts Out", 1, GF.stormLine)

	local l = Card(cols[2], "Lost Items", 1)
	StatusRow(l, 1, true, "In This World", 1, GF.lostLine)
	Flag(l, 2, false, "Auto Pick Up", "Press Pick Up for you when one is in reach", "autoPickup")
	Flag(l, 3, false, "Auto Hand In", "Give found presents to the notebook", "autoHandIn")
	ButtonRow(l, 4, { { "Go to Nearest", "play", true, GF.goLost }, { "Hand In", "check", false, GF.handInNow } })
	StatusRow(l, 5, false, "Last", 0.5, function() return GF.lostText end)

	local f = Card(cols[1], "Ice Fishing", 3)
	Flag(f, 1, true, "Auto Fish", "Cast, hook and play every note on time, again and again", "autoFish")
	Flag(f, 2, false, "Go to the Hole", "Go back to the hole once you've stood still for 15 s", "fishGo")
	Flag(f, 3, false, "Sell After Each Catch", "Sell all fish for Ice Chips", "fishSell")
	StatusRow(f, 4, false, "Catches", 0.5, GF.fishLine)
	StatusRow(f, 5, false, "Now", 0.3, function() return GF.fishText end)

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
	Flag(g, 3, false, "Play Again", "Start the next ticketed run when one ends; turns off when the game refuses", "miniAgain")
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

	local c = Card(cols[2], "Cheer, Star & Wishes", 5)
	Flag(c, 1, true, "Auto Cheer Shop", "Buy each Cheer shop gift you don't have, cheapest first", "autoCheerShop")
	StatusRow(c, 2, false, "Cheer", 1, GF.cheerLine)
	ButtonRow(c, 3, { { "Get the North Star", "play", false, function() GF.queue(GF.northStar) end } })
	DropRow(c, 4, false, "Wish For", GF.WISH_FOR, GS.wishOn, function(v) GS.wishOn = v end, 150)
	InputRow(c, 5, false, "Item", "Only for An Item", GS.wishFor, "Item name", function(t) GS.wishFor = t end)
	StatusRow(c, 6, false, "Wishes", 1, GF.wishLine)
	ButtonRow(c, 7, { { "Make the Wishes", "check", true, GF.makeWishes } })
	SubLabel(c, 8, "The North Star needs you in the Christmas world; Enos stands you on the Ice Star and looks up for you. Wishes are spent all at once, as the game's own menu does.")
end

-- Travel: places
local function buildTravel(cols)
	local t = Card(cols[1], "Teleport", 1)
	DropRow(t, 1, true, "Place", GF.PLACES, GS.place, function(v) GS.place = v end, 200)
	ButtonRow(t, 2, { { "Go", "play", true, GF.goPlace } })
	StatusRow(t, 3, false, "Last", 0.5, function() return GF.placeText end)
	SubLabel(t, 4, "Your base, other players' bases and every named spot on the map, as they were when Enos started.")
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
	for i, name in ipairs({ "Game libraries", "Game requests", "Game code", "Your data", "Your base", "World", "Executor",
		"Fishing channel", "Fishing rod", "Ice hole", "Minigames", "Christmas event", "Requests sent" }) do
		StatusRow(ck, 2 + i, false, name, 1, GF.checkLine(i))
	end
	StatusRow(ck, 16, false, "Connection", 0.5, function() return GF.connText end)
	SubLabel(ck, 17,"Check Everything runs by itself a few seconds after Enos loads. Test Connection sends one read-only request. Results also go to Enos's session log.")

	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 2)
	KeyRow(kb, 1, true, "Markers Key", "Turns the markers on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Menu Key", "Hides and shows this window", function() return CFG.MenuKey end, E.setMenuKey)

	local se = Card(cols[2], "Session", 1)
	ToggleRow(se, 1, true, "Hide Game HUD", "Hide the game's screens (Enos stays)", GS.hideHud, function(v) GS.hideHud = v; GF.applyMisc() end)
	ToggleRow(se, 2, false, "Frame Rate Cap", setfpscap and "Cap (or raise) your frame rate to the value below" or "Your executor has no setfpscap", GS.fpsCapOn, function(v) GS.fpsCapOn = v; GF.applyMisc() end)
	SliderRow(se, 3, false, { "Frame Rate (FPS)", 30, 360, GS.fpsCap, "", 0 }, GS.fpsCap, function(v) GS.fpsCap = v; GF.applyMisc() end)
	StatusRow(se, 4, false, "Ping", 0.5, function() return math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms" end)

	local sv = Card(cols[2], "Server", 2)
	ButtonRow(sv, 1, { { "Rejoin", "rotate-ccw", false, GF.rejoin }, { "Server Hop", "server", true, GF.serverHop } })

	local cf = Card(cols[2], "Settings", 3)
	ButtonRow(cf, 1, { { "Save", "save", true, GF.saveConfig }, { "Load", "undo-2", false, function() GF.loadConfig(false) end } })
	Flag(cf, 2, false, "Auto-save", "Save every change automatically", "autoSave")
	SubLabel(cf, 3, "Saved settings load automatically every time Enos starts.")
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "activity", name = "Farm", desc = "Reincarnate on its own, keep the best card, rebuild from a blueprint, and ascend.", build = buildFarm },
	{ id = "upgrades", icon = "gauge", name = "Upgrades", desc = "Buy the upgrade tree as fast as you can afford it.", build = buildUpgrades },
	{ id = "shop", icon = "tag", name = "Shop", desc = "Buy items and boxes, and see every currency you hold.", build = buildShop },
	{ id = "items", icon = "square", name = "Items", desc = "Open boxes, craft, salvage, reroll and reignite.", build = buildItems },
	{ id = "rewards", icon = "check", name = "Rewards", desc = "Daily gift, milestones, crates, codes and other claims.", build = buildRewards },
	{ id = "event", icon = "scan", name = "Event", desc = "The Christmas event: markers, gift storm, lost presents, ice fishing, minigames, ornaments, appraisal, Cheer shop, North Star and wishes.", build = buildEvent },
	{ id = "travel", icon = "play", name = "Travel", desc = "Teleport to any base or named spot.", build = buildTravel },
	{ id = "you", icon = "user", name = "You", desc = "Speed, jump, noclip, fly, field of view and zoom.", build = buildYou },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Light, keybinds, HUD, frame rate, server and saved settings.", build = buildMisc },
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
