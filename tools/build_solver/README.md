# Deadline build solver

Offline tools behind `tools/loadout_builder.lua`. They read a full dump (`tools/dumper.lua`) and the game's exported CSV sheets (`GardenOfEden/csv/*.txt`, base64 + zlib), and need Python 3.

- `solve.py <dump>/scripts <decoded csv dir> <WEAPON> <root slot class> <root default> [parts.json]`
  finds the build with the most damage, then fire rate, bullet speed and magazine size, then the lowest
  weight. It follows each part's slot list and the game's mount rules (slot class, mount type, weapon-only
  parts) and skips gamepass parts. With a sixth argument it also writes every part's slots, mount types,
  incompatibilities and price, plus the rail classes, to `parts.json`.
- `builds.py` holds the chosen parts as (slot class, part[, rail mount type]) entries.
- `gen.py` builds the save trees from `parts.json` and checks them against the game's compatibility rules
  (ItemBuild `check_compatibility`):
  - part class per slot, mount types and weapon-only parts
  - every `incompatible_attachments` / `incompatible_category` / `incompatible_with_when_mounted` pattern
    (`name`, `$category`, `!` to negate, `&` for AND, `|` for OR)
  - rail slots, gamepass parts and the 200-part limit

  It then writes `trees.lua` for the loadout builder.

Parts the dump couldn't read (modules not streamed in yet) are listed as unverified. The server checks them
when it saves.
