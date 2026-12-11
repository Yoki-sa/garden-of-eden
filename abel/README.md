# Abel

For the open-world driving game (GameId 10768476566). Same UI as Adam and Eve, built from a full dump of the game (`tools/dumper.lua`).

What the game does that the features rely on:

- **Your car is simulated on your side.** `Modules.Game.Cars.CarClient` runs the physics (`Racer.Sim.Chassis` / `Engine`) and sends the result to the server as `car_state`. Every step the chassis reads the car's tune (tyre grip `tyre.muX` / `muY`, `brakeTorque`), and the engine reads a torque lookup table (`engine.naLut`) it builds from the tune when the car spawns.
- **Other players' cars** are models tagged `RacerCar` with `Owner` (UserId) and `CarId` attributes.
- **Time and weather** follow workspace attributes the game itself reads (`Shared.Environment`): `EnvDebugTime` (0–24) and `EnvDebugWeather` (clear, cloudy, overcast, drizzle, rain, storm, fog).
- **Traffic** is simulated on your side at the density in the `ServerTraffic` attribute (`Shared.ServerRules`). The game pays less for driving in light traffic and nothing with none.

Tabs:

- **Car**
  - Engine Power ×1–3: scales the engine's live torque table.
  - Grip ×1–2, Brakes ×1–3.
  - Infinite Nitrous.
  - Handling extras: Drift Mode (the car's own drift setup), No Off-road Slowdown (`offTrackDrag` / `surfaceDrag`), Handbrake ×1–3.
  - Aero & nitrous: Air Drag ×0.2–1 (`aero.cdA`, the main limit on top speed), Downforce ×1–4, Nitrous Power ×1–3 (`nitrousShotPS` / `nitrousMaxTorque`), Fast Nitrous Refill, No Visible Damage (the game's own `Damage.clear`; damage is only looks).
  - Live car / speed / status readout.
  - Every value is changed in place on the live car, re-applied after a respawn or tune change, and put back exactly when switched off or when Abel closes.
- **Visuals:** player-car ESP (nearest 30 highlighted, through walls or not, range) with a tag: name, car, distance, speed.
- **Players**
  - Pick anyone in the server to see their cash, where they are (distance, driving or on foot), race tier, distance and time driven, laps and owned cars. These come from public player attributes.
  - Spectate them, or teleport to them using their live `Where` position.
  - Far-player markers: on-screen labels for players too far away to be loaded.
- **Teleport:** the game's places (Highway pad, Garage, Hub, Warehouse, by tag) and three saved waypoints. Moves your car if you're driving, otherwise you; the server may pull you back from a long jump.
- **World:** lock time of day, weather, traffic density (with the earnings warning), Drive Through Traffic (traffic cars don't collide with you, on your side), fullbright, no fog.
- **Camera:** field of view override and hold-to-zoom (default B).
- **Misc**
  - Keybinds (car ESP K, menu Right Shift), anti-AFK.
  - Hide Game HUD, Frame Rate Cap (`setfpscap`).
  - Your own stats: cash, distance, time, whether the daily bonus or challenge rewards are ready.
  - Rejoin, server hop, save / load and auto-save (`GardenOfEden/abel/config.json`), private session log.

Not done:

- Faking race / drag times (`track_report`, `drag_report`), breakable hits or score: those are reports to the server that would put fake results on leaderboards or farm cash.
- An unflip key: the game has one (Backspace).
- Wanted / cop features: the wanted system is switched off in this game.
- Crate features: crates are shop purchases.

Default keys avoid the game's own (it uses X, C, Z, Backspace and most letters).
