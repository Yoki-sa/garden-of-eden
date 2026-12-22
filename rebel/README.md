# Rebel

Named after Bruegel's *The Fall of the Rebel Angels*. For Balanced Craftwars Overhaul (GameId 3339078226, island 8811271345). `main.lua` is the whole project; its painting is in `assets/`, everything else comes from `shared/assets/`.

Right Shift hides and shows the window, F4 turns Play by Itself on and off (both can be changed in Misc). It does nothing until you switch something on.

**Not tried in the real game yet.** It was only run in a stand-in for the game, made from the game's files: there it crafted its way up from the starting gear, waited for bosses, put up portals and beat Atlas. Pressing the game's inventory buttons, aiming, placing portals in your house and opening dungeons are the parts most likely to need a fix.

## What's in it

- **Autopilot**: one switch. Works out the next upgrade that's worth it and does what it takes: fights, mines, waits for biomes and bosses, crafts, puts up portals, goes to dungeons, and puts the best gear on.
- **Plan**: the best loadout that can still be got (nothing unobtainable, nothing from events that are over), for every class or the one you pick, and all the steps to it with what each one adds.
- **Items**: how to get anything, and going for one item of your choice.
- **Fight**: works out for each weapon whether to click or hold, measures what it really does, backs off and heals when hurt, and leaves foes alone that would take far too long.
- **Places**: what's open to you and what's missing for the rest, one dungeon again and again, mining without the plan.
- **Display / Misc**: marks for bosses, foes and ores, alerts for bosses, biomes and the Travelling Merchant, light, field of view, zoom, keys, anti-AFK, rejoin. Settings and progress are saved per account in `GardenOfEden/rebel/`.

## Notes

- **Where the numbers come from**: recipes, drops and chances from the wiki, [bcwo-roblox.fandom.com](https://bcwo-roblox.fandom.com); what the places ask for from the game itself. If a recipe turns out different in the game, the game's own is used and the plan is made again.
- **Times** in the plan are rough. They only put things in order.
- **Item names** aren't in the game's files, only numbers. Names are read from the inventory window, a page at a time, and remembered.
- **Merchant**: it tells you when he's there; buying is up to you. The part of the crafting page that sells for Robux is never touched.
- **Lost fights** are remembered with the damage you had. It tries again once you're a third stronger, or after Forget Lost Fights.
- The game checks for walking through walls by switched-off collisions, so Rebel never does that: it flies.
