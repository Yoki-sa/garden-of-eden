-- Garden of Eden / Eve (Deadline)
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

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
				warn("[Eve] couldn't download " .. path)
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

local guiParent = CoreGui            -- every GUI this script makes lives in CoreGui
do
	local old = guiParent:FindFirstChild("Eve.")
	if old then old:Destroy() end
end
local gui = new("ScreenGui", { Name = "Eve.", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
gui.Parent = guiParent
root:add(gui)

local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = gui })
local uiScale = new("UIScale", { Parent = holder })
new("ImageLabel", { Image = IMG.glow, ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.15,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 30), Size = UDim2.new(1, 260, 1, 260),
	ScaleType = Enum.ScaleType.Stretch, Parent = holder })
local win = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.night, ClipsDescendants = true, Parent = holder })
corner(win, 14); stroke(win, C.line2)

local zoom = 0.92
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

-- the window is pinned to the centre of the screen (AnchorPoint 0.5, 0.5); no dragging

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
	zoom = (zoom < 0.99) and 1 or 0.92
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
	if toastHolder.Parent then toast(title, msg) else warn(("[Eve] %s: %s"):format(tostring(title), tostring(msg))) end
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
		Dead     = Color3.fromRGB(130, 130, 130),
		Stroke   = Color3.fromRGB(255, 255, 255),
	},
	["Neon Cyber"] = {
		Enemy    = Color3.fromRGB(255, 0, 140),
		Teammate = Color3.fromRGB(0, 255, 210),
		Dead     = Color3.fromRGB(110, 95, 140),
		Stroke   = Color3.fromRGB(255, 255, 255),
	},
	["High Contrast"] = {
		Enemy    = Color3.fromRGB(255, 230, 0),
		Teammate = Color3.fromRGB(0, 140, 255),
		Dead     = Color3.fromRGB(160, 160, 160),
		Stroke   = Color3.fromRGB(0, 0, 0),
	},
	["Stealth"] = {
		Enemy    = Color3.fromRGB(195, 70, 70),
		Teammate = Color3.fromRGB(75, 120, 170),
		Dead     = Color3.fromRGB(90, 90, 95),
		Stroke   = Color3.fromRGB(200, 200, 210),
	},
}
local PRESET_ORDER = { "Default", "Neon Cyber", "High Contrast", "Stealth" }

CFG = {
	ToggleKey     = Enum.KeyCode.X,
	MenuKey       = Enum.KeyCode.RightShift,
	ActionName    = "ToggleESP",
	MenuAction    = "ToggleESPMenu",
	MaxHighlights = 30,

	ShowEnemies    = true,
	ShowTeammates  = true,
	ShowDead       = true,
	ShowNameTags   = true,
	SkipSelf       = true,
	ThroughWalls   = true,
	UseTeamColor   = false,

	DistanceFilter = true,
	RangeFade      = true,
	MaxDistance    = 500,
	FillAlpha      = 0.60,
	StrokeAlpha    = 0.20,
	FadeInTime     = 0.25,
	FadeOutTime    = 0.20,
	PulseDuration  = 3.0,

	ActivePreset   = "Default",
	ColorEnemy     = PRESETS["Default"].Enemy,
	ColorTeammate  = PRESETS["Default"].Teammate,
	ColorDead      = PRESETS["Default"].Dead,
	ColorStroke    = PRESETS["Default"].Stroke,

	TimeOverrideEnabled = false,
	ClockTime           = 14.0,
	FogOverrideEnabled  = false,
	FogEnd              = 400,
	SoundVizEnabled     = false,
	SoundVizMaxDist     = 250,

	AliveTag = "AliveCharacter",
	DeadTag  = "DeadRagdoll",

	MiscModules = {
		{
			Name    = "Fullbright / Ambient Boost",
			Default = false,
			OnToggle = function(state)
				if state then
					Lighting:SetAttribute("OrigAmbient", Lighting.Ambient)
					Lighting.Ambient = Color3.fromRGB(185, 185, 185)
				else
					local orig = Lighting:GetAttribute("OrigAmbient")
					if typeof(orig) == "Color3" then
						Lighting.Ambient = orig
					end
				end
			end,
		},
		{
			Name    = "No Spread / Deviation",
			Default = false,
			OnToggle = function(state)
				local rs = game:GetService("ReplicatedStorage")
				local success, module = pcall(function()
					return require(rs.module.shared_state)
				end)

				if not success or not module or not module.SHARED_STATE then
					warn("[Custom Slot 1] Could not load SHARED_STATE")
					return
				end

				local stats = module.SHARED_STATE

				if state then
					if stats.plr_barrel_deviation then
						if _G.OrigBarrelDev == nil then
							_G.OrigBarrelDev = stats.plr_barrel_deviation.value
						end
						stats.plr_barrel_deviation.value = 0
					end

					if stats.plr_buck_barrel_deviation then
						if _G.OrigBuckDev == nil then
							_G.OrigBuckDev = stats.plr_buck_barrel_deviation.value
						end
						stats.plr_buck_barrel_deviation.value = 0
					end
				else
					if stats.plr_barrel_deviation and _G.OrigBarrelDev ~= nil then
						stats.plr_barrel_deviation.value = _G.OrigBarrelDev
						_G.OrigBarrelDev = nil
					end

					if stats.plr_buck_barrel_deviation and _G.OrigBuckDev ~= nil then
						stats.plr_buck_barrel_deviation.value = _G.OrigBuckDev
						_G.OrigBuckDev = nil
					end
				end
			end,
		},
		{
			Name    = "No Recoil",
			Default = false,
			OnToggle = function(state)
				local rs = game:GetService("ReplicatedStorage")
				local success, module = pcall(function()
					return require(rs.module.shared_state)
				end)

				if not success or not module or not module.SHARED_STATE then
					warn("[No Recoil] Could not load SHARED_STATE")
					return
				end

				local stats = module.SHARED_STATE

				if state then
					if typeof(stats.plr_recoil) == "table" and stats.plr_recoil.value ~= nil then
						if _G.OrigRecoil == nil then
							_G.OrigRecoil = stats.plr_recoil.value
						end
						stats.plr_recoil.value = 0
					end
				else
					if typeof(stats.plr_recoil) == "table" and _G.OrigRecoil ~= nil then
						stats.plr_recoil.value = _G.OrigRecoil
						_G.OrigRecoil = nil
					end
				end
			end,
		},
		{
			Name    = "Client Hitmarker",
			Default = true,
			OnToggle = function(state)
				local Players = game:GetService("Players")
				local Workspace = game:GetService("Workspace")
				local TweenService = game:GetService("TweenService")
				local LP = Players.LocalPlayer
				local existing = CoreGui:FindFirstChild("Hitmarker")       -- CoreGui (the original used PlayerGui)
				if existing then existing:Destroy() end
				if _G.HitmarkerConns then
					for _, c in ipairs(_G.HitmarkerConns) do
						if c.Connected then c:Disconnect() end
					end
				end
				_G.HitmarkerConns = {}

				if not state then return end

				local gui = Instance.new("ScreenGui")
				gui.Name = "Hitmarker"
				gui.ResetOnSpawn = false
				gui.IgnoreGuiInset = true
				gui.Parent = CoreGui

				local container = Instance.new("Frame")
				container.Size = UDim2.fromOffset(32, 32)
				container.Position = UDim2.fromScale(0.5, 0.5)
				container.AnchorPoint = Vector2.new(0.5, 0.5)
				container.BackgroundTransparency = 1
				container.Parent = gui

				local scale = Instance.new("UIScale")
				scale.Scale = 1
				scale.Parent = container

				local sfx = Instance.new("Sound")
				sfx.SoundId = "rbxassetid://72389531719096"
				sfx.Volume = 0.6
				sfx.Parent = gui

				local lines = {}
				local angles = { 45, 135, 225, 315 }
				for _, deg in ipairs(angles) do
					local rad = math.rad(deg)
					local line = Instance.new("Frame")
					line.Size = UDim2.fromOffset(10, 2)
					line.AnchorPoint = Vector2.new(0.5, 0.5)
					line.Position = UDim2.new(0.5, math.cos(rad) * 8, 0.5, math.sin(rad) * 8)
					line.Rotation = deg
					line.BackgroundColor3 = Color3.new(1, 1, 1)
					line.BackgroundTransparency = 1
					line.BorderSizePixel = 0
					line.Parent = container
					table.insert(lines, line)
				end

				local fadeTweens = {}
				local function triggerHitmarker(isKill)
					local color = isKill and Color3.fromRGB(255, 65, 65) or Color3.new(1, 1, 1)
					scale.Scale = isKill and 1.35 or 1.15
					TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()

					sfx.Pitch = isKill and 0.85 or 1.05
					sfx:Play()

					for i, line in ipairs(lines) do
						if fadeTweens[i] then fadeTweens[i]:Cancel() end
						line.BackgroundColor3 = color
						line.BackgroundTransparency = 0
						local tw = TweenService:Create(line, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							BackgroundTransparency = 1
						})
						fadeTweens[i] = tw
						tw:Play()
					end
				end

				local function trackCharacter(model)
					if not model:IsA("Model") or model == LP.Character then return end
					local hum = model:FindFirstChildOfClass("Humanoid") or model:WaitForChild("Humanoid", 3)
					if not hum then return end

					local lastHealth = hum.Health
					table.insert(_G.HitmarkerConns, hum.HealthChanged:Connect(function(newHealth)
						if newHealth < lastHealth and lastHealth > 0 then
							triggerHitmarker(newHealth <= 0)
						end
						lastHealth = newHealth
					end))
				end

				local charsFolder = Workspace:FindFirstChild("characters")
				if charsFolder then
					for _, m in ipairs(charsFolder:GetChildren()) do
						task.spawn(trackCharacter, m)
					end
					table.insert(_G.HitmarkerConns, charsFolder.ChildAdded:Connect(trackCharacter))
				end
			end,
		},
	},
}

local hlContainer = CoreGui:FindFirstChild("ESP_Highlights")    -- CoreGui (the original used PlayerGui)
if not hlContainer then
	hlContainer = Instance.new("Folder")
	hlContainer.Name = "ESP_Highlights"
	hlContainer.Parent = CoreGui
end

local vizFolder = Workspace:FindFirstChild("ESP_SoundViz")
if not vizFolder then
	vizFolder = Instance.new("Folder")
	vizFolder.Name = "ESP_SoundViz"
	vizFolder.Parent = Workspace
end

local enabled       = false
local pulseToken    = 0
local active        = {}
local deadQueue     = {}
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

local function getModelRoot(model)
	if not model or not model:IsA("Model") then return nil end
	return model.PrimaryPart
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Head")
		or model:FindFirstChildWhichIsA("BasePart")
		or model:FindFirstChildWhichIsA("BasePart", true)       -- ESP: rigs with parts nested in sub-models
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

local function isMyModel(model)
	if not CFG.SkipSelf then return false end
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
		ignoreSelf[model] = true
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

-- ESP: Deadline puts an overhead BillboardGui inside teammates' characters and never inside enemies',
-- so that decides the side (the original only used it as a last resort, after team attributes that
-- this game doesn't set reliably). Cached per model for 0.5 s: the original re-ran this, including a
-- full GetDescendants() walk, several times per player every 0.4 s.
-- ESP: a "team tag" is any BillboardGui / SurfaceGui inside the character, or a BillboardGui
-- anywhere in your PlayerGui pointed at the character with Adornee (many games keep teammate
-- name tags in PlayerGui rather than in the rig). Eve's own tags are in CoreGui, so never count.
local adornees, adorneesAt = {}, -1
local function playerGuiAdornees()
	local now = os.clock()
	if now - adorneesAt < 0.5 then return adornees end
	adorneesAt, adornees = now, {}
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("BillboardGui") and d.Adornee then adornees[#adornees + 1] = d.Adornee end
		end
	end
	return adornees
end
local function teamTagsOf(model)
	local inside, adorned = {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if (d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and d.Name ~= "ESP_Tag" then inside[#inside + 1] = d end
	end
	for _, a in ipairs(playerGuiAdornees()) do
		if a == model or a:IsDescendantOf(model) then adorned[#adorned + 1] = a end
	end
	return inside, adorned
end
-- ESP: Deadline draws teammate name tags as flat 2D TextLabels in a PlayerGui ScreenGui (text = the
-- teammate's name), positioned over their head. The rigs themselves carry no name. So: collect the
-- visible labels whose text is another player's name, project every rig's head to the screen, and
-- give each label to the rig whose head is closest to it. Two matches make it stick for that rig's
-- life, so teammates stay known while their tag is off screen; this also tells us who owns the rig.
local GuiService = ref(game:GetService("GuiService"))
local tagMates = setmetatable({}, { __mode = "k" })      -- rig -> { hits = n, plr = Player }
local candAt, candLabels = -1, {}
local matchAt = -1
local function labelShown(lbl, top)
	local cur = lbl
	while cur and cur ~= top do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("LayerCollector") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return true
end
local function matchTeammateTags()
	local now = os.clock()
	if now - matchAt < 0.25 then return end
	matchAt = now
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local cam = Workspace.CurrentCamera
	local chars = Workspace:FindFirstChild("characters")
	if not (pg and cam and chars) then return end
	local names = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP then names[plr.Name] = plr; names[plr.DisplayName] = plr end
	end
	if now - candAt > 2 then                     -- refresh the list of text labels every 2 s
		candAt, candLabels = now, {}
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") then candLabels[#candLabels + 1] = d end
		end
	end
	local inset = GuiService:GetGuiInset()
	local heads = {}
	for _, m in ipairs(chars:GetChildren()) do
		if m:IsA("Model") and not isMyModel(m) then
			local head = m:FindFirstChild("Head", true) or getModelRoot(m)
			if head then
				local sp, onScreen = cam:WorldToViewportPoint(head.Position)
				if onScreen then heads[#heads + 1] = { m = m, x = sp.X, y = sp.Y } end
			end
		end
	end
	if #heads == 0 then return end
	for _, lbl in ipairs(candLabels) do
		local plr = lbl.Parent and names[lbl.ContentText] or nil
		if plr and labelShown(lbl, pg) then
			local sg = lbl:FindFirstAncestorWhichIsA("ScreenGui")
			local c = lbl.AbsolutePosition + lbl.AbsoluteSize / 2
			if sg and not sg.IgnoreGuiInset then c += inset end
			local best, bestD
			for _, h in ipairs(heads) do
				local dx, dy = c.X - h.x, h.y - c.Y            -- tag is drawn above the head: dy > 0
				if math.abs(dx) < 80 and dy > -40 and dy < 200 then
					local d = dx * dx + dy * dy
					if not bestD or d < bestD then best, bestD = h.m, d end
				end
			end
			if best then
				local t = tagMates[best]
				if t and t.plr == plr then t.hits += 1 else tagMates[best] = { hits = 1, plr = plr } end
			end
		end
	end
end
local function tagMateOf(model)
	matchTeammateTags()
	local t = tagMates[model]
	if t and t.hits >= 2 then return t.plr end
end
local function hasTeamTag(model)
	if tagMateOf(model) then return true end
	local inside, adorned = teamTagsOf(model)
	return #inside > 0 or #adorned > 0
end

-- ESP: Deadline's own answer. Its client keeps a controller table per rig in script memory with
-- humanoid_root_part (the rig's root part) and is_player_friendly (true = your team), and a second
-- table pairing ingame_id (the rig's number) with the Player. A background thread finds them with
-- getgc every few seconds (sooner when a new rig shows up); is_player_friendly is then read live.
local rigCtl = setmetatable({}, { __mode = "k" })       -- rig model -> controller table
local rigOwner = {}                                       -- rig number (string) -> Player
local gcBusy, gcLast, gcWanted = false, -100, false
local function scanGameMemory()
	if gcBusy or not getgc then return end
	gcBusy = true
	local chars = Workspace:FindFirstChild("characters")
	local ok, objs = pcall(getgc, true)
	if ok and chars then
		for i, t in ipairs(objs) do
			if type(t) == "table" then
				pcall(function()
					local friendly = rawget(t, "is_player_friendly")
					if friendly ~= nil then
						local root = rawget(t, "humanoid_root_part")
						if typeof(root) == "Instance" and root.Parent and root.Parent.Parent == chars then
							rigCtl[root.Parent] = t
						end
					else
						local id, plr = rawget(t, "ingame_id"), rawget(t, "player")
						if id ~= nil and typeof(plr) == "Instance" and plr:IsA("Player") then rigOwner[tostring(id)] = plr end
					end
				end)
			end
			if i % 20000 == 0 then task.wait() end   -- spread the scan over frames
		end
	end
	gcLast, gcBusy, gcWanted = os.clock(), false, false
end
task.spawn(function()
	while hlContainer.Parent do
		if enabled and (gcWanted or os.clock() - gcLast > 4) then scanGameMemory() end
		task.wait(0.5)
	end
end)
-- true / false from the game, or nil while this rig's controller hasn't been found yet
local function memFriendly(model)
	local t = rigCtl[model]
	if t then
		local f = rawget(t, "is_player_friendly")
		if f ~= nil then return f == true end
	end
	gcWanted = true
	return nil
end

local relCache = setmetatable({}, { __mode = "k" })
local function getTeamRelation(model)
	local c = relCache[model]
	local now = os.clock()
	if c and now - c.t < 0.5 then return c.friendly, c.color, c.name, c.team end

	local owner = safeResolveOwner(model)
	owner = owner or rigOwner[model.Name] or tagMateOf(model)
	local displayName = (owner and owner.DisplayName) or model.Name
	local tColor = owner and owner.Team and owner.TeamColor and owner.TeamColor.Color or nil
	local isFriendly = memFriendly(model)
	if isFriendly == nil then isFriendly = hasTeamTag(model) end      -- fallback until memory is read
	local teamLabel = isFriendly and "Ally" or "Enemy"
	relCache[model] = { t = now, friendly = isFriendly, color = tColor, name = displayName, team = teamLabel }
	return isFriendly, tColor, displayName, teamLabel
end

local function countActive()
	local n = 0
	for _ in pairs(active) do
		n += 1
	end
	return n
end

local function removeFromDeadQueue(model)
	for i = #deadQueue, 1, -1 do
		if deadQueue[i] == model then
			table.remove(deadQueue, i)
		end
	end
end

local function removeESP(model)
	local entry = active[model]
	if not entry then return end

	active[model] = nil
	removeFromDeadQueue(model)

	if entry.hl and entry.hl.Parent then
		entry.hl:Destroy()
	end
	if entry.tag and entry.tag.Parent then
		entry.tag:Destroy()
	end
end

-- ESP: when the 30 highlights are used up, a nearer living player takes the farthest one's highlight
-- (the original dropped any newcomer once the list was full of living players, however close).
local function enforceHighlightBudget(incomingIsDead, incomingDist)
	while countActive() >= CFG.MaxHighlights do
		local oldestDead = table.remove(deadQueue, 1)
		if oldestDead and active[oldestDead] then
			removeESP(oldestDead)
		else
			if incomingIsDead then return false end
			local far, farDist = nil, incomingDist or math.huge
			for m, entry in pairs(active) do
				if not entry.isDead and (entry.dist or 0) > farDist then far, farDist = m, entry.dist end
			end
			if not far then return false end
			removeESP(far)
		end
	end
	return true
end

local function computeFillColor(model, isDead)
	if isDead then
		return CFG.ColorDead
	end

	local isTeammate, teamColor = getTeamRelation(model)
	if CFG.UseTeamColor and teamColor then
		return teamColor
	end

	return isTeammate and CFG.ColorTeammate or CFG.ColorEnemy
end

-- ESP: the tag also has a health bar
local function createBillboardTag(model, displayName, teamName, fillColor)
	local adorneePart = model:FindFirstChild("Head") or getModelRoot(model)
	if not adorneePart then return nil, nil, nil end
	local bb = Instance.new("BillboardGui")
	bb.Name = "ESP_Tag"
	bb.Adornee = adorneePart
	bb.Size = UDim2.fromOffset(150, 40)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.Enabled = CFG.ShowNameTags
	bb.Parent = hlContainer
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 0, 0, 16)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.Text = displayName
	nameLbl.TextColor3 = fillColor
	nameLbl.TextStrokeTransparency = 0.35
	nameLbl.TextSize = 12
	nameLbl.Parent = bb
	local distLbl = Instance.new("TextLabel")
	distLbl.Size = UDim2.new(1, 0, 0, 14)
	distLbl.Position = UDim2.fromOffset(0, 16)
	distLbl.BackgroundTransparency = 1
	distLbl.Font = Enum.Font.GothamMedium
	distLbl.Text = string.format("[%s] • 0m", teamName)
	distLbl.TextColor3 = Color3.fromRGB(230, 235, 245)
	distLbl.TextStrokeTransparency = 0.4
	distLbl.TextSize = 10
	distLbl.Parent = bb
	local hpBack = Instance.new("Frame")
	hpBack.AnchorPoint = Vector2.new(0.5, 0)
	hpBack.Position = UDim2.new(0.5, 0, 0, 32)
	hpBack.Size = UDim2.fromOffset(56, 4)
	hpBack.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	hpBack.BackgroundTransparency = 0.2
	hpBack.BorderSizePixel = 0
	hpBack.Visible = false
	hpBack.Parent = bb
	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(90, 220, 110)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack
	return bb, nameLbl, distLbl, hpBack, hpFill
end

local function shouldShowModel(model, isDead)
	if isDead then
		if not CFG.ShowDead then return false end
	else
		local isTeammate = getTeamRelation(model)
		if isTeammate and not CFG.ShowTeammates then return false end
		if (not isTeammate) and not CFG.ShowEnemies then return false end
	end
	if CFG.DistanceFilter then
		local dist = getDistanceToModel(model)
		if dist > CFG.MaxDistance then
			return false
		end
	end
	return true
end

local function addOrUpdateESP(model, isDead)
	if not enabled then return end
	if not model or not model:IsA("Model") or not model.Parent then return end
	-- ESP: no ragdolls or dead players at all
	local hum = model:FindFirstChildOfClass("Humanoid")
	if isDead or (hum and hum.Health <= 0) then
		removeESP(model)
		return
	end
	if isMyModel(model) then return end
	if not shouldShowModel(model, isDead) then
		removeESP(model)
		return
	end
	local fillColor = computeFillColor(model, isDead)
	local _, _, displayName, teamName = getTeamRelation(model)
	if isDead then
		teamName = "Ragdoll"
	end
	local existing = active[model]
	if existing then
		existing.isDead = isDead
		existing.teamName = teamName
		existing.hl.FillColor = fillColor
		existing.hl.OutlineColor = CFG.ColorStroke
		existing.hl.DepthMode = CFG.ThroughWalls
			and Enum.HighlightDepthMode.AlwaysOnTop
			or  Enum.HighlightDepthMode.Occluded
		if existing.tag then
			existing.tag.Enabled = CFG.ShowNameTags
			existing.nameLbl.Text = displayName
			existing.nameLbl.TextColor3 = fillColor
		end
		removeFromDeadQueue(model)
		if isDead then
			table.insert(deadQueue, model)
		end
		return
	end
	if not enforceHighlightBudget(isDead, getDistanceToModel(model)) then return end
	local hl = Instance.new("Highlight")
	hl.Name = "ESP_HL"
	hl.Adornee = model
	hl.FillColor = fillColor
	hl.OutlineColor = CFG.ColorStroke
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.DepthMode = CFG.ThroughWalls
		and Enum.HighlightDepthMode.AlwaysOnTop
		or  Enum.HighlightDepthMode.Occluded
	hl.Parent = hlContainer
	local bb, nameLbl, distLbl, hpBack, hpFill = createBillboardTag(model, displayName, teamName, fillColor)
	active[model] = {
		hl         = hl,
		tag        = bb,
		nameLbl    = nameLbl,
		distLbl    = distLbl,
		hpBack     = hpBack,
		hpFill     = hpFill,
		teamName   = teamName,
		isDead     = isDead,
		fadeFactor = 0,
		dist       = getDistanceToModel(model),
	}
	if isDead then
		table.insert(deadQueue, model)
	end
end

local function clearAll()
	for model in pairs(active) do
		removeESP(model)
	end
	hlContainer:ClearAllChildren()
	deadQueue = {}
	ignoreSelf = {}
end

local hookedFolders = {}
local function onModelAdded(model, isDead)
	if not enabled or not model:IsA("Model") then return end
	task.defer(function()
		if not enabled or not model.Parent then return end
		if isMyModel(model) then
			removeESP(model)
			return
		end
		addOrUpdateESP(model, isDead)
	end)
end
local function onModelRemoved(model)
	removeESP(model)
	ignoreSelf[model] = nil
end

local function hookFolder(folder, isDead)
	if not folder or hookedFolders[folder] then return end
	hookedFolders[folder] = true
	table.insert(conns, folder.ChildAdded:Connect(function(m)
		onModelAdded(m, isDead)
	end))
	table.insert(conns, folder.ChildRemoved:Connect(onModelRemoved))
	table.insert(conns, folder.Destroying:Connect(function()
		hookedFolders[folder] = nil
	end))
end

local function refreshFolders()
	local aliveFolder = Workspace:FindFirstChild("characters")
	if aliveFolder then
		hookFolder(aliveFolder, false)
	end
	local ignore = Workspace:FindFirstChild("ignore")
	local deadFolder = (ignore and ignore:FindFirstChild("ragdolls"))
		or Workspace:FindFirstChild("ragdolls")
	-- ESP: ragdolls are never shown, so the ragdoll folder isn't hooked
	return aliveFolder, deadFolder
end

table.insert(conns, Workspace.ChildAdded:Connect(function(child)
	if child.Name == "characters" or child.Name == "ragdolls" or child.Name == "ignore" then
		task.defer(refreshFolders)
	end
end))
table.insert(conns, CollectionService:GetInstanceAddedSignal(CFG.AliveTag):Connect(function(m)
	onModelAdded(m, false)
end))
table.insert(conns, CollectionService:GetInstanceRemovedSignal(CFG.AliveTag):Connect(onModelRemoved))
table.insert(conns, CollectionService:GetInstanceRemovedSignal(CFG.DeadTag):Connect(onModelRemoved))

local function scan()
	local aliveFolder = refreshFolders()
	if aliveFolder then
		for _, m in ipairs(aliveFolder:GetChildren()) do
			if m:IsA("Model") then
				addOrUpdateESP(m, false)
			end
		end
	end
	for _, m in ipairs(CollectionService:GetTagged(CFG.AliveTag)) do
		if m:IsA("Model") then
			addOrUpdateESP(m, false)
		end
	end
end

table.insert(conns, LP:GetPropertyChangedSignal("Team"):Connect(function()
	table.clear(relCache)
	if enabled then
		scan()
	end
end))

local function setEnabled(state)
	pulseToken += 1
	if enabled == state then return end
	enabled = state
	if enabled then
		scan()
	else
		clearAll()
	end
	if syncMasterToggleUI then
		syncMasterToggleUI(enabled)
	end
end

local function triggerTacticalPulse()
	setEnabled(true)
	local myToken = pulseToken
	task.delay(CFG.PulseDuration, function()
		if pulseToken == myToken and enabled then
			setEnabled(false)
		end
	end)
end

local lastScanCheck = 0
local reported = false
local function espStep(dt)
	if not enabled then return end
	local camPos = getCameraOrigin()
	local fadeSpeed = (CFG.FadeInTime > 0) and (dt / CFG.FadeInTime) or 1
	lastScanCheck += dt
	if lastScanCheck >= 0.4 then
		lastScanCheck = 0
		scan()
	end
	for model, entry in pairs(active) do
		local hum = model and model.Parent and model:FindFirstChildOfClass("Humanoid")
		if not model or not model.Parent or (hum and hum.Health <= 0) then   -- ESP: died since the last scan
			removeESP(model)
		else
			local root = getModelRoot(model)
			local dist = root and (root.Position - camPos).Magnitude or math.huge
			entry.dist = dist
			if CFG.DistanceFilter and dist > CFG.MaxDistance then
				removeESP(model)
			else
				entry.fadeFactor = math.min(1, entry.fadeFactor + fadeSpeed)
				local rangeMultiplier = 1
				if CFG.DistanceFilter and CFG.RangeFade and CFG.MaxDistance > 0 then
					local fadeStart = CFG.MaxDistance * 0.70
					if dist > fadeStart then
						rangeMultiplier = math.clamp(1 - ((dist - fadeStart) / (CFG.MaxDistance - fadeStart)), 0, 1)
					end
				end
				local visibility = entry.fadeFactor * rangeMultiplier
				entry.hl.FillTransparency = 1 - ((1 - CFG.FillAlpha) * visibility)
				entry.hl.OutlineTransparency = 1 - ((1 - CFG.StrokeAlpha) * visibility)
				if entry.tag then
					entry.tag.Enabled = CFG.ShowNameTags and (visibility > 0.15)
					if entry.tag.Enabled and entry.distLbl then
						entry.distLbl.Text = string.format("[%s] • %dm", entry.teamName, math.floor(dist))
						-- ESP: health bar (living players with a Humanoid)
						local hum = model:FindFirstChildOfClass("Humanoid")
						if entry.hpBack then
							if hum and not entry.isDead and hum.MaxHealth > 0 then
								local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
								entry.hpBack.Visible = true
								entry.hpFill.Size = UDim2.fromScale(f, 1)
								entry.hpFill.BackgroundColor3 = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(90, 220, 110), f)
							else
								entry.hpBack.Visible = false
							end
						end
					end
				end
			end
		end
	end
end
table.insert(conns, RunService.RenderStepped:Connect(function(dt)
	local ok, err = pcall(espStep, dt)
	if not ok and not reported then        -- ESP: say what broke once instead of failing silently every frame
		reported = true
		warn("[Eve] ESP error: " .. tostring(err))
		notify("ESP error", tostring(err))
	end
end))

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
	local ring = Instance.new("Part")
	ring.Name = "SoundPing"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(90, 220, 255)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.15, 1.5, 1.5)
	ring.CFrame = CFrame.new(worldPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = vizFolder
	local expandTween = TweenService:Create(ring, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 14, 14),
		Transparency = 1,
	})
	expandTween.Completed:Connect(function()
		if ring and ring.Parent then
			ring:Destroy()
		end
	end)
	expandTween:Play()
end

local hookedSounds = setmetatable({}, { __mode = "k" })
local function hookSoundInstance(inst)
	if not inst:IsA("Sound") or hookedSounds[inst] then return end
	hookedSounds[inst] = true
	local function onPlayed()
		if not CFG.SoundVizEnabled then return end
		local p = inst.Parent
		if p and p:IsA("BasePart") then
			spawnSoundRing(p.Position)
		elseif p and p:IsA("Attachment") then
			spawnSoundRing(p.WorldPosition)
		end
	end
	table.insert(conns, inst.Played:Connect(onPlayed))
	if inst.IsPlaying then
		onPlayed()
	end
end

for _, desc in ipairs(Workspace:GetDescendants()) do
	if desc:IsA("Sound") then
		hookSoundInstance(desc)
	end
end
table.insert(conns, Workspace.DescendantAdded:Connect(function(desc)
	if desc:IsA("Sound") then
		hookSoundInstance(desc)
	end
end))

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
			warn("[ESP] Error in '" .. mod.Name .. "': " .. tostring(err))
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
E.setEnabled = setEnabled
E.pulse = triggerTacticalPulse
E.setShowNameTags = function(state)
	CFG.ShowNameTags = state
	for _, entry in pairs(active) do
		if entry.tag then
			entry.tag.Enabled = state
		end
	end
end
E.setFilter = function(key, state)       -- ShowEnemies / ShowTeammates / ShowDead / ThroughWalls / DistanceFilter / UseTeamColor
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
		CFG.ColorDead = p.Dead
		CFG.ColorStroke = p.Stroke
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
-- prints what the team check sees on the nearest other player, to tune it to the game
E.inspect = function()
	local chars = Workspace:FindFirstChild("characters")
	if not chars then notify("Inspect", "workspace.characters not found."); return false end
	local others, mine = {}, {}
	for _, m in ipairs(chars:GetChildren()) do
		if m:IsA("Model") then
			if isMyModel(m) then mine[#mine + 1] = m:GetFullName()
			else others[#others + 1] = { m = m, d = getDistanceToModel(m) } end
		end
	end
	table.sort(others, function(a, b) return a.d < b.d end)
	local lines = { ("[Eve] Inspect: %d rig(s) in workspace.characters, skipped as you: %s"):format(
		#chars:GetChildren(), #mine > 0 and table.concat(mine, ", ") or "none") }
	for n = 1, math.min(3, #others) do
		local m, d = others[n].m, others[n].d
		relCache[m] = nil
		local inside, adorned = teamTagsOf(m)
		local owner = safeResolveOwner(m)
		local mate = tagMateOf(m)
		lines[#lines + 1] = ("[Eve] #%d %s (%dm, owner %s, name tag %s): %s"):format(n, m:GetFullName(), math.floor(d),
			owner and owner.Name or "?", mate and mate.Name or "none", hasTeamTag(m) and "ALLY" or "ENEMY")
		for _, g in ipairs(inside) do
			lines[#lines + 1] = ("    in character: %s %s (Enabled=%s)"):format(g.ClassName, g:GetFullName(), tostring(g.Enabled))
		end
		for _, a in ipairs(adorned) do lines[#lines + 1] = "    PlayerGui tag adorned to: " .. a:GetFullName() end
		for k, v in pairs(m:GetAttributes()) do lines[#lines + 1] = ("    attribute %s = %s"):format(k, tostring(v)) end
		for _, ch in ipairs(m:GetChildren()) do
			if not ch:IsA("BasePart") then lines[#lines + 1] = ("    child %s (%s)"):format(ch.Name, ch.ClassName) end
		end
	end
	if #others == 0 then lines[#lines + 1] = "[Eve] no other players found" end
	print(table.concat(lines, "\n"))
	notify("Inspect", ("Listed the %d nearest other players in the console (F9). You: %s"):format(
		math.min(3, #others), #mine > 0 and "recognised" or "NOT recognised"))
end
-- Team probe: rigs are numbered with nothing inside them, and no world GUI points at them, so the
-- teammate tags must be drawn from your PlayerGui (GUID-named UIs) or decided by game state.
-- This dumps both: every PlayerGui UI (billboards with what they're pointed at, screen UIs with
-- their visible text), and any team-like fields in the game's shared_state module.
E.probe = function()
	local chars = Workspace:FindFirstChild("characters")
	local rigs = {}
	if chars then for _, m in ipairs(chars:GetChildren()) do rigs[m] = true end end
	local function rigOf(inst)
		local cur = inst
		while cur and cur ~= game do
			if rigs[cur] then return cur end
			cur = cur.Parent
		end
	end
	local out = {}
	local function add(line) out[#out + 1] = line end
	local function sampleTexts(gui, n)
		local t = {}
		for _, d in ipairs(gui:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then
				t[#t + 1] = string.format("%q", string.sub(d.Text, 1, 30))
				if #t >= n then break end
			end
		end
		return table.concat(t, " ")
	end

	add(("[Eve] Probe2 - you: %s, rigs in workspace.characters: %d"):format(LP.Name, chars and #chars:GetChildren() or 0))
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			local line = ("[Eve] PG %s (%s)"):format(g.Name, g.ClassName)
			if g:IsA("LayerCollector") then line ..= " enabled=" .. tostring(g.Enabled) end
			add(line .. " descendants=" .. #g:GetDescendants() .. " " .. sampleTexts(g, 4))
			-- billboards anywhere inside it, and what they're pointed at
			local shown = 0
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("BillboardGui") and shown < 8 then
					shown += 1
					local a = d.Adornee
					local rig = a and rigOf(a)
					add(("[Eve]     billboard %s | adornee %s | rig %s | enabled %s | %s"):format(d.Name,
						a and a:GetFullName() or "-", rig and rig.Name or "-", tostring(d.Enabled), sampleTexts(d, 2)))
				end
			end
			if g:IsA("BillboardGui") then
				local a = g.Adornee
				local rig = a and rigOf(a)
				add(("[Eve]     itself: adornee %s | rig %s"):format(a and a:GetFullName() or "-", rig and rig.Name or "-"))
			end
		end
	end
	-- team-like fields in the game's shared state (needs require)
	local ok, mod = pcall(function() return require(ReplicatedStorage.module.shared_state) end)
	if ok and type(mod) == "table" then
		local found = 0
		local function scanTable(t, path, depth)
			if depth > 3 or found >= 40 then return end
			for k, v in pairs(t) do
				local key = tostring(k)
				local lk = string.lower(key)
				if string.find(lk, "team") or string.find(lk, "squad") or string.find(lk, "side") or string.find(lk, "faction")
					or string.find(lk, "friend") or string.find(lk, "ally") then
					found += 1
					local shownV = type(v) == "table" and ("table{" .. (function() local c = 0 for _ in pairs(v) do c += 1 end return c end)() .. "}") or tostring(v)
					add(("[Eve] STATE %s.%s = %s"):format(path, key, shownV))
				end
				if type(v) == "table" then scanTable(v, path .. "." .. key, depth + 1) end
			end
		end
		scanTable(mod, "shared_state", 0)
		add(("[Eve] STATE scan done: %d team-like fields"):format(found))
	else
		add("[Eve] STATE: couldn't require ReplicatedStorage.module.shared_state")
	end
	for n = 1, #out, 25 do
		print(table.concat(out, "\n", n, math.min(n + 24, #out)))
	end
	notify("Team probe", "Done - details in the console (F9).")
end
-- Team dumper: finds how Deadline stores teams ("ANTO" / "SYNO"). Writes everything to
-- GardenOfEden/eve_team_dump.txt in the executor's workspace (too long for the console):
--  1. every instance whose name, attribute, value or text mentions anto / syno
--  2. the full tree of the scoreboard UI (the one with the ANTO / SYNO columns and player names)
--  3. script memory (getgc): tables with a key or string value mentioning anto / syno
E.dump = function()
	local out = {}
	local function add(line) out[#out + 1] = line end
	local function hit(str)
		if type(str) ~= "string" then return false end
		local l = string.lower(str)
		return string.find(l, "anto", 1, true) ~= nil or string.find(l, "syno", 1, true) ~= nil
	end
	local playerNames = {}
	for _, plr in ipairs(Players:GetPlayers()) do playerNames[plr.Name] = true; playerNames[plr.DisplayName] = true end

	-- 1. instances
	add("==== 1. INSTANCES mentioning anto / syno ====")
	local roots = { Workspace, ReplicatedStorage, Players, Lighting,
		game:GetService("ReplicatedFirst"), game:GetService("Teams"), game:GetService("StarterGui"), game:GetService("SoundService") }
	local nInst, scoreboards = 0, {}
	local function checkInst(d)
		local why = {}
		if hit(d.Name) then why[#why + 1] = "name" end
		local okA, attrs = pcall(d.GetAttributes, d)
		if okA then
			for k, v in pairs(attrs) do
				if hit(k) or hit(tostring(v)) then why[#why + 1] = ("attr %s=%s"):format(k, tostring(v)) end
			end
		end
		if d:IsA("ValueBase") then
			local okV, v = pcall(function() return d.Value end)
			if okV and hit(typeof(v) == "Instance" and v.Name or tostring(v)) then why[#why + 1] = "value=" .. tostring(v) end
		end
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			if hit(d.Text) then
				why[#why + 1] = ("text=%q"):format(d.Text)
				local sg = d:FindFirstAncestorWhichIsA("LayerCollector")
				if sg then scoreboards[sg] = true end
			end
		end
		if #why > 0 and nInst < 300 then
			nInst += 1
			add(("%s (%s): %s"):format(d:GetFullName(), d.ClassName, table.concat(why, "; ")))
		end
	end
	for _, r in ipairs(roots) do
		local ok, all = pcall(function() return r:GetDescendants() end)
		if ok then for _, d in ipairs(all) do pcall(checkInst, d) end end
	end
	if getnilinstances then
		local ok, nils = pcall(getnilinstances)
		if ok then for _, d in ipairs(nils) do pcall(checkInst, d) end end
	end
	add(("(%d matches)"):format(nInst))

	-- 2. scoreboard tree(s)
	for sg in pairs(scoreboards) do
		add("")
		add("==== 2. SCOREBOARD TREE " .. sg:GetFullName() .. " ====")
		local n = 0
		local function walk(inst, depth)
			if n >= 900 then return end
			n += 1
			local extra = ""
			if inst:IsA("TextLabel") or inst:IsA("TextButton") then
				extra = (" text=%q"):format(inst.Text)
				if playerNames[inst.ContentText] then extra ..= "  <-- PLAYER" end
			end
			if inst:IsA("GuiObject") then
				extra ..= (" vis=%s order=%d pos=%d,%d"):format(tostring(inst.Visible), inst.LayoutOrder,
					math.floor(inst.AbsolutePosition.X), math.floor(inst.AbsolutePosition.Y))
				if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then extra ..= " img=" .. inst.Image end
			end
			for k, v in pairs(inst:GetAttributes()) do extra ..= (" @%s=%s"):format(k, tostring(v)) end
			add(string.rep("  ", depth) .. inst.Name .. " (" .. inst.ClassName .. ")" .. extra)
			for _, ch in ipairs(inst:GetChildren()) do walk(ch, depth + 1) end
		end
		walk(sg, 0)
	end
	if next(scoreboards) == nil then add(""); add("==== 2. no UI with ANTO / SYNO text found (open the scoreboard and dump again) ====") end

	-- 3. script memory
	add("")
	add("==== 3. MEMORY (getgc tables mentioning anto / syno) ====")
	if getgc then
		local ok, objs = pcall(getgc, true)
		local nT = 0
		if ok then
			for i, t in ipairs(objs) do
				if nT >= 80 then break end
				if type(t) == "table" then
					local okP, found = pcall(function()
						for k, v in next, t do
							if hit(k) or (type(v) == "string" and hit(v)) then return { k = k, v = v } end
						end
					end)
					if okP and found then
						nT += 1
						local keys, c = {}, 0
						for k, v in next, t do
							c += 1
							if c > 12 then break end
							local vs = typeof(v) == "Instance" and ("<" .. v:GetFullName() .. ">") or tostring(v)
							keys[#keys + 1] = tostring(k) .. "=" .. string.sub(vs, 1, 50)
						end
						add(("[%d] %s=%s | %s"):format(nT, tostring(found.k), tostring(found.v), table.concat(keys, ", ")))
					end
				end
				if i % 5000 == 0 then task.wait() end
			end
		end
		add(("(%d tables)"):format(nT))
	else
		add("(your executor has no getgc)")
	end

	local path = CACHE .. "/eve_team_dump.txt"
	local text = table.concat(out, "\n")
	local okW = pcall(writefile, path, text)
	print(("[Eve] Team dump: %d instance matches, %d scoreboard(s). Saved to %s"):format(nInst, (function()
		local c = 0 for _ in pairs(scoreboards) do c += 1 end return c end)(), okW and path or "(write failed)"))
	notify("Team dumper", okW and ("Saved to " .. path .. " in your executor's workspace folder.") or "Couldn't write the file.")
end
-- Rig dumper: rigs in workspace.characters are numbered with an internal id, not the UserId the
-- scoreboard uses. This looks for what links the two: script-memory tables that contain a rig's id,
-- with any Player or UserId next to it marked, plus the rig's replication_streams remote.
-- Writes GardenOfEden/eve_rig_dump.txt.
E.dumpRigs = function()
	local out = {}
	local function add(line) out[#out + 1] = line end
	local chars = Workspace:FindFirstChild("characters")
	if not chars then notify("Rig dumper", "workspace.characters not found."); return false end
	local userIds = {}
	for _, plr in ipairs(Players:GetPlayers()) do userIds[plr.UserId] = plr end
	add(("you: %s UserId %d"):format(LP.Name, LP.UserId))
	local ids, idSet = {}, {}
	for _, m in ipairs(chars:GetChildren()) do
		if m:IsA("Model") and tonumber(m.Name) and #ids < 6 then
			ids[#ids + 1] = m.Name
			idSet[m.Name] = true
			idSet[tonumber(m.Name)] = m.Name
		end
	end
	add("rigs checked: " .. table.concat(ids, ", "))
	local streams = ReplicatedStorage:FindFirstChild("actions") and ReplicatedStorage.actions:FindFirstChild("replication_streams")
	for _, id in ipairs(ids) do
		local r = streams and streams:FindFirstChild(id)
		if r then
			local attrs = {}
			for k, v in pairs(r:GetAttributes()) do attrs[#attrs + 1] = k .. "=" .. tostring(v) end
			add(("stream %s (%s) attrs: %s children: %d"):format(id, r.ClassName, table.concat(attrs, ", "), #r:GetChildren()))
		end
	end
	local function show(v)
		if typeof(v) == "Instance" then
			if v:IsA("Player") then return "<PLAYER " .. v.Name .. ">" end
			return "<" .. v:GetFullName() .. ">"
		end
		if type(v) == "number" and userIds[v] then return tostring(v) .. " <USERID " .. userIds[v].Name .. ">" end
		if type(v) == "string" and tonumber(v) and userIds[tonumber(v)] then return v .. " <USERID " .. userIds[tonumber(v)].Name .. ">" end
		return string.sub(tostring(v), 1, 60)
	end
	add("")
	add("==== memory tables containing a rig id ====")
	if getgc then
		local ok, objs = pcall(getgc, true)
		local found = 0
		if ok then
			for i, t in ipairs(objs) do
				if found >= 120 then break end
				if type(t) == "table" then
					local okP, rig = pcall(function()
						for k, v in next, t do
							if idSet[k] then return type(idSet[k]) == "string" and idSet[k] or tostring(k) end
							if (type(v) == "string" or type(v) == "number") and idSet[v] then
								return type(idSet[v]) == "string" and idSet[v] or tostring(v)
							end
						end
					end)
					if okP and rig then
						found += 1
						local parts, c, hasOwner = {}, 0, false
						for k, v in next, t do
							c += 1
							if c > 16 then break end
							local sv = show(v)
							if string.find(sv, "<PLAYER", 1, true) or string.find(sv, "<USERID", 1, true) then hasOwner = true end
							parts[#parts + 1] = tostring(k) .. "=" .. sv
						end
						add(("[rig %s]%s %s"):format(rig, hasOwner and " OWNER-LINK" or "", table.concat(parts, ", ")))
					end
				end
				if i % 5000 == 0 then task.wait() end
			end
		end
		add(("(%d tables)"):format(found))
	else
		add("(no getgc in this executor)")
	end
	local path = CACHE .. "/eve_rig_dump.txt"
	local okW = pcall(writefile, path, table.concat(out, "\n"))
	notify("Rig dumper", okW and ("Saved to " .. path) or "Couldn't write the file.")
end
E.rescan = function()
	refreshFolders()
	if enabled then scan() end
end
E.miscModules = CFG.MiscModules
E.miscState = miscState
E.setMisc = runModuleCallback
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
	local tg = Toggle(r, value, onChange)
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
	return Dropdown(r, options, table.find(options, current), function(k) onPick(options[k]) end, panelMaid, width)
end
local function SliderRow(card, order, first, def, value, onChange)
	local r = Row(card, 64, order, first)
	return Slider(new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = r }), def, value, onChange, panelMaid)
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
			if i.KeyCode ~= Enum.KeyCode.Escape then set(i.KeyCode) end
			if b.Parent then b.Text = get().Name; tween(bs, 0.2, { Color = C.line2 }) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end
local function CfgToggle(card, order, first, label, desc, key)
	return ToggleRow(card, order, first, label, desc, CFG[key], function(v) E.setFilter(key, v) end)
end

local function buildVisuals(cols)
	local vc = Card(cols[1], "Vision Controls", 1)
	ToggleRow(vc, 1, true, "Enable Vision", "Highlight players (" .. CFG.ToggleKey.Name .. ")", E.isEnabled(), E.setEnabled, "esp")
	ButtonRow(vc, 2, { { "Tactical Pulse (" .. CFG.PulseDuration .. "s Scan)", "scan", true, E.pulse } })
	ToggleRow(vc, 3, false, "Overhead Name & Distance", "Name, side, distance and health", CFG.ShowNameTags, E.setShowNameTags)

	local tf = Card(cols[1], "Target Filters", 2)
	CfgToggle(tf, 1, true, "Show Enemies", "Players without a team tag", "ShowEnemies")
	CfgToggle(tf, 2, false, "Show Teammates", "Players with the game's team tag over them", "ShowTeammates")
	CfgToggle(tf, 3, false, "Through Walls", "Off: only highlight what you can see", "ThroughWalls")

	local st = Card(cols[1], "Status", 3)
	local r = Row(st, 40, 1, true)
	text({ Text = "Highlighted", TextColor3 = C.g3, Size = UDim2.new(1, -120, 1, 0), Parent = r })
	local count = text({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 120, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	local acc = 1
	panelMaid:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.3 then return end
		acc = 0
		count.Text = E.isEnabled() and (E.count() .. " / " .. CFG.MaxHighlights) or "Vision off"
	end))

	local ds = Card(cols[2], "Distance & Style", 1)
	CfgToggle(ds, 1, true, "Enable Max Distance Filter", "Ignore players further than the distance below", "DistanceFilter")
	ToggleRow(ds, 2, false, "Smooth Range Fade", "Fade out over the last 30% of the range", CFG.RangeFade, function(v) CFG.RangeFade = v end)
	SliderRow(ds, 3, false, { "Max Distance (Studs)", 50, 1500, CFG.MaxDistance, "", 0 }, CFG.MaxDistance, E.setMaxDistance)
	DropRow(ds, 4, false, "Color Preset", CFG.PresetOrder, CFG.ActivePreset, E.setPreset)
	CfgToggle(ds, 5, false, "Use Roblox TeamColor", "Colour by the player's Roblox team colour", "UseTeamColor")
	SliderRow(ds, 6, false, { "Fill Transparency", 0, 1, CFG.FillAlpha, "", 2 }, CFG.FillAlpha, function(v) CFG.FillAlpha = v end)
	SliderRow(ds, 7, false, { "Outline Transparency", 0, 1, CFG.StrokeAlpha, "", 2 }, CFG.StrokeAlpha, function(v) CFG.StrokeAlpha = v end)
end

local function buildWorld(cols)
	local tod = Card(cols[1], "Time of Day Override", 1)
	ToggleRow(tod, 1, true, "Enable Time Override", "Lock the clock to the time below", CFG.TimeOverrideEnabled, E.setTimeOverride)
	SliderRow(tod, 2, false, { "Clock Time (0 - 24h)", 0, 24, CFG.ClockTime, "", 1 }, CFG.ClockTime, E.setClockTime)

	local fog = Card(cols[1], "Fog Override", 2)
	ToggleRow(fog, 1, true, "Enable Fog Override", "Set the fog distance below", CFG.FogOverrideEnabled, E.setFogOverride)
	SliderRow(fog, 2, false, { "Fog End Distance", 50, 5000, CFG.FogEnd, "", 0 }, CFG.FogEnd, E.setFogEnd)

	local au = Card(cols[2], "Audio Diagnostics", 1)
	ToggleRow(au, 1, true, "3D Sound & Footstep Rings", "A ring wherever a sound plays", CFG.SoundVizEnabled, E.setSoundViz)
	SliderRow(au, 2, false, { "Sound Ring Range", 50, 600, CFG.SoundVizMaxDist, "", 0 }, CFG.SoundVizMaxDist, function(v) CFG.SoundVizMaxDist = v end)
end

local function buildMisc(cols)
	local kb = Card(cols[1], "Keybinds (Click to Rebind)", 1)
	KeyRow(kb, 1, true, "Toggle Vision Key", "Turns Vision on and off", function() return CFG.ToggleKey end, E.setToggleKey)
	KeyRow(kb, 2, false, "Hide / Show Menu Key", "Hides this window", function() return CFG.MenuKey end, E.setMenuKey)

	local qa = Card(cols[1], "Quick Actions", 2)
	ButtonRow(qa, 1, { { "Force Rescan Folders", "rotate-ccw", false, E.rescan } })
	ButtonRow(qa, 2, { { "Inspect nearest player", "scan", false, E.inspect } })
	ButtonRow(qa, 3, { { "Team probe", "activity", false, E.probe } })
	ButtonRow(qa, 4, { { "Team dumper", "save", true, E.dump } })
	ButtonRow(qa, 5, { { "Rig dumper", "save", true, E.dumpRigs } })

	local mm = Card(cols[2], "Custom Misc Modules", 1)
	for i, mod in ipairs(E.miscModules) do
		ToggleRow(mm, i, i == 1, mod.Name, mod.Desc or "", E.miscState[mod.Name], function(v) E.setMisc(mod, v) end)
	end
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "visuals", icon = "scan", name = "Visuals", desc = "Vision controls, target filters, distance and style.", build = buildVisuals },
	{ id = "world", icon = "monitor", name = "World", desc = "Time of day, fog and sound rings.", build = buildWorld },
	{ id = "misc", icon = "keyboard", name = "Misc", desc = "Keybinds, quick actions and misc modules.", build = buildMisc },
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
