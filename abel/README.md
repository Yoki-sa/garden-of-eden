# Abel

For the open-world driving game (GameId 10768476566). Same UI as Adam and Eve, built from a full dump of the game (`tools/dumper.lua`).

What the game does that the features rely on:

- **Your car is simulated on your side.** `Modules.Game.Cars.CarClient` runs the physics (`Racer.Sim.Chassis` / `Engine`) and sends the result to the server as `car_state`. Every step the chassis reads the car's tune (tyre grip `tyre.muX` / `muY`, `brakeTorque`), and the engine reads a torque lookup table (`engine.naLut`) it builds from the tune when the car spawns.
- **Other players' cars** are models tagged `RacerCar` with `Owner` (UserId) and `CarId` attributes.
- **Time and weather** follow workspace attributes the game itself reads (`Shared.Environment`): `EnvDebugTime` (0–24) and `EnvDebugWeather` (clear, cloudy, overcast, drizzle, rain, storm, fog).
- **Traffic** is simulated on your side at the density in the `ServerTraffic` attribute (`Shared.ServerRules`). The game pays less for driving in light traffic and nothing with none.

Tabs:

- **Car**
  - Engine Power ×1–3: scales the live torque table.
  - Grip ×1–2 and Brakes ×1–3: scale the tune values the chassis reads every step.
  - Infinite Nitrous: keeps `engine.nos` full.
  - Live car / speed / status readout.
  - Values are applied in place, re-applied after a respawn or tune change, and put back exactly when switched off or when Abel closes.
- **Visuals:** player-car ESP with the nearest 30 highlighted, through walls or not, range, and a tag with name, car, distance (m) and speed (km/h, measured from movement).
- **World:** lock time of day, weather, traffic density (with the earnings warning), fullbright, no fog. Time, weather and traffic are set on your side only and handed back when switched off.
- **Camera:** field of view override and hold-to-zoom (default B), both put on top of the game's own camera every time it sets the FOV.
- **Misc:** keybinds (car ESP K, menu Right Shift), anti-AFK, rejoin, server hop, save / load and auto-save (`GardenOfEden/abel/config.json`), private session log (`GardenOfEden/abel/session.log`).

Default keys avoid the game's own (it uses X, C, Z, Backspace and most letters).
