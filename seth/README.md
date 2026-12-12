# Seth

For Ghost Driver (GameId 10173311467). Same UI as the other projects, built from a full dump of the game (`tools/dumper.lua`). Everything happens on your side; the one thing Seth sends is the claim button's requests, the same ones the game's own buttons make. The **Car** tab does change how your car moves, which the server and other players can see.

- **Traffic** – traffic guide (path strip with the best path, boxes coloured by whether you'd hit the car, time and gap), crash warning with beep, radar.
- **Car** – power, gearing (top speed), air drag, instant shifts, grip, brakes, sliding handbrake, boost key (Left Alt), drive through traffic. Off always means the game's own values.
- **Police** – markers for patrols, chase cars and helicopters, warnings, chase status; tags for other drivers (name, car, distance, speed, combo).
- **Garage** – car finder by budget and drivetrain, acceleration timer (0-60, 0-100, quarter mile), session stats, claim finished quests and the login reward.
- **View** – weather, sky, fullbright, no fog, time of day, field of view, hold-to-zoom (CapsLock).
- **Misc** – keybinds (guide U, menu Right Shift), hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

How the guide works:

- Traffic is drawn on your side (`workspace.TrafficFolder`); its speed is measured from how each car moves.
- Distances are measured along the road. Seth learns the road's direction from the traffic that has driven over it, so predictions hold in bends and while you're steering. On a bend no traffic has driven through yet, it uses your own heading, which is less exact while you steer.
- 1 stud a second is 0.49 mph. The game draws traffic up to about 170 m away.

How the car features work:

- The drive script (A-Chassis) rereads the car's tune table every frame, so Seth scales its numbers there. When the garage rewrites one, that becomes the new stock value.
- Electric cars read their power once at the start, so More Power does nothing for them; Boost does.
- Traffic has no solid parts. Driving through it switches off the hitboxes' `CanQuery` and sets `RaceGhost`, what the game does itself for a moment after a restart (`RaceTrafficGhostController`). **Keep Scoring** does that to one car at a time, only while one of your car's crash sensors (`TrafficCollisionFront/Rear/Left/Right`) is touching it, would within 0.25 s, or has been through it in the last 0.26 s (the game stretches the sensors back along your recent travel). In sharp bends that costs about 5% of close passes. Crashes that still happen are written to `session.log` with what was around you. The separate near-miss boxes (`TrafficHitboxLeft/Right`) still meet normal traffic. **Everything** switches all traffic off, so passes may not score.
- `CarSpeedLimits` lists a highest believable speed per car; the Car tab shows yours.

Not done: sending made-up points or touching the game's protected scoring script.
