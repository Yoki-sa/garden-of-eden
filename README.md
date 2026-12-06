# Garden of Eden

A library of Roblox projects. Each project lives in its own folder; anything more than one project uses (icons, glows, fonts) lives in `shared/`.

## Load a project

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Yoki-sa/garden-of-eden/main/loader.lua"))("adam")
```

Pass the project's name. With no name it loads Adam.

## Projects

| Name | What it is |
|------|------------|
| [`adam`](adam/) | Hub UI for Legends of Speed: auto orbs / gems / rebirth, races, hoops, chests, crystals, pets & trails, teleports, ESP, movement |

## Layout

```
loader.lua            entry point: loads a project by name
adam/
  main.lua            the project's script
  assets/             images only Adam uses (the hand)
shared/
  assets/
    glow.png          soft radial glow
    icons/            Lucide icons, named as on lucide.dev (chevron-down.png, ...)
```

Assets are downloaded on first run and cached in your executor's workspace under `GardenOfEden/`, mirroring these paths, so a shared icon is downloaded once for every project.

## Adding a project

1. Make a folder: `myproject/main.lua`, plus `myproject/assets/` for images only it uses.
2. Reuse anything in `shared/assets/`; put new images there if another project could use them.
3. Register it in `PROJECTS` in `loader.lua`.

Icons are [Lucide](https://lucide.dev) (ISC license). The hand is from Michelangelo's *Creation of Adam* (public domain).
