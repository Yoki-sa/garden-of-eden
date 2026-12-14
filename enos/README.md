# Enos

For the ore-factory tycoon (GameId 7959906233): droppers, upgraders and furnaces, with Reincarnate and Ascend. Same UI as the other projects, built from a full dump of the game (`tools/dumper.lua`).

- **Farm** – life, money and money per second, reincarnation price with time until you can afford it; auto reincarnate (optionally waiting until you'd skip some lives), load a blueprint right after, auto ascend.
- **Rewards** – daily gift (auto or by hand), open the boxes you own, auto-collect every crate and lucky block.
- **Event** – markers through walls (F4) for crates, the notebook's lost presents and wisps; auto pick-up in reach; go to the nearest lost item.
- **View** – walk speed, fullbright, no fog, time of day, field of view, hold-to-zoom (CapsLock).
- **Misc** – keybinds (markers F4, menu Right Shift), hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

How it talks to the game:

- Every request the client makes goes through `ReplicatedStorage.Libraries.Communicator`, by name. Each one carries the next number of a random sequence the server checks, and the module drops calls from callers it doesn't trust. Enos asks that same module, from one worker thread of its own, the way the game's buttons do; buttons in the window only queue work for it.
- Money, life and boxes come from the client's copy of your data (`ReplicatedFirst.Client.Libraries.Data`); prices from the game's `Progression` library.
- Crates spawn on your side and are yours when you touch them; Enos brings each one to you and the game's own touch handler reports it.

Not done: anything that makes ores, items or money worth more. Ores and payouts are worked out on the server.
