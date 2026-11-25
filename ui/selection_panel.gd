extends PanelContainer
## Lists the selected units. Click one to pick just that one, Shift+click to leave it out.
## With the mouse on an enemy city, it shows how attacking it would go.

const MAX_ROWS = 10

@export var controller: PlayerController
@export var world_map: WorldMap
@export var roster: UnitRoster
@export var diplomacy: Diplomacy
@export var rows: VBoxContainer
@export var more_label: Label
@export var forecast_label: Label

func _ready() -> void:
	controller.selection_changed.connect(_make_rows)
	_make_rows()

func _process(_delta: float) -> void:
	if not visible:
		return
	for i in rows.get_child_count():
		if i < controller.selected_units.size():
			rows.get_child(i).text = _describe(controller.selected_units[i])
	forecast_label.text = _describe_attack(world_map.get_city_at(controller.get_global_mouse_position()))

func _make_rows() -> void:
	var units := controller.selected_units
	visible = not units.is_empty()
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()
	for unit in units.slice(0, MAX_ROWS):
		var row := Button.new()
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.pressed.connect(_on_row_pressed.bind(unit))
		rows.add_child(row)
	more_label.visible = units.size() > MAX_ROWS
	more_label.text = "and %d more" % (units.size() - MAX_ROWS)
	offset_top = offset_bottom # Shrink back to fit

func _on_row_pressed(unit: Unit) -> void:
	if Input.is_key_pressed(KEY_SHIFT):
		controller.deselect(unit)
	else:
		controller.select([unit])

func _describe(unit: Unit) -> String:
	var line := "%s, %d%% health" % [unit.type.display_name, ceili(unit.health.get_fraction() * 100)]
	if unit.is_moving():
		line += ", %s to %s" % [
				GameClock.format_duration(unit.movement.get_hours_to_next_city()),
				unit.movement.next_city.display_name]
	return line

func _describe_attack(city: City) -> String:
	if city == null or not diplomacy.is_at_war(controller.seats.local_team, city.owner_team):
		return "Right click a city to march there"
	var defenders := roster.units.filter(func(unit: Unit):
		return not unit.is_moving() and unit.get_current_city() == city \
				and diplomacy.is_at_war(controller.seats.local_team, unit.team))
	if defenders.is_empty():
		return "%s is undefended" % city.display_name
	var forecast := BattleForecast.run(controller.selected_units, defenders, true)
	if forecast.attackers_win:
		return "Attacking %s: win in %s, %d of %d survive" % [city.display_name,
				GameClock.format_duration(forecast.hours), forecast.attackers_left, controller.selected_units.size()]
	return "Attacking %s: lose, %d of %d defenders survive" % [
			city.display_name, forecast.defenders_left, defenders.size()]
