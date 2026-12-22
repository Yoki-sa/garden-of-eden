# Kanagawa

Named after Hokusai's *The Great Wave off Kanagawa*. For the surfing game with GameId 10771388912 (place 92990017669568). `main.lua` is the whole project; its painting is in `assets/`, everything else comes from `shared/assets/`.

Right Shift hides and shows the window, F4 turns Auto Surf on and off (both can be changed in Misc). It doesn't surf until you switch that on.

**Not run in the real game yet.** The part that rides was tried out in a simulator made of the game's own wave and board code, on made-up sea beds. The slopes, walking and rewards were only checked against stand-ins.

## What's in it

- **Surf**: walks to the water, paddles out and ducks under waves on the way, picks the best wave it can still catch, stands up, rides along the open side, stays inside barrels, does cutbacks and jumps with as many turns as it can land, gets off before the shore and paddles out again. Hold W, A, S or D to steer yourself for a moment.
- **Help while you steer**: never lose balance, finish turns in the air, dive under waves.
- **Slopes**: rides down snow and sand round rocks and trees, and goes back to the top. On the lava at Kilauea you ride waves; there it only keeps your balance.
- **Travel**: every spot, the boards you own, and the best of them.
- **Rewards**: daily reward, season pass, wrap spins, free giant waves and hurricanes, today's quests. It only uses what's free and never buys anything.
- **Display / Misc**: light, field of view, zoom, HUD, keys, anti-AFK, rejoin. Settings are saved per account in `GardenOfEden/kanagawa/`.

## Notes

- **How it steers**: the game asks three small functions every frame (`ReplayRecorder.feed`, `BalanceTutor.drive`, `Pad.held`). Kanagawa puts its own in front of them, reads where you are from the first and answers the other two. Closing it puts the game's own back. Standing up, diving and pumping are real key presses, with whatever keys you set in the game.
- **Waves** are worked out by the game's own `WaveField`, which every client can ask about any moment ahead. The pilot tries a handful of ways to ride the next seconds and takes the one worth most.
- `Boards.Stats` makes a new table each time it's asked. The pilot keeps its wave maps by that table, so it's asked once per board (and again every minute, for upgrades).
- **Rewards** are asked for once; if nothing changes, again only after ten minutes.
- **Boards**: "Use the Best" goes by points per minute in the simulator (Twin Fin, Shortboard, Point Fish, Bodyboard, Serrated and so on). The skimboard and boards you walk with need you.
