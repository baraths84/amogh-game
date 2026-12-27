# Anime Aura Trainer

A Roblox game called Anime Aura Trainer: train strength, stamina and aura on floating sky islands, rebirth for new powers, and fight aura battles for Ryo.

Ready to publish? See [LAUNCH.md](LAUNCH.md).

## Where things are

| Area | What you do |
| --- | --- |
| Iron Gym | Stop on a mat, then pop the bubbles fast. A combo builds from 2x to 3x |
| Stamina Track | Run laps and dodge other runners for a combo from 2x to 3x |
| Aura Plaza and arenas | Stand still to meditate. Works anywhere, but arenas pay 2x to 7x. Rebirths unlock them |
| Brawl Yard | Beat fighters to train all three stats at once |
| Aura Arena | 1v1, 2v2 and 3v3 matches for Ryo. Bots fill empty places |
| Guardian Island | Stoneheart wakes every 15 minutes, and the whole server fights it |

Kairo gives the tour, then three daily missions. Nine spirit pets boost training, on two sides that only change their looks: Light (Sprout, Puff, Cinder, Ripple, Nova) and Shadow (Grim, Volt, Hex, Umbra). Four are hidden on the islands, four cost Ryo, and Nova costs Robux. Elements change your blasts.

Powers: blast (click), burst (E), shield (F), dash (Q, 1 rebirth), extra jump (2 rebirths), aura form (T, 100 aura), double jump (250 aura), fly (R, 500 aura).

## Change it
- `src/shared/Config.luau` holds every balance number.
- `src/shared/Items.luau` holds everything for sale, and the Robux item ids.
- `src/server/Store.luau` holds the codes players can type in.
- `scripts/build_map.py` writes the map.

```sh
python3 scripts/build_map.py            # only after changing the map
rojo build -o build/game.rbxl           # needs Rojo 7.5
LUAU=/path/to/luau python3 tests/run.py # simulated playthrough, needs the Luau CLI
python3 tests/map.py # just the map: solid things are solid, and paths and stairs are open
ONLY="Pet_sprout" LUAU=... python3 tests/run.py # just the sections that mention something
```

## Voices

`src/client/Voice.luau` holds each speaker's voice, pitch and effects, and `src/client/Delivery.luau` acts out the punctuation. To use a real person's recording for a line, upload it to Roblox and add its number to `src/shared/Recordings.luau`. Roblox makes 1 spoken line a minute plus 6 for each player in the game, so lines are made ahead of time, and any that are too late show as text only.
