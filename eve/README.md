# Eve

ESP and utility hub for **Deadline**, part of [Garden of Eden](../). The loader picks it automatically in that game.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

**Right Shift** shows / hides the window, **X** toggles the ESP (both rebindable in Settings).

- **Visuals:** ESP with highlights, name / team / distance tags and health bars; enemies, teammates and ragdolls; through-walls; max distance with fade; colour presets; fill / outline transparency; 3-second pulse scan.
- **World:** fullbright, time of day, fog removal (also clears Atmosphere haze), sound rings.
- **Combat:** no spread, no recoil (edits `ReplicatedStorage.module.shared_state`; needs `require`), hitmarker.
- **Settings:** keybinds, highlight limit, rescan.

Roblox draws at most 31 highlights; Eve gives them to the nearest living players and shows name tags for everyone else.

Uses `shared/assets/glow.png` and icons from `shared/assets/icons/`.
