-- Garden of Eden loader
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
local url = "https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/src/main.lua"
local ok, err = pcall(function()
	return loadstring(game:HttpGet(url), "GardenOfEden")()
end)
if not ok then warn("[Garden of Eden] failed to load: " .. tostring(err)) end
