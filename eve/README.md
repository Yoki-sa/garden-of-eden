# Eve

ESP and utility hub for **Deadline**, part of [Garden of Eden](../). The loader picks it automatically in that game.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

**Right Shift** shows / hides the window, **X** toggles Vision (both rebindable in Misc).

A port of the original ESP Suite script onto the Garden of Eden UI. World, Misc and keybinds are the original code; the ESP is the original with these changes:

- Teams come from the game itself: each rig's controller says which team it's on (`replicated_team`), and the team chat channels (`TextChatService.TextChannels`, one per team, named by the team id) list every player's team. Tags show the player's name and team (ANTO / SYNO). Ragdolls and dead players are never shown.
- Team lookups are cached for 0.5 s instead of re-run (with a full descendant walk) several times per player every 0.4 s.
- When all 30 highlights are taken, a nearer living player takes the farthest one's highlight.
- Name tags show a health bar; character parts nested inside the rig are found.
- An ESP error is shown once in a toast instead of failing silently.

Tabs: **Visuals** (Vision Controls, Overhead Tag, Target Filters, Distance & Style), **Combat** (recoil and spread sliders, no suppression, infinite stamina), **World** (Time of Day, Fog, Audio Diagnostics, Throwables & Effects: grenade ESP, molotov fire ESP, smoke opacity, no flashbang), **Misc** (Keybinds, Quick Actions, Session: anti-AFK, ping warning and readout; Custom Misc Modules).

Combat and the smoke slider change Deadline's own settings table (`ReplicatedStorage.module.shared_state`) on your side; the client reads those values each time it uses them. The server can push new values, so Eve puts its own back every half second, and restores the game's values when you turn a feature off or close Eve.

Uses `shared/assets/glow.png` and icons from `shared/assets/icons/`.
