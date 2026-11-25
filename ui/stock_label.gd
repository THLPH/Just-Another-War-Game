extends Label
## What the player has and earns.

@export var world_map: WorldMap
@export var seats: Seats
@export var treasuries: Treasuries
@export var budget: Budget

func _ready() -> void:
	treasuries.local_changed.connect(_update)

func _update() -> void:
	var lines := PackedStringArray()
	for commodity in world_map.data.starting_stock:
		lines.append("%s: %d  (%+d/day)" % [commodity.display_name,
				treasuries.local_stock.get(commodity, 0.0), budget.get_income_per_day(seats.local_team, commodity)])
	text = "\n".join(lines)
