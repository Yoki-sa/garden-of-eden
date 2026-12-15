-- Garden of Eden / Adam
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()

local REPO  = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"
local CACHE = "GardenOfEden"      -- executor workspace folder; mirrors the repo's paths

-- every image this project uses: IMG key -> path in the repo
local ASSETS = {
	glow      = "shared/assets/glow.png",
	hand      = "adam/assets/hand.png",
	hand_mask = "adam/assets/hand-mask.png",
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


local ref               = cloneref or function(x) return x end
local TweenService      = ref(game:GetService("TweenService"))
local UIS               = ref(game:GetService("UserInputService"))
local RunService        = ref(game:GetService("RunService"))
local HttpService       = ref(game:GetService("HttpService"))
local CoreGui           = ref(game:GetService("CoreGui"))
local ReplicatedStorage = ref(game:GetService("ReplicatedStorage"))
local Players           = ref(game:GetService("Players"))
local TeleportService   = ref(game:GetService("TeleportService"))
local LocalPlayer       = Players.LocalPlayer

------------------------------------------------------------------------------------------------ sUNC
local IMG, F, SCRIPT = {}, nil, nil
do
local FONTS = CACHE .. "/shared/fonts"
local function need(fn, name)
	if type(fn) ~= "function" then error("[Adam] your executor is missing " .. name, 0) end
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
				warn("[Adam] couldn't download " .. path)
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
		INTER = loadFamily("AdamInter", {
			{ name = "Regular",  weight = 400, file = "Inter-Regular.otf",  url = base .. "Inter-Regular.otf" },
			{ name = "Medium",   weight = 500, file = "Inter-Medium.otf",   url = base .. "Inter-Medium.otf" },
			{ name = "SemiBold", weight = 600, file = "Inter-SemiBold.otf", url = base .. "Inter-SemiBold.otf" },
		})
	end)
	pcall(function()
		PINYON = loadFamily("AdamPinyon", {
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
local function trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end
local function ulen(s) return utf8.len(s) or #s end
local function usub(s, n)
	if ulen(s) <= n then return s end
	return string.sub(s, 1, (utf8.offset(s, n + 1) or (#s + 1)) - 1)
end

------------------------------------------------------------------------------------------------ window
local W, H, BAR = 1280, 720, 45
local HOME_TABS_W, SET_TABS_W = 238, 217
local root = Maid()

local guiParent = CoreGui            -- every GUI this script makes lives in CoreGui
do
	local old = guiParent:FindFirstChild("Adam.")
	if old then old:Destroy() end
end
local gui = new("ScreenGui", { Name = "Adam.", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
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
text({ Text = "Adam.", FontFace = SCRIPT, TextSize = 21, TextColor3 = C.g3, Position = UDim2.fromOffset(16, 0),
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
root:add(UIS.InputBegan:Connect(function(i)
	if i.KeyCode == CONFIG.ToggleKey and not UIS:GetFocusedTextBox() then setShown(not shown) end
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
	if toastHolder.Parent then toast(title, msg) else warn(("[Adam] %s: %s"):format(tostring(title), tostring(msg))) end
end

------------------------------------------------------------------------------------------------ hero (home)
local hero = new("Frame", { Size = UDim2.new(1, -HOME_TABS_W, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = body })
local heroVeil = veil(hero)
local HERO_W, HERO_H = W - HOME_TABS_W, H - BAR
local AR = 1024 / 507
local A_W = HERO_W * 0.56
local HW = math.min(A_W * 1.02, HERO_H * 0.78 * AR)
local HH = HW / AR
local BOX = { x = A_W - HW - A_W * 0.015, y = HERO_H / 2 - HH * 0.531 - HERO_H * 0.02 }
local TIP = Vector2.new(BOX.x + HW * 0.993, BOX.y + HH * 0.531)

-- soft halo behind the hand
new("ImageLabel", { Image = IMG.glow, ImageTransparency = 0.955, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(BOX.x + HW * 0.62, BOX.y + HH * 0.4), Size = UDim2.fromOffset(HW * 1.2, HW * 1.2),
	ScaleType = Enum.ScaleType.Stretch, Parent = hero })
local handImg = new("ImageLabel", { Image = IMG.hand, Position = UDim2.fromOffset(BOX.x, BOX.y), Size = UDim2.fromOffset(HW, HH),
	ScaleType = Enum.ScaleType.Stretch, Parent = hero })
local sweep = new("ImageLabel", { Image = IMG.hand_mask, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch, Parent = handImg })
local sweepGrad = new("UIGradient", { Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.34, 1), NumberSequenceKeypoint.new(0.5, 0.84),
	NumberSequenceKeypoint.new(0.66, 1), NumberSequenceKeypoint.new(1, 1) }), Parent = sweep })
local tipGlow = new("ImageLabel", { Image = IMG.glow, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(HW * 0.12, HW * 0.12),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.9, Parent = hero })
local particleLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = hero })
local aGlow = new("ImageLabel", { Image = IMG.glow, AnchorPoint = Vector2.new(0.5, 0.5), ImageTransparency = 0.97,
	ScaleType = Enum.ScaleType.Stretch, Parent = hero })
local title = text({ Text = "Adam.", FontFace = SCRIPT, TextSize = 128, AutomaticSize = Enum.AutomaticSize.XY,
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(A_W + (HERO_W - A_W) / 2, HERO_H / 2), Size = UDim2.fromOffset(0, 0),
	TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = hero })
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.ink), ColorSequenceKeypoint.new(0.3, C.ink),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(138, 138, 138)) }), Parent = title })
text({ Text = "Choose a tab to begin", TextSize = 11, TextColor3 = C.g1, Position = UDim2.new(0, 22, 1, -30), Size = UDim2.fromOffset(300, 14), Parent = hero })

local pool, live = {}, {}
for i = 1, 260 do
	local p = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.ink, Visible = false, Parent = particleLayer })
	corner(p, 99); pool[i] = p
end
local function catmull(P, v)
	local f = math.clamp(v, 0, 0.9999) * (#P - 1)
	local i = math.floor(f); local k = f - i
	local a, b, c, d = P[i] or P[i + 1], P[i + 1], P[i + 2], P[i + 3] or P[i + 2]
	local k2, k3 = k * k, k * k * k
	local function q(A, B, Cc, D) return 0.5 * (2 * B + (Cc - A) * k + (2 * A - 5 * B + 4 * Cc - D) * k2 + (3 * B - A - 3 * Cc + D) * k3) end
	return Vector2.new(q(a.X, b.X, c.X, d.X), q(a.Y, b.Y, c.Y, d.Y))
end
local function targetA()
	local s = uiScale.Scale
	local tl = (title.AbsolutePosition - hero.AbsolutePosition) / s
	local sz = title.AbsoluteSize / s
	return Vector2.new(tl.X + sz.X * 0.30 * 0.095, tl.Y + sz.Y * 0.695)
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
local mini = text({ Text = "Adam.", FontFace = SCRIPT, TextSize = 42, Size = UDim2.new(1, 0, 0, 58), LayoutOrder = 0, Visible = false,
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

-- text field (floating label, validation, counter)
-- def = { label, icon, value, placeholder, maxLen, validate, message }
local function Field(parent, def, value, onChange, maid, order)
	local self = { v = value }
	local maxLen, validate, msgText = def[5], def[6], def[7]
	local wrap = new("Frame", { Size = UDim2.new(0.5, -6, 0, 66), LayoutOrder = order, BackgroundTransparency = 1, Parent = parent })
	local ring = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = wrap })
	corner(ring, 10)
	local rstroke = stroke(ring, C.ink, 3, 1)
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.field, Parent = wrap })
	corner(box, 10)
	local bst = stroke(box, C.line2)
	local ic = icon(def[2], 15, C.g2, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), Parent = box })
	local icScale = new("UIScale", { Parent = ic })
	local input = new("TextBox", { Text = value, PlaceholderText = "", PlaceholderColor3 = C.g1, ClearTextOnFocus = false,
		Position = UDim2.fromOffset(34, 8), Size = UDim2.new(1, -34 - 38, 1, -8), TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	local label = text({ Text = def[1], TextColor3 = C.g2, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 34, 0.5, 0),
		Size = UDim2.new(1, -72, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	local clrBox = new("CanvasGroup", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(27, 27),
		BackgroundTransparency = 1, Parent = box })                    -- lets the clear button rotate inside the scrolling panel
	local clr = new("ImageButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(29, 29, 29), BackgroundTransparency = 1, Rotation = -90, Visible = false, Parent = clrBox })
	corner(clr, 7)
	local clrScale = new("UIScale", { Scale = 0.5, Parent = clr })
	local clrIcon = icon("x", 13, C.g2, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageTransparency = 1, Parent = clr })
	local underline = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.new(0, 0, 0, 1),
		BackgroundColor3 = C.ink, Parent = box })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1) }), Parent = underline })
	local msg = new("Frame", { Position = UDim2.fromOffset(3, 46), Size = UDim2.new(1, -6, 0, 18), BackgroundTransparency = 1, Parent = wrap })
	local alert = icon("circle-alert", 12, Color3.fromRGB(230, 230, 230), { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
		Visible = false, Parent = msg })
	local mtxt = text({ Text = "", TextSize = 10, TextColor3 = Color3.fromRGB(230, 230, 230), Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -70, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = msg })
	local cnt = text({ Text = "", TextSize = 10, TextColor3 = C.g1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 60, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = msg })

	local focused, hovered, bad, filledShown = false, false, false, nil
	local function isValid() local v = trim(self.v); return v == "" or validate == nil or validate(v) end
	local function paint()
		local filled = self.v ~= ""
		local up = focused or filled
		tween(label, 0.28, { Position = UDim2.new(0, 34, 0, up and 13 or 22), TextSize = up and 10.4 or 14, TextColor3 = up and C.g3 or C.g2 })
		tween(bst, 0.2, { Color = bad and Color3.fromRGB(217, 217, 217) or (focused and Color3.fromRGB(143, 143, 143) or (hovered and C.g1 or C.line2)),
			Thickness = bad and 1.5 or 1 })
		tween(box, 0.2, { BackgroundColor3 = focused and C.focus or C.field })
		tween(rstroke, 0.3, { Transparency = focused and 0.94 or 1 })
		tween(underline, 0.4, { Size = UDim2.new(focused and 0.8 or 0, 0, 0, 1) })
		tween(ic, 0.2, { ImageColor3 = focused and C.ink or C.g2 }); spring(icScale, 0.35, { Scale = focused and 1.12 or 1 })
		input.PlaceholderText = focused and def[4] or ""
		if filled ~= filledShown then
			filledShown = filled
			if filled then clr.Visible = true end
			spring(clrScale, 0.35, { Scale = filled and 1 or 0.5 }); spring(clr, 0.35, { Rotation = filled and 0 or -90 })
			tween(clrIcon, 0.2, { ImageTransparency = filled and 0 or 1 })
			if not filled then task.delay(0.3, function() if self.v == "" then clr.Visible = false end end) end
		end
		local n = ulen(self.v)
		cnt.Text = n .. "/" .. maxLen
		tween(cnt, 0.2, { TextColor3 = (n >= maxLen * 0.85) and C.g3 or C.g1 })
		alert.Visible = bad; mtxt.Text = bad and msgText or ""
	end
	local function shake()
		task.spawn(function()
			for _, x in ipairs({ -4, 4, -4, 4, 0 }) do tween(box, 0.08, { Position = UDim2.fromOffset(x, 0) }, Enum.EasingStyle.Sine); task.wait(0.08) end
		end)
	end
	local function judge()
		local ok = isValid()
		if not ok and not bad then shake() end
		bad = not ok; paint()
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local t = input.Text
		if ulen(t) > maxLen then t = usub(t, maxLen); input.Text = t; return end
		self.v = t; onChange(t)
		if bad then bad = not isValid() end
		paint()
	end)
	input.Focused:Connect(function() focused = true; paint() end)
	input.FocusLost:Connect(function() focused = false; judge() end)
	box.MouseEnter:Connect(function() hovered = true; paint() end)
	box.MouseLeave:Connect(function() hovered = false; paint() end)
	clr.MouseEnter:Connect(function() tween(clr, 0.15, { BackgroundTransparency = 0 }); tween(clrIcon, 0.15, { ImageColor3 = C.ink }) end)
	clr.MouseLeave:Connect(function() tween(clr, 0.15, { BackgroundTransparency = 1 }); tween(clrIcon, 0.15, { ImageColor3 = C.g2 }) end)
	clr.MouseButton1Click:Connect(function() input.Text = ""; bad = false; input:CaptureFocus() end)
	function self.valid() judge(); return not bad and trim(self.v) ~= "" end
	paint()
	return self
end

-- rarity chips: toggle any number of options on/off; `set` is edited in place
local function Chips(card, order, options, set)
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order, Parent = card })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10), Parent = r })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
	for i, o in ipairs(options) do
		local on = set[o] == true
		local chip = new("TextButton", { Text = o, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 30), LayoutOrder = i, BackgroundColor3 = on and C.light or C.field,
			TextColor3 = on and C.night or C.g3, Parent = r })
		new("UIPadding", { PaddingLeft = UDim.new(0, 13), PaddingRight = UDim.new(0, 13), Parent = chip })
		corner(chip, 99)
		local cs = stroke(chip, on and C.light or C.line2)
		chip.MouseButton1Click:Connect(function()
			set[o] = (not set[o]) or nil
			local now = set[o] == true
			tween(chip, 0.2, { BackgroundColor3 = now and C.light or C.field, TextColor3 = now and C.night or C.g3 })
			tween(cs, 0.2, { Color = now and C.light or C.line2 })
		end)
	end
	return r
end

------------------------------------------------------------------------------------------------ engine
local TOGGLES, FARM, CITIES, S, CFG = {}, nil, nil, nil, nil   -- TOGGLES: stateKey -> toggle on the open panel
local E = {}                                                     -- engine functions the panels call
do
local rEvents = ReplicatedStorage:WaitForChild("rEvents")
local function rEvent(name) return rEvents:FindFirstChild(name) end
local function hrp()
	local c = LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local orbEvent = rEvents:WaitForChild("orbEvent")
local rebirthEvent = rEvents:WaitForChild("rebirthEvent")

local ALIVE = true

------------------------------------------------------------------------------------------------ farm engine
local function getWorld()
	if game.PlaceId == 3276265788 then return "Desert" end
	if game.PlaceId == 3232996272 then return "Space" end
	return "City"
end
CITIES = (getWorld() == "Desert") and { "Desert" } or { "City", "Snow City", "Magma City" }
local ORB_NAMES = { "Orange Orb", "Blue Orb", "Yellow Orb", "Ethereal Orb" }
local GEM_NAMES = { "Gem", "Infernal Gem" }

FARM = { fired = 0, tuneStatus = "Not run yet. Press Auto-tune in a city." }   -- fired: remote calls sent, for the readout

-- every orb / gem call, built once
local orbCalls, gemCalls = {}, {}
for _, city in ipairs(CITIES) do
	for _, orb in ipairs(ORB_NAMES) do orbCalls[#orbCalls + 1] = { orb, city } end
	for _, gem in ipairs(GEM_NAMES) do gemCalls[#gemCalls + 1] = { gem, city } end
end
local fire = orbEvent.FireServer

------------------------------------------------------------------------------------------------ hub engine
S = {
	autoRaceWin = false, autoRaceJoin = false, autoHoops = false, hideHoops = true,
	crystalESP = false, playerESP = false, antiRagdoll = false, antiIdle = false,
	spamDupePet = false, spamDupeTrail = false, deletePetSel = false, keepPetSel = false,
	deleteTrailSel = false, keepTrailSel = false, autoEvolvePet = false, autoEvolveTrail = false,
	autoDailyReward = false, autoOrbs = false, autoGems = false, autoRebirth = false,
}

CFG = {
	farmRate = 150, rebirthInterval = 0.25,      -- orb+gem calls per second; seconds between rebirth tries
	selectedCrystal = nil, buyAmount = 1, buyInterval = 0.05,
	selectedPet = nil, selectedTrail = nil, dupeInterval = 0.25,
	petRarities = {}, trailRarities = {},
	espColor = Color3.fromRGB(255, 0, 0),
	raceJoinRadius = 350,
	speed = "", jump = "",
	teleportOrder = { "City", "Snow City", "Magma City", "Legends Highway", "Jungle City",
		"Grass Course (lvl 5)", "Frost Course (lvl 15)", "Parkour Challenge (lvl 35)", "Pirate Course (lvl 50)" },
	teleports = {
		City              = CFrame.new(-520.4733276367188, 4.135346412658691, 239.06204223632812),
		["Snow City"]     = CFrame.new(-804.8424072265625, 4.235345840454102, 2199.63037109375),
		["Magma City"]    = CFrame.new(1867.6026611328125, 4.235354423522949, 4331.1142578125),
		["Legends Highway"] = CFrame.new(3751.796630859375, 71.71527862548828, 5593.2412109375),
		["Jungle City"]   = CFrame.new(1597.24609375, 3.569559335708618, 12879.607421875),
		["Grass Course (lvl 5)"]  = CFrame.new(-1547.62, 20.1, -489.65),
		["Frost Course (lvl 15)"] = CFrame.new(2177.17, 305.17, 1101.43),
		["Parkour Challenge (lvl 35)"] = CFrame.new(2483.69, 20.1, -2058.48),
		["Pirate Course (lvl 50)"] = CFrame.new(-1611.02, 101.77, 5661.02),
	},
	selectedTeleport = "City",
	hoopSpots = {
		CFrame.new(-532.4559326171875, 55.3661003112793, 209.96029663085938),
		CFrame.new(-535.57666015625, 57.61077117919922, -133.741455078125),
		CFrame.new(230.2322540283203, 93.80809783935547, 84.1273193359375),
		CFrame.new(-87.75586700439453, 115.23426055908203, -113.9611587524414),
		CFrame.new(-486.6810302734375, 104.41036224365234, 2505.17041015625),
		CFrame.new(-11096.2958984375, 212.30308532714844, 4465.2470703125),
		CFrame.new(1810.54541015625, 104.22494506835938, 4613.70068359375),
		CFrame.new(-1644.7889404296875, 78.40953826904297, 5338.04150390625),
		CFrame.new(-1747.6690673828125, 166.3074493408203, 5373.328125),
		CFrame.new(-535.57666015625, 57.61077117919922, -133.741455078125),
		CFrame.new(2057.45556640625, 173.78150939941406, 4377.63134765625),
		CFrame.new(-13139.7236328125, 217.60643005371094, 4465.1796875),
		CFrame.new(-13257.9365234375, 234.20530700683594, 4891.4697265625),
		CFrame.new(-12987.556640625, 214.90867614746094, 5222.92529296875),
		CFrame.new(3979.87060546875, 173.75469970703125, 5584.34375),
		CFrame.new(4648.78466796875, 231.541015625, 5614.39013671875),
		CFrame.new(5395.201171875, 306.1264343261719, 5881.7744140625),
		CFrame.new(5686.0751953125, 349.0641174316406, 6496.5888671875),
		CFrame.new(5361.0830078125, 312.0931396484375, 7023.3994140625),
		CFrame.new(4516.20703125, 230.49229431152344, 7179.24169921875),
		CFrame.new(3805.672607421875, 313.88421630859375, 7217.205078125),
		CFrame.new(-15152.623046875, 366.7594299316406, 4142.0498046875),
		CFrame.new(-15381.1162109375, 424.46966552734375, 4475.17041015625),
		CFrame.new(-15171.9453125, 397.78607177734375, 4888.0009765625),
		CFrame.new(1769.5302734375, 92.4613037109375, 12880.7900390625),
		CFrame.new(2489.255126953125, 148.7982635498047, 12380.76953125),
		CFrame.new(2333.1767578125, 174.19638061523438, 13370.1142578125),
		CFrame.new(2488.914794921875, 144.59878540039062, 12381.7412109375),
		CFrame.new(2091.757080078125, 260.5799560546875, 12879.7724609375),
	},
	chestSpots = {
		CFrame.new(-492.78729248046875, 4.135346412658691, 396.2787170410156),
		CFrame.new(-670.9588623046875, 65.08531188964844, -263.6251525878906),
		CFrame.new(-1609.509765625, 22.879961013793945, -493.0561218261719),
		CFrame.new(-492.78729248046875, 4.135346412658691, 396.2787170410156),
		CFrame.new(-592.4029541015625, 73.08528137207031, 2144.636474609375),
		CFrame.new(-1574.2310791015625, 103.31879425048828, 5678.08203125),
		CFrame.new(2087.633544921875, 147.85488891601562, 12880.6357421875),
		CFrame.new(2482.12, 69.16, 3993.63),
	},
	codes = {
		"SPRINT250", "swiftjungle1000", "hyper250", "racer300", "launch200",
		"sparkles300", "legends500", "speedchampion000", "Jungleracer5000",
	},
}

-- turn a state off from inside a loop and flip its toggle on screen
local function stopped(key)
	S[key] = false
	local tg = TOGGLES[key]
	if tg then tg.set(false) end
end

-- one polling thread per state key; never double-spawns
local _threads = {}
local function loop(key, body)
	if _threads[key] then return end
	_threads[key] = true
	task.spawn(function()
		while S[key] and ALIVE do
			local ok, err = pcall(body)
			if not ok then warn("[Adam] " .. key .. ": " .. tostring(err)); task.wait(0.5) end
		end
		_threads[key] = nil
	end)
end

-- farming -------------------------------------------------------------------------------------
-- Orbs and gems share ONE paced sender. It spends a budget of CFG.farmRate calls per second, spread
-- evenly across frames (a token bucket), alternating orbs and gems and cycling through every city.
-- The old version fired ~2,000 calls a second in bursts every frame, which filled the outgoing remote
-- queue so every other feature's remote (crystals, dupes, codes...) waited behind it.
local farmRunning = false
local function farmPump()
	if farmRunning then return end
	farmRunning = true
	task.spawn(function()
		local oi, gi, gemTurn, budget, last = 0, 0, false, 0, os.clock()
		while ALIVE and (S.autoOrbs or S.autoGems) do
			local now = os.clock()
			-- refill; cap so a long hitch can't release a big burst afterwards
			budget = math.min(budget + (now - last) * CFG.farmRate, CFG.farmRate * 0.1 + 1)
			last = now
			while budget >= 1 do
				budget -= 1
				local a
				if S.autoGems and (gemTurn or not S.autoOrbs) then
					gi = gi % #gemCalls + 1; a = gemCalls[gi]
				else
					oi = oi % #orbCalls + 1; a = orbCalls[oi]
				end
				gemTurn = not gemTurn
				pcall(fire, orbEvent, "collectOrb", a[1], a[2])
				FARM.fired += 1
			end
			task.wait()
		end
		farmRunning = false
	end)
end
local function setAutoOrbs(on) S.autoOrbs = on; if on then farmPump() end end
local function setAutoGems(on) S.autoGems = on; if on then farmPump() end end
local function setAutoRebirth(on)
	S.autoRebirth = on
	if not on then return end
	loop("autoRebirth", function()
		rebirthEvent:FireServer("rebirthRequest")
		FARM.fired += 1
		task.wait(CFG.rebirthInterval)
	end)
end

-- auto-tune -------------------------------------------------------------------------------------
-- Finds the fastest USEFUL orb/gem rate for the server you're on. It steps the rate up and, at each
-- step, measures how fast your stats actually grow and what your ping does. Past the point where the
-- server stops crediting extra calls (stat gain flattens) or starts queueing them (ping climbs),
-- more calls only add lag, so it picks the lowest rate that gets ~95% of the best gain.
local function statSnapshot()
	local out = {}
	local function grab(folder, prefix)
		for _, v in ipairs(folder:GetChildren()) do
			if v:IsA("IntValue") or v:IsA("NumberValue") then out[prefix .. v.Name] = v.Value end
		end
	end
	local ls = LocalPlayer:FindFirstChild("leaderstats")
	if ls then grab(ls, "ls.") end
	grab(LocalPlayer, "p.")
	return out
end
local function avgPing(seconds)
	local sum, n, t0 = 0, 0, os.clock()
	repeat sum += LocalPlayer:GetNetworkPing(); n += 1; task.wait(0.1) until os.clock() - t0 >= seconds
	return sum / n
end
local tuning = false
local function autoTune()
	if tuning then notify("Auto-tune", "Already running."); return false end
	tuning = true
	local before = { orbs = S.autoOrbs, gems = S.autoGems, rebirth = S.autoRebirth, rate = CFG.farmRate }
	local function status(t) FARM.tuneStatus = t end
	local ok, chosen, why = pcall(function()
		S.autoRebirth = false                          -- a rebirth mid-test would wipe the stats being measured
		S.autoOrbs, S.autoGems = false, false
		status("Measuring idle ping…")
		task.wait(1)
		local p0 = avgPing(2)
		local pingLimit = p0 * 1.5 + 0.05                -- 50% + 50 ms above idle = the server is queueing calls
		S.autoOrbs, S.autoGems = true, true
		farmPump()
		local results, peak = {}, {}
		local function score(r)                           -- each stat counted relative to its own best rate
			local sc = 0
			for k, g in pairs(r.gains) do sc += g / peak[k] end
			return sc
		end
		for _, rate in ipairs({ 30, 60, 120, 240, 480, 960, 1600 }) do
			if not ALIVE then break end
			CFG.farmRate = rate
			status(("Testing %d/s…"):format(rate))
			task.wait(1.5)                                -- let the last step's queue settle
			local a, t0 = statSnapshot(), os.clock()
			local ping = avgPing(4)
			local b, dt = statSnapshot(), os.clock() - t0
			local gains = {}
			for k, v in pairs(b) do
				local d = v - (a[k] or v)
				if d > 0 then gains[k] = d / dt; peak[k] = math.max(peak[k] or 0, d / dt) end
			end
			results[#results + 1] = { rate = rate, gains = gains, ping = ping }
			if ping > pingLimit then break end
			local n = #results                           -- two steps in a row adding < 5%: it's flat
			if n >= 3 and score(results[n - 1]) < score(results[n - 2]) * 1.05 and score(results[n]) < score(results[n - 1]) * 1.05 then break end
		end
		if next(peak) == nil then return nil, "none of your stats went up while farming" end
		local best = 0
		for _, r in ipairs(results) do if r.ping <= pingLimit then best = math.max(best, score(r)) end end
		for _, r in ipairs(results) do
			if r.ping <= pingLimit and score(r) >= best * 0.95 then return r.rate end
		end
		return results[1].rate
	end)
	-- put the farm back the way it was
	S.autoOrbs, S.autoGems = before.orbs, before.gems
	if before.orbs or before.gems then farmPump() end
	if before.rebirth then setAutoRebirth(true) end
	tuning = false
	if not ok or not chosen then
		CFG.farmRate = before.rate
		local msg = "Couldn't tune: " .. tostring(ok and why or chosen)
		status(msg); notify("Auto-tune", msg)
		return false
	end
	CFG.farmRate = chosen
	if FARM.onRateChanged then FARM.onRateChanged(chosen) end
	status(("Best rate here: %d/s. Re-run after changing city or server."):format(chosen))
	notify("Auto-tune", ("Set the collect rate to %d calls/s."):format(chosen))
end

-- race ------------------------------------------------------------------------------------------
local function startLinePart(map)
	local sl = map:FindFirstChild("startLine")
	if not sl then return nil end
	if sl:IsA("BasePart") then return sl end
	return sl:FindFirstChildWhichIsA("BasePart")
end
task.spawn(function()
	while ALIVE do
		task.wait(0.5)
		if S.autoRaceWin or S.autoRaceJoin then
			local root = hrp()
			local maps = workspace:FindFirstChild("raceMaps")
			if root and maps then
				local near = false
				for _, map in ipairs(maps:GetChildren()) do
					local part = startLinePart(map)
					if part and (root.Position - part.Position).Magnitude <= CFG.raceJoinRadius then near = true; break end
				end
				if S.autoRaceJoin and not near then
					local ev = rEvent("raceEvent")
					if ev then pcall(ev.FireServer, ev, "joinRace") end
				end
				if S.autoRaceWin and near and firetouchinterest then
					for _, map in ipairs(maps:GetChildren()) do
						local finish = map:FindFirstChild("finishPart")
						if finish and finish:IsA("BasePart") then
							pcall(function()
								firetouchinterest(finish, root, 0)
								firetouchinterest(finish, root, 1)
							end)
						end
					end
				end
			end
		end
	end
end)

-- hoops -----------------------------------------------------------------------------------------
local hoopAnchor = {}
local function restoreHoops()
	for h, cf in pairs(hoopAnchor) do
		if h.Parent then h.CanCollide = true; h.CFrame = cf end
	end
	table.clear(hoopAnchor)
end
do
	local a, b = 0, 0
	root:add(RunService.Heartbeat:Connect(function(dt)
		if S.autoHoops then
			a += dt * 22; b += dt * 40
			local hoops, r = workspace:FindFirstChild("Hoops"), hrp()
			if not (hoops and r) then return end
			local base = r.CFrame
			local off = CFrame.new(math.cos(a) * 2.8 + math.sin(b) * 0.05, 0.45 + math.cos(b) * 0.05, math.sin(a) * 2.8 + math.cos(b) * 0.05)
			for _, h in ipairs(hoops:GetChildren()) do
				if h.Name == "Hoop" and h:IsA("BasePart") then
					if not hoopAnchor[h] then hoopAnchor[h] = h.CFrame end
					h.CanCollide = false
					h.CFrame = base * off
				end
			end
		elseif next(hoopAnchor) then
			restoreHoops()           -- once, when the toggle goes off
		end
	end))
end
local function applyHoopVisibility(hidden)
	local hoops = workspace:FindFirstChild("Hoops")
	if not hoops then return end
	for _, h in ipairs(hoops:GetChildren()) do
		if h.Name == "Hoop" and h:IsA("BasePart") then
			h.Transparency = hidden and 1 or 0
			h.CastShadow = not hidden
		end
	end
end
task.spawn(function()
	while ALIVE do
		applyHoopVisibility(S.hideHoops)
		task.wait(0.5)
	end
end)

local _hoopCd, _chestCd = 0, 0
local function tourSpots(spots)
	local r = hrp()
	if not r then return false end
	local back = r.CFrame
	for _, cf in ipairs(spots) do
		r = hrp(); if not r then return false end
		r.CFrame = cf
		task.wait(0.2)
	end
	r = hrp(); if r then r.CFrame = back end
end
local function collectHoops()
	if os.clock() - _hoopCd < 5 then notify("Cooldown", "Wait a few seconds before collecting hoops again."); return false end
	_hoopCd = os.clock()
	return tourSpots(CFG.hoopSpots)
end
local function collectChests()
	if os.clock() - _chestCd < 2 then notify("Cooldown", "Wait a few seconds before collecting chests again."); return false end
	_chestCd = os.clock()
	return tourSpots(CFG.chestSpots)
end

-- crystals --------------------------------------------------------------------------------------
local CRYSTAL_FALLBACK = { "Red Crystal", "Blue Crystal", "Purple Crystal", "Yellow Crystal", "Lightning Crystal",
	"Snow Crystal", "Lava Crystal", "Inferno Crystal", "Electro Legends Crystal", "Jungle Crystal" }
local function crystalFolder() return workspace:FindFirstChild("mapCrystalsFolder") end
local function crystalNames()
	local f, seen, list = crystalFolder(), {}, {}
	if f then
		for _, c in ipairs(f:GetChildren()) do
			if not seen[c.Name] then seen[c.Name] = true; list[#list + 1] = c.Name end
		end
	end
	if #list == 0 then list = table.clone(CRYSTAL_FALLBACK) end
	table.sort(list)
	return list
end
local function crystalBaseName(display) return (display:gsub("%s*%b()", "")) end

local function buyCrystal()
	if not CFG.selectedCrystal then notify("Crystals", "Choose a crystal first."); return false end
	local remote = rEvent("openCrystalRemote")
	if not remote then notify("Crystals", "This place has no crystal remote."); return false end
	local name = crystalBaseName(CFG.selectedCrystal)
	for _ = 1, CFG.buyAmount do
		remote:InvokeServer("openCrystal", name)
		task.wait(CFG.buyInterval)
	end
end

local function crystalPart(inst)
	if inst:IsA("BasePart") then return inst end
	return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
end
local function teleportToCrystal()
	local r, f = hrp(), crystalFolder()
	if not CFG.selectedCrystal then notify("Crystals", "Choose a crystal first."); return false end
	if not (r and f) then return false end
	local name = crystalBaseName(CFG.selectedCrystal)
	for _, c in ipairs(f:GetChildren()) do
		if c.Name == name then
			local part = crystalPart(c)
			if part then r.CFrame = part.CFrame + Vector3.new(0, 10, 0); return true end
		end
	end
	notify("Crystals", "Couldn't find that crystal in this world."); return false
end

local function crystalColor(inst)
	local s = inst.Name:lower()
	if s:find("red") then return Color3.fromRGB(255, 0, 0)
	elseif s:find("blue") then return Color3.fromRGB(0, 170, 255)
	elseif s:find("purple") then return Color3.fromRGB(170, 0, 255)
	elseif s:find("yellow") then return Color3.fromRGB(255, 255, 0)
	elseif s:find("lightning") then return Color3.fromRGB(255, 255, 255)
	elseif s:find("snow") then return Color3.fromRGB(200, 255, 255)
	elseif s:find("lava") or s:find("inferno") then return Color3.fromRGB(255, 85, 0)
	elseif s:find("electro") then return Color3.fromRGB(0, 255, 255)
	elseif s:find("jungle") then return Color3.fromRGB(0, 255, 0) end
	local p = crystalPart(inst)
	return p and p.Color or Color3.new(1, 1, 1)
end
-- highlights and tags live in a CoreGui folder and point at the crystal with Adornee
local espFolder = new("Folder", { Name = "Adam.ESP", Parent = CoreGui })
root:add(espFolder)
local crystalMarks = {}
local function removeCrystalESP(inst)
	local m = crystalMarks[inst]
	if not m then return end
	crystalMarks[inst] = nil
	m.hl:Destroy(); m.bb:Destroy()
end
local function addCrystalESP(inst)
	task.defer(function()
		local part = crystalPart(inst)
		if not part or not S.crystalESP then return end
		removeCrystalESP(inst)
		local color = crystalColor(inst)
		local hl = new("Highlight", { Name = "AdamCrystalHL", FillTransparency = 0.6, OutlineTransparency = 0.2, FillColor = color, OutlineColor = color,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = part, Parent = espFolder })
		local bb = new("BillboardGui", { Name = "AdamCrystalTag", Size = UDim2.new(0, 200, 0, 50), StudsOffset = Vector3.new(0, 5, 0),
			AlwaysOnTop = true, Adornee = part, MaxDistance = math.huge })
		local lbl = new("TextLabel", { Size = UDim2.fromScale(1, 1), TextScaled = true, TextStrokeTransparency = 0, TextColor3 = color,
			FontFace = Font.fromEnum(Enum.Font.SourceSansBold), TextXAlignment = Enum.TextXAlignment.Center, Parent = bb })
		bb.Parent = espFolder
		crystalMarks[inst] = { hl = hl, bb = bb }
		task.spawn(function()
			while bb.Parent and S.crystalESP and ALIVE do
				local r = hrp()
				if r then lbl.Text = inst.Name .. "\n(" .. math.floor((part.Position - r.Position).Magnitude) .. "m)" end
				task.wait(0.2)
			end
		end)
	end)
end
local _crystalConns = {}
local function setCrystalESP(on)
	S.crystalESP = on
	for _, c in pairs(_crystalConns) do c:Disconnect() end
	_crystalConns = {}
	local f = crystalFolder()
	if not f then
		if on then notify("Crystal ESP", "No crystals in this world.") end
		return
	end
	if on then
		for _, c in ipairs(f:GetChildren()) do addCrystalESP(c) end
		_crystalConns.added = f.ChildAdded:Connect(addCrystalESP)
		_crystalConns.removed = f.ChildRemoved:Connect(removeCrystalESP)
	else
		for _, c in ipairs(f:GetChildren()) do removeCrystalESP(c) end
	end
end

-- pets / trails ---------------------------------------------------------------------------------
local RARITY_FALLBACK = { "Basic", "Advanced", "Rare", "Epic", "Unique", "Omega" }
local function rarityNames(folderName)
	local f, list = LocalPlayer:FindFirstChild(folderName), {}
	if f then for _, g in ipairs(f:GetChildren()) do list[#list + 1] = g.Name end end
	if #list == 0 then return RARITY_FALLBACK end
	local rank = {}
	for i, n in ipairs(RARITY_FALLBACK) do rank[n] = i end
	table.sort(list, function(x, y) return (rank[x] or 99) < (rank[y] or 99) end)
	return list
end

local function inventoryFull()
	local pets, cap = LocalPlayer:FindFirstChild("petsFolder"), LocalPlayer:FindFirstChild("maxPetCapacity")
	if not (pets and cap) then return false end
	local n = 0
	for _, slot in ipairs(pets:GetChildren()) do n += #slot:GetChildren() end
	return n >= cap.Value
end

local function dupe(itemName)
	if not itemName then return false, "nothing selected" end
	if inventoryFull() then return false, "inventory full" end
	local shop, remote = ReplicatedStorage:FindFirstChild("cPetShopFolder"), ReplicatedStorage:FindFirstChild("cPetShopRemote")
	local item = shop and shop:FindFirstChild(itemName)
	if item and remote then remote:InvokeServer(item) end
	return true
end
local function dupeOnce(name, noun)
	local ok, why = dupe(name)
	if not ok then
		notify("Duplicate", why == "nothing selected" and ("Choose a " .. noun .. " first.") or "Your inventory is full.")
		return false
	end
end
local function setSpamDupe(key, getName, noun, on)
	S[key] = on
	if not on then return end
	if not getName() then notify("Duplicate", "Choose a " .. noun .. " first."); return stopped(key) end
	if inventoryFull() then notify("Duplicate", "Your inventory is full."); return stopped(key) end
	loop(key, function()
		local ok, why = dupe(getName())
		if not ok then
			notify("Duplicate", why == "inventory full" and "Your inventory is full." or ("Choose a " .. noun .. " first."))
			stopped(key)
			return
		end
		task.wait(CFG.dupeInterval)
	end)
end

-- sell by rarity. keepSelected = sell everything NOT selected. "Default Trail" is never sold.
local function setSellLoop(key, otherKey, folderName, remoteName, verb, set, keepSelected, on)
	S[key] = on
	if not on then return end
	if S[otherKey] then stopped(otherKey) end
	if next(set) == nil then notify("Rarities", "Select at least one rarity first."); return stopped(key) end
	loop(key, function()
		if next(set) == nil then notify("Rarities", "No rarities selected - stopped."); return stopped(key) end
		local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
		if folder and remote then
			for _, group in ipairs(folder:GetChildren()) do
				local selected = set[group.Name] == true
				if selected ~= keepSelected then
					for _, item in ipairs(group:GetChildren()) do
						if item.Name ~= "Default Trail" then remote:FireServer(verb, item) end
					end
				end
			end
		end
		task.wait(0.15)
	end)
end

local function deleteAll(folderName, remoteName, verb)
	local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
	if not (folder and remote) then return false end
	for _, group in ipairs(folder:GetChildren()) do
		for _, item in ipairs(group:GetChildren()) do
			if item.Name ~= "Default Trail" then remote:FireServer(verb, item) end
		end
	end
end

-- evolve: once 5 un-evolved copies of a name exist, evolve it
local function setEvolveLoop(key, folderName, remoteName, verb, on)
	S[key] = on
	if not on then return end
	loop(key, function()
		local folder, remote = LocalPlayer:FindFirstChild(folderName), rEvent(remoteName)
		if folder and remote then
			for _, group in ipairs(folder:GetChildren()) do
				local counts = {}
				for _, item in ipairs(group:GetChildren()) do
					if not item:FindFirstChild("evolved") then
						local n = (counts[item.Name] or 0) + 1
						counts[item.Name] = n
						if n == 5 then remote:FireServer(verb, item.Name); break end
					end
				end
			end
		end
		task.wait(0.25)
	end)
end

local function getDupeLists()
	local world = getWorld()
	if world == "Space" then
		return {
			pets = {"Blue Pheonix","Green Firecaster","Magical Pegasus","Electro Golem","Voltaic Falcon"},
			trails = {"Red Soul","Blue Soul","Green Soul","Orange Soul","Purple Soul","Pink Soul","Yellow Soul","Blue Lightning","Green Lightning","Purple Lightning","Orange Lightning","Golden Lightning","Red Lightning","Pink Lightning","Rainbow Trail","Third Trail","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","OG Speed","PP Speed","2nd Trail","BG Speed","YB Speed","1st Trail","Rainbow Steps","Rainbow Speed"},
		}
	elseif world == "Desert" then
		return {
			pets = {"Orange Dragon","Purple Angel","Red Dragon","Void Dragon","Ultra Birdie"},
			trails = {"Purple Soul","Red Lightning","Orange Soul","Golden Lightning","Blue Soul","Green Soul","Third Trail","Rainbow Trail","Pink Lightning","Red Soul","Orange Lightning","Purple Lightning","Green Lightning","Blue Lightning","Yellow Soul","Pink Soul","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","PP Speed","BG Speed","YB Speed","2nd Trail","OG Speed","1st Trail","Rainbow Speed","Rainbow Steps"},
		}
	end
	return {
		pets = {"Red Bunny","Red Kitty","Green Vampy","Blue Bunny","Dark Golem","Silver Dog","Pink Butterfly","Purple Pegasus","Yellow Squeak","Yellow Butterfly","Green Golem","Golden Angel","Orange Pegasus","Golden Pheonix","Orange Falcon","Green Firecaster","Blue Firecaster","White Pheonix","Red Pheonix","Red Firecaster","Flaming Hedgehog","Soul Fusion Dog","Hypersonic Pegasus","Dark Soul Birdie","Eternal Nebula Dragon","Shadows Edge Kitty","Ultimate Overdrive Bunny","Maestro Dog","Golden Viking","Speedy Sensei","Swift Samurai"},
		trails = {"Red Trail","Blue Trail","Green Trail","Purple Trail","Orange Trail","Pink Trail","Yellow Trail","Red & Blue","Green & Orange","Purple & Pink","Yellow & Blue","Blue & Green","Orange Snow","Blue Snow","Green Snow","White Snow","Red Snow","Pink Snow","Fifth Trail","Red Sparks","Blue Sparks","Green Sparks","Purple Sparks","Orange Sparks","Pink Sparks","Yellow Sparks","Blue Storm","Green Storm","Purple Storm","Red Storm","Orange Storm","Pink Storm","Blue Coin","Purple Coin","Red Coin","Green Coin","Orange Coin","Fourth Trail","Red Soul","Blue Soul","Green Soul","Orange Soul","Purple Soul","Pink Soul","Yellow Soul","Blue Lightning","Green Lightning","Purple Lightning","Orange Lightning","Golden Lightning","Red Lightning","Pink Lightning","Rainbow Trail","Third Trail","Rainbow Soul","Rainbow Sparks","Rainbow Storm","Rainbow Lightning","Purple Gem","Green Gem","Red Gem","Blue Gem","Orange Gem","Pink Gem","RB Speed","OG Speed","PP Speed","BG Speed","YB Speed","2nd Trail","Rainbow Speed","Rainbow Steps","1st Trail"},
	}
end

-- teleport --------------------------------------------------------------------------------------
local function teleport()
	local r, cf = hrp(), CFG.teleports[CFG.selectedTeleport]
	if not (r and cf) then return false end
	r.CFrame = cf
end

-- player ESP ------------------------------------------------------------------------------------
local playerMarks = {}                     -- player -> { char, hl, bb } (in the CoreGui ESP folder)
local function removePlayerESP(plr)
	local m = playerMarks[plr]
	if not m then return end
	playerMarks[plr] = nil
	m.hl:Destroy()
	if m.bb then m.bb:Destroy() end
end
local function addPlayerESP(plr)
	if plr == LocalPlayer or not S.playerESP then return end
	local c = plr.Character
	if not c then return end
	local m = playerMarks[plr]
	if m and m.char == c then return end
	removePlayerESP(plr)                   -- respawned: drop the marks on the old body
	m = { char = c }
	m.hl = new("Highlight", { Name = "AdamESP", FillTransparency = 0.5, OutlineTransparency = 0, FillColor = CFG.espColor,
		Adornee = c, Parent = espFolder })
	local head = c:FindFirstChild("Head")
	if head then
		m.bb = new("BillboardGui", { Name = "AdamNameTag", Size = UDim2.new(0, 100, 0, 25), StudsOffset = Vector3.new(0, 2, 0),
			AlwaysOnTop = true, Adornee = head })
		new("TextLabel", { Size = UDim2.fromScale(1, 1), TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0, TextScaled = true,
			Text = plr.Name, TextXAlignment = Enum.TextXAlignment.Center, Parent = m.bb })
		m.bb.Parent = espFolder
	end
	playerMarks[plr] = m
end
local _espConns = {}
local function hookPlayer(p)
	if p == LocalPlayer then return end
	_espConns[p] = p.CharacterAdded:Connect(function()
		task.wait(1)
		addPlayerESP(p)
	end)
	addPlayerESP(p)
end
local function setPlayerESP(on)
	S.playerESP = on
	for _, c in pairs(_espConns) do c:Disconnect() end
	_espConns = {}
	if on then
		for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
		_espConns._added = Players.PlayerAdded:Connect(hookPlayer)
	else
		for _, p in ipairs(Players:GetPlayers()) do removePlayerESP(p) end
	end
end

-- settings --------------------------------------------------------------------------------------
local function setSpeedJump(verb, v)
	local remote = rEvent("changeSpeedJumpRemote")
	if not remote then notify("Movement", "This place has no speed/jump remote."); return false end
	remote:InvokeServer(verb, v)
end
local function redeemCodes()
	local remote = rEvent("codeRemote")
	if not remote then return false end
	for _, code in ipairs(CFG.codes) do pcall(remote.InvokeServer, remote, code) end
end
local function rejoin()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end
local function setAutoDailyReward(on)
	S.autoDailyReward = on
	if not on then return end
	loop("autoDailyReward", function()
		local remote = rEvent("freeGiftClaimRemote")
		if remote then for i = 1, 8 do pcall(remote.InvokeServer, remote, "claimGift", i) end end
		task.wait(2)
	end)
end

local _idleConn
local function setAntiIdle(on)
	S.antiIdle = on
	if _idleConn then _idleConn:Disconnect(); _idleConn = nil end
	if on then
		_idleConn = LocalPlayer.Idled:Connect(function()
			local r = hrp()
			if r then r.CFrame = r.CFrame + Vector3.new(0, 1, 0) end
		end)
	end
end

local function applyAntiRagdoll(c)
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, not S.antiRagdoll)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, not S.antiRagdoll)
	end
end
local function setAntiRagdoll(on)
	S.antiRagdoll = on
	applyAntiRagdoll(LocalPlayer.Character)
end
root:add(LocalPlayer.CharacterAdded:Connect(function(c)
	task.wait(0.2)
	applyAntiRagdoll(c)
end))

-- closing the window turns everything off and puts the world back
root:add(function()
	ALIVE = false
	for k in pairs(S) do S[k] = false end
	pcall(setCrystalESP, false)
	pcall(setPlayerESP, false)
	pcall(setAntiIdle, false)
	pcall(applyAntiRagdoll, LocalPlayer.Character)
	pcall(restoreHoops)
	pcall(applyHoopVisibility, false)
end)

E.setAutoOrbs = setAutoOrbs
E.setAutoGems = setAutoGems
E.setAutoRebirth = setAutoRebirth
E.autoTune = autoTune
E.collectHoops = collectHoops
E.collectChests = collectChests
E.crystalNames = crystalNames
E.buyCrystal = buyCrystal
E.teleportToCrystal = teleportToCrystal
E.setCrystalESP = setCrystalESP
E.setAutoDailyReward = setAutoDailyReward
E.redeemCodes = redeemCodes
E.setSpamDupe = setSpamDupe
E.setEvolveLoop = setEvolveLoop
E.dupeOnce = dupeOnce
E.deleteAll = deleteAll
E.rarityNames = rarityNames
E.setSellLoop = setSellLoop
E.getDupeLists = getDupeLists
E.teleport = teleport
E.setPlayerESP = setPlayerESP
E.setSpeedJump = setSpeedJump
E.setAntiIdle = setAntiIdle
E.setAntiRagdoll = setAntiRagdoll
E.rejoin = rejoin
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
local function buildFarm(cols)
	local auto = Card(cols[1], "Auto farm", 1)
	StateToggle(auto, 1, true, "Auto orbs", "Orange, blue, yellow and ethereal in every zone", "autoOrbs", E.setAutoOrbs)
	StateToggle(auto, 2, false, "Auto gems", "Gems and infernal gems in every zone", "autoGems", E.setAutoGems)
	StateToggle(auto, 3, false, "Auto rebirth", "Rebirth as soon as you can", "autoRebirth", E.setAutoRebirth)

	local sp = Card(cols[1], "Speed", 2)
	local rateSlider = SliderRow(sp, 1, true, { "Collect calls per second", 20, 2000, CFG.farmRate, "/s" }, CFG.farmRate,
		function(v) CFG.farmRate = v end)
	FARM.onRateChanged = function(v) rateSlider.set(v) end
	panelMaid:add(function() FARM.onRateChanged = nil end)
	SubLabel(sp, 2, "Shared by orbs and gems. Auto-tune finds the fastest rate this server still counts (about 30 s).")
	ButtonRow(sp, 3, { { "Auto-tune", "gauge", true, E.autoTune } })
	local tuneLbl = text({ Text = FARM.tuneStatus, TextSize = 12, TextColor3 = C.g3, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = sp })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10), Parent = tuneLbl })

	local st = Card(cols[1], "Status", 3)
	local function statRow(label, order, first)
		local r = Row(st, 40, order, first)
		text({ Text = label, TextColor3 = C.g3, Size = UDim2.new(1, -120, 1, 0), Parent = r })
		return text({ Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 120, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	end
	local zones = statRow("Zones", 1, true)
	local rate = statRow("Remote calls / sec", 2)
	local pingLbl = statRow("Ping", 3)
	zones.Text = #CITIES == 1 and CITIES[1] or (#CITIES .. " cities")
	rate.Text = "0"
	local last, lastT = FARM.fired, os.clock()
	panelMaid:add(RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastT >= 0.5 then
			rate.Text = tostring(math.floor((FARM.fired - last) / (now - lastT)))
			last, lastT = FARM.fired, now
			pingLbl.Text = math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms"
			tuneLbl.Text = FARM.tuneStatus
		end
	end))

	local race = Card(cols[2], "Races", 1)
	StateToggle(race, 1, true, "Auto win races", "Touch every finish line once a race starts", "autoRaceWin")
	StateToggle(race, 2, false, "Auto join races", "Join each race as soon as it opens", "autoRaceJoin")

	local hoops = Card(cols[2], "Hoops & chests", 2)
	StateToggle(hoops, 1, true, "Hoops follow you", "Every hoop orbits your character", "autoHoops")
	StateToggle(hoops, 2, false, "Hide hoops", "Make hoops invisible", "hideHoops")
	ButtonRow(hoops, 3, {
		{ "Collect hoops", "activity", true, E.collectHoops },
		{ "Collect chests", "save", false, E.collectChests },
	})
end

local function buildShop(cols)
	local cr = Card(cols[1], "Crystals", 1)
	local names = E.crystalNames()
	if CFG.selectedCrystal and not table.find(names, CFG.selectedCrystal) then CFG.selectedCrystal = nil end
	DropRow(cr, 1, true, "Crystal", names, CFG.selectedCrystal, function(v) CFG.selectedCrystal = v end)
	SliderRow(cr, 2, false, { "Open amount", 1, 100, CFG.buyAmount, "×" }, CFG.buyAmount, function(v) CFG.buyAmount = v end)
	ButtonRow(cr, 3, {
		{ "Open crystals", "play", true, E.buyCrystal },
		{ "Go to crystal", "scan", false, E.teleportToCrystal },
	})
	StateToggle(cr, 4, false, "Crystal ESP", "Highlight every crystal with its distance", "crystalESP", E.setCrystalESP)

	local rw = Card(cols[2], "Rewards", 1)
	StateToggle(rw, 1, true, "Auto daily rewards", "Claim all 8 free gifts whenever ready", "autoDailyReward", E.setAutoDailyReward)
	ButtonRow(rw, 2, { { "Redeem all codes", "tag", true, E.redeemCodes } })
	SubLabel(rw, 3, #CFG.codes .. " codes: " .. table.concat(CFG.codes, ", "))
end

local function petColumn(col, noun, list, cfgKey, rarityKey, folderName, sellRemote, sellVerb, evolveRemote, evolveVerb, keys)
	local cap = noun:sub(1, 1):upper() .. noun:sub(2)
	local card = Card(col, cap .. "s", 1)
	DropRow(card, 1, true, cap, list, CFG[cfgKey], function(v) CFG[cfgKey] = v end)
	StateToggle(card, 2, false, "Spam duplicate", "Keep duplicating until your inventory is full", keys.spam,
		function(v) E.setSpamDupe(keys.spam, function() return CFG[cfgKey] end, noun, v) end)
	StateToggle(card, 3, false, "Auto evolve", "Evolve whenever you own 5 copies", keys.evolve,
		function(v) E.setEvolveLoop(keys.evolve, folderName, evolveRemote, evolveVerb, v) end)
	ButtonRow(card, 4, {
		{ "Duplicate", "circle-check", true, function() return E.dupeOnce(CFG[cfgKey], noun) end },
		{ "Delete all", "trash-2", false, function() return E.deleteAll(folderName, sellRemote, sellVerb) end, true },
	})

	local rc = Card(col, cap .. " rarities", 2)
	Chips(rc, 1, E.rarityNames(folderName), CFG[rarityKey])
	StateToggle(rc, 2, false, "Delete selected", "Sell every " .. noun .. " of the selected rarities", keys.delete,
		function(v) E.setSellLoop(keys.delete, keys.keep, folderName, sellRemote, sellVerb, CFG[rarityKey], false, v) end)
	StateToggle(rc, 3, false, "Keep only selected", "Sell every " .. noun .. " that isn't a selected rarity", keys.keep,
		function(v) E.setSellLoop(keys.keep, keys.delete, folderName, sellRemote, sellVerb, CFG[rarityKey], true, v) end)
end

local function buildPets(cols)
	local lists = E.getDupeLists()
	petColumn(cols[1], "pet", lists.pets, "selectedPet", "petRarities", "petsFolder", "sellPetEvent", "sellPet",
		"petEvolveEvent", "evolvePet", { spam = "spamDupePet", evolve = "autoEvolvePet", delete = "deletePetSel", keep = "keepPetSel" })
	petColumn(cols[2], "trail", lists.trails, "selectedTrail", "trailRarities", "trailsFolder", "sellTrailEvent", "sellTrail",
		"evolveTrailEvent", "evolveTrail", { spam = "spamDupeTrail", evolve = "autoEvolveTrail", delete = "deleteTrailSel", keep = "keepTrailSel" })
end

local function buildWorld(cols)
	local tp = Card(cols[1], "Teleport", 1)
	DropRow(tp, 1, true, "Destination", CFG.teleportOrder, CFG.selectedTeleport, function(v) CFG.selectedTeleport = v end, 230)
	ButtonRow(tp, 2, { { "Teleport", "wifi", true, E.teleport } })

	local vis = Card(cols[2], "Visuals", 1)
	StateToggle(vis, 1, true, "Player ESP", "Highlight other players and show their names", "playerESP", E.setPlayerESP)
end

local function buildSettings(cols)
	local mv = Card(cols[1], "Movement", 1)
	local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, LayoutOrder = 1, Parent = mv })
	new("UIPadding", { PaddingTop = UDim.new(0, 3), Parent = fr })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = fr })
	local num = function(v) return string.match(v, "^%d+%.?%d*$") ~= nil end
	local speedF = Field(fr, { "Walk speed", "gauge", CFG.speed, "e.g. 500", 9, num, "Numbers only" }, CFG.speed, function(v) CFG.speed = v end, panelMaid, 1)
	local jumpF = Field(fr, { "Jump power", "activity", CFG.jump, "e.g. 200", 9, num, "Numbers only" }, CFG.jump, function(v) CFG.jump = v end, panelMaid, 2)
	ButtonRow(mv, 2, {
		{ "Apply speed", "check", true, function()
			if not speedF.valid() then return false end
			return E.setSpeedJump("changeSpeed", tonumber(trim(CFG.speed)))
		end },
		{ "Apply jump", "check", false, function()
			if not jumpF.valid() then return false end
			return E.setSpeedJump("changeJump", tonumber(trim(CFG.jump)))
		end },
	})

	local ut = Card(cols[2], "Utility", 1)
	StateToggle(ut, 1, true, "Anti-AFK", "Stop the idle kick", "antiIdle", E.setAntiIdle)
	StateToggle(ut, 2, false, "Anti-ragdoll", "Never get knocked down", "antiRagdoll", E.setAntiRagdoll)
	ButtonRow(ut, 3, { { "Rejoin server", "rotate-ccw", false, E.rejoin } })
end

local TABS = {
	{ id = "home", icon = "house", name = "Home" },
	{ id = "farm", icon = "gauge", name = "Farm", desc = "Orbs, gems, rebirths, races and hoops.", build = buildFarm },
	{ id = "shop", icon = "tag", name = "Shop", desc = "Crystals, rewards and codes.", build = buildShop },
	{ id = "pets", icon = "user-round", name = "Pets & Trails", desc = "Duplicate, evolve and clean up your inventory.", build = buildPets },
	{ id = "world", icon = "scan", name = "World", desc = "Teleports and player ESP.", build = buildWorld },
	{ id = "settings", icon = "sliders-horizontal", name = "Settings", desc = "Movement and utilities.", build = buildSettings },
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
local flowTarget, measured, glowAmt = nil, 0, 0
root:add(RunService.RenderStepped:Connect(function(dt)
	local t = os.clock() - t0
	for img in pairs(spinners) do
		if img.Parent then img.Rotation = (t * 514) % 360 else spinners[img] = nil end
	end
	if not (hero.Visible and holder.Visible) then return end

	local m = UIS:GetMouseLocation()
	local rel = (m - hero.AbsolutePosition) / hero.AbsoluteSize - Vector2.new(0.5, 0.5)
	if math.abs(rel.X) > 0.5 or math.abs(rel.Y) > 0.5 then rel = Vector2.new(0, 0) end
	local fx = rel.X * 8
	local fy = math.sin(t * 0.7) * HH * 0.008 + rel.Y * 6
	handImg.Position = UDim2.fromOffset(BOX.x + fx, BOX.y + fy)
	sweepGrad.Offset = Vector2.new(((t * 0.16) % 1.5) - 0.25 - 0.5, 0)
	local tip = TIP + Vector2.new(fx, fy)
	tipGlow.Position = UDim2.fromOffset(tip.X, tip.Y)
	tipGlow.ImageTransparency = 1 - (0.08 + 0.04 * math.sin(t * 1.6))

	if not flowTarget or t - measured > 1 then flowTarget = targetA(); measured = t end
	local E = flowTarget
	local d = (E - tip).Magnitude
	local function at(f) return tip + (E - tip) * f end
	local p1, p2, p3 = at(0.25), at(0.66), at(0.92)
	local P = { tip, Vector2.new(p1.X, p1.Y + 0.035 * d), Vector2.new(p2.X, p2.Y - 0.32 * d), Vector2.new(p3.X, p3.Y - 0.05 * d), E }
	local u = HW / 900
	local k60 = math.min(dt * 60, 3)
	for _ = 1, 2 do
		if math.random() < 0.8 * k60 and #pool > 0 then
			local f = table.remove(pool)
			f.Visible = true
			table.insert(live, { f = f, v = 0, sp = 0.0045 + math.random() * 0.0035, off = (math.random() - 0.5) * 2,
				ph = math.random() * 6.283, amp = 0.4 + math.random() * 0.8, r = 0.5 + math.random() * 0.8, b = 0.45 + math.random() * 0.55 })
		end
	end
	local spread = math.max(4, d * 0.07)
	local arrived = 0
	for i = #live, 1, -1 do
		local p = live[i]
		local env = math.sin(math.pi * p.v) ^ 0.9
		p.v = p.v + p.sp * (0.55 + 0.9 * env) * k60
		if p.v >= 1 then
			p.f.Visible = false; table.insert(pool, p.f); table.remove(live, i); arrived = arrived + 1
		else
			local c, c2 = catmull(P, p.v), catmull(P, p.v + 0.01)
			local tan = c2 - c
			local nrm = tan.Magnitude > 0 and Vector2.new(-tan.Y, tan.X) / tan.Magnitude or Vector2.new(0, 1)
			local o = (p.off * spread + math.sin(t * 2.4 + p.ph + p.v * 9) * spread * 0.45 * p.amp) * env
			local pos = c + nrm * o
			local a = math.min(1, p.v / 0.06) * math.min(1, (1 - p.v) / 0.14) * p.b * 0.85
			local sz = math.max(1.1, p.r * 2.5 * u)
			p.f.Position = UDim2.fromOffset(pos.X, pos.Y); p.f.Size = UDim2.fromOffset(sz, sz)
			p.f.BackgroundTransparency = 1 - a
		end
	end
	glowAmt = math.min(1, glowAmt + arrived * 0.02) * (0.97 ^ k60)
	local ar = math.max(18, d * 0.45) * 2
	aGlow.Position = UDim2.fromOffset(E.X, E.Y); aGlow.Size = UDim2.fromOffset(ar, ar)
	aGlow.ImageTransparency = 1 - (0.03 + glowAmt * 0.07)
end))

end -- main

main()
