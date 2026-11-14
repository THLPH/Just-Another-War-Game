extends Label
## Health and arrival times for the selected units.

const MAX_LINES = 8

@export var controller: PlayerController

func _process(_delta: float) -> void:
	var units := controller.selected_units
	var lines := PackedStringArray(units.slice(0, MAX_LINES).map(_describe))
	if units.size() > MAX_LINES:
		lines.append("and %d more" % (units.size() - MAX_LINES))
	text = "\n".join(lines)

func _describe(unit: Unit) -> String:
	var line := "%s, %d%% health" % [unit.type.display_name, ceili(unit.health.get_fraction() * 100)]
	if unit.is_moving():
		line += ", %s to %s" % [
				GameClock.format_duration(unit.movement.get_hours_to_next_city()),
				unit.movement.next_city.display_name]
	return line
