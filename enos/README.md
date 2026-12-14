# Enos

For the ore-factory tycoon (GameId 7959906233): droppers, upgraders and furnaces, with Reincarnate and Ascend. Same UI as the other projects (here 60% of the screen by default and draggable by its title bar, so the game's own buttons stay reachable; Right Shift hides it, the square button makes it big), built from a full dump of the game (`tools/dumper.lua`).

- **Farm** – life, money and money per second, reincarnation price and time until you can afford it, ores on your base; auto reincarnate (optionally waiting until you'd skip some lives), then buy the blueprint's missing items and load it; withdraw your whole base; auto ascend; auto-keep the best reincarnation card; the four rarest items your next life can give, with odds.
- **Upgrades** – auto-buy the upgrade tree cheapest first, choosing which currencies it may spend (money, reincarnites, Cosmite, the rest); buy everything affordable now.
- **Shop** – buy the best item you can afford in any shop (droppers, furnaces, upgraders, machines, Cosmite), or any item by name, in any amount; box shop; every currency you hold.
- **Items** – open the boxes you own, auto-craft (only new items, or everything), salvage everything (guarded by a switch); reroll hunter (reroll a held item until a named item comes up, within a Reincarnite budget); reignite an item by name, with its cost and odds.
- **Rewards** – daily gift, milestone auto-claim, crate and lucky block collector, redeem a code; gifting milestones; group, Plus and referral rewards.
- **Event** – markers through walls (F4) for crates, lost presents and wisps; gift storm collector; auto pick-up and hand-in of lost presents; **ice fishing** (casts, hooks and presses every note on time, sells, buys fishing upgrades and rods; goes through the game's own Fishing Portal (`shared.WinterFish`) when the ice hole isn't loaded, pauses while Santa's sack is full so it can be appraised, and only moves you after 15 s standing still); Christmas world portal; collection trophy; tree ornament quests auto-claim; workshop appraisal gift auto-pick; **minigames** (Shuffle, Sorting, Snowball) played for you, with optional play-again on tickets; **workshop appraisal** (auto-appraise Santa's sack once full, optionally waiting for a Perfect); **Cheer shop** auto-buy; **North Star** (stands you on the Ice Star and looks up so the game's own gaze check claims it); **wishes** spent on Cosmite, Reincarnites or a named item.
- **Travel** – teleport to your base, other players' bases and every named spot on the map.
- **You** – walk speed, jump power, infinite jump, noclip, fly, field of view, hold-to-zoom (CapsLock).
- **Misc** – **Check Everything** (tests every piece Enos needs on load and on demand: game libraries, requests, your data and base, executor functions, fishing channel / rod / hole, minigames, the event; results also go to the session log); a click tracer that logs what's under the mouse for the first 40 clicks after loading; fullbright, no fog, time of day, keybinds (markers F4, menu Right Shift), hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

How it talks to the game:

- Ice fishing plays the game's own protocol: `WinterFish("Cast")`, the server's `Bite`, `WinterFish("Hook")`, then a `Press` at each note of `IceFishing.Schedule(fight, Seed)`, sent at its real moment with the real time. The game's `WinterFishing` listener object is found in memory (by the SHA-256 name hash the Communicator uses), because making a new one would wipe the game's own handlers.

- Every request the client makes goes through `ReplicatedStorage.Libraries.Communicator`, by name. Each one carries the next number of a random sequence the server checks, and the module drops calls from callers it doesn't trust. Enos asks that same module, from one worker thread of its own, the way the game's buttons do; buttons in the window only queue work for it.
- "Best" means the game's own `Progression.ProgressionSort` order (tier, then life needed, then rarity), so the auto-pickers choose what the game's menus would list last.
- Requests are paced so they can't swamp the game: automatic ones go at most once a second and 20 a minute, nothing automatic runs in the first 15 s after loading, and one the game keeps refusing waits longer each time (up to 5 minutes). Button presses aren't held back. Before each call Enos runs the Communicator's own `badCaller` checks; if one would fail, it skips the call, because a failed check knocks the client's request numbers out of step with the server's and the game's own buttons would stop working. Misc › Light › Game Requests shows the count.
- Money, life and boxes come from the client's copy of your data (`ReplicatedFirst.Client.Libraries.Data`); prices from the game's `Progression` library.
- Crates spawn on your side and are yours when you touch them; Enos brings each one to you and the game's own touch handler reports it.

Not done:

- Anything that makes ores worth more. Ores are simulated on your side and their upgrades reported to the server (`BulkUpgradeOre2`), so faking those reports would be making money up.
- Made-up minigame results (`FinishMinigame`): the server replays each run's log against its seed and refuses ones it can't verify. Enos plays instead: it finds the running game's object (via `getgc`) and calls the same functions its controls do (`Pick`, `Send`, `Throw`) with a person's reaction times, so the log is real. Maze and Invaders belong to the ended Halloween event; Ingredients and Carving aren't in the Christmas rotation.
- Faked ore upgrades: `OreSim.Config.ServerAuthority` is true, so the server runs the ores itself and checks the client's touch reports.
- The obby: the server times it; the client sends no time to change.
- Cheer and skip-wait, which cost Robux. (The game makes cheer packs free only in its testing universe, 8856380881; your copy is in the public one.)
- The Halloween event (`Halloween.Ended` is true in this version) and the obby (its time is reported by the client).
