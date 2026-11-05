class_name Commands
extends Node
## Every order in the game goes through here, from players and the AI alike.
## Each command has two halves: a request anyone can send to the host, and the host
## carrying it out after checking that the team is allowed to.

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var seats: Seats

func request_move(units: Array[Unit], city: City) -> void:
	var unit_names := PackedStringArray(units.map(func(unit: Unit): return unit.name))
	_receive_move.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, unit_names, city.name)

@rpc("any_peer", "call_local", "reliable")
func _receive_move(unit_names: PackedStringArray, city_name: String) -> void:
	var team := seats.get_player_team(multiplayer.get_remote_sender_id())
	for unit_name in unit_names:
		move(team, roster.get_unit(unit_name), world_map.get_city(city_name))

## Host only.
func move(team: Team, unit: Unit, city: City) -> void:
	# Units can die while the order is on its way, so a missing one is normal
	if unit != null and city != null and unit.team == team:
		unit.order_move_to(city)
