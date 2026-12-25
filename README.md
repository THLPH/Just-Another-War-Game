# Just Another War Game

A real-time grand strategy / war game built in **Godot 4.7**. Command modern European nations across a connected city-and-road map with logistics, combined-arms combat, air sorties, diplomacy, and host-authoritative multiplayer.

## Features

- **Real-time war clock** — Pause or speed up time (1x–24x) while units march along real-world distances. Matches auto-save and can be resumed later.
- **Maps & nations** — Includes a data-driven **Europe** map (42 nations, 157 cities, colored territory borders, ferry/sea routes) and a smaller **Channel** map. Both live as JSON under [`maps/`](maps/).
- **Modern unit set** — 8 unit types in [`unit_sets/modern.json`](unit_sets/modern.json) (motorized & mechanized infantry, main battle tanks, self-propelled howitzers, rocket artillery, air defense, attack helicopters, and multirole fighters) with nation-specific equipment names, asymmetric combat ranges, and aircraft sorties with on-station and rearm timers.
- **Supply & encirclement** — Supply flows from homeland cities along controlled roads. Cut-off units draw from their supply reserves (48–96 hours depending on type), suffer reduced combat strength and attrition once dry, and show encirclement indicators on the map.
- **Economy & production** — Daily money and manpower income, unit upkeep, and per-city build queues. Captured cities generate reduced output compared to homeland cities.
- **Diplomacy** — Negotiate peace deals (with city transfers and diplomat acceptance forecasts), form defensive alliances (shared passage, supply, and airbases), and observe post-peace and breakup truces.
- **AI & forecasts** — Modeling-and-simulation bot AI evaluates battles, builds, supply/encirclement, and diplomatic offers—and takes over unoccupied or disconnected nations.
- **Multiplayer & dedicated server** — Solo, Host, and Join from the main menu, plus a headless dedicated server mode (ENet on port `7777`, up to 16 clients).

## Getting Started

1. Install **Godot 4.7** (Forward Plus renderer).
2. Clone this repository and open `project.godot` in Godot.
3. Run the project (`F5`) to launch into the main menu (`res://ui/main_menu.tscn`).

### Controls

- **Left-click** — Select a unit stack or city (clicking a garrison selects both).
- **Shift + Left-click** — Add or remove a unit stack from the current selection.
- **Right-click** — Order selected units to move to a city.
- **Camera** — Pan and zoom across the map.

### Dedicated Server

Run a headless server from the project directory:

```bash
godot --headless --path . -- --server --password=secret
```

Useful server flags:

- `--new` — Start a new war instead of continuing the latest save.
- `--map=res://maps/channel.json` — Choose which map to load.
- `--units=res://unit_sets/modern.json` — Choose which unit set to load.

Clients don't need custom map or unit-set files locally—the host sends them on join.

## Project Structure

```text
ai/           Bot controller, planner, battle forecasts, build advisor, negotiator
controllers/  Player input and selection handling
data/         Content loaders and war setup validation
diplomacy/    Treaties, alliances, truces, and peace/offer state
economy/      Commodities (money, manpower), treasuries, and daily budgets
map/          World map rendering, roads, regions, supply network, camera
maps/         Data-driven map JSON files (channel.json, europe.json) + guide
match/        Match scene, real-time clock, seats, and validated commands
network/      ENet multiplayer autoload and dedicated server startup
save/         Save file management and war serialization
systems/      Combat, capture, supply, economy, production, and victory systems
tools/        Helper scripts (e.g. build_europe_map.py)
ui/           Main menu, HUD panels, selection/city/diplomacy views, theme
units/        Unit entities, road/air movement, health, supply, and rendering
unit_sets/    Modular unit-set JSON files (modern.json) + guide
```

## Modding

Both maps and unit sets are plain JSON and automatically appear in the main menu when dropped into their folders:

- **Custom maps:** see [`maps/README.md`](maps/README.md)
- **Custom unit sets:** see [`unit_sets/README.md`](unit_sets/README.md)
