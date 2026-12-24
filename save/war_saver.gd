class_name WarSaver
extends Node
## Saves the war every minute and when leaving, and brings saved ones back.
## Parts of the game know how to save themselves, this just puts it together.

const SAVE_INTERVAL = 60.0

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var treasuries: Treasuries
@export var seats: Seats
@export var clock: GameClock
@export var result: MatchResult
@export var diplomacy: Diplomacy
@export var negotiations: Negotiations

var _path: String

func _ready() -> void:
	if not multiplayer.is_server():
		return
	_path = Network.save_path if not Network.save_path.is_empty() else SaveFiles.make_new_path()
	Network.leaving.connect(save_war)
	var timer := Timer.new()
	timer.wait_time = SAVE_INTERVAL
	timer.autostart = true
	timer.timeout.connect(save_war)
	add_child(timer)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _path.is_empty():
		save_war()

func save_war() -> void:
	var cities := {}
	for city in world_map.cities:
		cities[String(city.name)] = city.save_state()
	var error := SaveFiles.write(_path, {
		"map_name": world_map.data.display_name,
		"map": world_map.data.text,
		"unit_set": world_map.unit_set.text,
		"clock": clock.save_state(),
		"cities": cities,
		"units": roster.units.map(func(unit: Unit): return unit.save_state()),
		"treasuries": treasuries.save_state(),
		"seats": seats.save_state(),
		"relations": diplomacy.relations,
		"offers": negotiations.save_state(),
		"winner": result.winner_id,
	})
	if error != OK:
		push_error("Couldn't save the war: %s" % error_string(error))

func load_war(path: String) -> void:
	var state := SaveFiles.read(path)
	clock.load_state(state["clock"])
	if state.has("relations"):
		diplomacy.relations = state["relations"]
	else:
		diplomacy.load_old_wars(state["wars"]) # Saves from before peace deals
	for city in world_map.cities:
		city.load_state(state["cities"][String(city.name)])
	for unit_state in state["units"]:
		var city := world_map.get_city(unit_state["movement"]["current_city"])
		var type := world_map.unit_set.get_type(unit_state["type"])
		roster.spawn(type, world_map.get_team(unit_state["team"]), city).load_state(unit_state)
	treasuries.load_state(state["treasuries"])
	seats.load_state(state["seats"])
	negotiations.load_state(state.get("offers", []))
	result.winner_id = state["winner"]
