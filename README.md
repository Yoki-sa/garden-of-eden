# Garden of Eden

A library of Roblox projects. Each project lives in its own folder; anything more than one project uses (icons, glows, fonts) lives in `shared/`.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))()
```

The loader checks which game you're in (`game.GameId`, falling back to `game.PlaceId`) and loads that game's project. To load a project by name instead, pass it: `loadstring(...)("adam")`. The names used before (eve, enos, kenan) still work.

## Projects

| Name | Game | What it is |
|------|------|------------|
| [`adam`](adam/) | Legends Of Speed (GameId 1119466531) | Hub UI: auto orbs / gems / rebirth, races, hoops, chests, crystals, pets & trails, teleports, ESP, movement |
| [`nightwatch`](nightwatch/) | Deadline (GameId 4283416256) | ESP Suite port: box and skeleton ESP of living players (teams from the game's own player list), time & fog override, sound rings, fullbright, no spread / recoil, hitmarker |
| [`babel`](babel/) | Ore tycoon (GameId 7959906233) | Base builder that designs and places the best base from your items, one-switch autopilot, smart-timed auto reincarnate with staged blueprint rebuilds, auto ascend, upgrade tree auto-buyer, item and box shop, crafting, salvage, daily gift, milestones, crates, codes, event tools, teleports, speed / jump / noclip / fly, light, zoom |
| [`wrath`](wrath/) | Dungeon Quest (GameId 9931749389) | Auto farm that finds its way through any dungeon, plays mages and warriors differently, knows every skill, plans its way a few seconds ahead round every attack and shows them, uses safe spots and shields at bosses, works together in a party and heals up before each boss, opens and replays the best dungeon for your level, better gear by itself, skill points, selling, upgrading, rewards, picture reports to Discord, Full Auto as you level, settings per account |
| [`kanagawa`](kanagawa/) | Surfing (GameId 10771388912) | Surfs by itself: works out which spot and board of yours pay most from the game's numbers, the weather and your own rides, goes there, enters contests, paddles out, picks waves, chains tricks for the double-pay combo, ends a ride once the wave is gone, travels back outside at Cortes Bank and Teahupo'o, gets the board back after a fall; or only helps with balance, landings and diving while you steer; snow and sand slopes, travel, best board, daily reward, season pass, spins and free waves by itself, settings per account |
| [`rebel`](rebel/) | Balanced Craftwars Overhaul (GameId 3339078226) | One switch plays the game: works out the best loadout that can still be got, then goes there in small steps (what to mine, which boss to wait for, what to craft, which dungeon next) and always wears the best of what you own; fights with any weapon, mines, crafts, puts up portals, runs dungeons, redeems codes; boss and biome alerts, marks, item lookup |

## Layout

```
loader.lua            entry point: picks the project for the current game
adam/  nightwatch/  babel/  wrath/  kanagawa/  rebel/
  main.lua            the project's script
  assets/             its painting: painting.jpg for the home screen, painting-dim.jpg behind the pages
tools/
  dumper.lua          full-game dumper (not a project; run it on its own)
  decompiler.lua      Luau decompiler + disassembler (bytecode v3-14), used by the dumper
  ui/                 the window every project shares, and port.py, which puts it into each main.lua
  loadout_builder.lua Deadline: puts a solved weapon build on a loadout slot (buys missing parts with credits)
shared/
  assets/
    glow.png          soft radial glow
    icons/            Lucide icons, named as on lucide.dev (chevron-down.png, ...)
    ui/               the window's dark edges and film grain
    fonts/            Eden Sans and Eden Script (cuts of Inter and Pinyon Script)
```

Assets are downloaded on first run and cached in your executor's workspace under `GardenOfEden/`, mirroring these paths, so a shared icon is downloaded once for every project.

## The window

All projects have the same window. Each script is named after a famous painting, and the home screen shows it, with the tabs along the bottom; opening a tab dims the painting, moves the tabs to the left and shows the page. **Right Shift** hides and shows it, the square button changes its size, the title bar drags it, and the box at the top finds any setting by name. *Reset to defaults* under a page's title puts that page's settings back. A changed setting shows a small arrow that undoes just that one, slider numbers can be typed, a click on a section's header folds it, and **Ctrl+F** over the window goes to the search.

It's written once, in `tools/ui/`: `top.lua` (window, painting, controls), `panel.lua` (sections and rows), `tail.lua` (tabs, pages, home screen, search) and `own.lua` (the few pieces only one project has). After changing one of them run `python tools/ui/port.py`, which puts them into every `main.lua`; running it again changes nothing. `tools/ui/make/` holds the scripts that made the fonts and pictures. Paintings, fonts and icons are credited in [CREDITS.md](CREDITS.md).

## Tools

**Game dumper** – dumps everything the client can see about the current game into files: the full instance tree (names, classes, attributes, tags, values, properties), every game script decompiled (`.lua`) and disassembled (`.asm`: every instruction with its line number, constants and local names), every string the scripts use (`strings.txt`), what each loaded module returned, remotes and their client handlers, `_G` / `shared`, nil-parented instances, and script memory (`getgc`).

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/dumper.lua"))()
-- options: loadstring(...)({ Properties = "all" | "important" | "none", Decompile = false,
--                           Decompiler = "auto" | "executor" | "builtin" | "both", Disassemble = false,
--                           Memory = "functions" | "full" | "none", IncludeCore = true, FrameMs = 2, MaxPing = 0.2,
--                           DecompileFrameMs = 12, DecompileGap = 0 })
```

**Loadout builder (Deadline)** – puts one of the solved builds (AFT MK-17 or AR-15 on primary, TT-33 on secondary) on your selected loadout by calling the game's remotes directly: the checkout RemoteFunction (`215255.966175367/889895.83930333`, buys missing parts and saves; the server checks the build) and the loadout RemoteEvent (`279479.839825137/492746.0521132484`, puts the gun in the slot). The save trees are precomputed from a dump and encoded with the game's SetupSerialization. It shows the price and your credits first and only sends when you press Buy & Save. Run it in the main menu.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/tools/loadout_builder.lua"))()
```

Output goes to `GardenOfEden/dumps/<PlaceId>_<time>/` in the executor's workspace; `summary.txt` lists what was written. It does at most `FrameMs` of work per frame and pauses whenever your ping goes above `MaxPing`, so it doesn't lag you out of the server. Identical scripts (one per character, tool...) are decompiled once. `Decompiler = "auto"` uses your executor's `decompile` and falls back to `tools/decompiler.lua` where that's missing or fails.

## Adding a project

1. Make a folder: `myproject/main.lua`, plus `myproject/assets/` with its painting and any other image only it uses.
2. Reuse anything in `shared/assets/`; put new images there if another project could use them.
3. Register it in `PROJECTS` in `loader.lua` with its game's `gameIds` (and `placeIds` if needed).

Icons are [Lucide](https://lucide.dev) (ISC license). The hand is from Michelangelo's *Creation of Adam* (public domain).
