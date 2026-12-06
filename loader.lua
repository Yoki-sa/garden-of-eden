-- Garden of Eden: a library of Roblox projects.
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))("adam")
-- With no project name it loads Adam.

local REPO = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"

-- project name -> its entry script in the repo
local PROJECTS = {
	adam = "adam/main.lua",
}

local name = string.lower(tostring((...) or "adam"))
local path = PROJECTS[name]
if not path then
	local list = {}
	for k in pairs(PROJECTS) do list[#list + 1] = k end
	table.sort(list)
	warn(("[Garden of Eden] no project called %q. Projects: %s"):format(name, table.concat(list, ", ")))
	return
end

local ok, err = pcall(function()
	local fn, compileErr = loadstring(game:HttpGet(REPO .. path), "@GardenOfEden/" .. path)
	if not fn then error(compileErr, 0) end
	return fn()
end)
if not ok then warn("[Garden of Eden] " .. name .. " failed to load: " .. tostring(err)) end
