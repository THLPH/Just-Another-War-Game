extends PanelContainer
## Shows the selected city and what the player can do there: build, declare war, or pick
## its nation to play.

@export var controller: PlayerController
@export var seats: Seats
@export var treasuries: Treasuries
@export var commands: Commands
@export var diplomacy: Diplomacy
@export var clock: GameClock
@export var name_label: Label
@export var info_label: Label
@export var build_box: VBoxContainer
@export var queue_label: Label
@export var play_button: Button
@export var war_button: Button

var _build_buttons: Dictionary[UnitType, Button] = {}

func _ready() -> void:
	controller.selected_city_changed.connect(_on_selected_city_changed)
	seats.local_team_changed.connect(_make_build_buttons)
	play_button.pressed.connect(func(): seats.request_team(controller.selected_city.owner_team))
	war_button.pressed.connect(func(): commands.request_war(controller.selected_city.owner_team))
	_make_build_buttons()

func _on_selected_city_changed() -> void:
	_update()
	offset_top = offset_bottom # Shrink back to fit

# The clock and the treasury keep moving, so just keep it fresh while it's open
func _process(_delta: float) -> void:
	if visible:
		_update()

func _make_build_buttons() -> void:
	for button in _build_buttons.values():
		button.queue_free()
	_build_buttons.clear()
	if seats.local_team != null:
		for type in seats.local_team.unit_types:
			_build_buttons[type] = _make_build_button(type)
	_update()

func _make_build_button(type: UnitType) -> Button:
	var button := Button.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "%s   %s   %s" % [
			seats.local_team.unit_names[type], GameClock.format_duration(type.build_hours), _join(type.cost)]
	button.tooltip_text = _describe_type(type)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func(): commands.request_build(controller.selected_city, type))
	build_box.add_child(button)
	return button

func _update() -> void:
	var city := controller.selected_city
	visible = city != null
	if city == null:
		return
	name_label.text = city.display_name
	info_label.text = _describe(city)

	build_box.visible = seats.local_team != null and city.can_build_units(seats.local_team)
	for type in _build_buttons:
		_build_buttons[type].disabled = not treasuries.can_local_afford(type.cost)

	_update_nation_buttons(city.owner_team)
	queue_label.visible = seats.local_team != null and city.owner_team == seats.local_team and not city.production.queue.is_empty()
	if queue_label.visible:
		queue_label.text = _describe_queue(city.production)

func _update_nation_buttons(team: Team) -> void:
	play_button.visible = seats.local_team == null and team != null
	war_button.visible = seats.local_team != null and team != null and team != seats.local_team \
			and not diplomacy.is_at_war(seats.local_team, team)
	if team != null:
		play_button.text = "Play as %s" % team.display_name
		war_button.text = "Declare war on %s" % team.display_name

func _describe(city: City) -> String:
	var lines := PackedStringArray()
	if city.owner_team == null:
		lines.append("Neutral")
	elif city.is_occupied():
		lines.append("Occupied by %s: %d%% output, can't build units" % [
				city.owner_team.display_name, City.OCCUPIED_OUTPUT * 100])
	else:
		lines.append(city.owner_team.display_name)
	if diplomacy.is_at_war(seats.local_team, city.owner_team):
		lines.append("At war with you")
	if city.is_cut_off:
		lines.append("Cut off from supply")
	for commodity in city.output_per_day:
		lines.append("%s: %d/day" % [commodity.display_name, city.get_income_per_day(commodity)])
	return "\n".join(lines)

func _describe_queue(production: CityProduction) -> String:
	var text := "Building %s: %s left" % [
			seats.local_team.unit_names[production.queue[0]], GameClock.format_duration(production.ready_at - clock.hours)]
	if production.queue.size() > 1:
		text += "\n%d more waiting" % (production.queue.size() - 1)
	return text

func _describe_type(type: UnitType) -> String:
	var lines := PackedStringArray([type.display_name])
	for target_class in type.damage_per_hour:
		if type.damage_per_hour[target_class] > 0.0:
			lines.append("%d damage/hour against %s" % [type.damage_per_hour[target_class], target_class])
	lines.append("%d health, %d km range, %d km/h" % [type.max_health, type.attack_range_km, type.speed_kmh])
	lines.append("Lasts %s when cut off" % GameClock.format_duration(type.supply_hours))
	if type.flies:
		lines.append("Strikes up to %d km away" % type.flight_radius_km)
	lines.append("Upkeep per day: %s" % _join(type.upkeep_per_day))
	return "\n".join(lines)

func _join(amounts: Dictionary[Commodity, float]) -> String:
	var parts := PackedStringArray()
	for commodity in amounts:
		parts.append("%d %s" % [amounts[commodity], commodity.display_name.to_lower()])
	return ", ".join(parts)
