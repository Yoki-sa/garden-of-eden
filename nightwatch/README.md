# Nightwatch

Named after Rembrandt's *The Night Watch*; called Eve before. Settings and notes stay in the folder they always had, `GardenOfEden/eve/` in the executor workspace.

ESP and utility hub for **Deadline**, part of [Garden of Eden](../). The loader picks it automatically in that game.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

**Right Shift** shows / hides the window, **X** toggles Vision (both rebindable in Misc).

A port of the original ESP Suite script onto the Garden of Eden UI. World, Misc and keybinds are the original code; the ESP is the original with these changes:

- Teams come from the game's own replicator, read live: its list of loaded players (replaced by a new table on every death), the list of players still loading, and your own team. They're the captured variables of its team-change handler. Friend or foe is the same comparison the game makes for its friendly tags (`replicated_team` against your team), so team and mode changes show within a fraction of a second. Misc > Team Data says `game registry` when it's connected.
- A player the game has removed from its list is dead and is never drawn; a rig is never matched by its (reused) number.
- Players are drawn with boxes and skeletons made of screen frames, not Roblox Highlights, so there's no 31-player limit.
- Name tags show a health bar and the weapon each player is holding; character parts nested inside the rig are found.
- An ESP error is shown once in a toast instead of failing silently.
- Low footprint: everything Nightwatch draws (window, boxes, skeletons, tags, sound rings, markers) lives in CoreGui under random names, so Deadline's scripts can't find or read it. Sound rings are adornments, not Parts in Workspace; fullbright keeps the original lighting in Nightwatch, not as an attribute on Lighting; the hitmarker listens for the game's own hit sound instead of hooking anything (IR vision is the only feature that hooks a game function). Nothing is printed to the console, which game scripts can read: Nightwatch writes to `GardenOfEden/eve/session.log` in the executor workspace instead, including every toggle and what was on when Roblox showed a kick or disconnect. Running Nightwatch again shuts the previous copy down completely.

Tabs:

- **Visuals** – Player ESP (on/off, boxes, skeletons, teammates, through walls, visible-colour check with a choice of colour, tactical pulse, players drawn), Overhead Tag (name, team, distance, health, weapon), Range & Style, Throwables (grenades, grenade paths, molotov fire), Screen (snaplines, off-screen arrows), Scope Reticle (swap your sight's reticle for any of the game's 30 reticles or any image id, and recolour it; only you see it).
- **Combat** – Aim Assist, Triggerbot, Zoom (hold a key, 1.5–8x), Weapon (recoil and spread sliders, no suppression, bullet path, crosshair), Hitmarker (Call of Duty style, white for a hit and red for a kill, with a hit tick; only counts your own hits on living enemies), Movement (infinite stamina).
- **World** – Lighting (fullbright, no weather, time of day, fog), Battlefield Effects (smoke opacity, no flashbang, every tracer, tracer size, IR lasers & lights without night vision), Sound rings.
- **Misc** – Keybinds, Session (anti-AFK, ping warning and readout, session stats: kills / hits / headshots), Server (rejoin, server hop), Settings (save / load, auto-save on every change; saved settings load on start).

The game-setting features (Combat, smoke, tracers, paths, weather) change Deadline's own settings table (`ReplicatedStorage.module.shared_state`) on your side; the client reads those values each time it uses them. The server can push new values, so Nightwatch puts its own back every half second, and restores the game's values when you turn a feature off or close Nightwatch.

Uses `shared/assets/glow.png` and icons from `shared/assets/icons/`.
