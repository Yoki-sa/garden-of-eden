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
local GAME_TITLE = "GHOST DRIVER"
pcall(function()
	local info = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	if type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then GAME_TITLE = string.upper(info.Name) end
end)

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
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
text({ Text = "Seth.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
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
local title = text({ Text = "Seth.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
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
local mini = text({ Text = "Seth.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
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
