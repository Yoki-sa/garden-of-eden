-- Garden of Eden / Dumper
-- Dumps everything the client can see about the current game into files, to understand how it's built.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/dumper.lua"))()
--
-- Options (all optional):  loadstring(...)({ Properties = "all", Decompile = false, MaxDepth = 4 })
--
-- Writes to  <executor workspace>/GardenOfEden/dumps/<PlaceId>_<time>/
--   summary.txt    what was dumped, counts, timings, which executor functions were available
--   tree.txt       every instance in every service: name, class, attributes, tags, values, properties
--   scripts/       every LocalScript / ModuleScript / Script the client can reach, decompiled
--   modules.txt    what each loaded ModuleScript returned (its tables, functions, values)
--   remotes.txt    every Remote / Bindable, and the functions the client has connected to them
--   gc.txt         script memory (getgc): every function grouped by script, every table with its keys
--   env.txt        the game's _G and shared
--   nil.txt        instances parented to nil
-- Progress shows in a small bar at the top of the screen (in CoreGui) and in the console.

local OPT = ... or {}
local CONFIG = {
	-- "important": properties for everything except world geometry (parts, meshes, decals, welds...)
	-- "all": properties for every instance (can be hundreds of MB on big maps)
	-- "none": names, classes, attributes and values only
	Properties = OPT.Properties or "important",
	Decompile  = OPT.Decompile ~= false,   -- decompile scripts (slow on big games)
	Memory     = OPT.Memory ~= false,      -- getgc dump
	MaxDepth   = OPT.MaxDepth or 4,        -- how deep to follow nested tables in modules.txt / env.txt
	MaxKeys    = OPT.MaxKeys or 300,       -- keys listed per table before "... more"
	FrameMs    = OPT.FrameMs or 3,         -- milliseconds of dumping per frame (lower = smoother, slower)
	MaxPing    = OPT.MaxPing or 0.2,       -- seconds; the dump pauses while your ping is above this
	DecompileGap = OPT.DecompileGap or 0.1, -- seconds between decompiles
}

local ref = cloneref or function(x) return x end
local Players           = ref(game:GetService("Players"))
local LocalPlayer       = Players.LocalPlayer
local HttpService       = ref(game:GetService("HttpService"))
local CollectionService = ref(game:GetService("CollectionService"))
local CoreGui           = ref(game:GetService("CoreGui"))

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

------------------------------------------------------------------------------------------------ helpers
-- Pacing. The game's network traffic runs on the same thread as this dump, so a long frame here is
-- a ping spike (and enough of them gets you kicked). So: at most CONFIG.FrameMs of work per frame,
-- measured by the clock, and a full pause whenever ping climbs above CONFIG.MaxPing.
local ops, frameStart = 0, os.clock()
local statusText = ""
local setStatus                                     -- set once the progress bar exists
local function pingNow()
	local ok, p = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
	return ok and p or 0
end
local function breathe()
	task.wait()
	local ping = pingNow()
	if ping > CONFIG.MaxPing then
		local shown = false
		repeat
			if setStatus and not shown then setStatus("(paused - ping " .. math.floor(ping * 1000) .. " ms) " .. statusText, true); shown = true end
			task.wait(0.5)
			ping = pingNow()
		until ping <= CONFIG.MaxPing * 0.8
		if setStatus then setStatus(statusText, true) end
	end
	frameStart = os.clock()
end
local function tick(n)
	ops += (n or 1)
	if ops < 25 then return end                 -- check the clock every 25 units of work
	ops = 0
	if os.clock() - frameStart >= CONFIG.FrameMs / 1000 then breathe() end
end

-- buffered file writer (appendfile when the executor has it, otherwise one write at the end)
local function Writer(name)
	local w = { path = ROOT .. "/" .. name, buf = {}, n = 0, size = 0, chunks = {}, lines = 0 }
	writefile(w.path, "")
	function w:line(s)
		self.n += 1; self.lines += 1
		self.buf[self.n] = s
		self.size += #s + 1
		if self.size > 65536 then self:flush() end      -- small writes: no long disk stalls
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

local function cut(str, n)
	if #str > n then return string.sub(str, 1, n) .. "…(" .. #str .. " chars)" end
	return str
end
local function fullName(inst)
	local ok, n = pcall(inst.GetFullName, inst)
	return ok and n or ("<" .. tostring(inst) .. ">")
end
local function fnInfo(f)
	local ok, src, line, name = pcall(debug.info, f, "sln")
	if not ok then return "function" end
	return ("function %s @ %s:%s"):format((name and name ~= "") and name or "<anonymous>", tostring(src), tostring(line))
end
-- one value as text
local function fmt(v)
	local t = typeof(v)
	if t == "string" then return string.format("%q", cut(v, 300)) end
	if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
	if t == "Instance" then return "<" .. fullName(v) .. " : " .. v.ClassName .. ">" end
	if t == "function" then return fnInfo(v) end
	if t == "table" then return tostring(v) end
	if t == "EnumItem" then return tostring(v) end
	return t .. "(" .. cut(tostring(v), 200) .. ")"
end

-- nested table, indented
local function dumpTable(w, t, indent, depth, seen)
	if seen[t] then w:line(indent .. "<already listed above>"); return end
	seen[t] = true
	local mt = getrawmetatable and getrawmetatable(t)
	if mt then w:line(indent .. "<metatable " .. tostring(mt) .. ">") end
	local c = 0
	local ok = pcall(function()
		for k, v in next, t do
			c += 1
			if c > CONFIG.MaxKeys then w:line(indent .. "... more keys"); break end
			w:line(indent .. "[" .. fmt(k) .. "] = " .. fmt(v))
			tick()
			if type(v) == "table" and depth < CONFIG.MaxDepth then dumpTable(w, v, indent .. "    ", depth + 1, seen) end
		end
	end)
	if not ok then w:line(indent .. "<couldn't read this table>") end
end

-- progress bar (CoreGui)
local gui = Instance.new("ScreenGui")
gui.Name = "Eden.Dumper"; gui.IgnoreGuiInset = true; gui.DisplayOrder = 1000; gui.ResetOnSpawn = false
local bar = Instance.new("TextLabel")
bar.AnchorPoint = Vector2.new(0.5, 0); bar.Position = UDim2.new(0.5, 0, 0, 12); bar.Size = UDim2.fromOffset(520, 30)
bar.BackgroundColor3 = Color3.fromRGB(12, 12, 12); bar.BackgroundTransparency = 0.1; bar.BorderSizePixel = 0
bar.TextColor3 = Color3.new(1, 1, 1); bar.Font = Enum.Font.GothamMedium; bar.TextSize = 13; bar.Text = "Dumper starting…"
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 8)
bar.Parent = gui
gui.Parent = CoreGui
local function status(text, quiet)
	if not quiet then statusText = text; print("[Dumper] " .. text) end
	bar.Text = text
end
setStatus = status

local t0 = os.clock()
local summary = Writer("summary.txt")
summary:line(("Game %d (PlaceId %d)  JobId %s  dumped %s"):format(game.GameId, game.PlaceId, game.JobId, os.date("%Y-%m-%d %H:%M:%S")))
local caps = {}
for _, pair in ipairs({ { "getgc", getgc }, { "getnilinstances", getnilinstances }, { "getloadedmodules", getloadedmodules },
	{ "getrunningscripts", getrunningscripts }, { "getscripts", getscripts }, { "decompile", decompile },
	{ "getconnections", getconnections }, { "getrenv", getrenv }, { "getrawmetatable", getrawmetatable },
	{ "appendfile", appendfile }, { "getscripthash", getscripthash } }) do
	caps[#caps + 1] = pair[1] .. "=" .. (pair[2] ~= nil and "yes" or "no")
end
summary:line("executor: " .. table.concat(caps, ", "))
summary:line("options: properties=" .. CONFIG.Properties .. " decompile=" .. tostring(CONFIG.Decompile) .. " memory=" .. tostring(CONFIG.Memory))
summary:line("")

------------------------------------------------------------------------------------------------ properties (from Roblox's API dump)
local propsOf = {}               -- ClassName -> { property names }
if CONFIG.Properties ~= "none" then
	-- The full API dump is ~3 MB and decoding it freezes the game for a moment, so it's only downloaded
	-- the first time; the property lists are cached in GardenOfEden/dumps/_property_cache.json after that.
	local CACHE_FILE = "GardenOfEden/dumps/_property_cache.json"
	local cached
	if isfile and readfile and isfile(CACHE_FILE) then
		local okC, data = pcall(function() return HttpService:JSONDecode(readfile(CACHE_FILE)) end)
		if okC and type(data) == "table" then cached = data end
	end
	if cached then
		status("Using cached property lists…")
		for cls, list in pairs(cached) do propsOf[cls] = list end
		propsOf.__collect = function(className) return propsOf[className] or {} end
	end
	local ok, api = false, nil
	if not cached then
		status("Downloading the Roblox API dump for property lists (first run only)…")
		breathe()
		ok, api = pcall(function()
			return HttpService:JSONDecode(game:HttpGet(
				"https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json"))
		end)
		breathe()
	end
	if cached then
		-- already loaded above
	elseif ok and type(api) == "table" and api.Classes then
		local byName = {}
		for _, c in ipairs(api.Classes) do byName[c.Name] = c end
		local function collect(className)
			if propsOf[className] then return propsOf[className] end
			local c = byName[className]
			local list = {}
			if c then
				if c.Superclass and c.Superclass ~= "<<<ROOT>>>" then
					for _, p in ipairs(collect(c.Superclass)) do list[#list + 1] = p end
				end
				for _, m in ipairs(c.Members or {}) do
					if m.MemberType == "Property" then
						local skip = false
						for _, tag in ipairs(m.Tags or {}) do
							if tag == "Deprecated" or tag == "Hidden" or tag == "NotScriptable" then skip = true end
						end
						local sec = m.Security
						local read = type(sec) == "table" and sec.Read or sec
						if read ~= "None" and read ~= "PluginSecurity" then skip = true end
						if not skip and m.Name ~= "Name" and m.Name ~= "Parent" and m.Name ~= "ClassName" then
							list[#list + 1] = m.Name
						end
					end
				end
			end
			propsOf[className] = list
			return list
		end
		propsOf.__collect = collect
		-- build and cache every class's list now (paced), so later runs skip the big download
		local all = {}
		for i, c in ipairs(api.Classes) do
			all[c.Name] = collect(c.Name)
			if i % 40 == 0 then breathe() end
		end
		pcall(writefile, CACHE_FILE, HttpService:JSONEncode(all))
	else
		summary:line("couldn't download the API dump: properties skipped")
		CONFIG.Properties = "none"
	end
end
local GEOMETRY = { "BasePart", "Attachment", "JointInstance", "Constraint", "WeldConstraint", "Decal", "Texture",
	"SurfaceAppearance", "DataModelMesh", "Bone", "MaterialVariant", "PathfindingModifier" }
local function wantProps(inst)
	if CONFIG.Properties == "none" then return false end
	if CONFIG.Properties == "all" then return true end
	for _, c in ipairs(GEOMETRY) do
		if inst:IsA(c) then return false end
	end
	return true
end

------------------------------------------------------------------------------------------------ 1. instance tree
local scripts, remotes, seenScript = {}, {}, {}
local function noteScript(s)
	if s and not seenScript[s] then seenScript[s] = true; scripts[#scripts + 1] = s end
end
local count = 0
do
	local w = Writer("tree.txt")
	local roots = {}
	for _, svc in ipairs(game:GetChildren()) do roots[#roots + 1] = svc end
	for ri, rootInst in ipairs(roots) do
		status(("Instance tree %d/%d: %s (%d instances so far)"):format(ri, #roots, rootInst.Name, count))
		local stack = { { rootInst, 0 } }
		while #stack > 0 do
			local item = table.remove(stack)
			local inst, depth = item[1], item[2]
			count += 1
			local indent = string.rep("  ", depth)
			local okC, cls = pcall(function() return inst.ClassName end)
			cls = okC and cls or "?"
			local line = indent .. tostring(inst.Name) .. "  [" .. cls .. "]"
			local okA, attrs = pcall(inst.GetAttributes, inst)
			if okA and next(attrs) then
				local a = {}
				for k, v in pairs(attrs) do a[#a + 1] = k .. "=" .. fmt(v) end
				line ..= "  @{" .. table.concat(a, ", ") .. "}"
			end
			local okT, tags = pcall(CollectionService.GetTags, CollectionService, inst)
			if okT and #tags > 0 then line ..= "  #" .. table.concat(tags, " #") end
			if okC then
				if inst:IsA("ValueBase") then
					local okV, v = pcall(function() return inst.Value end)
					if okV then line ..= "  = " .. fmt(v) end
				end
				if inst:IsA("LuaSourceContainer") then noteScript(inst) end
				if inst:IsA("RemoteEvent") or inst:IsA("UnreliableRemoteEvent") or inst:IsA("RemoteFunction")
					or inst:IsA("BindableEvent") or inst:IsA("BindableFunction") then
					remotes[#remotes + 1] = inst
				end
			end
			w:line(line)
			if okC and wantProps(inst) and propsOf.__collect then
				for _, prop in ipairs(propsOf.__collect(cls)) do
					local okP, v = pcall(function() return inst[prop] end)
					if okP then w:line(indent .. "    ." .. prop .. " = " .. fmt(v)) end
				end
				tick(4)
			end
			local okK, kids = pcall(inst.GetChildren, inst)
			if okK then
				for i = #kids, 1, -1 do stack[#stack + 1] = { kids[i], depth + 1 } end
			end
			tick()
		end
	end
	w:close()
	summary:line(("tree.txt: %d instances, %d lines"):format(count, w.lines))
end

------------------------------------------------------------------------------------------------ nil instances
if getnilinstances then
	status("Nil-parented instances…")
	local w = Writer("nil.txt")
	local ok, nils = pcall(getnilinstances)
	if ok then
		for _, inst in ipairs(nils) do
			w:line(tostring(inst.Name) .. "  [" .. inst.ClassName .. "]  children: " .. #inst:GetChildren())
			if inst:IsA("LuaSourceContainer") then noteScript(inst) end
			for _, d in ipairs(inst:GetDescendants()) do
				if d:IsA("LuaSourceContainer") then noteScript(d) end
			end
			tick()
		end
		summary:line(("nil.txt: %d instances"):format(#nils))
	end
	w:close()
end

------------------------------------------------------------------------------------------------ 2. scripts
for _, getter in ipairs({ getloadedmodules, getrunningscripts, getscripts }) do
	if getter then
		local ok, list = pcall(getter)
		if ok and type(list) == "table" then for _, s in ipairs(list) do noteScript(s) end end
	end
end
do
	local index = Writer("scripts/_index.txt")
	local decompiled = 0
	for i, s in ipairs(scripts) do
		if i % 10 == 1 then status(("Scripts %d/%d…"):format(i, #scripts)) end
		local path = fullName(s)
		local file = ("%04d_%s.lua"):format(i, (string.gsub(s.Name, "[^%w_%-]", "_")))
		local hash = getscripthash and select(2, pcall(getscripthash, s)) or "?"
		index:line(("%s  %s  [%s]  hash %s"):format(file, path, s.ClassName, tostring(hash)))
		local src = "-- not decompiled"
		if CONFIG.Decompile and decompile then
			local ok, out = pcall(decompile, s)
			if ok and type(out) == "string" then src = out; decompiled += 1 else src = "-- decompile failed: " .. tostring(out) end
		end
		pcall(writefile, ROOT .. "/scripts/" .. file, ("-- %s\n-- %s\n\n%s"):format(path, s.ClassName, src))
		breathe()
		task.wait(CONFIG.DecompileGap)
	end
	index:close()
	summary:line(("scripts/: %d scripts, %d decompiled"):format(#scripts, decompiled))
end

------------------------------------------------------------------------------------------------ 3. loaded modules
do
	status("What each loaded module returned…")
	local w = Writer("modules.txt")
	local mods = 0
	if getloadedmodules then
		local ok, list = pcall(getloadedmodules)
		if ok then
			for _, m in ipairs(list) do
				local okR, ret = pcall(require, m)
				w:line("==== " .. fullName(m))
				if okR then
					if type(ret) == "table" then dumpTable(w, ret, "  ", 1, {}) else w:line("  returns " .. fmt(ret)) end
				else
					w:line("  require failed: " .. tostring(ret))
				end
				w:line("")
				mods += 1
				tick(20)
			end
		end
	end
	w:close()
	summary:line(("modules.txt: %d modules"):format(mods))
end

------------------------------------------------------------------------------------------------ 4. remotes
do
	status("Remotes and their handlers…")
	local w = Writer("remotes.txt")
	for _, r in ipairs(remotes) do
		w:line(fullName(r) .. "  [" .. r.ClassName .. "]")
		if getconnections then
			local signal
			if r:IsA("RemoteEvent") or r:IsA("UnreliableRemoteEvent") then signal = r.OnClientEvent
			elseif r:IsA("BindableEvent") then signal = r.Event end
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
		tick(5)
	end
	w:close()
	summary:line(("remotes.txt: %d remotes / bindables"):format(#remotes))
end

------------------------------------------------------------------------------------------------ 5. environment
if getrenv then
	status("_G and shared…")
	local w = Writer("env.txt")
	local ok, renv = pcall(getrenv)
	if ok and type(renv) == "table" then
		w:line("==== _G")
		if type(renv._G) == "table" then dumpTable(w, renv._G, "  ", 1, {}) end
		w:line("==== shared")
		if type(renv.shared) == "table" then dumpTable(w, renv.shared, "  ", 1, {}) end
	end
	w:close()
end

------------------------------------------------------------------------------------------------ 6. script memory
if CONFIG.Memory and getgc then
	status("Script memory (getgc)…")
	breathe()
	local w = Writer("gc.txt")
	local ok, objs = pcall(getgc, true)
	breathe()
	if ok then
		local bySource, nTables, nFns = {}, 0, 0
		w:line("==== TABLES (address, number of keys, first keys)")
		for i, o in ipairs(objs) do
			local t = type(o)
			if t == "function" then
				nFns += 1
				local okI, src, line, name = pcall(debug.info, o, "sln")
				if okI then
					local list = bySource[src or "?"]
					if not list then list = {}; bySource[src or "?"] = list end
					list[#list + 1] = ((name and name ~= "") and name or "<anonymous>") .. ":" .. tostring(line)
				end
			elseif t == "table" then
				nTables += 1
				local keys, c = {}, 0
				pcall(function()
					for k, v in next, o do
						c += 1
						if c <= 10 then keys[#keys + 1] = tostring(k) .. "=" .. cut(fmt(v), 60) end
						if c >= 1000 then break end
					end
				end)
				local mt = getrawmetatable and getrawmetatable(o)
				w:line(("%s  n=%s%s  %s"):format(tostring(o), c >= 1000 and "1000+" or tostring(c), mt and "  mt" or "", table.concat(keys, ", ")))
			end
			if i % 5000 == 0 then status(("Script memory %d/%d…"):format(i, #objs)) end
			tick(3)
		end
		w:line("")
		w:line("==== FUNCTIONS by script")
		local sources = {}
		for src in pairs(bySource) do sources[#sources + 1] = src end
		table.sort(sources)
		for _, src in ipairs(sources) do
			local list = bySource[src]
			table.sort(list)
			w:line(("%s  (%d functions)"):format(src, #list))
			for n = 1, #list, 12 do
				w:line("    " .. table.concat(list, ", ", n, math.min(n + 11, #list)))
			end
			tick(#list)
		end
		summary:line(("gc.txt: %d tables, %d functions in %d scripts"):format(nTables, nFns, #sources))
	end
	w:close()
end

------------------------------------------------------------------------------------------------ done
summary:line(("finished in %.1f s"):format(os.clock() - t0))
summary:close()
status(("Done in %.0f s - saved to workspace/%s"):format(os.clock() - t0, ROOT))
task.delay(8, function() gui:Destroy() end)
