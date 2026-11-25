class_name Commands
extends Node
## Every order in the game goes through here, from players and the AI alike.
## Each command has two halves: a request anyone can send to the host, and the host
## carrying it out after checking that the team is allowed to.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats
@export var treasuries: Treasuries
@export var clock: GameClock
@export var diplomacy: Diplomacy

func request_move(units: Array[Unit], city: City) -> void:
	var unit_names := PackedStringArray(units.map(func(unit: Unit): return unit.name))
	_receive_move.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, unit_names, city.name)

func request_build(city: City, type: UnitType) -> void:
	_receive_build.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, city.name, Catalog.get_id(type))

func request_war(on_team: Team) -> void:
	_receive_war.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, on_team.id)

func request_speed(speed: int) -> void:
	_receive_speed.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, speed)

@rpc("any_peer", "call_local", "reliable")
func _receive_move(unit_names: PackedStringArray, city_name: String) -> void:
	for unit_name in unit_names:
		move(_get_sender_team(), roster.get_unit(unit_name), world_map.get_city(city_name))

@rpc("any_peer", "call_local", "reliable")
func _receive_build(city_name: String, type_id: String) -> void:
	var team := _get_sender_team()
	if team != null:
		build(team, world_map.get_city(city_name), Catalog.get_unit_type(type_id))

@rpc("any_peer", "call_local", "reliable")
func _receive_war(on_team_id: String) -> void:
	declare_war(_get_sender_team(), world_map.get_team(on_team_id))

@rpc("any_peer", "call_local", "reliable")
func _receive_speed(speed: int) -> void:
	if _get_sender_team() != null and speed in GameClock.get_available_speeds():
		clock.speed = speed

## Host only.
func move(team: Team, unit: Unit, city: City) -> void:
	# Units can die while the order is on its way, so a missing one is normal
	if unit != null and city != null and unit.team == team:
		unit.order_move_to(city)

## Host only.
func build(team: Team, city: City, type: UnitType) -> void:
	if city != null and city.can_build_units(team) and type in team.unit_types \
			and treasuries.try_spend(team, type.cost):
		city.production.enqueue(type, clock.hours)

## Host only.
func declare_war(team: Team, on_team: Team) -> void:
	if team != null and on_team != null:
		diplomacy.declare_war(team, on_team)

func _get_sender_team() -> Team:
	return seats.get_player_team(multiplayer.get_remote_sender_id())
