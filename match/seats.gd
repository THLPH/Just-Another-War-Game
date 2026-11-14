class_name Seats
extends Node
## Who's playing which team. A seat stays yours while you're offline: your nation holds
## its ground until you're back. Only after a long absence does the AI step in.

signal local_team_changed

@export var world_map: WorldMap
@export var clock: GameClock
## Game days a player can be away before the AI takes over. They get it back on return.
@export var days_away_before_ai: float = 7.0

## The team played on this machine, or null when just watching.
var local_team: Team

# Host only
var _team_by_player_id: Dictionary[String, Team] = {} # Everyone who ever claimed a seat
var _team_by_peer: Dictionary[int, Team] = {} # Everyone online right now
var _away_since: Dictionary[Team, float] = {}

## Host only. Starts letting players in.
func open() -> void:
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

## Host only.
func get_ai_teams() -> Array[Team]:
	return world_map.teams.filter(_is_ai_run)

func save_state() -> Dictionary:
	var state := {}
	for player_id in _team_by_player_id:
		state[player_id] = _team_by_player_id[player_id].resource_path
	return state

func load_state(state: Dictionary) -> void:
	for player_id in state:
		var team: Team = load(state[player_id])
		_team_by_player_id[player_id] = team
		_away_since[team] = clock.hours

func _is_ai_run(team: Team) -> bool:
	if team not in _team_by_player_id.values():
		return true
	return team in _away_since and clock.hours - _away_since[team] > days_away_before_ai * 24.0

func _seat_player(peer: int) -> void:
	var player_id := Network.get_player_id(peer)
	if player_id not in _team_by_player_id:
		var free_teams := get_ai_teams()
		if free_teams.is_empty():
			return # Full, so they can watch
		_claim(player_id, free_teams[0])
	var team := _team_by_player_id[player_id]
	_team_by_peer[peer] = team
	_away_since.erase(team)
	_set_local_team.rpc_id(peer, team.resource_path)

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

@rpc("authority", "call_local", "reliable")
func _set_local_team(team_path: String) -> void:
	local_team = load(team_path)
	local_team_changed.emit()
