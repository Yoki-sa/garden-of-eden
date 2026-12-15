-- Garden of Eden / Eve (Deadline)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- Eve's own log. Nothing goes to the console: game scripts can read console output (LogService), so every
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
elog("---- Eve started, place " .. tostring(game.PlaceId) .. ", server " .. tostring(game.JobId))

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

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Eve] your executor is missing " .. name, 0) end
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

-- low footprint: nothing Eve makes is placed where Deadline's own scripts can look.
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
if type(GENV.__eve_unload) == "function" then pcall(GENV.__eve_unload) end
for _, n in ipairs({ "Eve.", "ESP_Highlights", "Eve.Aim", "Eve.Hitmarker", "Eve.Throwables", "Hitmarker" }) do
	pcall(function() local o = CoreGui:FindFirstChild(n); if o then o:Destroy() end end)   -- left by older versions
end
pcall(function() local o = workspace:FindFirstChild("ESP_SoundViz"); if o then o:Destroy() end end)
do
	local function unload() root:clean() end
	GENV.__eve_unload = unload
	root:add(function() if GENV.__eve_unload == unload then GENV.__eve_unload = nil end end)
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
text({ Text = "Eve.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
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
local title = text({ Text = "Eve.", FontFace = SCRIPT, TextSize = 140, AutomaticSize = Enum.AutomaticSize.XY,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(HERO_W / 2, HERO_H / 2 - 18), Size = UDim2.fromOffset(0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = hero })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.3, C.ink),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 138, 138)) }), Parent = title })
text({ Text = "DEADLINE", TextSize = 12, FontFace = F(Enum.FontWeight.SemiBold), TextColor3 = C.g2, AnchorPoint = Vector2.new(0.5, 0),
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
local mini = text({ Text = "Eve.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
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

local hlContainer = hidden("Folder")       -- its parent says whether Eve is still running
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
-- while inspecting (x0.1). Eve reads that value from your controller (read only), works out the angle to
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
-- .render_stepped -> get_fov), after anything bound with BindToRenderStep. So Eve listens for the FOV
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
-- Eve swaps that image and/or its colour; only your screen changes. The presets are every reticle the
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

-- when Roblox shows a disconnect/kick, write what Eve had on at that moment to the session log
do
	local GuiService = ref(game:GetService("GuiService"))
	local c = GuiService.ErrorMessageChanged:Connect(function(msg)
		local on = {}
		for k, v in pairs(GS) do if v == true then on[#on + 1] = k end end
		table.sort(on)
		elog("ROBLOX ERROR:", msg, "| Eve features on:", table.concat(on, ", "), "| ping", GF.ping and math.floor(GF.ping() * 1000) .. "ms" or "?")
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

-- config: Eve's settings in the executor workspace, loaded on start --------------------------------------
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
local function CfgToggle(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, CFG[key], function(v) E.setFilter(key, v) end)
end

local function MiscToggle(card, order, first, name, label, desc)
	local mod = E.findMisc(name)
	if not mod then return end
	ToggleRow(card, order, first, label, desc, E.miscState[mod.Name], function(v) E.setMisc(mod, v) end)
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
	SubLabel(cf, 3, "Saved settings load automatically every time Eve starts.")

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
