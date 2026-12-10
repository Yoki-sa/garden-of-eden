-- Garden of Eden / Deadline loadout builder
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/loadout_builder.lua"))()
--
-- Puts one of the solved builds (MK-17 / AR-15 on primary, TT-33 on secondary) on a weapon slot of one of your loadouts, buying the parts you don't
-- own with in-game credits. Run it in the lobby (main menu), with the loadout you want selected.
--
-- It talks to the game's own remotes directly (the ones the weapon editor uses):
--   * save + buy:  _NetManaged["215255.966175367/889895.83930333"]:InvokeServer({ setups = {...}, weapons = {} })
--                  (the server buys the parts you don't own, checks the whole build and saves it; 0 = done)
--   * gun in slot: _NetManaged["279479.839825137/492746.0521132484"]:FireServer({ type = "SET_WEAPON_NAME", ... })
-- The save trees below were worked out from a dump of the game (every part's slots in the part's own order,
-- what the editor saves) and are encoded with the game's SetupSerialization, already loaded by the menu,
-- since the remote wants the game's save string. The window shows the price (from the game's stat sheet,
-- minus the parts that gun already owns) and your credits; nothing is sent until you press Buy & Save.


local BUILDS = {
	{ key = "MK-17", weapon = "SCARH", slot = "primary", gun = "AFT MK-17", note = "x1.15 damage, 600 RPM, 50 rounds, M993 AP" },
	{ key = "AR-15", weapon = "M4A1", slot = "primary", gun = "AR-15 (M4A1)", note = "x1.30 damage, 750 RPM, 60 rounds, M855A1 (STRIKON SCR lower)" },
	{ key = "TT33", weapon = "TT33", slot = "secondary", gun = "Tokarev TT-33", note = "x1.06 damage, 1000 RPM, 8 rounds, 7.62x25 PGA JHP: 2 body shots to ~15 m" },
}

-- save trees: { part, { child slots in the part's slot order }, rail position }; "" = the slot's default part
-- (or, on a rail slot, the rail itself, holding the parts mounted on it), false = empty slot.
-- Both trees were checked against the game's own compatibility rules (ItemBuild check_compatibility):
-- part class per slot, mount types, weapon-only parts, every incompatible_attachments /
-- incompatible_category / incompatible_with_when_mounted pattern of every mounted part, rail layout and
-- the gun's own root slot rule (the AR-15's lower must mount as "regular"), the 200-part limit. No conflicts. Parts whose module the dump couldn't read (rules unknown) are only used
-- when they're the slot's own default, plus the ammo and the Holostar sight. The server checks again on save.
local TREES, PRICES = {}, {}
TREES["MK-17"] = { {"cartesia_productions_scar_h_x17_trigger_module_lower_receiver", {{"magtap_pmag_d50_lr_sr_gen_m3_7.62x51_50r", {{"7.62x51_emmeo_m993_129gr_ap"}}}, {"aft_trigger"}, {"hart_a1_chopped_pistol_grip"}, {"aft_mag_release"}, {"aft_mk_17_upper_receiver", {{"", {{"holostar_aero_low_mount", {{"holostar_aero_reflex"}}, "0.500"}}}, {"aft_mk_17_bolt_carrier", {false, false}}, false, {"aft_mk20_508mm_barrel", {{"aft_mk20_gas_block", {{"aft_oem_gas_selector"}}}, {"ips_7.62x51_2inch_barrel_extension", {{"spiderweb_bpr_suppressor_system_bpr_1425", {{"spiderweb_bpr_suppressor_system_srm_6"}}}}}}}, false, false, {"dynamic_development_group_sas_acr_stock_scar_adapter", {{"dynamic_development_group_sas_acr_stock_retractor", {{"", {{"haga_defense_scar_acr_tailhook_adapter", {false}, "0.500"}}}, {"dynamic_development_group_sas_acr_stock_cheek_pad"}}}}}, false}}, {"aft_bolt_release"}, {"dynamic_development_group_talon_ambi_scar_45_90_safety_selector"}}} }
PRICES["MK-17"] = { ["cartesia_productions_scar_h_x17_trigger_module_lower_receiver"] = 2000, ["magtap_pmag_d50_lr_sr_gen_m3_7.62x51_50r"] = 4500, ["7.62x51_emmeo_m993_129gr_ap"] = 4000, ["aft_trigger"] = 0, ["hart_a1_chopped_pistol_grip"] = 550, ["aft_mag_release"] = 0, ["aft_mk_17_upper_receiver"] = 0, ["holostar_aero_low_mount"] = 100, ["holostar_aero_reflex"] = 800, ["aft_mk_17_bolt_carrier"] = 0, ["aft_mk20_508mm_barrel"] = 1500, ["aft_mk20_gas_block"] = 1000, ["aft_oem_gas_selector"] = 0, ["ips_7.62x51_2inch_barrel_extension"] = 750, ["spiderweb_bpr_suppressor_system_bpr_1425"] = 2500, ["spiderweb_bpr_suppressor_system_srm_6"] = 1000, ["dynamic_development_group_sas_acr_stock_scar_adapter"] = 300, ["dynamic_development_group_sas_acr_stock_retractor"] = 0, ["haga_defense_scar_acr_tailhook_adapter"] = 600, ["dynamic_development_group_sas_acr_stock_cheek_pad"] = 0, ["aft_bolt_release"] = 0, ["dynamic_development_group_talon_ambi_scar_45_90_safety_selector"] = 300 }
TREES["AR-15"] = { {"strikon_scr_rifle_lower_receiver", {{"axtell_defense_mk12_upper_receiver", {{"hart_m4a1_charging_handle"}, false, {"whtnls_a1_m4a1_5.56x45_508mm_govt_r_barrel", {{"hart_m4fs_gasblock"}, {"ips_5.56x45_4inch_barrel_extension", {{"ips_1_2x28_to_5_8x24_knurled_thread_adapter", {{"spiderweb_bpr_suppressor_system_bpr_1425", {{"spiderweb_bpr_suppressor_system_srm_6"}}}}}}}}}, {"strikon_scr_rifle_bcg"}, false, {"5.56x45_centrefire_mag560_60r_mag", {{"5.56x45_appalachian_m855a1_62gr_epr"}}}, {"", {{"holostar_aero_low_mount", {{"holostar_aero_reflex"}}, "0.500"}}}}}, {"m4a1_std_bolt_catch"}, {"strikon_scr_ar15_trigger"}, {"strikon_scr_ar15_safety"}, {"m4a1_std_mag_release"}, {"r870_earthquake_raptor_pistol_grip"}}} }
PRICES["AR-15"] = { ["strikon_scr_rifle_lower_receiver"] = 3000, ["axtell_defense_mk12_upper_receiver"] = 2000, ["hart_m4a1_charging_handle"] = 0, ["whtnls_a1_m4a1_5.56x45_508mm_govt_r_barrel"] = 1600, ["hart_m4fs_gasblock"] = 0, ["ips_5.56x45_4inch_barrel_extension"] = 600, ["ips_1_2x28_to_5_8x24_knurled_thread_adapter"] = 1000, ["spiderweb_bpr_suppressor_system_bpr_1425"] = 2500, ["spiderweb_bpr_suppressor_system_srm_6"] = 1000, ["strikon_scr_rifle_bcg"] = 750, ["5.56x45_centrefire_mag560_60r_mag"] = 4000, ["5.56x45_appalachian_m855a1_62gr_epr"] = 4000, ["holostar_aero_low_mount"] = 100, ["holostar_aero_reflex"] = 800, ["m4a1_std_bolt_catch"] = 0, ["strikon_scr_ar15_trigger"] = 250, ["strikon_scr_ar15_safety"] = 0, ["m4a1_std_mag_release"] = 0, ["r870_earthquake_raptor_pistol_grip"] = 1000 }
TREES["TT33"] = { {"tt33_std_frame_with_lanyard_loop", {{"tt33_124mm_threaded_barrel", {{"9x19_naughty_9"}}}, {"tt33_trigger"}, false, false}}, {"tt33_postwar_slide"}, {"tt33_hammer_group"}, {"tt33_hammer"}, {"tt33_mag_release"}, {"tt33_slide_catch"}, {"tt33_std_8rnd", {{"7.62x25_pga_defense_line_85gr_jhp"}}} }
PRICES["TT33"] = { ["tt33_std_frame_with_lanyard_loop"] = 500, ["tt33_124mm_threaded_barrel"] = 2000, ["9x19_naughty_9"] = 900, ["tt33_trigger"] = 0, ["tt33_postwar_slide"] = 0, ["tt33_hammer_group"] = 0, ["tt33_hammer"] = 0, ["tt33_mag_release"] = 0, ["tt33_slide_catch"] = 0, ["tt33_std_8rnd"] = 0, ["7.62x25_pga_defense_line_85gr_jhp"] = 1500 }

local RS = game:GetService("ReplicatedStorage")
local CoreGui = (cloneref or function(x) return x end)(game:GetService("CoreGui"))

-- the game's own modules; only ones the menu has already loaded, so nothing new is required
local function try(fn) local ok, v = pcall(fn); return ok and v or nil end
local function gameModule(path, field)
	return try(function()
		local m = require(path())
		return field and m[field] or m
	end)
end

local function toSave(t)
	local n = { attributes = {}, attached = {} }
	if t == false then return n end
	if t[1] ~= "" then n.name = t[1] end
	if t[3] then n.lerp = t[3] end                     -- position along a rail (0..1)
	for i, c in ipairs(t[2] or {}) do n.attached[i] = toSave(c) end
	return n
end

-- the menu's stores: the props table the game hands its menus holds both
local function findStores()
	if not getgc then return nil, nil end
	for _, t in ipairs(getgc(true)) do
		if type(t) == "table" then
			local ls, ps = rawget(t, "loadout_store"), rawget(t, "profile_store")
			if type(ls) == "table" and type(ps) == "table" and type(ls.getState) == "function" then
				local ok, st = pcall(ls.getState, ls)
				if ok and type(st) == "table" and st.loadout then return ls, ps end
			end
		end
	end
	return nil, nil
end

-- window (CoreGui) ---------------------------------------------------------------------------------------
local function rname()
	local t = {}
	for i = 1, 12 do t[i] = string.char(math.random(97, 122)) end
	return table.concat(t)
end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = rname(), false, 1000, true
local win = Instance.new("Frame")
win.AnchorPoint, win.Position, win.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(470, 440)
win.BackgroundColor3, win.BorderSizePixel, win.Active, win.Draggable = Color3.fromRGB(14, 14, 16), 0, true, true
win.Parent = gui
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 10)
local st = Instance.new("UIStroke", win); st.Color, st.Transparency = Color3.fromRGB(70, 70, 78), 0.3
local function label(text, y, h, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(16, y), UDim2.new(1, -32, 0, h)
	l.Font, l.TextSize, l.TextColor3, l.Text = Enum.Font.GothamMedium, size, color or Color3.fromRGB(225, 225, 232), text
	l.TextXAlignment, l.TextYAlignment, l.TextWrapped, l.RichText = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true, true
	l.Parent = win
	return l
end
label("Loadout Builder", 12, 22, 17)
local info = label("Pick a build.", 44, 320, 13, Color3.fromRGB(170, 170, 180))
local function button(text, x, w)
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.new(0, x, 1, -50), UDim2.fromOffset(w, 34)
	b.BackgroundColor3, b.BorderSizePixel, b.AutoButtonColor = Color3.fromRGB(32, 32, 38), 0, true
	b.Font, b.TextSize, b.TextColor3, b.Text = Enum.Font.GothamMedium, 13, Color3.fromRGB(235, 235, 240), text
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	b.Parent = win
	return b
end
local bMk, bAr, bTt = button("MK-17", 16, 78), button("AR-15", 100, 78), button("TT-33", 184, 70)
local bBuy, bClose = button("Buy & Save", 264, 110), button("Close", 380, 74)
bBuy.Visible = false
gui.Parent = CoreGui

-- The game's code can pause and carry on with the game's own permissions, which can't touch CoreGui, so
-- the work never touches the window: it leaves what to show here and this updater shows it.
local ui = { text = nil, buy = nil }
local function say(text) ui.text = text end
local function showBuy(on) ui.buy = on end
local pump = game:GetService("RunService").Heartbeat:Connect(function()
	if ui.text ~= nil then info.Text = ui.text; ui.text = nil end
	if ui.buy ~= nil then bBuy.Visible = ui.buy; ui.buy = nil end
end)
local RED, GREEN = "<font color=\"#ff7070\">", "<font color=\"#7dff9a\">"

local busy, pending = false, nil
local function preview(build)
	busy, pending = true, nil
	showBuy(false)
	say("Checking " .. build.gun .. "...")
	local SS = gameModule(function() return RS.module.namespace.SetupSerialization.SetupSerialization end, "SetupSerialization")
	if not SS then error("the game's SetupSerialization isn't loaded; open the loadout menu and try again") end
	local ls, ps = findStores()
	if not ls then error("open the main menu first (couldn't find the loadout menu)") end
	local data = ls:getState().loadout.data
	local index = data.selected_loadout or 0
	local lo = data.loadouts[index + 1]
	if not lo then error("no loadout selected") end
	local cur = lo[build.slot]
	local curCode = type(cur) == "table" and cur.code or cur
	local profile = ps:getState().profile
	local root = {}
	for i, t in ipairs(TREES[build.key]) do root[i] = toSave(t) end
	local encoded = SS.encode(SS.from_map(root))

	local lines, total = {}, 0
	do
		-- the game's stat sheet prices for the parts this gun doesn't own yet
		local stats = profile.statistics and profile.statistics.weapon and profile.statistics.weapon[build.weapon]
		local owned = {}
		for _, n in ipairs(stats and stats.owned_attachments or {}) do owned[n] = true end
		for n, price in pairs(PRICES[build.key]) do
			if price > 0 and not owned[n] then
				total = total + price
				lines[#lines + 1] = ("  %s  —  %d$"):format(n, price)
			end
		end
		table.sort(lines)
	end
	local credits = profile.currency and profile.currency.credits or 0
	local text = ("<b>%s</b> → %s slot of loadout \"%s\"%s\n%s\n\nTo buy (%d):\n%s\n\n<b>Total: %d$</b>   (you have %d$)\n%s"):format(
		build.gun, build.slot, tostring(lo.name or index + 1),
		(curCode ~= build.weapon) and ("  (replaces " .. tostring(curCode) .. ")") or "",
		build.note, #lines, #lines > 0 and table.concat(lines, "\n") or "  nothing, you own every part", total, credits,
		"The server checks the build and charges the real price when it saves.")
	if credits < total then
		say(text .. "\n\n" .. RED .. "Not enough credits.</font>")
		busy = false
		return
	end
	pending = { build = build, ls = ls, index = index, encoded = encoded, changeGun = curCode ~= build.weapon, lo = lo }
	showBuy(true)
	say(text)
	busy = false
end

local function netRemote(name)
	local net = RS:FindFirstChild("include") and RS.include:FindFirstChild("node_modules")
	net = net and net:FindFirstChild("@rbxts") and net["@rbxts"]:FindFirstChild("net")
	net = net and net:FindFirstChild("out") and net.out:FindFirstChild("_NetManaged")
	return net and net:FindFirstChild(name)
end
local CHECKOUT = "215255.966175367/889895.83930333"     -- RemoteFunction: buy + save setups
local LOADOUT = "279479.839825137/492746.0521132484"    -- RemoteEvent: loadout changes (Rodux actions)

local function buy()
	if not pending then return end
	busy = true
	showBuy(false)
	local p = pending
	pending = nil
	say("Buying and saving...")
	local checkout, loadoutEvent = netRemote(CHECKOUT), netRemote(LOADOUT)
	if not (checkout and checkout:IsA("RemoteFunction")) then error("checkout remote not found (" .. CHECKOUT .. ")") end
	if p.changeGun then
		if not (loadoutEvent and loadoutEvent:IsA("RemoteEvent")) then error("loadout remote not found (" .. LOADOUT .. ")") end
		loadoutEvent:FireServer({ type = "SET_WEAPON_NAME", index = p.index, weapon = p.build.weapon, weapon_index = p.build.slot })
	end
	local code = checkout:InvokeServer({
		setups = { { loadout_index = p.index, setup = p.encoded, weapon = p.build.weapon, weapon_index = p.build.slot } },
		weapons = {},
	})
	if code ~= 0 and code ~= 2 then error("the server refused the save (code " .. tostring(code) .. "); nothing was changed") end
	-- the menu's own copy: the gun name is set in place, and SET_SETUP (local only, never sent) redraws it
	pcall(function()
		if p.changeGun then
			local e = p.lo[p.build.slot]
			if type(e) == "table" then e.code = p.build.weapon else p.lo[p.build.slot] = p.build.weapon end
		end
		p.ls:dispatch({ type = "SET_SETUP", index = p.index, setup = p.encoded, weapon_index = p.build.slot })
	end)
	say(GREEN .. "Saved (server answered " .. tostring(code) .. ").</font> Open the loadout to check it, then close this window.")
	busy = false
end

-- clicks only queue a job; this worker (started now, by the executor) runs it
local job
task.spawn(function()
	while gui.Parent do
		if job and not busy then
			local j = job
			job = nil
			local okJob, errJob = pcall(j)
			if not okJob then busy = false; say(RED .. tostring(errJob) .. "</font>") end
		end
		task.wait()
	end
end)
bMk.MouseButton1Click:Connect(function() job = function() preview(BUILDS[1]) end end)
bAr.MouseButton1Click:Connect(function() job = function() preview(BUILDS[2]) end end)
bTt.MouseButton1Click:Connect(function() job = function() preview(BUILDS[3]) end end)
bBuy.MouseButton1Click:Connect(function() job = buy end)
bClose.MouseButton1Click:Connect(function() pump:Disconnect(); gui:Destroy() end)
