# Kenan

Dungeon Quest (GameId 9931749389: lobby 77649408247578, dungeons 85776757589518). `main.lua` is the whole project; it uses only shared assets.

Right Shift hides and shows the window, F4 turns the farm on and off (both can be changed in Misc). It doesn't farm, spend or sell until you switch that on; better gear is put on by itself (Gear, Auto Equip Best).

## What's in it

- **Farm**: one switch for the whole loop, or each part on its own: clear the dungeon room by room and the boss, press Start, replay with the game's own Auto Replay, ready up, vote for the bonus boss. In the lobby it opens the dungeon you picked, or the hardest one your level allows; one step easier after losing twice, harder again after ten wins. XP, gold, time per dungeon and wins, kept across servers. **Full Auto** also picks dungeon, difficulty and modifier and moves up as you level: the hardest your level opens, unless its boss would take about half your health at once, it was just lost twice in a row, or an easier one earns clearly more XP an hour. Hell or No Hit only after five easy or untouched wins, and not for a while after one went wrong.
- **Combat**: your class is read from your skill points (or your weapon, or you pick it). A mage stays on the ground, stands as far back as its skills reach and backs away from what comes close. A warrior walks up, rises just over the enemy's reach once it's close, and swings from there. Both dodge marked areas, flying things and swings. Walk speed 16 to 20, blinks up to 8 studs.
- **Skills**: what each of your skills does and how it's used. For every skill that's ready it works out who it would hit from where you stand, turns for the most, and uses the one that does most. Buffs go right before a hit that's worth it, shields and taunts when there's something to protect from, heals when someone's low. It asks first what you have: without a heal there's no healing, for you or anyone else. Swaps between both skill sets.
- **Party**: every Kenan in the group ends up with the same plan: who's in front, who takes which enemy, where everyone stands, who heals next, waiting for each other. Also opens and joins dungeons together.
- **Reports**: two Discord webhooks. After every run one picture with everyone's kills, damage, XP and gold and every drop: its icon on its rarity's colour, its stats and what was done with it. The other shows the way it took on a map: where it got stuck and for how long, time per room, what hurt, what the server undid.
- **Gear**: puts on anything better for your class, picks better damage skills, spends skill points, sells (never what you wear, nothing stronger, nothing rarer than you picked), upgrades while keeping the gold you choose.
- **Rewards**: daily reward, today's gift on the Christmas calendar (never a missed day, those cost candy), drop chances.
- **Display / Misc**: the path as a purple neon line, the exact area of enemy attacks, enemy markers, light, field of view, zoom, HUD, frame rate, anti-AFK, rejoin. Settings are saved per account.

## Notes

- **Movement**: the server checks how far you get in about three seconds. Measured in dungeons: 16 and 20 studs a second are fine, so are short blinks and a warrior's float; in an earlier test 22 and 28 were put back, and nothing hit after a long teleport counts. Being put back is noticed (you jump to where you just were) and answered: a slower walk, no more blinks, or no more floating in that dungeon. A blink only happens when the last three seconds leave room for it.
- **Getting stuck**: the game's pathfinding sometimes leads through rubble you can't cross. After a few seconds without getting anywhere, that place is marked as blocked and the way is planned round it.
- **Floating** only sets the body's speed and lets the physics move it: setting the position as well moved it twice, and the server took it all back.
- **Skills**: the game doesn't say how far its skills reach. The table in `main.lua` comes from the code that draws them (how far the effect travels, or where it lands) and from the size of their hit boxes in the running game; damage, cooldown and kind come from `ReplicatedStorage.abilities`, the description and class from your inventory. Your own casts correct the distance while you're alone.
- **Party**: there's no chat or outside server. Everyone sees the same players and enemies and uses the same rules, and the game tells every client about every skill cast (`remotes.abilityCast`), which gives the others' heals and cooldowns. Clients on one PC also leave each other a note in `GardenOfEden/kenan/party/`.
- **Aiming**: a skill goes off where the server sees you looking, and it learns of a turn a moment later. So the character is turned first, held there for 0.15 s whichever way it walks, and kept on the target until the skill is out.
- **Reports** are drawn in the script (`report`, with its own PNG reader and writer); `font.bin` holds the letters (Montserrat, SIL Open Font License). Accounts on one PC put their parts in `GardenOfEden/kenan/runs/` and the first of them sends. For a party on several PCs the webhook's name carries the run and its message, and the later ones add their part to that message; the data travels inside the picture file. If the server closes first, the next one sends it. Kills are noted by each Kenan and settled between them; damage, healing and damage taken are the game's own count.
- **Stuck spots** are kept in `GardenOfEden/kenan/stuck.json` for all accounts on the PC, and walked round from the third time on.
- **Attacks** are `hitBox` / `precast` parts (names listed in `ReplicatedStorage.enemyProjectiles` for every dungeon), neon marks from the game's telegraph modules, and swings, known by the enemy's `attack` animation and its `meleeDistance`.
- No dungeon is written in. Rooms are whatever `workspace.dungeon` holds, doors are found by name, enemies are every body with the game's enemy values.
- Bosses with a puzzle (carrying things, matching colours, standing in the right place together) aren't solved; only spots named as safe are used.
- **After a teleport** Kenan is handed over to the next server as soon as it's running, tries the download several times there, and falls back on the copy it kept (`GardenOfEden/kenan/last.lua`).
- `GardenOfEden/kenan/` holds `config_<user id>.json` (with your webhook addresses), `session_<user id>.json` (the figures), `progress_<user id>.json` (how every dungeon went) and `session.log`.

## Checked and not checked

- In the real game (Desert Temple, alone): whole runs as a warrior on Easy and Insane, about half of one as a mage, 68 of 69 aimed spells hit after the aiming fix, floating, blinks, walking at 20, Full Auto going from Easy to Insane by itself, coming back after every teleport, putting gear on inside a dungeon, skill descriptions, both reports (sent to a stand-in for Discord on the same PC, also after the server had closed), adding a second PC's part to a message.
- Only against a pretend dungeon outside the game: the party plan and opening dungeons together, heals, buffs, shields and taunts, swapping skill sets, skills that land far ahead, learning distances, selling and upgrading, modifiers in Full Auto.
- Not at all yet: Discord itself, two real Kenans in one party, Nightmare and other dungeons, bonus boss, wave defence, boss raids.
