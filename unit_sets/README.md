# Making your own unit set

Copy `modern.json`, change it, and drop it in this folder. It shows up in the menu by itself and
works with every map. If something's wrong with it, the menu tells you what. Friends don't need
the file, the host sends it.

- **unit_types**: the first one is the basic unit. It stands in for anything a map asks for that this set doesn't have.
  - `symbol`: a letter or two for the counter on the map.
  - `class`: what it counts as when it's shot at. Any word works, as long as `damage_per_hour` uses the same ones.
  - `damage_per_hour`: by the target's class. Leave a class out if it can't hit it. Units shoot whatever they hurt most.
  - `attack_range_km`: how far it can shoot. Longer range than the enemy means free hits.
  - `cost`, `upkeep_per_day`: names of files in `economy/commodities/`.
  - `supply_hours` (optional): how long it lasts when it's cut off from supply. 72 if you leave it out.
  - `flight` (optional): makes it an aircraft. It flies sorties up to `radius_km` from its city, fights for
    `hours_on_station`, then goes home and rearms for `rearm_hours`. `grounded_class` is its class while parked.
- **garrisons**: what cities start with. The one with the highest `min_population` a city reaches is used.
- **capital_garrison**: extra units for capitals.
- **equipment** (optional): real names per nation, by the nation's `id` in the map. Listed nations only start
  with what they have here, but can build everything.

## Where the modern numbers come from

One unit stands for roughly a battalion or squadron. Ranges and speeds are close to real life. Health,
damage and cost are balanced for the game, not real figures.

| Type | Based on |
| --- | --- |
| Main battle tank | Leopard 2A8: 60 km/h on roads, about 40 on a long march |
| Self-propelled howitzer | PzH 2000 and K9: about 40 km range |
| Rocket artillery | HIMARS with GMLRS: 70 to 80 km range |
| Air defense | IRIS-T SLM: 40 km range |
| Attack helicopter | AH-64 Apache: 243 km combat radius |
| Multirole fighter | F-35A and Eurofighter: roughly 1,100 to 1,400 km combat radius, rounded down |

Equipment is what each country mainly had in service around the end of 2026.
