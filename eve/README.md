# Eve

ESP and utility hub for **Deadline**, part of [Garden of Eden](../). The loader picks it automatically in that game.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

**Right Shift** shows / hides the window, **X** toggles Vision (both rebindable in Misc).

A port of the original ESP Suite script onto the Garden of Eden UI. World, Misc and keybinds are the original code; the ESP is the original with these changes:

- Teams come from the game itself: its client keeps a controller per rig with `is_player_friendly`, found with `getgc` (needs an executor with getgc). Tags show each rig's real player name. Ragdolls and dead players are never shown.
- Team lookups are cached for 0.5 s instead of re-run (with a full descendant walk) several times per player every 0.4 s.
- When all 30 highlights are taken, a nearer living player takes the farthest one's highlight.
- Name tags show a health bar; character parts nested inside the rig are found.
- An ESP error is shown once in a toast instead of failing silently.

Tabs match the original: **Visuals** (Vision Controls, Target Filters: enemies, teammates, through walls; Distance & Style), **World** (Time of Day, Fog, Audio Diagnostics), **Misc** (Keybinds, Quick Actions, Custom Misc Modules: Fullbright, No Spread, No Recoil, Client Hitmarker).

Uses `shared/assets/glow.png` and icons from `shared/assets/icons/`.
