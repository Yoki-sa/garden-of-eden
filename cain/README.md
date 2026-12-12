# Cain

For the NATO vs PACT Cold War shooter (GameId 4750561026). Same UI as the other projects, built from a full dump of the game (`tools/dumper.lua`). Everything happens on your side: nothing is sent to the server and no game function is hooked.

What the game does that the features rely on:

- **Teams and characters are ordinary Roblox ones.** Friend or foe is `player.Team`, read live. `CharacterValues` holds the class and whether someone is unconscious; each limb has its own `Health`.
- **Bullets** follow `v/k * (1 - e^(-k t))` forward and `g t^2 / 2` down. Speed and drag come from the gun's config (`Shared.WeaponConfigManager`), and the barrel is tilted up by the sight's zero (`ZeroController.zeroAngle`).
- **Vehicles** are models in `workspace.Vehicles` with name, type, team, parked and wrecked attributes.
- **Weather** is drawn on your side from `workspace.Match`'s `Weather` attribute.

Tabs:

- **Visuals** – player ESP (teammates, downed, range, through walls, visible check), tag (name, health, distance, class, gun, vehicle), vehicle ESP, ammo boxes, snaplines, off-screen arrows, colours. Nearest enemies get the limited highlights first.
- **Combat** – aim assist (head / torso, field of view, strength, visible only, lead and bullet drop), triggerbot, less recoil (from the next draw), lead marker, crosshair, hitmarker with sound, session stats.
- **Awareness** – radar, enemy-close warning, map, players up per team, who holds each sector.
- **World** – no flashbang, suppression blur, pain overlay or deafening; see-through leaves; fullbright, no fog, time of day, weather.
- **Camera** – field of view, hold-to-zoom (CapsLock).
- **Misc** – keybinds (ESP L, menu Right Shift), anti-AFK, hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

Limits:

- The game streams the map, so players further than about 570 m may not exist on your side and can't be drawn.
- A hit is an enemy's health dropping within 1.2 s of you firing near them, so a teammate hitting the same enemy at the same moment counts too.

Not done:

- Fake hits (`BallisticsNet.HitClaim`): the client reports its own hits, so forged ones could kill anyone on the map.
- Speed, fly, teleport: the server samples movement.
- Less spread: it's about 1 stud at 1,000 m for rifles, so there's nothing to gain.
