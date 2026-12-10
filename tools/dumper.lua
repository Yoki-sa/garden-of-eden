-- Garden of Eden / Dumper
-- Dumps everything the client can see about the current game into files, to understand how it's built.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/dumper.lua"))()
--
-- Options (all optional), e.g.  loadstring(...)({ Memory = "full", Properties = "all" })
--
-- Writes to  <executor workspace>/GardenOfEden/dumps/<PlaceId>_<time>/
--   summary.txt    what was dumped, counts, timings, which executor functions were available
--   tree.txt       every instance in the game: name, class, attributes, tags, values, properties
--   scripts/       every game LocalScript / ModuleScript the client has: .lua decompiled, .asm exact
--                  instruction listing (line numbers, constants, local names), _index.txt; identical
--                  scripts are decompiled once
--   strings.txt    every string constant in the game's scripts (remote names, keys, UI text) and where
--   modules.txt    what each loaded game ModuleScript returned (its tables, functions, values)
--   remotes.txt    every Remote / Bindable, and the functions the client has connected to them
--   gc.txt         script memory: every function grouped by script (and tables with Memory = "full")
--   env.txt        the game's _G and shared
--   nil.txt        instances parented to nil
--
-- Built not to lag you out: at most FrameMs of work per frame (by the clock), a full pause while ping
-- is above MaxPing, Roblox's own internals (CoreGui, CorePackages, CoreScripts) skipped, and every
-- per-instance lookup done once per class or once per run instead of once per instance.

local OPT = ... or {}
local CONFIG = {
	-- "important": properties for everything except world geometry (parts, meshes, decals, welds...)
	-- "all": properties for every instance (very large on big maps)   "none": no properties
	Properties   = OPT.Properties or "important",
	Decompile    = OPT.Decompile ~= false,     -- decompile the game's scripts (the slowest part)
	-- "functions": every function in memory, grouped by script (cheap)
	-- "full": also every table with its keys (one big getgc(true) call - can hitch)   "none": skip
	Memory       = OPT.Memory or "functions",
	IncludeCore  = OPT.IncludeCore == true,    -- also dump Roblox's own CoreGui / CorePackages / CoreScripts
	MaxDepth     = OPT.MaxDepth or 3,          -- nested table depth in modules.txt / env.txt
	MaxKeys      = OPT.MaxKeys or 200,         -- keys listed per table
	MaxModuleLines = OPT.MaxModuleLines or 4000, -- lines per module in modules.txt
	ModuleTimeout = OPT.ModuleTimeout or 3,    -- seconds to wait for a module's require before skipping it
	FrameMs      = OPT.FrameMs or 2,           -- milliseconds of dumping per frame (lower = smoother, slower)
	MaxPing      = OPT.MaxPing or 0.2,         -- seconds; the dump pauses while your ping is above this
	DecompileGap = OPT.DecompileGap or 0,      -- seconds to wait between decompiles (0 = none)
	-- frame budget while decompiling/disassembling: bigger = faster dump, bigger frame hitches
	DecompileFrameMs = OPT.DecompileFrameMs or 12,
	-- "auto": the executor's decompile, the built-in one where that's missing or fails
	-- "executor" / "builtin": only that one   "both": both, the built-in output appended in a comment
	Decompiler   = OPT.Decompiler or "auto",
	Disassemble  = OPT.Disassemble ~= false,   -- write a .asm instruction listing next to each script
	DecompilerUrl = OPT.DecompilerUrl or "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/decompiler.lua",
}

local ref = cloneref or function(x) return x end
local HttpService       = ref(game:GetService("HttpService"))
local CollectionService = ref(game:GetService("CollectionService"))
local CoreGui           = ref(game:GetService("CoreGui"))
local Players           = ref(game:GetService("Players"))
local LocalPlayer       = Players.LocalPlayer

assert(writefile, "[Dumper] your executor has no writefile")
local function ensureDir(path)
	if not (isfolder and makefolder) then return end
	local acc = ""
	for part in string.gmatch(path, "[^/]+") do
		acc = (acc == "" and part) or (acc .. "/" .. part)
		if not isfolder(acc) then makefolder(acc) end
	end
end
local ROOT = ("GardenOfEden/dumps/%d_%d"):format(game.PlaceId, os.time())
ensureDir(ROOT .. "/scripts")

-- Roblox's own services: thousands of internal instances and hundreds of CoreScripts, nothing game-specific
local CORE = { CoreGui = true, CorePackages = true, RobloxReplicatedStorage = true, RobloxPluginGuiService = true,
	PluginGuiService = true, PluginDebugService = true, PluginManagementService = true, Visit = true }

------------------------------------------------------------------------------------------------ pacing
-- The game's network traffic runs on the same thread as this dump, so a long frame here is a ping spike.
-- At most CONFIG.FrameMs of work per frame (measured by the clock), and a full pause whenever ping
-- climbs above CONFIG.MaxPing.
local clock = os.clock
local frameBudget = CONFIG.FrameMs / 1000
local ops, frameStart = 0, clock()
local statusText, setStatus = "", nil
local function pingNow()
	local ok, p = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
	return ok and p or 0
end
local function breathe()
	task.wait()
	local ping = pingNow()
	if ping > CONFIG.MaxPing then
		if setStatus then setStatus("(paused - ping " .. math.floor(ping * 1000) .. " ms) " .. statusText, true) end
		repeat task.wait(0.5); ping = pingNow() until ping <= CONFIG.MaxPing * 0.8
		if setStatus then setStatus(statusText, true) end
	end
	frameStart = clock()
end
local function tick(n)
	ops += (n or 1)
	if ops < 32 then return end
	ops = 0
	if clock() - frameStart >= frameBudget then breathe() end
end

------------------------------------------------------------------------------------------------ helpers
-- buffered writer: small appends so writing never stalls the game
local function Writer(name)
	local w = { path = ROOT .. "/" .. name, buf = {}, n = 0, size = 0, chunks = {}, lines = 0 }
	writefile(w.path, "")
	function w:line(s)
		local n = self.n + 1
		self.n, self.lines = n, self.lines + 1
		self.buf[n] = s
		self.size += #s + 1
		if self.size > 65536 then self:flush() end
	end
	function w:flush()
		if self.n == 0 then return end
		local chunk = table.concat(self.buf, "\n", 1, self.n) .. "\n"
		table.clear(self.buf); self.n, self.size = 0, 0
		if appendfile then appendfile(self.path, chunk) else self.chunks[#self.chunks + 1] = chunk end
	end
	function w:close()
		self:flush()
		if not appendfile then writefile(self.path, table.concat(self.chunks)) end
	end
	return w
end

local INDENT = setmetatable({}, { __index = function(t, d) local s = string.rep("  ", d); t[d] = s; return s end })
local sfmt, ssub, typeof_, tostring_ = string.format, string.sub, typeof, tostring
local function cut(str, n)
	if #str > n then return ssub(str, 1, n) .. "…(" .. #str .. " chars)" end
	return str
end
local function getFullName(o) return o:GetFullName() end
local function fullName(inst)
	local ok, n = pcall(getFullName, inst)
	return ok and n or ("<" .. tostring_(inst) .. ">")
end
local function fnInfo(f)
	local ok, src, line, name = pcall(debug.info, f, "sln")
	if not ok then return "function" end
	return sfmt("function %s @ %s:%s", (name and name ~= "") and name or "<anonymous>", tostring_(src), tostring_(line))
end
local function fmt(v)
	local t = typeof_(v)
	if t == "string" then return sfmt("%q", cut(v, 300)) end
	if t == "number" or t == "boolean" or t == "nil" then return tostring_(v) end
	if t == "Instance" then return "<" .. fullName(v) .. " : " .. v.ClassName .. ">" end
	if t == "function" then return fnInfo(v) end
	if t == "table" or t == "EnumItem" then return tostring_(v) end
	return t .. "(" .. cut(tostring_(v), 200) .. ")"
end
local function index(o, k) return o[k] end      -- shared reader: no closure created per property read

-- nested table, indented; stops after `limit` lines
local function dumpTable(w, t, indent, depth, seen, limit)
	if limit.left <= 0 then return end
	if seen[t] then w:line(INDENT[indent] .. "<already listed above>"); return end
	seen[t] = true
	local mt = getrawmetatable and getrawmetatable(t)
	if mt then w:line(INDENT[indent] .. "<metatable " .. tostring_(mt) .. ">") end
	local c = 0
	local ok = pcall(function()
		for k, v in next, t do
			c += 1
			if c > CONFIG.MaxKeys then w:line(INDENT[indent] .. "... more keys"); break end
			limit.left -= 1
			if limit.left <= 0 then w:line(INDENT[indent] .. "... (line limit)"); break end
			w:line(INDENT[indent] .. "[" .. fmt(k) .. "] = " .. fmt(v))
			tick()
			if type(v) == "table" and depth < CONFIG.MaxDepth then dumpTable(w, v, indent + 2, depth + 1, seen, limit) end
		end
	end)
	if not ok then w:line(INDENT[indent] .. "<couldn't read this table>") end
end

------------------------------------------------------------------------------------------------ progress bar (CoreGui)
local gui = Instance.new("ScreenGui")
gui.Name = "Eden.Dumper"; gui.IgnoreGuiInset = true; gui.DisplayOrder = 1000; gui.ResetOnSpawn = false
local bar = Instance.new("TextLabel")
bar.AnchorPoint = Vector2.new(0.5, 0); bar.Position = UDim2.new(0.5, 0, 0, 12); bar.Size = UDim2.fromOffset(560, 30)
bar.BackgroundColor3 = Color3.fromRGB(12, 12, 12); bar.BackgroundTransparency = 0.1; bar.BorderSizePixel = 0
bar.TextColor3 = Color3.new(1, 1, 1); bar.Font = Enum.Font.GothamMedium; bar.TextSize = 13; bar.Text = "Dumper starting…"
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)
bar.Parent = gui
gui.Parent = CoreGui
local lastPrint = ""
local function status(text, quiet)
	bar.Text = text
	if not quiet then
		statusText = text
		if text ~= lastPrint then print("[Dumper] " .. text); lastPrint = text end
	end
end
setStatus = status

local t0 = clock()
local timings = {}
local summary
-- one step of the dump: an error in it is written to summary.txt and the dump goes on with the next step,
-- and summary.txt is saved after every step so a run that stops early still says how far it got
local function section(name, fn)
	local s = clock()
	local ok, err = pcall(fn)
	frameBudget = CONFIG.FrameMs / 1000            -- back to the normal budget even if the step failed
	if not ok then summary:line(sfmt("%s: STOPPED WITH AN ERROR: %s", name, tostring_(err))) end
	timings[#timings + 1] = sfmt("%s %.1fs", name, clock() - s)
	summary:line(sfmt("  (%s done after %.0f s)", name, clock() - t0))
	summary:flush()
end
summary = Writer("summary.txt")
summary:line(sfmt("Game %d (PlaceId %d)  JobId %s  dumped %s", game.GameId, game.PlaceId, game.JobId, os.date("%Y-%m-%d %H:%M:%S")))
local caps = {}
for _, pair in ipairs({ { "getgc", getgc }, { "getnilinstances", getnilinstances }, { "getloadedmodules", getloadedmodules },
	{ "getrunningscripts", getrunningscripts }, { "getscripts", getscripts }, { "decompile", decompile },
	{ "getconnections", getconnections }, { "getrenv", getrenv }, { "getrawmetatable", getrawmetatable },
	{ "appendfile", appendfile }, { "getscripthash", getscripthash }, { "getscriptbytecode", getscriptbytecode } }) do
	caps[#caps + 1] = pair[1] .. "=" .. (pair[2] ~= nil and "yes" or "no")
end
summary:line("executor: " .. table.concat(caps, ", "))
summary:line(sfmt("options: properties=%s decompile=%s decompiler=%s disassemble=%s memory=%s includeCore=%s frameMs=%s maxPing=%s",
	CONFIG.Properties, tostring_(CONFIG.Decompile), CONFIG.Decompiler, tostring_(CONFIG.Disassemble), CONFIG.Memory,
	tostring_(CONFIG.IncludeCore), CONFIG.FrameMs, CONFIG.MaxPing))
summary:line("")
summary:flush()

------------------------------------------------------------------------------------------------ property lists
-- From Roblox's API dump. Downloaded once, then cached as a small class -> properties file.
local propsOf = {}
if CONFIG.Properties ~= "none" then
	local CACHE_FILE = "GardenOfEden/dumps/_property_cache.json"
	local loaded = false
	if isfile and readfile and isfile(CACHE_FILE) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CACHE_FILE)) end)
		if ok and type(data) == "table" then propsOf = data; loaded = true; status("Using cached property lists…") end
	end
	if not loaded then
		status("Downloading the Roblox API dump for property lists (first run only)…")
		breathe()
		local api
		for _, url in ipairs({ "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/Mini-API-Dump.json",
			"https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json" }) do
			local ok, res = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
			breathe()
			if ok and type(res) == "table" and res.Classes then api = res; break end
		end
		if api then
			local byName = {}
			for _, c in ipairs(api.Classes) do byName[c.Name] = c end
			local function collect(className)
				if propsOf[className] then return propsOf[className] end
				local c, list = byName[className], {}
				if c then
					if c.Superclass and c.Superclass ~= "<<<ROOT>>>" then
						for _, p in ipairs(collect(c.Superclass)) do list[#list + 1] = p end
					end
					for _, m in ipairs(c.Members or {}) do
						if m.MemberType == "Property" and m.Name ~= "Name" and m.Name ~= "Parent" and m.Name ~= "ClassName" then
							local skip = false
							for _, tag in ipairs(m.Tags or {}) do
								if tag == "Deprecated" or tag == "Hidden" or tag == "NotScriptable" then skip = true; break end
							end
							local sec = m.Security
							local read = type(sec) == "table" and sec.Read or sec
							if not skip and (read == nil or read == "None" or read == "PluginSecurity") then list[#list + 1] = m.Name end
						end
					end
				end
				propsOf[className] = list
				return list
			end
			for i, c in ipairs(api.Classes) do
				collect(c.Name)
				if i % 40 == 0 then breathe() end
			end
			pcall(writefile, CACHE_FILE, HttpService:JSONEncode(propsOf))
		else
			summary:line("couldn't download the API dump: properties skipped")
			CONFIG.Properties = "none"
		end
	end
end
-- is this class world geometry? (worked out once per class, not per instance)
local GEOMETRY = { "BasePart", "Attachment", "JointInstance", "Constraint", "WeldConstraint", "Decal", "Texture",
	"SurfaceAppearance", "DataModelMesh", "Bone", "MaterialVariant", "PathfindingModifier", "NoCollisionConstraint" }
local wantPropsFor = {}
local function wantProps(inst, cls)
	local w = wantPropsFor[cls]
	if w ~= nil then return w end
	if CONFIG.Properties == "none" then w = false
	elseif CONFIG.Properties == "all" then w = true
	else
		w = true
		for _, g in ipairs(GEOMETRY) do
			if inst:IsA(g) then w = false; break end
		end
	end
	wantPropsFor[cls] = w
	return w
end

------------------------------------------------------------------------------------------------ tags (once, not per instance)
local tagsOf = {}
section("tags", function()
	status("Collecting CollectionService tags…")
	local ok, all = pcall(CollectionService.GetAllTags, CollectionService)
	if ok then
		for _, tag in ipairs(all) do
			local okT, list = pcall(CollectionService.GetTagged, CollectionService, tag)
			if okT then
				for _, inst in ipairs(list) do
					local t = tagsOf[inst]
					if t then t[#t + 1] = tag else tagsOf[inst] = { tag } end
				end
				tick(#list // 8 + 1)
			end
		end
	end
end)

------------------------------------------------------------------------------------------------ 1. instance tree
local scripts, remotes, seenScript = {}, {}, {}
local isCoreInst = {}                          -- core service roots, to skip their scripts
local function noteScript(s)
	if s and not seenScript[s] then seenScript[s] = true; scripts[#scripts + 1] = s end
end
local REMOTE_CLASS = { RemoteEvent = true, UnreliableRemoteEvent = true, RemoteFunction = true, BindableEvent = true, BindableFunction = true }
local SCRIPT_CLASS = { LocalScript = true, ModuleScript = true, Script = true }
local count = 0
section("tree", function()
	local w = Writer("tree.txt")
	local roots = {}
	for _, svc in ipairs(game:GetChildren()) do
		if CORE[svc.ClassName] or CORE[svc.Name] then
			isCoreInst[svc] = true
			if CONFIG.IncludeCore then roots[#roots + 1] = svc else w:line(svc.Name .. "  [" .. svc.ClassName .. "]  (Roblox internal - skipped)") end
		else
			roots[#roots + 1] = svc
		end
	end
	local stackI, stackD = {}, {}                -- parallel stacks: no table per node
	for ri, rootInst in ipairs(roots) do
		status(sfmt("Instance tree %d/%d: %s (%d instances so far)", ri, #roots, rootInst.Name, count))
		local top = 1
		stackI[1], stackD[1] = rootInst, 0
		while top > 0 do
			local inst, depth = stackI[top], stackD[top]
			stackI[top] = nil
			top -= 1
			count += 1
			local okC, cls = pcall(index, inst, "ClassName")
			cls = okC and cls or "?"
			local okN, name = pcall(index, inst, "Name")
			local line = INDENT[depth] .. (okN and name or "?") .. "  [" .. cls .. "]"
			local okA, attrs = pcall(inst.GetAttributes, inst)
			if okA and next(attrs) then
				local a = {}
				for k, v in pairs(attrs) do a[#a + 1] = k .. "=" .. fmt(v) end
				line ..= "  @{" .. table.concat(a, ", ") .. "}"
			end
			local tags = tagsOf[inst]
			if tags then line ..= "  #" .. table.concat(tags, " #") end
			if okC then
				if SCRIPT_CLASS[cls] then noteScript(inst)
				elseif REMOTE_CLASS[cls] then remotes[#remotes + 1] = inst
				elseif ssub(cls, -5) == "Value" then
					local okV, v = pcall(index, inst, "Value")
					if okV then line ..= "  = " .. fmt(v) end
				end
			end
			w:line(line)
			if okC and wantProps(inst, cls) then
				local list = propsOf[cls]
				if list then
					local ind = INDENT[depth + 2]
					for i = 1, #list do
						local prop = list[i]
						local okP, v = pcall(index, inst, prop)
						if okP then w:line(ind .. "." .. prop .. " = " .. fmt(v)) end
					end
					tick(#list // 6 + 1)
				end
			end
			local okK, kids = pcall(inst.GetChildren, inst)
			if okK then
				for i = #kids, 1, -1 do
					top += 1
					stackI[top], stackD[top] = kids[i], depth + 1
				end
			end
			tick()
		end
	end
	w:close()
	summary:line(sfmt("tree.txt: %d instances, %d lines", count, w.lines))
end)

------------------------------------------------------------------------------------------------ nil instances
if getnilinstances then
	section("nil", function()
		status("Nil-parented instances…")
		local w = Writer("nil.txt")
		local ok, nils = pcall(getnilinstances)
		if ok then
			for _, inst in ipairs(nils) do
				local okK, kids = pcall(inst.GetChildren, inst)
				w:line(tostring_(inst.Name) .. "  [" .. inst.ClassName .. "]  children: " .. (okK and #kids or 0))
				if SCRIPT_CLASS[inst.ClassName] then noteScript(inst) end
				tick()
			end
			summary:line(sfmt("nil.txt: %d instances", #nils))
		end
		w:close()
	end)
end

------------------------------------------------------------------------------------------------ 2. scripts
for _, getter in ipairs({ getloadedmodules, getrunningscripts, getscripts }) do
	if getter then
		local ok, list = pcall(getter)
		if ok and type(list) == "table" then for _, s in ipairs(list) do noteScript(s) end end
	end
end
-- only scripts that hold client code: no server Scripts (no bytecode on the client) and, unless asked,
-- nothing from Roblox's own CoreScripts
local function isGameClientScript(s)
	local okC, cls = pcall(index, s, "ClassName")
	if not okC then return false end
	if cls == "Script" then
		local okR, rc = pcall(index, s, "RunContext")
		if not (okR and rc == Enum.RunContext.Client) then return false end
	end
	if not CONFIG.IncludeCore then
		local cur = s
		while cur and cur ~= game do
			if isCoreInst[cur] or CORE[cur.ClassName] then return false end
			cur = cur.Parent
		end
		local name = fullName(s)
		if ssub(name, 1, 8) == "CoreGui." or ssub(name, 1, 13) == "CorePackages." then return false end
	end
	return true
end
-- the built-in decompiler (tools/decompiler.lua): a fallback when the executor's decompile is missing or
-- fails, and the disassembler behind the .asm listings. Loaded once, only if needed.
local Builtin, builtinTried = nil, false
local function getBuiltin()
	if builtinTried then return Builtin end
	builtinTried = true
	status("Loading the built-in decompiler…")
	breathe()
	local ok, mod = pcall(function() return loadstring(game:HttpGet(CONFIG.DecompilerUrl))("module") end)
	breathe()
	if ok and type(mod) == "table" and mod.decompile then
		Builtin = mod
		Builtin.setYield(function() tick() end)    -- it gives frames back to the game like the rest of the dump
	else
		summary:line("built-in decompiler didn't load: " .. tostring(mod))
	end
	return Builtin
end
local function bytecodeOf(s)
	if not getscriptbytecode then return nil end
	local ok, bc = pcall(getscriptbytecode, s)
	if ok and type(bc) == "string" and #bc > 0 then return bc end
	return nil
end
local function usable(out)
	return type(out) == "string" and #out > 0 and not string.find(out, "^%-%- Decompiler crashed")
		and not string.find(out, "^%-%- Failed to")
end

section("scripts", function()
	local index_ = Writer("scripts/_index.txt")
	local list = {}
	for _, s in ipairs(scripts) do
		if isGameClientScript(s) then list[#list + 1] = s end
		tick()
	end
	local mode = CONFIG.Decompiler
	local scriptBudget = CONFIG.DecompileFrameMs / 1000
	frameBudget = scriptBudget                      -- the built-in decompiler's own pauses use this budget too
	local nExec, nBuiltin, nAsm, nDupes = 0, 0, 0, 0
	local fileOf = {}                               -- bytecode/hash -> first file with that code
	local stringsFrom = {}                          -- every string constant -> first file it appears in
	for i, s in ipairs(list) do
		status(sfmt("Scripts %d/%d: %s", i, #list, s.Name))
		local path = fullName(s)
		local stem = sfmt("%04d_%s", i, (string.gsub(s.Name, "[^%w_%-]", "_")))
		local hash = "?"
		if getscripthash then
			local okH, h = pcall(getscripthash, s)
			if okH and h then hash = tostring_(h) end
		end
		local bc = bytecodeOf(s)
		local key = bc or (hash ~= "?" and hash) or nil
		if key and fileOf[key] then
			-- the same code again (cloned per character / per tool): one decompile is enough
			nDupes += 1
			index_:line(sfmt("%s.lua  %s  [%s]  hash %s  = same code as %s", stem, path, s.ClassName, hash, fileOf[key]))
			pcall(writefile, ROOT .. "/scripts/" .. stem .. ".lua", "-- " .. path .. "\n-- same code as " .. fileOf[key] .. "\n")
			tick(8)
			continue
		end
		if key then fileOf[key] = stem .. ".lua" end

		local src, how = nil, "none"
		if CONFIG.Decompile then
			if mode ~= "builtin" and decompile then
				local ok, out = pcall(decompile, s)
				if ok and usable(out) then src, how = out, "executor"; nExec += 1 end
			end
			if bc and (mode == "builtin" or mode == "both" or (not src and mode == "auto")) then
				local B = getBuiltin()
				if B then
					local out = B.decompile(bc)
					if mode == "both" and src then
						src = src .. "\n\n--[==[ built-in decompiler:\n" .. string.gsub(out, "%]==%]", "] ==]") .. "\n]==]"
					else
						src, how = out, "built-in"
					end
					nBuiltin += 1
				end
			end
		end
		if not src then
			src = CONFIG.Decompile and "-- couldn't decompile (no decompile function and no bytecode access)" or "-- not decompiled (Decompile = false)"
		end
		pcall(writefile, ROOT .. "/scripts/" .. stem .. ".lua", "-- " .. path .. "\n-- " .. s.ClassName .. "  (decompiled by: " .. how .. ")\n\n" .. src)

		-- .asm: exact instruction listing with line numbers, constants, upvalue and local names
		local asm = ""
		if CONFIG.Disassemble and bc then
			local B = getBuiltin()
			if B then
				local okD, decoded, err = pcall(B.disassemble, bc)
				if okD and decoded then
					local okL, text = pcall(B.listing, decoded)
					if okL and type(text) == "string" then
						pcall(writefile, ROOT .. "/scripts/" .. stem .. ".asm", "-- " .. path .. "\n" .. text)
						asm, nAsm = " +asm", nAsm + 1
					end
					for _, str in ipairs(decoded.strings or {}) do
						if not stringsFrom[str] and #str <= 200 then stringsFrom[str] = stem end
					end
				else
					pcall(writefile, ROOT .. "/scripts/" .. stem .. ".asm", "-- couldn't disassemble: " .. tostring(okD and err or decoded))
				end
			end
		end
		index_:line(sfmt("%s.lua%s  %s  [%s]  hash %s  (%s)", stem, asm, path, s.ClassName, hash, how))
		if CONFIG.DecompileGap > 0 and how ~= "none" then task.wait(CONFIG.DecompileGap) end
		if clock() - frameStart >= scriptBudget then breathe() end
	end
	frameBudget = CONFIG.FrameMs / 1000
	index_:close()

	-- every string any game script uses (remote names, attribute keys, UI text...) and where it first appears
	if next(stringsFrom) then
		local w = Writer("strings.txt")
		local all = {}
		for str in pairs(stringsFrom) do all[#all + 1] = str end
		table.sort(all)
		for n, str in ipairs(all) do
			w:line(sfmt("%-60s %s", sfmt("%q", str), stringsFrom[str]))
			if n % 200 == 0 then tick(32) end
		end
		w:close()
		summary:line(sfmt("strings.txt: %d unique strings from game scripts", #all))
	end
	summary:line(sfmt("scripts/: %d game client scripts (of %d found): %d decompiled by the executor, %d by the built-in decompiler, %d disassembled, %d duplicates skipped",
		#list, #scripts, nExec, nBuiltin, nAsm, nDupes))
end)

------------------------------------------------------------------------------------------------ 3. loaded modules
section("modules", function()
	status("What each loaded module returned…")
	local w = Writer("modules.txt")
	local mods, timedOut = 0, 0
	-- require on a module that's still loading (or waiting on something that never comes) never returns,
	-- which used to stop the whole dump here: each require gets ModuleTimeout seconds
	local function requireWithTimeout(m)
		local done, ok, ret = false, nil, nil
		task.spawn(function()
			ok, ret = pcall(require, m)
			done = true
		end)
		if done then return ok, ret end
		local started = clock()
		while not done do
			if clock() - started > CONFIG.ModuleTimeout then
				return nil, sfmt("require didn't finish within %s s", CONFIG.ModuleTimeout)
			end
			task.wait()
		end
		frameStart = clock()
		return ok, ret
	end
	if getloadedmodules then
		local ok, list = pcall(getloadedmodules)
		if ok then
			for _, m in ipairs(list) do
				if isGameClientScript(m) then
					w:line("==== " .. fullName(m))
					local okR, ret = requireWithTimeout(m)
					if okR == nil then
						timedOut += 1
						w:line("  skipped: " .. ret)
					elseif okR then
						if type(ret) == "table" then
							dumpTable(w, ret, 2, 1, {}, { left = CONFIG.MaxModuleLines })
						else
							w:line("  returns " .. fmt(ret))
						end
					else
						w:line("  require failed: " .. tostring_(ret))
					end
					w:line("")
					mods += 1
					tick(16)
				end
			end
		end
	end
	w:close()
	summary:line(sfmt("modules.txt: %d game modules (%d skipped: require didn't finish)", mods, timedOut))
end)

------------------------------------------------------------------------------------------------ 4. remotes
section("remotes", function()
	status("Remotes and their handlers…")
	local w = Writer("remotes.txt")
	for _, r in ipairs(remotes) do
		w:line(fullName(r) .. "  [" .. r.ClassName .. "]")
		if getconnections then
			local cls, signal = r.ClassName, nil
			if cls == "RemoteEvent" or cls == "UnreliableRemoteEvent" then signal = r.OnClientEvent
			elseif cls == "BindableEvent" then signal = r.Event end
			if signal then
				local ok, list = pcall(getconnections, signal)
				if ok then
					for _, c in ipairs(list) do
						local f = c.Function
						w:line("    handler: " .. (f and fnInfo(f) or "<not readable>"))
					end
				end
			end
		end
		tick(4)
	end
	w:close()
	summary:line(sfmt("remotes.txt: %d remotes / bindables", #remotes))
end)

------------------------------------------------------------------------------------------------ 5. environment
if getrenv then
	section("env", function()
		status("_G and shared…")
		local w = Writer("env.txt")
		local ok, renv = pcall(getrenv)
		if ok and type(renv) == "table" then
			w:line("==== _G")
			if type(renv._G) == "table" then dumpTable(w, renv._G, 2, 1, {}, { left = 20000 }) end
			w:line("==== shared")
			if type(renv.shared) == "table" then dumpTable(w, renv.shared, 2, 1, {}, { left = 20000 }) end
		end
		w:close()
	end)
end

------------------------------------------------------------------------------------------------ 6. script memory
if CONFIG.Memory ~= "none" and getgc then
	section("memory", function()
		local full = CONFIG.Memory == "full"
		status(full and "Script memory (functions + tables)…" or "Script memory (functions)…")
		breathe()
		local ok, objs = pcall(getgc, full)              -- functions only by default: a much smaller snapshot
		breathe()
		if not ok then return end
		local w = Writer("gc.txt")
		local bySource, nTables, nFns = {}, 0, 0
		if full then w:line("==== TABLES (address, keys counted up to 200, first keys)") end
		local total = #objs
		for i = 1, total do
			local o = objs[i]
			local t = type(o)
			if t == "function" then
				nFns += 1
				local okI, src, line, name = pcall(debug.info, o, "sln")
				if okI then
					src = src or "?"
					local list = bySource[src]
					if not list then list = {}; bySource[src] = list end
					list[#list + 1] = ((name and name ~= "") and name or "<anonymous>") .. ":" .. tostring_(line)
				end
			elseif full and t == "table" then
				nTables += 1
				local keys, c = {}, 0
				pcall(function()
					for k, v in next, o do
						c += 1
						if c <= 8 then keys[c] = tostring_(k) .. "=" .. cut(fmt(v), 60) end
						if c >= 200 then break end
					end
				end)
				w:line(tostring_(o) .. "  n=" .. (c >= 200 and "200+" or tostring_(c)) .. "  " .. table.concat(keys, ", "))
				tick(2)
			end
			if i % 8000 == 0 then status(sfmt("Script memory %d/%d…", i, total), true) end
			tick()
		end
		objs = nil
		w:line("")
		w:line("==== FUNCTIONS by script")
		local sources = {}
		for src in pairs(bySource) do sources[#sources + 1] = src end
		table.sort(sources)
		for _, src in ipairs(sources) do
			local list = bySource[src]
			table.sort(list)
			w:line(sfmt("%s  (%d functions)", src, #list))
			for n = 1, #list, 12 do w:line("    " .. table.concat(list, ", ", n, math.min(n + 11, #list))) end
			tick(#list // 8 + 1)
		end
		w:close()
		summary:line(sfmt("gc.txt: %d functions in %d scripts%s", nFns, #sources, full and sfmt(", %d tables", nTables) or ""))
	end)
end

------------------------------------------------------------------------------------------------ done
summary:line("")
summary:line("timings: " .. table.concat(timings, ", "))
summary:line(sfmt("finished in %.1f s", clock() - t0))
summary:close()
status(sfmt("Done in %.0f s - saved to workspace/%s", clock() - t0, ROOT))
task.delay(8, function() gui:Destroy() end)
