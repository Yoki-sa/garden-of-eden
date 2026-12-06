# Garden of Eden

Roblox hub UI (Adam.) for Legends of Speed: auto orbs / gems / rebirth, races, hoops, chests, crystals, pets & trails, teleports, ESP and movement settings.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

Needs an executor with `getcustomasset`, `writefile`, `isfile`, `makefolder` (sUNC). Toggle the window with **Right Shift**.

## Layout

- `loader.lua` – the one-liner target; fetches and runs `src/main.lua`
- `src/main.lua` – the whole hub
- `assets/` – the hand artwork, glow and icons. Downloaded on first run and cached in `AdamUI/v1/` in your executor's workspace.

Icons are [Lucide](https://lucide.dev) (ISC license); the hand is from Michelangelo's *Creation of Adam* (public domain).
