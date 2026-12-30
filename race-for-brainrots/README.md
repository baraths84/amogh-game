# Huss Valley for Brainrots

A Roblox game. See [GUIDE.md](GUIDE.md) for what every part does and how to publish it.

- Build: `rojo build default.project.json -o huss-for-brainrots.rbxl` (Rojo 7.5)
- Test: `python3 tests/run.py` (needs the [`luau`](https://github.com/luau-lang/luau/releases) command, or its path in `$LUAU`)
- The map comes from `scripts/build_map.py`. Change it there and run it again.
- Every number that decides how the game plays is in `src/shared/Config.luau`.
