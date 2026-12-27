# Aura Shooter

A Roblox game: train strength, stamina and aura, rebirth for a 1.5x multiplier, then fight.

## Play it
Open the `.rbxl` file in Roblox Studio and press **Play**. Progress only saves once the game is published.

| Area | How to train |
| --- | --- |
| Strength Yard (left) | Hold click, or the TRAIN button |
| Stamina Track (ahead) | Keep running. Shift sprints |
| Aura Plaza (right) | Stand still to meditate. Works anywhere, but earns 2x here |

## Change it
- `src/shared/Config.luau` holds every balance number.
- `scripts/build_map.py` writes the map.
- `src/server` runs the game and `src/client` is the player's screen.

```sh
python3 scripts/build_map.py            # only after changing the map
rojo build -o build/game.rbxl           # needs Rojo 7.5
LUAU=/path/to/luau python3 tests/run.py # playthrough test, needs the Luau CLI
```

## Progress
- [x] 1. Training map
- [ ] 2. Shooting, bots and tutorial
- [ ] 3. Matches by level, with bots when nobody is queued
- [ ] 4. Leaderboards, shop and launch
