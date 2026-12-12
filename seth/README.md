# Seth

For Ghost Driver (GameId 10173311467). Same UI as the other projects, built from a full dump of the game (`tools/dumper.lua`). Seth only looks at what your client already has; the one thing it sends is the claim button's requests, the same ones the game's own buttons make.

- **Traffic** – traffic guide (path strip with the best path, boxes coloured by whether you'd hit the car, time and gap), crash warning with beep, radar.
- **Police** – markers for patrols, chase cars and helicopters, warnings, chase status; tags for other drivers (name, car, distance, speed, combo).
- **Garage** – car finder by budget and drivetrain, acceleration timer (0-60, 0-100, quarter mile), session stats, claim finished quests and the login reward.
- **View** – weather, sky, fullbright, no fog, time of day, field of view, hold-to-zoom (CapsLock).
- **Misc** – keybinds (guide U, menu Right Shift), hide HUD, frame rate cap, rejoin, server hop, save / load / auto-save.

How the guide works:

- Traffic is drawn on your side (`workspace.TrafficFolder`); its speed is measured from how each car moves.
- Distances are measured along the road. Seth learns the road's direction from the traffic that has driven over it, so predictions hold in bends and while you're steering. On a bend no traffic has driven through yet, it uses your own heading, which is less exact while you steer.
- 1 stud a second is 0.49 mph. The game draws traffic up to about 170 m away.

Not done: anything that changes points, crashes or near misses, or your car's speed. The game decides those in an obfuscated script that guards its scores.
