class_name BattleForecast
extends RefCounted
## Fights a battle on paper with the same rules as the real thing, to see how it would go.
## This is the simulation half of the AI: it tries things here before it gives any orders.

var attackers_win: bool
var hours: float = 0.0
var attackers_left: int
var defenders_left: int
## Health the attackers have left, as a share of what they came with.
var attacker_health_left: float

## `garrisoned` is whether the defenders are holding a city they own.
static func run(attackers: Array[Unit], defenders: Array[Unit], garrisoned: bool) -> BattleForecast:
	var attack := Army.new(attackers, false)
	var defense := Army.new(defenders, garrisoned)
	var forecast := BattleForecast.new()

	# Everyone shoots the unit in front, so skip straight from one death to the next
	while attack.is_alive() and defense.is_alive():
		var attack_damage := attack.get_damage_against(defense)
		var defense_damage := defense.get_damage_against(attack)
		var step := minf(defense.get_front_health() / maxf(attack_damage, 0.001),
				attack.get_front_health() / maxf(defense_damage, 0.001))
		defense.hit_front(attack_damage * step)
		attack.hit_front(defense_damage * step)
		forecast.hours += step

	forecast.attackers_win = attack.is_alive()
	forecast.attackers_left = attack.get_count()
	forecast.defenders_left = defense.get_count()
	forecast.attacker_health_left = attack.get_health() / maxf(attack.starting_health, 0.001)
	return forecast

class Army:
	const DEAD_BELOW = 0.0001

	var starting_health: float
	var _types: Array[UnitType] = []
	var _healths := PackedFloat64Array()
	var _is_garrisoned: bool
	var _front: int = 0

	func _init(units: Array[Unit], garrisoned: bool) -> void:
		_is_garrisoned = garrisoned
		for unit in units:
			_types.append(unit.type)
			_healths.append(unit.health.current)
		starting_health = get_health()

	func is_alive() -> bool:
		return _front < _healths.size()

	func get_count() -> int:
		return _healths.size() - _front

	func get_front_health() -> float:
		return _healths[_front]

	func get_health() -> float:
		var total := 0.0
		for health in _healths:
			total += health
		return total

	func get_damage_against(other: Army) -> float:
		var damage := 0.0
		for i in range(_front, _types.size()):
			damage += CombatRules.get_damage_per_hour(_types[i], other._types[other._front], other._is_garrisoned)
		return damage

	func hit_front(damage: float) -> void:
		_healths[_front] -= damage
		if _healths[_front] <= DEAD_BELOW:
			_healths[_front] = 0.0
			_front += 1
