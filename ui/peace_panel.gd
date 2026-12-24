extends PanelContainer
## Where the player puts together a peace deal: tick the cities that change hands.

@export var controller: PlayerController
@export var world_map: WorldMap
@export var seats: Seats
@export var diplomacy: Diplomacy
@export var negotiator: Negotiator
@export var commands: Commands
@export var title_label: Label
@export var given_box: VBoxContainer
@export var demanded_box: VBoxContainer
@export var answer_label: Label
@export var send_button: Button
@export var cancel_button: Button

var _enemy: Team

func _ready() -> void:
	send_button.pressed.connect(_on_send_pressed)
	cancel_button.pressed.connect(hide)
	diplomacy.changed.connect(_close_if_over)
	hide()

func open(enemy: Team) -> void:
	_enemy = enemy
	title_label.text = "Peace with %s" % enemy.display_name
	_list_cities(given_box, seats.local_team, enemy)
	_list_cities(demanded_box, enemy, seats.local_team)
	_update_answer()
	show()

# The cities most likely to be part of a deal come first
func _list_cities(box: VBoxContainer, owner_team: Team, other: Team) -> void:
	for old_row in box.get_children():
		box.remove_child(old_row)
		old_row.queue_free()
	var cities := world_map.get_team_cities(owner_team)
	cities.sort_custom(func(a: City, b: City):
		return [_get_rank(a, other), a.display_name] < [_get_rank(b, other), b.display_name])
	for city in cities:
		var row := CheckBox.new()
		row.text = city.display_name
		if city.homeland_team == other:
			row.text += " (%s homeland)" % other.display_name
		row.focus_mode = Control.FOCUS_NONE
		row.set_meta("city", city)
		row.toggled.connect(func(_is_on: bool): _update_answer())
		box.add_child(row)

func _get_rank(city: City, other: Team) -> int:
	if city.homeland_team == other:
		return 0
	return 1 if city.neighbors.any(func(neighbor: City): return neighbor.owner_team == other) else 2

func _make_offer() -> Offer:
	var offer := Offer.new(Offer.Kind.PEACE, seats.local_team, _enemy)
	offer.given = _get_ticked(given_box)
	offer.demanded = _get_ticked(demanded_box)
	return offer

func _get_ticked(box: VBoxContainer) -> Array[City]:
	var cities: Array[City] = []
	for row: CheckBox in box.get_children():
		if row.button_pressed:
			cities.append(row.get_meta("city"))
	return cities

func _update_answer() -> void:
	if seats.is_played(_enemy):
		answer_label.text = "%s is played by a person, so it's up to them" % _enemy.display_name
	elif negotiator.would_accept(_make_offer()):
		answer_label.text = "Your diplomats expect a yes"
	else:
		answer_label.text = "Your diplomats expect a no"

func _on_send_pressed() -> void:
	commands.request_offer(_make_offer())
	hide()

func _close_if_over() -> void:
	if visible and not diplomacy.is_at_war(seats.local_team, _enemy):
		hide()
