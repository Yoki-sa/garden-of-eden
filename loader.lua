-- Garden of Eden: a library of Roblox projects.
--
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
--
-- Detects which game you're in and loads that game's project. To load one by name instead
-- (e.g. for testing), pass it: loadstring(...)("adam")

local REPO = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/"

-- Each project lists the game it's for. gameIds are universe ids (game.GameId, shared by every
-- place in a game); placeIds (game.PlaceId) are a fallback for places whose GameId isn't listed.
local PROJECTS = {
	adam = {
		path = "adam/main.lua",
		game = "Legends Of Speed",
		gameIds = { 1119466531 },
		placeIds = { 3101667897, 3276265788, 3232996272 },   -- main city, desert, space
	},
	eve = {
		path = "eve/main.lua",
		game = "Deadline",
		gameIds = { 4283416256 },
		placeIds = { 12144402492, 80025211518856, 119426593006199, 109603888803276 },   -- lobby, match, half-capacity match, mobile
	},
	abel = {
		path = "abel/main.lua",
		game = "driving game (Racer)",
		gameIds = { 10768476566 },
		placeIds = { 120511086614436 },
	},
	cain = {
		path = "cain/main.lua",
		game = "NATO vs PACT shooter",
		gameIds = { 4750561026 },
		placeIds = { 13687899540, 92518636938049 },
	},
	seth = {
		path = "seth/main.lua",
		game = "Ghost Driver",
		gameIds = { 10173311467 },
		placeIds = { 137228775845999 },
	},
	enos = {
		path = "enos/main.lua",
		game = "ore tycoon",
		gameIds = { 7959906233 },
		placeIds = { 126642046443487 },
	},
	kenan = {
		path = "kenan/main.lua",
		game = "Dungeon Quest",
		gameIds = { 9931749389 },
		placeIds = { 77649408247578, 85776757589518, 115445507767090 },   -- lobby, dungeon, dungeon (level 100+)
	},
}

local function forThisGame()
	for name, p in pairs(PROJECTS) do
		if table.find(p.gameIds or {}, game.GameId) or table.find(p.placeIds or {}, game.PlaceId) then return name end
	end
end

local requested = ...
local name = requested and string.lower(tostring(requested)) or forThisGame()
local project = name and PROJECTS[name]
if not project then
	local list = {}
	for n, p in pairs(PROJECTS) do list[#list + 1] = ("%s (%s)"):format(n, p.game) end
	table.sort(list)
	if requested then
		warn(("[Garden of Eden] no project called %q. Projects: %s"):format(name, table.concat(list, ", ")))
	else
		warn(("[Garden of Eden] nothing for this game yet (PlaceId %d, GameId %d). Supported: %s")
			:format(game.PlaceId, game.GameId, table.concat(list, ", ")))
	end
	return
end

local ok, err = pcall(function()
	local fn, compileErr = loadstring(game:HttpGet(REPO .. project.path), "@GardenOfEden/" .. project.path)
	if not fn then error(compileErr, 0) end
	return fn()
end)
if not ok then warn("[Garden of Eden] " .. name .. " failed to load: " .. tostring(err)) end
