class_name Treasuries
extends Node
## What every team has in stock. The host keeps the books and tells each player their
## own balance only, so nobody can peek at an enemy's economy.

signal local_changed

const REPORT_INTERVAL = 0.5

@export var world_map: WorldMap
@export var seats: Seats

## The balance of the team played on this machine.
var local_stock: Dictionary[Commodity, float] = {}

# Host only
var _stocks: Dictionary[Team, Dictionary] = {}

func _ready() -> void:
	for team in world_map.teams:
		_stocks[team] = world_map.starting_stock.duplicate()
	var timer := Timer.new()
	timer.wait_time = REPORT_INTERVAL
	timer.autostart = true
	timer.timeout.connect(_report)
	add_child(timer)

## Host only.
func add(team: Team, commodity: Commodity, amount: float) -> void:
	_stocks[team][commodity] = _stocks[team].get(commodity, 0.0) + amount

## Host only. Takes nothing and returns false if the team can't afford it.
func try_spend(team: Team, cost: Dictionary[Commodity, float]) -> bool:
	if not _covers(_stocks[team], cost):
		return false
	for commodity in cost:
		_stocks[team][commodity] -= cost[commodity]
	return true

func can_local_afford(cost: Dictionary[Commodity, float]) -> bool:
	return _covers(local_stock, cost)

func save_state() -> Dictionary:
	var state := {}
	for team in _stocks:
		state[team.resource_path] = _pack(_stocks[team])
	return state

func load_state(state: Dictionary) -> void:
	for team_path in state:
		_stocks[load(team_path) as Team] = _unpack(state[team_path])

func _covers(stock: Dictionary, cost: Dictionary[Commodity, float]) -> bool:
	return cost.keys().all(func(commodity: Commodity): return stock.get(commodity, 0.0) >= cost[commodity])

func _report() -> void:
	if multiplayer.is_server():
		for player in seats.get_online_players():
			_set_local_stock.rpc_id(player, _pack(_stocks[seats.get_player_team(player)]))

@rpc("authority", "call_local", "reliable")
func _set_local_stock(packed: Dictionary) -> void:
	local_stock = _unpack(packed)
	local_changed.emit()

# Resources can't travel over the network or into a save, so their paths go instead
func _pack(stock: Dictionary) -> Dictionary:
	var packed := {}
	for commodity in stock:
		packed[commodity.resource_path] = stock[commodity]
	return packed

func _unpack(packed: Dictionary) -> Dictionary[Commodity, float]:
	var stock: Dictionary[Commodity, float] = {}
	for path in packed:
		stock[load(path) as Commodity] = packed[path]
	return stock
