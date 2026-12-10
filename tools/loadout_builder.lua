-- Garden of Eden / Deadline loadout builder
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/loadout_builder.lua"))()
--
-- Puts one of the two solved builds on a weapon slot of one of your loadouts, buying the parts you don't
-- own with in-game credits. Run it in the lobby (main menu), with the loadout you want selected.
--
-- Nothing here talks to the server directly. It uses the game's own functions, the same ones the weapon
-- editor's "purchase & save" button and the weapon switcher use:
--   * the save tree is built from each part's own slot list (the game's attachment properties), the way
--     the editor builds it, then encoded with the game's SetupSerialization
--   * it is checked with the game's ItemBuild (the editor's build check) and priced with the game's
--     ReceiptProcessing.build_receipt (the editor's price list); nothing is bought if either says no
--   * "Buy & Save" then does exactly what the game does: SET_WEAPON_NAME (only if the gun changes),
--     call_checkout_setups (buys what's missing and saves), SET_SETUP (the local copy)
-- The window shows the full price and your credits first; nothing is bought until you press Buy & Save.

local SLOT = "primary"        -- primary / secondary

-- class -> part, in the order the slots are reached (a class listed twice fills its first two slots,
-- e.g. a barrel extension and then the suppressor screwed onto it). Classes left out keep the slot's
-- default part, or stay empty when the slot has no default (stock, handguard).
local SIGHT = {
	{ "picatinny", "holostar_aero_low_mount" },
	{ "holostar_aero_series", "holostar_aero_reflex" },
}
local BUILDS = {
	{
		key = "MK-17", weapon = "SCARH", gun = "AFT MK-17",
		note = "x1.15 damage, 630 RPM, 50 rounds, M993 AP",
		parts = {
			{ "aft_mk_17_lower_receiver", "lingle_industries_ar17_scar_h_lower" },
			{ "magazine_7.62x51_nato_sr25", "magtap_pmag_d50_lr_sr_gen_m3_7.62x51_50r" },
			{ "ammo_762x51", "7.62x51_emmeo_m993_129gr_ap" },
			{ "aft_bolt_release", "aft_bolt_release" },
			{ "aft_fire_selector", "dynamic_development_group_talon_ambi_scar_45_90_safety_selector" },
			{ "aft_mk_17_upper_receiver", "aft_mk_17_upper_receiver" },
			{ "aft_mk_17_bolt", "aft_mk_17_bolt_carrier" },
			{ "aft_mk_17_barrel", "aft_mk20_508mm_barrel" },
			{ "aft_mk_17_gasblock", "aft_mk20_gas_block" },
			{ "aft_gas_selector", "aft_oem_gas_selector" },
			{ "7.62x51nato_muzzle_device", "ips_7.62x51_2inch_barrel_extension" },
			{ "7.62x51nato_muzzle_device", "spiderweb_bpr_suppressor_system_bpr_1425" },
			{ "spiderweb_bpr_supp", "spiderweb_bpr_suppressor_system_srm_6" },
			{ "aft_stock_connector", "mesa_tactical_faro_scar_buffer_tube_adapter" },
			{ "ar15_endplate", "hart_m4a1_receiver_endplate" },
			{ "ar15_trigger", "rise_blitz_trigger" },
			{ "ar15_pistol_grip", "hart_a1_chopped_pistol_grip" },
			{ "m4a1_mag_release", "m4a1_std_mag_release" },
		},
	},
	{
		key = "AR-15", weapon = "M4A1", gun = "AR-15 (M4A1)",
		note = "x1.30 damage, 840 RPM, 100 rounds, M855A1",
		parts = {
			{ "m4a1_lower_receiver", "kf_416c_lower_receiver" },
			{ "m4a1_upper_receiver", "kf_416a5_upper_receiver" },
			{ "ar15_charging_handle", "ecm_gunslinger_charging_handle" },
			{ "kf_416_barrel", "kf_416a5_20i_barrel" },
			{ "kf_416_barrel_nut", "kf_416_a5_barrel_nut" },
			{ "kf_416_handguard", "northeast_industries_416_mlok_9inch_handguard" },
			{ "kf_416_gas_system", "normal_length_gas_system_416d" },
			{ "5.56x45_muzzle_device", "ips_5.56x45_4inch_barrel_extension" },
			{ "5.56x45_muzzle_device", "ips_1_2x28_to_5_8x24_knurled_thread_adapter" },
			{ "7.62x51nato_muzzle_device", "spiderweb_bpr_suppressor_system_bpr_1425" },
			{ "spiderweb_bpr_supp", "spiderweb_bpr_suppressor_system_srm_6" },
			{ "kf_416_bcg", "kf_416a5_bolt_carrier_group" },
			{ "magazine_556x45", "5.56x45_centrefire_mag5100_100r_mag" },
			{ "ammo_556x45", "5.56x45_appalachian_m855a1_62gr_epr" },
			{ "kf_416_forward_assist", "kf_416_forward_assist" },
			{ "m4a1_bolt_catch", "m4a1_std_bolt_catch" },
			{ "ar15_trigger", "rise_blitz_trigger" },
			{ "m4a1_fire_selector", "m4a1_std_fire_selector" },
			{ "m4a1_mag_release", "m4a1_std_mag_release" },
			{ "ar15_endplate", "hart_m4a1_receiver_endplate" },
			{ "ar15_pistol_grip", "hart_a1_chopped_pistol_grip" },
		},
	},
}

local RS = game:GetService("ReplicatedStorage")
local CoreGui = (cloneref or function(x) return x end)(game:GetService("CoreGui"))

-- the game's own modules ------------------------------------------------------------------------------
local G = {}
local function loadGame()
	G.SetupSerialization = require(RS.module.namespace.SetupSerialization.SetupSerialization).SetupSerialization
	G.Receipt = require(RS.module.namespace.ReceiptProcessing).ReceiptProcessing
	G.items = require(RS.framework.core.manifest.item_manifest)
	G.ItemBuild = require(RS.class.ItemBuild.ItemBuild).ItemBuild
	G.BUILD_CONFIG = require(RS.class.ItemBuild.BuildConfig).GET_STATE_BUILD_CONFIG
	G.fail_reason = require(RS.class.ItemBuild.util.get_fail_reason).get_fail_reason
	G.props = require(RS.class.ItemBuild.util.universal_get_attachment).universal_get_attachment_properties_sync
	G.checkout = require(RS.client.gui.main.component.editor.panel.StatsPanel.util.prompt_purchase).call_checkout_setups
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

-- the save tree: every slot of every part, in the part's own slot order (what the editor saves)
local function buildTree(build)
	local queue, used = {}, {}
	for i, p in ipairs(build.parts) do
		queue[p[1]] = queue[p[1]] or {}
		table.insert(queue[p[1]], i)
	end
	for _, p in ipairs(SIGHT) do
		local i = #build.parts + 1
		build.parts[i] = p
		queue[p[1]] = queue[p[1]] or {}
		table.insert(queue[p[1]], i)
	end
	local function node(entry, depth)
		if depth > 25 then error("slot tree too deep") end
		local q, pick = queue[entry.class], nil
		if q and #q > 0 then
			local i = table.remove(q, 1)
			pick = build.parts[i][2]
			used[i] = true
		end
		local name = pick or entry.default
		local n = { name = pick, attributes = {}, attached = {} }   -- no name = the slot's default part
		if not name then return n end                                  -- no default either: empty slot
		local props = G.props(name)
		if type(props) ~= "table" then error("the game doesn't know the part " .. tostring(name)) end
		for i, e in ipairs(props.map or {}) do n.attached[i] = node(e, depth + 1) end
		return n
	end
	local wd = G.items.get_customizable_weapon(build.weapon)
	if not wd then error("the game doesn't know the gun " .. build.weapon) end
	local root = {}
	for i, e in ipairs(wd.defaults.map) do root[i] = node(e, 0) end
	local missing = {}
	for i, p in ipairs(build.parts) do if not used[i] then missing[#missing + 1] = p[2] end end
	-- the sight entries were appended for this run only
	for _ = 1, #SIGHT do table.remove(build.parts) end
	return G.SetupSerialization.from_map(root), wd, missing
end

-- the editor's build check
local function checkBuild(wd, save)
	local model = wd.instance:Clone()
	local ok, b = pcall(G.ItemBuild.new, wd, model, save, G.BUILD_CONFIG, { dont_set_parent = true, optim_models = true })
	model:Destroy()
	if not ok then return tostring(b) end
	local reason = G.fail_reason(b.result)
	if reason and reason ~= "" then return reason end
	return nil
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
win.AnchorPoint, win.Position, win.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(460, 420)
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
local info = label("Pick a build.", 44, 300, 13, Color3.fromRGB(170, 170, 180))
local function button(text, x, w)
	local b = Instance.new("TextButton")
	b.Position, b.Size = UDim2.new(0, x, 1, -50), UDim2.fromOffset(w, 34)
	b.BackgroundColor3, b.BorderSizePixel, b.AutoButtonColor = Color3.fromRGB(32, 32, 38), 0, true
	b.Font, b.TextSize, b.TextColor3, b.Text = Enum.Font.GothamMedium, 13, Color3.fromRGB(235, 235, 240), text
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	b.Parent = win
	return b
end
local bMk, bAr = button("MK-17", 16, 90), button("AR-15", 112, 90)
local bBuy, bClose = button("Buy & Save", 238, 120), button("Close", 364, 80)
bBuy.Visible = false
gui.Parent = CoreGui

-- The work below calls the game's code, which can pause to stream parts in and then carries on with
-- the game's own permissions, which can't touch CoreGui. So the work never touches the window itself:
-- it leaves what to show here, and this updater (connected now, with the script's permissions) shows it.
local ui = { text = nil, buy = nil }
local function say(text) ui.text = text end
local function showBuy(on) ui.buy = on end
local pump = game:GetService("RunService").Heartbeat:Connect(function()
	if ui.text ~= nil then info.Text = ui.text; ui.text = nil end
	if ui.buy ~= nil then bBuy.Visible = ui.buy; ui.buy = nil end
end)
local busy, pending = false, nil

local function preview(build)
	if busy then return end
	busy, pending = true, nil
	showBuy(false)
	local ok, err = pcall(function()
		say("Checking " .. build.gun .. "...")
		local ls, ps = findStores()
		if not ls then error("open the main menu first (couldn't find the loadout menu)") end
		local state = ls:getState()
		local data = state.loadout.data
		local index = data.selected_loadout or 0
		local lo = data.loadouts[index + 1]
		if not lo then error("no loadout selected") end
		local cur = lo[SLOT]
		local curCode = type(cur) == "table" and cur.code or cur
		local profile = ps:getState().profile
		local save, wd, missing = buildTree(build)
		local broken = checkBuild(wd, save)
		if broken then error("the game's build check says: " .. broken) end
		local encoded = G.SetupSerialization.encode(buildTree(build))   -- fresh tree: the check fills in defaults
		local payload = { setups = { { loadout_index = index, setup = encoded, weapon = build.weapon, weapon_index = SLOT } }, weapons = {} }
		local r = G.Receipt.build_receipt(profile, ls, payload)
		if not r.ok then error("the game's price check says: " .. tostring(r.reason)) end
		local lines = {}
		for _, c in ipairs(r.receipt.attachment_costs) do
			if c.price > 0 then
				local nm = c.properties and c.properties.display and c.properties.display.name or c.attachment
				lines[#lines + 1] = ("  %s  —  %d$"):format(nm, c.price)
			end
		end
		local credits = profile.currency and profile.currency.credits or 0
		local total = r.receipt.total_cost or 0
		local text = ("<b>%s</b> → %s slot of loadout \"%s\"%s\n%s\n\nTo buy (%d):\n%s\n\n<b>Total: %d$</b>   (you have %d$)"):format(
			build.gun, SLOT, tostring(lo.name or index + 1),
			(curCode ~= build.weapon) and ("  (replaces " .. tostring(curCode) .. ")") or "",
			build.note, #lines, #lines > 0 and table.concat(lines, "\n") or "  nothing, you own every part", total, credits)
		if #missing > 0 then text = text .. "\n\nNot placed (no slot for them here): " .. table.concat(missing, ", ") end
		if credits < total then
			say(text .. "\n\n<font color=\"#ff7070\">Not enough credits.</font>")
			return
		end
		pending = { build = build, ls = ls, index = index, encoded = encoded, changeGun = curCode ~= build.weapon }
		showBuy(true)
		say(text)
	end)
	busy = false
	if not ok then say("<font color=\"#ff7070\">" .. tostring(err) .. "</font>") end
end

local function buy()
	if busy or not pending then return end
	busy = true
	showBuy(false)
	local p = pending
	local ok, err = pcall(function()
		say("Buying and saving...")
		if p.changeGun then
			p.ls:dispatch({ type = "SET_WEAPON_NAME", index = p.index, weapon = p.build.weapon, weapon_index = SLOT })
		end
		local code = G.checkout({
			setups = { { loadout_index = p.index, setup = p.encoded, weapon = p.build.weapon, weapon_index = SLOT } },
			weapons = {},
		})
		if code ~= 0 and code ~= 2 then error("the server refused the save (code " .. tostring(code) .. "); nothing was changed") end
		p.ls:dispatch({ type = "SET_SETUP", index = p.index, setup = p.encoded, weapon_index = SLOT })
	end)
	busy, pending = false, nil
	if ok then
		say("<font color=\"#7dff9a\">Saved.</font> Open the loadout to check it, then close this window.")
	else
		say("<font color=\"#ff7070\">" .. tostring(err) .. "</font>")
	end
end

-- Clicks on a CoreGui window run as Roblox's own core scripts, which aren't allowed to load the game's
-- modules (the game loads some of them only when first used). So a click only queues the job, and this
-- worker, started now with the executor's permissions, runs it.
-- The executor runs at core-script level, and a core-script thread may never load a game module (the
-- game loads a part's module the first time it's looked at). So the worker drops to a normal game
-- script's level (identity 2) while it runs the game's code, and goes back up after. The window is only
-- touched by the updater above, so it doesn't matter that identity 2 can't reach CoreGui.
local setId = setthreadidentity or set_thread_identity or setidentity or (syn and syn.set_thread_identity)
local getId = getthreadidentity or get_thread_identity or getidentity or (syn and syn.get_thread_identity)
local function asGame(fn)
	local old = getId and getId() or 8
	if setId then pcall(setId, 2) end
	local okRun, errRun = pcall(fn)
	if setId then pcall(setId, old) end
	return okRun, errRun
end
local job
task.spawn(function()
	local okLoad, errLoad = asGame(loadGame)
	if not okLoad then say("<font color=\"#ff7070\">Couldn't load the game's modules: " .. tostring(errLoad) .. "</font>") end
	if not setId then say("Note: your executor has no setthreadidentity, so the game may refuse to load parts.") end
	while gui.Parent do
		if job then
			local j = job
			job = nil
			local okJob, errJob = asGame(j)
			if not okJob then busy = false; say("<font color=\"#ff7070\">" .. tostring(errJob) .. "</font>") end
		end
		task.wait()
	end
end)
bMk.MouseButton1Click:Connect(function() job = function() preview(BUILDS[1]) end end)
bAr.MouseButton1Click:Connect(function() job = function() preview(BUILDS[2]) end end)
bBuy.MouseButton1Click:Connect(function() job = buy end)
bClose.MouseButton1Click:Connect(function() pump:Disconnect(); gui:Destroy() end)
