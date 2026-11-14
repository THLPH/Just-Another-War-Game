extends Label
## What the player has and earns.

@export var world_map: WorldMap
@export var seats: Seats
@export var treasuries: Treasuries

func _ready() -> void:
	treasuries.local_changed.connect(_update)

func _update() -> void:
	var lines := PackedStringArray()
	for commodity in world_map.starting_stock:
		lines.append("%s: %d  (+%d/day)" % [
				commodity.display_name, treasuries.local_stock.get(commodity, 0.0), _get_income(commodity)])
	text = "\n".join(lines)

func _get_income(commodity: Commodity) -> float:
	var income := 0.0
	for city in world_map.cities:
		if city.owner_team == seats.local_team:
			income += city.get_income_per_day(commodity)
	return income
