# Garden of Eden

A library of Roblox projects. Each project lives in its own folder; anything more than one project uses (icons, glows, fonts) lives in `shared/`.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

The loader checks which game you're in (`game.GameId`, falling back to `game.PlaceId`) and loads that game's project. To load a project by name instead, pass it: `loadstring(...)("adam")`.

## Projects

| Name | Game | What it is |
|------|------|------------|
| [`adam`](adam/) | Legends Of Speed (GameId 1119466531) | Hub UI: auto orbs / gems / rebirth, races, hoops, chests, crystals, pets & trails, teleports, ESP, movement |
| [`eve`](eve/) | Deadline (GameId 4283416256) | ESP Suite port: ESP of living players (teams from the on-screen name tags, health bars), time & fog override, sound rings, fullbright, no spread / recoil, hitmarker |

## Layout

```
loader.lua            entry point: picks the project for the current game
adam/
  main.lua            the project's script
  assets/             images only Adam uses (the hand)
eve/
  main.lua            Eve's script (uses only shared assets)
shared/
  assets/
    glow.png          soft radial glow
    icons/            Lucide icons, named as on lucide.dev (chevron-down.png, ...)
```

Assets are downloaded on first run and cached in your executor's workspace under `GardenOfEden/`, mirroring these paths, so a shared icon is downloaded once for every project.

## Adding a project

1. Make a folder: `myproject/main.lua`, plus `myproject/assets/` for images only it uses.
2. Reuse anything in `shared/assets/`; put new images there if another project could use them.
3. Register it in `PROJECTS` in `loader.lua` with its game's `gameIds` (and `placeIds` if needed).

Icons are [Lucide](https://lucide.dev) (ISC license). The hand is from Michelangelo's *Creation of Adam* (public domain).
