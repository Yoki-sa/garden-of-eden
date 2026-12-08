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
	ToggleKey = Enum.KeyCode.RightShift,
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

local guiParent = (gethui and gethui()) or CoreGui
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
root:add(UIS.InputBegan:Connect(function(i)
	if i.KeyCode == CONFIG.ToggleKey and not KEYCAP.active and not UIS:GetFocusedTextBox() then setShown(not shown) end
end))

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
	local T = 19
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, Parent = parent })
	text({ Text = def[1], FontFace = F(Enum.FontWeight.Medium), Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, -80, 0, 16), Parent = row })
	local out = text({ Text = tostring(value) .. suffix, TextSize = 13, TextColor3 = C.g3, AnchorPoint = Vector2.new(1, 0),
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
		local r = math.floor(v + 0.5)
		if r ~= current then current = r; onChange(r) end
		out.Text = tostring(r) .. suffix; bText.Text = out.Text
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
			to(math.floor(last + 0.5), 0.28)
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
local TOGGLES, S, CFG = {}, nil, nil     -- TOGGLES: stateKey -> toggle on the open panel
local E = {}                             -- engine functions the panels call
do
local Lighting          = ref(game:GetService("Lighting"))
local CollectionService = ref(game:GetService("CollectionService"))
local SoundService      = ref(game:GetService("SoundService"))

local PRESETS = {
	["Default"]       = { Enemy = Color3.fromRGB(255, 65, 65),  Teammate = Color3.fromRGB(60, 175, 255), Dead = Color3.fromRGB(130, 130, 130), Stroke = Color3.fromRGB(255, 255, 255) },
	["Neon Cyber"]    = { Enemy = Color3.fromRGB(255, 0, 140),  Teammate = Color3.fromRGB(0, 255, 210),  Dead = Color3.fromRGB(110, 95, 140),  Stroke = Color3.fromRGB(255, 255, 255) },
	["High Contrast"] = { Enemy = Color3.fromRGB(255, 230, 0),  Teammate = Color3.fromRGB(0, 140, 255),  Dead = Color3.fromRGB(160, 160, 160), Stroke = Color3.fromRGB(0, 0, 0) },
	["Stealth"]       = { Enemy = Color3.fromRGB(195, 70, 70),  Teammate = Color3.fromRGB(75, 120, 170), Dead = Color3.fromRGB(90, 90, 95),    Stroke = Color3.fromRGB(200, 200, 210) },
}

S = {
	esp = false, showEnemies = true, showTeammates = true, showDead = true, showTags = true,
	throughWalls = true, teamColor = false, distanceFilter = true, rangeFade = true,
	fullbright = false, timeOverride = false, fogOverride = false, soundRings = false,
	noSpread = false, noRecoil = false, hitmarker = true,
}
CFG = {
	presetOrder = { "Default", "Neon Cyber", "High Contrast", "Stealth" },
	preset = "Default",
	colors = table.clone(PRESETS.Default),
	maxDistance = 500,         -- studs
	fillTransparency = 60,     -- percent
	outlineTransparency = 20,  -- percent
	fadeIn = 0.25,             -- seconds for a new highlight to fade in
	pulseTime = 3,             -- seconds the pulse scan stays on
	maxHighlights = 30,        -- Roblox draws at most 31 Highlights per client
	clockTime = 14,
	fogEnd = 2000,
	soundRange = 250,
	espKey = Enum.KeyCode.X,
	aliveTag = "AliveCharacter",
	deadTag = "DeadRagdoll",
}

local function syncToggle(key)
	local tg = TOGGLES[key]
	if tg then tg.set(S[key]) end
end

-- ESP ------------------------------------------------------------------------------------------
-- Rewritten from the original:
--  * Roblox only draws 31 Highlights at once. Instead of first-come-first-served, every tick the
--    nearest living players get the highlights; everyone else still gets a name tag.
--  * Team / owner lookups (attribute searches, descendant scans) ran several times per player
--    every 0.4 s. They're now cached per player and refreshed once a second.
--  * The full folder rescan runs once a second; new / removed players are picked up instantly
--    by ChildAdded / ChildRemoved and CollectionService signals.
--  * Highlight objects are pooled and reused instead of destroyed and re-created.
--  * Tags show health (bar) as well as name, team and distance; dead = in the ragdoll folder,
--    tagged dead, OR a Humanoid at 0 health.
local espFolder = new("Folder", { Name = "Eve.ESP", Parent = guiParent })
root:add(espFolder)
local myId = tostring(LocalPlayer.UserId)
local ID_ATTRS   = { "userid", "UserId", "user_id", "PlayerId", "OwnerId" }
local TEAM_ATTRS = { "team", "Team", "TEAM", "faction", "Faction", "side", "Side", "team_id", "TeamId" }

local function findAttribute(model, names)
	for _, n in ipairs(names) do
		local v = model:GetAttribute(n)
		if v ~= nil then return v end
	end
	for _, ch in ipairs(model:GetChildren()) do
		for _, n in ipairs(names) do
			local v = ch:GetAttribute(n)
			if v ~= nil then return v end
		end
	end
end
local function rootOf(model)
	return model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
		or model:FindFirstChildWhichIsA("BasePart")
end
local function camPos()
	local cam = workspace.CurrentCamera
	if cam then return cam.CFrame.Position end
	local c = LocalPlayer.Character
	local r = c and rootOf(c)
	return r and r.Position or Vector3.zero
end
local function ownerOf(model)
	local p = Players:GetPlayerFromCharacter(model)
	if p then return p end
	local id = tonumber(findAttribute(model, ID_ATTRS))
	if id then
		p = Players:GetPlayerByUserId(id)
		if p then return p end
	end
	p = Players:FindFirstChild(model.Name)
	if p and p:IsA("Player") then return p end
end
local function teamValue(inst)
	if not inst then return nil end
	for _, n in ipairs(TEAM_ATTRS) do
		local v = inst:GetAttribute(n)
		if v ~= nil and tostring(v) ~= "" then return tostring(v) end
	end
	for _, n in ipairs(TEAM_ATTRS) do
		local o = inst:FindFirstChild(n)
		if o and o:IsA("ValueBase") and o.Value ~= nil then
			return typeof(o.Value) == "Instance" and o.Value.Name or tostring(o.Value)
		end
	end
end
local selfCache = setmetatable({}, { __mode = "k" })
local function isMine(model)
	local c = LocalPlayer.Character
	if c and (model == c or model:IsDescendantOf(c)) then return true end
	if selfCache[model] ~= nil then return selfCache[model] end
	local id = findAttribute(model, ID_ATTRS)
	local mine = (id ~= nil and tostring(id) == myId) or model.Name == LocalPlayer.Name
	selfCache[model] = mine
	return mine
end
-- friendly?, team colour (Roblox teams only), display name, team label
local function relation(model)
	local owner = ownerOf(model)
	local name = owner and owner.DisplayName or model.Name
	if owner and LocalPlayer.Team and owner.Team and not LocalPlayer.Neutral and not owner.Neutral then
		return owner.Team == LocalPlayer.Team, owner.TeamColor.Color, name, owner.Team.Name
	end
	local chars = workspace:FindFirstChild("characters")
	local myRig = LocalPlayer.Character or (chars and chars:FindFirstChild(LocalPlayer.Name))
	local mine = teamValue(myRig) or teamValue(LocalPlayer) or (LocalPlayer.Team and LocalPlayer.Team.Name)
	local theirs = teamValue(model) or (owner and (teamValue(owner) or (owner.Team and owner.Team.Name)))
	if mine and theirs then return string.lower(mine) == string.lower(theirs), nil, name, theirs end
	-- the game only draws its own overhead tag on teammates
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BillboardGui") and d.Enabled then return true, nil, name, "Ally" end
	end
	return false, nil, name, theirs or "Enemy"
end

local ents = {}                  -- model -> entity
local hlPool = {}
local function takeHL()
	local h = table.remove(hlPool) or new("Highlight", { Name = "EveHL", Parent = espFolder })
	h.FillTransparency, h.OutlineTransparency, h.Enabled = 1, 1, true
	return h
end
local function giveHL(h)
	h.Enabled = false; h.Adornee = nil
	hlPool[#hlPool + 1] = h
end

local function makeTag(e)
	local bb = new("BillboardGui", { Name = "EveTag", Size = UDim2.fromOffset(160, 44), StudsOffset = Vector3.new(0, 2.8, 0),
		AlwaysOnTop = true, LightInfluence = 0, MaxDistance = math.huge, Parent = espFolder })
	e.tagName = text({ Size = UDim2.new(1, 0, 0, 16), TextSize = 13, FontFace = F(Enum.FontWeight.SemiBold),
		TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.35, Parent = bb })
	e.tagInfo = text({ Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 14), TextSize = 11, TextColor3 = Color3.fromRGB(230, 235, 245),
		TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.4, Parent = bb })
	local back = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(60, 4),
		BackgroundColor3 = Color3.fromRGB(20, 20, 20), BackgroundTransparency = 0.2, Parent = bb })
	corner(back, 99)
	e.hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(90, 220, 110), Parent = back })
	corner(e.hpFill, 99)
	e.hpBack = back
	e.tag = bb
end

local function hideEnt(e)
	e.shown = false
	if e.hl then giveHL(e.hl); e.hl = nil end
	if e.tag then e.tag.Enabled = false end
	e.vis = 0
end
local function untrack(model)
	local e = ents[model]
	if not e then return end
	ents[model] = nil
	if e.hl then giveHL(e.hl) end
	if e.tag then e.tag:Destroy() end
end
local function track(model, dead)
	if not (S.esp and model:IsA("Model")) then return end
	local e = ents[model]
	if e then e.srcDead = e.srcDead or dead; return end
	ents[model] = { model = model, srcDead = dead, vis = 0, relAt = -1, dist = math.huge }
end

local hooked = {}
local function hookFolder(folder, dead)
	if not folder or hooked[folder] then return end
	hooked[folder] = true
	root:add(folder.ChildAdded:Connect(function(m) track(m, dead) end))
	root:add(folder.ChildRemoved:Connect(untrack))
	root:add(folder.Destroying:Connect(function() hooked[folder] = nil end))
end
local function folders()
	local alive = workspace:FindFirstChild("characters")
	local ignore = workspace:FindFirstChild("ignore")
	local dead = (ignore and ignore:FindFirstChild("ragdolls")) or workspace:FindFirstChild("ragdolls")
	hookFolder(alive, false); hookFolder(dead, true)
	return alive, dead
end
local function fullScan()
	local alive, dead = folders()
	if alive then for _, m in ipairs(alive:GetChildren()) do track(m, false) end end
	if dead then for _, m in ipairs(dead:GetChildren()) do track(m, true) end end
	for _, m in ipairs(CollectionService:GetTagged(CFG.aliveTag)) do track(m, false) end
	for _, m in ipairs(CollectionService:GetTagged(CFG.deadTag)) do track(m, true) end
end
root:add(workspace.ChildAdded:Connect(function(c)
	if c.Name == "characters" or c.Name == "ragdolls" or c.Name == "ignore" then task.defer(folders) end
end))
root:add(CollectionService:GetInstanceAddedSignal(CFG.aliveTag):Connect(function(m) track(m, false) end))
root:add(CollectionService:GetInstanceAddedSignal(CFG.deadTag):Connect(function(m) track(m, true) end))
root:add(CollectionService:GetInstanceRemovedSignal(CFG.aliveTag):Connect(untrack))
root:add(CollectionService:GetInstanceRemovedSignal(CFG.deadTag):Connect(untrack))

local stats = { tracked = 0, highlighted = 0 }
local function colorOf(e)
	if e.dead then return CFG.colors.Dead end
	if S.teamColor and e.tcolor then return e.tcolor end
	return e.friendly and CFG.colors.Teammate or CFG.colors.Enemy
end

-- every 0.15 s: who to show, who gets the highlights, refresh tag text
local function think()
	local now, cp, list = os.clock(), camPos(), {}
	local tracked = 0
	for model, e in pairs(ents) do
		if not model.Parent then
			untrack(model)
		elseif isMine(model) then
			hideEnt(e)
		else
			tracked += 1
			local r = rootOf(model)
			e.dist = r and (r.Position - cp).Magnitude or math.huge
			e.hum = model:FindFirstChildOfClass("Humanoid")
			e.dead = e.srcDead or (e.hum ~= nil and e.hum.Health <= 0)
			if now - e.relAt > 1 then
				e.friendly, e.tcolor, e.name, e.team = relation(model)
				e.relAt = now
			end
			local show
			if e.dead then show = S.showDead
			elseif e.friendly then show = S.showTeammates
			else show = S.showEnemies end
			if show and S.distanceFilter and e.dist > CFG.maxDistance then show = false end
			if show and r then list[#list + 1] = e else hideEnt(e) end
		end
	end
	-- living players first, nearest first
	table.sort(list, function(a, b)
		if a.dead ~= b.dead then return not a.dead end
		return a.dist < b.dist
	end)
	local hlCount = 0
	for i, e in ipairs(list) do
		local color = colorOf(e)
		if i <= CFG.maxHighlights then
			if not e.hl then e.hl = takeHL(); e.hl.Adornee = e.model end
			hlCount += 1
			e.hl.FillColor = color
			e.hl.OutlineColor = CFG.colors.Stroke
			e.hl.DepthMode = S.throughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
		elseif e.hl then
			giveHL(e.hl); e.hl = nil
		end
		if S.showTags then
			if not e.tag then makeTag(e) end
			e.tag.Adornee = e.model:FindFirstChild("Head") or rootOf(e.model)
			e.tagName.Text = e.name or e.model.Name
			e.tagName.TextColor3 = color
			e.tagInfo.Text = ("[%s] • %dm"):format(e.dead and "Dead" or (e.team or "?"), math.floor(e.dist))
			local hum = e.hum
			if hum and not e.dead and hum.MaxHealth > 0 then
				local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
				e.hpBack.Visible = true
				e.hpFill.Size = UDim2.fromScale(f, 1)
				e.hpFill.BackgroundColor3 = Color3.fromRGB(235, 70, 60):Lerp(Color3.fromRGB(90, 220, 110), f)
			else
				e.hpBack.Visible = false
			end
		elseif e.tag then
			e.tag.Enabled = false
		end
		e.shown = true
	end
	stats.tracked, stats.highlighted = tracked, hlCount
end

-- every frame: fade in, fade out near the range limit
local function draw(dt)
	local step = CFG.fadeIn > 0 and dt / CFG.fadeIn or 1
	local fill, outline = CFG.fillTransparency / 100, CFG.outlineTransparency / 100
	for _, e in pairs(ents) do
		if e.shown then
			e.vis = math.min(1, e.vis + step)
			local range = 1
			if S.distanceFilter and S.rangeFade and CFG.maxDistance > 0 then
				local start = CFG.maxDistance * 0.7
				if e.dist > start then range = math.clamp(1 - (e.dist - start) / (CFG.maxDistance - start), 0, 1) end
			end
			local v = e.vis * range
			if e.hl then
				e.hl.FillTransparency = 1 - (1 - fill) * v
				e.hl.OutlineTransparency = 1 - (1 - outline) * v
			end
			if e.tag then e.tag.Enabled = S.showTags and v > 0.15 end
		end
	end
end

local thinkAcc, scanAcc = 0, 0
root:add(RunService.RenderStepped:Connect(function(dt)
	if not S.esp then return end
	scanAcc += dt; thinkAcc += dt
	if scanAcc >= 1 then scanAcc = 0; fullScan() end
	if thinkAcc >= 0.15 then thinkAcc = 0; think() end
	draw(dt)
end))
root:add(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
	for _, e in pairs(ents) do e.relAt = -1 end      -- re-check everyone's side next tick
end))

local pulseToken = 0
local function setESP(on)
	pulseToken += 1
	S.esp = on
	if on then
		fullScan(); think()
	else
		for m in pairs(ents) do untrack(m) end
		stats.tracked, stats.highlighted = 0, 0
	end
end
local function pulse()
	setESP(true); syncToggle("esp")
	local my = pulseToken
	task.delay(CFG.pulseTime, function()
		if pulseToken == my and S.esp then setESP(false); syncToggle("esp") end
	end)
end
local function setPreset(name)
	local p = PRESETS[name]
	if not p then return end
	CFG.preset = name
	CFG.colors = table.clone(p)
end
local function rescan()
	table.clear(selfCache)
	folders()
	if S.esp then fullScan(); think() end
end
root:add(UIS.InputBegan:Connect(function(i, processed)
	if processed or KEYCAP.active or UIS:GetFocusedTextBox() then return end
	if i.KeyCode == CFG.espKey then setESP(not S.esp); syncToggle("esp") end
end))

-- lighting --------------------------------------------------------------------------------------
-- originals are saved on the way in and restored on the way out (and when the window closes)
local orig = {}
local function setFullbright(on)
	S.fullbright = on
	if on then
		orig.ambient = orig.ambient or Lighting.Ambient
		orig.outdoor = orig.outdoor or Lighting.OutdoorAmbient
		Lighting.Ambient = Color3.fromRGB(185, 185, 185)
		Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 185)
	elseif orig.ambient then
		Lighting.Ambient, Lighting.OutdoorAmbient = orig.ambient, orig.outdoor
		orig.ambient, orig.outdoor = nil, nil
	end
end
local function setTimeOverride(on)
	S.timeOverride = on
	if on then
		orig.clock = orig.clock or Lighting.ClockTime
		Lighting.ClockTime = CFG.clockTime
	elseif orig.clock then
		Lighting.ClockTime = orig.clock; orig.clock = nil
	end
end
-- FogEnd alone does nothing while the map has an Atmosphere, so that's cleared too
local function setFogOverride(on)
	S.fogOverride = on
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if on then
		orig.fogEnd = orig.fogEnd or Lighting.FogEnd
		Lighting.FogEnd = CFG.fogEnd
		if atmo and not orig.atmo then
			orig.atmo = { inst = atmo, density = atmo.Density, haze = atmo.Haze }
			atmo.Density, atmo.Haze = 0, 0
		end
	else
		if orig.fogEnd then Lighting.FogEnd = orig.fogEnd; orig.fogEnd = nil end
		if orig.atmo then
			local a = orig.atmo
			if a.inst.Parent then a.inst.Density, a.inst.Haze = a.density, a.haze end
			orig.atmo = nil
		end
	end
end
-- the game resets lighting (round changes, zones); put the overrides straight back
root:add(Lighting.Changed:Connect(function(prop)
	if prop == "ClockTime" and S.timeOverride and math.abs(Lighting.ClockTime - CFG.clockTime) > 0.05 then
		Lighting.ClockTime = CFG.clockTime
	elseif prop == "FogEnd" and S.fogOverride and math.abs(Lighting.FogEnd - CFG.fogEnd) > 1 then
		Lighting.FogEnd = CFG.fogEnd
	elseif (prop == "Ambient" or prop == "OutdoorAmbient") and S.fullbright and Lighting[prop] ~= Color3.fromRGB(185, 185, 185) then
		Lighting[prop] = Color3.fromRGB(185, 185, 185)
	end
end))
local function setClockTime(v) CFG.clockTime = v; if S.timeOverride then Lighting.ClockTime = v end end
local function setFogEnd(v) CFG.fogEnd = v; if S.fogOverride then Lighting.FogEnd = v end end

-- sound rings -----------------------------------------------------------------------------------
-- Only hooks sounds while it's on (the original hooked every sound in the game permanently).
local vizFolder = new("Folder", { Name = "Eve.SoundViz" })
root:add(vizFolder)
local soundConns, hookedSounds = {}, setmetatable({}, { __mode = "k" })
local function ring(pos)
	if (pos - camPos()).Magnitude > CFG.soundRange then return end
	local p = new("Part", { Name = "SoundPing", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = Color3.fromRGB(90, 220, 255), Transparency = 0.25,
		Size = Vector3.new(0.15, 1.5, 1.5), CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Parent = vizFolder })
	local tw = tween(p, 0.65, { Size = Vector3.new(0.05, 14, 14), Transparency = 1 }, Enum.EasingStyle.Quad)
	tw.Completed:Connect(function() p:Destroy() end)
end
local function hookSound(s)
	if not s:IsA("Sound") or hookedSounds[s] then return end
	local c = LocalPlayer.Character
	if c and s:IsDescendantOf(c) then return end         -- your own footsteps / shots
	hookedSounds[s] = true
	soundConns[#soundConns + 1] = s.Played:Connect(function()
		local p = s.Parent
		if p and p:IsA("BasePart") then ring(p.Position)
		elseif p and p:IsA("Attachment") then ring(p.WorldPosition) end
	end)
end
local function setSoundRings(on)
	S.soundRings = on
	for _, c in ipairs(soundConns) do c:Disconnect() end
	table.clear(soundConns); table.clear(hookedSounds)
	if on then
		vizFolder.Parent = workspace
		for _, d in ipairs(workspace:GetDescendants()) do hookSound(d) end
		soundConns[#soundConns + 1] = workspace.DescendantAdded:Connect(hookSound)
	else
		vizFolder:ClearAllChildren()
		vizFolder.Parent = nil
	end
end

-- weapon ---------------------------------------------------------------------------------------
-- Deadline keeps gun stats in ReplicatedStorage.module.shared_state; needs an executor that can require()
local function sharedState()
	local ok, mod = pcall(function() return require(ReplicatedStorage.module.shared_state) end)
	if ok and type(mod) == "table" and type(mod.SHARED_STATE) == "table" then return mod.SHARED_STATE end
	notify("Weapon", "Couldn't read the game's gun stats (shared_state).")
end
local gunOrig = {}
local function zeroStat(st, key, on)
	local s = st[key]
	if type(s) ~= "table" or s.value == nil then return end
	if on then
		if gunOrig[key] == nil then gunOrig[key] = s.value end
		s.value = 0
	elseif gunOrig[key] ~= nil then
		s.value = gunOrig[key]; gunOrig[key] = nil
	end
end
local function setNoSpread(on)
	S.noSpread = on
	local st = sharedState()
	if not st then S.noSpread = false; syncToggle("noSpread"); return end
	zeroStat(st, "plr_barrel_deviation", on)
	zeroStat(st, "plr_buck_barrel_deviation", on)
end
local function setNoRecoil(on)
	S.noRecoil = on
	local st = sharedState()
	if not st then S.noRecoil = false; syncToggle("noRecoil"); return end
	zeroStat(st, "plr_recoil", on)
end

-- hitmarker -------------------------------------------------------------------------------------
local hm = { conns = {} }
local function hmFlash(kill)
	if not hm.gui then return end
	local color = kill and Color3.fromRGB(255, 65, 65) or Color3.new(1, 1, 1)
	hm.scale.Scale = kill and 1.35 or 1.15
	tween(hm.scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Quad)
	hm.sfx.PlaybackSpeed = kill and 0.85 or 1.05
	hm.sfx:Play()
	for _, line in ipairs(hm.lines) do
		line.BackgroundColor3 = color; line.BackgroundTransparency = 0
		tween(line, 0.28, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end
local function hmTrack(model)
	if not model:IsA("Model") or isMine(model) then return end
	task.spawn(function()
		local hum = model:FindFirstChildOfClass("Humanoid") or model:WaitForChild("Humanoid", 3)
		if not hum or not hm.gui then return end
		local last = hum.Health
		hm.conns[#hm.conns + 1] = hum.HealthChanged:Connect(function(h)
			if h < last and last > 0 then hmFlash(h <= 0) end
			last = h
		end)
	end)
end
local function setHitmarker(on)
	S.hitmarker = on
	for _, c in ipairs(hm.conns) do c:Disconnect() end
	table.clear(hm.conns)
	if hm.gui then hm.gui:Destroy(); hm.gui = nil end
	if hm.sfx then hm.sfx:Destroy(); hm.sfx = nil end
	if not on then return end
	hm.gui = new("ScreenGui", { Name = "Eve.Hitmarker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 998, Parent = guiParent })
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1, Parent = hm.gui })
	hm.scale = new("UIScale", { Parent = box })
	hm.sfx = new("Sound", { SoundId = "rbxassetid://72389531719096", Volume = 0.6, Parent = SoundService })
	hm.lines = {}
	for _, deg in ipairs({ 45, 135, 225, 315 }) do
		local rad = math.rad(deg)
		hm.lines[#hm.lines + 1] = new("Frame", { Size = UDim2.fromOffset(10, 2), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.cos(rad) * 8, 0.5, math.sin(rad) * 8), Rotation = deg,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Parent = box })
	end
	local chars = workspace:FindFirstChild("characters")
	if chars then
		for _, m in ipairs(chars:GetChildren()) do hmTrack(m) end
		hm.conns[#hm.conns + 1] = chars.ChildAdded:Connect(hmTrack)
	end
end
if S.hitmarker then task.spawn(setHitmarker, true) end

-- closing the window turns everything off and restores the game
root:add(function()
	pcall(setESP, false)
	pcall(setFullbright, false)
	pcall(setTimeOverride, false)
	pcall(setFogOverride, false)
	pcall(setSoundRings, false)
	pcall(setHitmarker, false)
	if next(gunOrig) then
		pcall(function()
			local st = require(ReplicatedStorage.module.shared_state).SHARED_STATE
			for key in pairs(gunOrig) do zeroStat(st, key, false) end
		end)
	end
	for k in pairs(S) do S[k] = false end
end)

E.setESP = function(v) setESP(v) end
E.pulse = pulse
E.setPreset = setPreset
E.rescan = rescan
E.stats = stats
E.setFullbright = setFullbright
E.setTimeOverride = setTimeOverride
E.setFogOverride = setFogOverride
E.setClockTime = setClockTime
E.setFogEnd = setFogEnd
E.setSoundRings = setSoundRings
E.setNoSpread = setNoSpread
E.setNoRecoil = setNoRecoil
E.setHitmarker = setHitmarker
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
-- keybind row: click, then press a key (Escape cancels)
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
		task.defer(function() KEYCAP.active = false end)   -- the press that set the key mustn't also trigger it
	end
	b.MouseEnter:Connect(function() if not conn then tween(bs, 0.2, { Color = C.g1 }) end end)
	b.MouseLeave:Connect(function() if not conn then tween(bs, 0.2, { Color = C.line2 }) end end)
	b.MouseButton1Click:Connect(function()
		if conn then return end
		KEYCAP.active = true
		b.Text = "Press a key…"; tween(bs, 0.2, { Color = C.g3 })
		conn = UIS.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
			stop()
			if i.KeyCode ~= Enum.KeyCode.Escape then set(i.KeyCode) end
			if b.Parent then b.Text = get().Name; tween(bs, 0.2, { Color = C.line2 }) end
		end)
	end)
	panelMaid:add(function() if conn then stop() end end)
end

local function buildVisuals(cols)
	local esp = Card(cols[1], "ESP", 1)
	StateToggle(esp, 1, true, "Enable ESP", "Highlight players through the map (" .. CFG.espKey.Name .. ")", "esp", E.setESP)
	StateToggle(esp, 2, false, "Name tags", "Name, team, distance and health bar", "showTags")
	StateToggle(esp, 3, false, "Through walls", "Off: only highlight what you can see", "throughWalls")
	ButtonRow(esp, 4, { { "Pulse scan (" .. CFG.pulseTime .. " s)", "scan", true, E.pulse } })

	local who = Card(cols[1], "Show", 2)
	StateToggle(who, 1, true, "Enemies", "Players on the other side", "showEnemies")
	StateToggle(who, 2, false, "Teammates", "Players on your side", "showTeammates")
	StateToggle(who, 3, false, "Ragdolls", "Downed and dead players", "showDead")

	local st = Card(cols[1], "Status", 3)
	local function statRow(label, order, first)
		local r = Row(st, 40, order, first)
		text({ Text = label, TextColor3 = C.g3, Size = UDim2.new(1, -120, 1, 0), Parent = r })
		return text({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 120, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	end
	local tracked = statRow("Players tracked", 1, true)
	local lit = statRow("Highlighted", 2)
	local acc = 1
	panelMaid:add(RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.3 then return end
		acc = 0
		tracked.Text = S.esp and tostring(E.stats.tracked) or "ESP off"
		lit.Text = S.esp and (E.stats.highlighted .. " / " .. CFG.maxHighlights) or "-"
	end))

	local rg = Card(cols[2], "Range", 1)
	StateToggle(rg, 1, true, "Max distance", "Ignore players further than this", "distanceFilter")
	SliderRow(rg, 2, false, { "Distance", 50, 1500, CFG.maxDistance, " studs" }, CFG.maxDistance, function(v) CFG.maxDistance = v end)
	StateToggle(rg, 3, false, "Fade near the limit", "Highlights fade out over the last 30%", "rangeFade")

	local sty = Card(cols[2], "Style", 2)
	DropRow(sty, 1, true, "Colours", CFG.presetOrder, CFG.preset, E.setPreset)
	StateToggle(sty, 2, false, "Use team colours", "Colour by the game's team colour when it has teams", "teamColor")
	SliderRow(sty, 3, false, { "Fill transparency", 0, 100, CFG.fillTransparency, "%" }, CFG.fillTransparency,
		function(v) CFG.fillTransparency = v end)
	SliderRow(sty, 4, false, { "Outline transparency", 0, 100, CFG.outlineTransparency, "%" }, CFG.outlineTransparency,
		function(v) CFG.outlineTransparency = v end)
end

local function buildWorld(cols)
	local li = Card(cols[1], "Lighting", 1)
	StateToggle(li, 1, true, "Fullbright", "Brighten shadows and dark rooms", "fullbright", E.setFullbright)
	StateToggle(li, 2, false, "Time of day", "Lock the clock to the time below", "timeOverride", E.setTimeOverride)
	SliderRow(li, 3, false, { "Clock time", 0, 24, CFG.clockTime, ":00" }, CFG.clockTime, E.setClockTime)
	StateToggle(li, 4, false, "Remove fog", "Push fog back and clear the atmosphere haze", "fogOverride", E.setFogOverride)
	SliderRow(li, 5, false, { "Fog distance", 50, 5000, CFG.fogEnd, " studs" }, CFG.fogEnd, E.setFogEnd)

	local snd = Card(cols[2], "Sound", 1)
	StateToggle(snd, 1, true, "Sound rings", "Show a ring wherever a sound plays (steps, shots)", "soundRings", E.setSoundRings)
	SliderRow(snd, 2, false, { "Ring range", 50, 600, CFG.soundRange, " studs" }, CFG.soundRange, function(v) CFG.soundRange = v end)
end

local function buildCombat(cols)
	local wp = Card(cols[1], "Weapon", 1)
	StateToggle(wp, 1, true, "No spread", "Zero barrel deviation (rifles and shotguns)", "noSpread", E.setNoSpread)
	StateToggle(wp, 2, false, "No recoil", "Zero weapon recoil", "noRecoil", E.setNoRecoil)
	SubLabel(wp, 3, "Edits the game's gun stats module, so your executor needs require().")

	local fb = Card(cols[2], "Feedback", 1)
	StateToggle(fb, 1, true, "Hitmarker", "Cross and sound when a player takes damage", "hitmarker", E.setHitmarker)
end

local function buildSettings(cols)
	local kb = Card(cols[1], "Keybinds", 1)
	KeyRow(kb, 1, true, "Toggle ESP", "Turns the ESP on and off", function() return CFG.espKey end, function(k) CFG.espKey = k end)
	KeyRow(kb, 2, false, "Show / hide window", "Hides this window", function() return CONFIG.ToggleKey end, function(k) CONFIG.ToggleKey = k end)

	local lim = Card(cols[2], "ESP", 1)
	SliderRow(lim, 1, true, { "Max highlights", 1, 31, CFG.maxHighlights, "" }, CFG.maxHighlights, function(v) CFG.maxHighlights = v end)
	SubLabel(lim, 2, "Roblox draws at most 31 highlights. The nearest players get them; everyone else still gets a name tag.")
	ButtonRow(lim, 3, { { "Rescan players", "rotate-ccw", false, E.rescan } })
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "visuals", icon = "scan", name = "Visuals", desc = "Player ESP: highlights, name tags, health and distance.", build = buildVisuals },
	{ id = "world", icon = "monitor", name = "World", desc = "Lighting, fog and sound.", build = buildWorld },
	{ id = "combat", icon = "shield", name = "Combat", desc = "Weapon tweaks and hit feedback.", build = buildCombat },
	{ id = "settings", icon = "keyboard", name = "Settings", desc = "Keybinds and ESP limits.", build = buildSettings },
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
