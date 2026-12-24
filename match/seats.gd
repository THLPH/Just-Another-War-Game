class_name Seats
extends Node
## Who's playing which team. Newcomers pick a nation that no other player has. A seat stays
## yours while you're offline: your nation holds its ground until you're back. Only after a
## long absence does the AI step in.

signal local_team_changed
signal player_seated(team: Team) ## Host only

@export var world_map: WorldMap
@export var clock: GameClock
## Game days a player can be away before the AI takes over. They get it back on return.
@export var days_away_before_ai: float = 7.0

## The team played on this machine, or null when just watching.
var local_team: Team

var _played_teams: Array[Team] = [] # Known to everyone

# Host only
var _team_by_player_id: Dictionary[String, Team] = {} # Everyone who ever claimed a seat
var _team_by_peer: Dictionary[int, Team] = {} # Everyone online right now
var _away_since: Dictionary[Team, float] = {}

## Host only. Starts letting players in.
func open() -> void:
	multiplayer.peer_connected.connect(_announce_played_teams.unbind(1))
	multiplayer.peer_connected.connect(_seat_player)
	multiplayer.peer_disconnected.connect(_on_player_left)
	if not Network.is_dedicated:
		_seat_player(multiplayer.get_unique_id())

## Host only. Null for spectators.
func get_player_team(peer: int) -> Team:
	return _team_by_peer.get(peer)

## Host only. Network IDs of everyone with a seat, spectators not included.
func get_online_players() -> Array[int]:
	return _team_by_peer.keys()

## Host only. Network ID of whoever plays a team, or 0 if they're not online.
func get_player_of(team: Team) -> int:
	var peer = _team_by_peer.find_key(team)
	return peer if peer != null else 0

## Whether a team belongs to a person, online or not.
func is_played(team: Team) -> bool:
	return team in _played_teams

## Host only.
func get_ai_teams() -> Array[Team]:
	return world_map.teams.filter(is_ai_run)

func save_state() -> Dictionary:
	var state := {}
	for player_id in _team_by_player_id:
		state[player_id] = _team_by_player_id[player_id].id
	return state

func load_state(state: Dictionary) -> void:
	for player_id in state:
		var team := world_map.get_team(state[player_id])
		_team_by_player_id[player_id] = team
		_away_since[team] = clock.hours

func request_team(team: Team) -> void:
	_receive_team_request.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, team.id)

@rpc("any_peer", "call_local", "reliable")
func _receive_team_request(team_id: String) -> void:
	var peer := multiplayer.get_remote_sender_id()
	var team := world_map.get_team(team_id)
	if peer not in _team_by_peer and team != null and is_ai_run(team):
		_claim(Network.get_player_id(peer), team)
		_seat_player(peer)

## Host only.
func is_ai_run(team: Team) -> bool:
	if team not in _team_by_player_id.values():
		return true
	return team in _away_since and clock.hours - _away_since[team] > days_away_before_ai * 24.0

func _seat_player(peer: int) -> void:
	var player_id := Network.get_player_id(peer)
	if player_id not in _team_by_player_id:
		return # They can watch until they pick a nation
	var team := _team_by_player_id[player_id]
	_team_by_peer[peer] = team
	_away_since.erase(team)
	_set_local_team.rpc_id(peer, team.id)
	_announce_played_teams()
	player_seated.emit(team)

func _claim(player_id: String, team: Team) -> void:
	var previous_owner = _team_by_player_id.find_key(team)
	if previous_owner != null:
		_team_by_player_id.erase(previous_owner)
	_team_by_player_id[player_id] = team

func _on_player_left(peer: int) -> void:
	if peer in _team_by_peer:
		_away_since[_team_by_peer[peer]] = clock.hours
		_team_by_peer.erase(peer)
	if _team_by_peer.is_empty():
		# Nobody should lose a week of war overnight because it was left on 24x
		clock.speed = mini(clock.speed, GameClock.NORMAL_SPEED)

func _announce_played_teams() -> void:
	_set_played_teams.rpc(PackedStringArray(_team_by_player_id.values().map(func(team: Team): return team.id)))

@rpc("authority", "call_local", "reliable")
func _set_played_teams(team_ids: PackedStringArray) -> void:
	_played_teams.assign(Array(team_ids).map(world_map.get_team))

@rpc("authority", "call_local", "reliable")
func _set_local_team(team_id: String) -> void:
	local_team = world_map.get_team(team_id)
	local_team_changed.emit()
