# Kenan

Dungeon Quest (GameId 9931749389: lobby 77649408247578, dungeons 85776757589518). `main.lua` is the whole project; it uses only shared assets.

Right Shift hides and shows the window, F4 turns the farm on and off (both can be changed in Misc). Everything is off until you switch it on.

## What's in it

- **Farm**: one switch for the whole loop, or each part on its own: clear the dungeon room by room and the boss, press Start, replay with the game's own Auto Replay, ready up, vote for the bonus boss. In the lobby it opens the dungeon you picked, or the hardest one your level allows; one step easier after losing twice, harder again after ten wins. XP, gold, time per dungeon and wins, kept across servers.
- **Fight**: keep your distance or go up close (Auto follows your weapon), Q, E and weapon, buffs before damage, heal and back off at the health you choose, walk out of marked boss attacks, enemy markers.
- **Gear**: equip best, skill points, sell (never what you wear, nothing stronger, nothing rarer than you picked), upgrade what you wear while keeping the gold you choose.
- **Rewards**: daily reward, today's gift on the Christmas calendar (never a missed day, those cost candy), drop chances.
- **View / Misc**: light, field of view, zoom, HUD, frame rate, anti-AFK, rejoin, saved settings.

## Notes

- The server checks movement. Measured: 16 studs a second (the game's own speed) is fine, 22 and 28 are pulled back about every 3 seconds, and nothing hit after a teleport counts. So Kenan only walks, and has no speed, fly or teleport.
- The server works out hits from where you stand and look; a swing or an ability sends no target.
- How far each ability reaches isn't in the game's files. Kenan learns it: a new ability is cast on its own until hits and misses close in on the limit (five tries at most), only while you're alone in the dungeon.
- `GardenOfEden/kenan/` holds `config.json`, `session.json` (the figures) and `session.log`.

## Checked and not checked

- In the real game: attacks and abilities, pathfinding, walking speeds, the inventory and dungeon figures, loading in the lobby.
- Only against a pretend dungeon outside the game: the farm from start to boss, replaying, opening dungeons, selling, upgrading, skill points, the daily reward.
- Not at all yet: dodging real boss attacks, the bonus boss, wave defence and boss raids, and what the server says to selling and upgrading away from the shop.
