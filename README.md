# BlackHoleFPS

Performance settings, FPS counter, presets, rules and a benchmark for Garry's Mod.

BlackHoleFPS is an open source addon. It is a client tool: it changes what your own game draws, and it does not change the server or other players.

## Features

- Graphics presets: Vanilla, Balanced, Max, Ultra low, Visual, Competitive, Battery and Screenshot
- Graphics options: shadows, dynamic lights, particles, decals, ropes, skybox, water and more
- FPS counter with a graph, frame times and 1% low (optional)
- Rules that switch presets by map, server, weapon, vehicle or death
- Benchmark that recommends a preset for your computer
- Profiles: save, load, export and import your settings
- Undo for the last change, and a reset to the game defaults

## Installation

1. Download or clone this repository.
2. Copy the `BlackHoleFPS` folder to `garrysmod/addons/`.
3. Start the game. The addon loads by itself.

## How to open it

- Type `blackholefps_config` in the console, or
- Use the **BlackHoleFPS settings** button in the C menu, under *Player Model*.

## Main commands

| Command | What it does |
|---|---|
| `blackholefps_config` | Opens the settings window |
| `blackholefps_preset <name>` | Applies a preset (for example `balanced`) |
| `blackholefps_emergency` | Applies the lightest preset |
| `blackholefps_undo` | Undoes the last change |
| `blackholefps_reset` | Resets everything to the game defaults |
| `blackholefps_benchmark` | Tests the presets and recommends one |
| `blackholefps_help` | Lists every command |

## Notes

- Some options may not exist in your version of the game. They are skipped, and the console says how many were skipped.
- Garry's Mod blocks some console variables from being changed by addons. If an option does not work, it is probably one of them.
- BlackHoleFPS cannot read your CPU, GPU or temperature. The Lua language does not have access to that.

## Contributing

Bug reports, ideas and pull requests are welcome. Open an issue first if you plan a big change.

## License

MIT. See the `LICENSE` file.

## Credits

Created by RATOZO. Most of the code was written with Claude (AI, by Anthropic).
