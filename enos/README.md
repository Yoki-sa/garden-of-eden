# Enos

For the ore-factory tycoon (GameId 7959906233): droppers, upgraders and furnaces, with Reincarnate and Ascend. Same UI as the other projects (here 60% of the screen by default and draggable by its title bar, so the game's own buttons stay reachable; Right Shift hides it, the square button makes it big), built from a full dump of the game (`tools/dumper.lua`).

- **Farm** – **Automate Everything**: one switch for every feature that earns (ascending, salvage, rerolls, reigniting, spending Cosmite, wishes and minigames stay yours to switch on). Auto reincarnate with smart timing: it waits for another skipped life only while that wins more lives per hour. Rebuilding in stages: the first blueprint goes down with whatever you can afford and is filled in as money comes; bigger ones replace it once they're affordable. It never reincarnates by itself while the first blueprint slot is empty. Also life, money and lives per hour, withdraw base, auto ascend, auto-keep the best card, next life's rarest items.
- **Upgrades** – auto-buy the upgrade tree cheapest first, choosing which currencies it may spend (money, reincarnites, Cosmite, the rest); buy everything affordable now.
- **Shop** – buy the best item you can afford in any shop, or any item by name, in any amount; box shop, with optional automatic buying above a Cosmite reserve; every currency you hold.
- **Items** – open boxes; open gift items (places each, opens it, takes it back); auto-craft (keeps one of each material by default); salvage, by hand or every two minutes; keep every Button item on your base charged; reroll hunter; reignite an item and keep it reignited.
- **Rewards** – daily gift, milestones, crates and lucky blocks, codes, gifting milestones, group / Plus / referral rewards; the Architect milestone (places the cheapest item in batches on free squares and sells it, up to 50,000).
- **Event** – markers through walls (F4) for crates, lost presents and wisps; gift storm collector (asks for each gift by id first, visits them if the server wants you close); finds, picks up and hands in lost presents; **ice fishing** (casts, hooks and presses every note on time, sells, buys fishing upgrades and rods; goes through the Fishing Portal when the ice hole isn't loaded, pauses while Santa's sack is full so it can be appraised, and only moves you after 15 s standing still); Christmas world portal; collection trophy; tree ornament quests auto-claim; workshop appraisal gift auto-pick; **minigames** (Shuffle, Sorting, Snowball) played for you, started on tickets and played again for you; **workshop appraisal** (auto-appraise Santa's sack once full, optionally waiting for a Perfect); **Cheer shop** auto-buy; **North Star** (stands you on the Ice Star and looks up so the game's own gaze check claims it); **wishes** spent on Cosmite, Reincarnites or a named item.
- **Travel** – teleport to your base, other players' bases and every named spot on the map.
- **You** – walk speed, jump power, infinite jump, noclip, fly, field of view, hold-to-zoom (CapsLock).
- **Misc** – anti-AFK (Roblox's idle kick and the game's own idle report), auto rejoin, Enos reloaded after a rejoin or server move; **Check Everything** (tests every piece Enos needs on load and on demand: game libraries, requests, your data and base, executor functions, fishing channel / rod / hole, minigames, the event; results also go to the session log); a click tracer that logs what's under the mouse for the first 40 clicks after loading; fullbright, no fog, time of day, keybinds (markers F4, menu Right Shift), hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

How it talks to the game:

- Ice fishing plays the game's own protocol: `WinterFish("Cast")`, the server's `Bite`, `WinterFish("Hook")`, then a `Press` at each note of `IceFishing.Schedule(fight, Seed)`, sent at its real moment with the real time. Enos's handler is added to the game's own list for the `WinterFishing` channel.

- Requests: the game sends everything through `ReplicatedStorage.Libraries.Communicator`, by name, each with the next number of a sequence the server checks. That module checks its caller, and when the check fails (it does on an executor's thread) it skips a number and drops the call, after which the server ignores every request, the game's own buttons included. So Enos never calls it: it reads the two counters and two remotes out of the module's functions (`debug.getupvalues`) and sends the same packets itself.
- "Best" means the game's own `Progression.ProgressionSort` order (tier, then life needed, then rarity), so the auto-pickers choose what the game's menus would list last.
- Pacing: automatic requests are limited per minute (120 by default, Misc), one the game refuses waits longer each time (up to 5 minutes) without holding up others, and an unanswered one is given up after 30 s. Button presses aren't held back.
- Money, life and boxes come from the client's copy of your data (`ReplicatedFirst.Client.Libraries.Data`); prices from the game's `Progression` library.
- Crates spawn on your side and are yours when you touch them; Enos brings each one to you and the game's own touch handler reports it.
- Minigames start on one of the game's own threads: Enos fires the game's `MinigamePreview` event and sends the start request as `"Ticketed"` (`debug.setupvalue` on the game's start code, put back when Enos unloads).

Not done:

- Anything that makes ores worth more. Ores are simulated on your side and their upgrades reported to the server (`BulkUpgradeOre2`), so faking those reports would be making money up.
- Made-up minigame results (`FinishMinigame`): the server replays each run's log against its seed and refuses ones it can't verify. Enos plays instead: it finds the running game's object (via `getgc`) and calls the same functions its controls do (`Pick`, `Send`, `Throw`) with a person's reaction times, so the log is real. Maze and Invaders belong to the ended Halloween event; Ingredients and Carving aren't in the Christmas rotation.
- Faked ore upgrades: `OreSim.Config.ServerAuthority` is true, so the server runs the ores itself and checks the client's touch reports.
- The obby: the server times it; the client sends no time to change.
- Cheer and skip-wait, which cost Robux. (The game makes cheer packs free only in its testing universe, 8856380881; your copy is in the public one.)
- The Halloween event (`Halloween.Ended` is true in this version) and the obby (its time is reported by the client).
