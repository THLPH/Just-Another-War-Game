class_name BattleForecast
extends RefCounted
## Fights a battle on paper with the same rules as the real thing, to see how it would go.
## This is the simulation half of the AI: it tries things here before it gives any orders.
##
## Defenders stay put, attackers come in from out of range and stop where they can shoot.
## Units of one type act as a group, and time skips straight to the next thing that changes:
## a unit dying, or a group coming into range.

const MAX_HOURS = 500.0
const ALMOST_ZERO = 0.0001

var attackers_win: bool
var hours: float = 0.0
var attackers_left: int
var defenders_left: int
## Health the attackers have left, as a share of what they came with.
var attacker_health_left: float
## What each side lost, by price. Half a tank's health counts as half a tank.
var attacker_losses: float
var defender_losses: float

## `garrisoned` is whether the defenders are holding a city they own. Aircraft only stay for
## so long, so give those a limit with `max_hours`.
static func run(attackers: Array[Unit], defenders: Array[Unit], garrisoned: bool,
		max_hours: float = MAX_HOURS) -> BattleForecast:
	var attack := Army.new(attackers, true, false)
	var defense := Army.new(defenders, false, garrisoned)
	var forecast := BattleForecast.new()
	var start_km := maxf(attack.get_longest_range(), defense.get_longest_range())
	for group in attack.groups:
		group.distance_km = start_km

	while forecast.hours < max_hours and attack.is_alive() and defense.is_alive():
		attack.pick_targets(defense)
		defense.pick_targets(attack)
		var step := minf(max_hours - forecast.hours, minf(attack.get_hours_to_change(defense), defense.get_hours_to_death()))
		step = minf(step, attack.get_hours_to_death())
		if step >= MAX_HOURS:
			break # Neither side can hurt the other
		attack.advance(step)
		attack.take_damage(step)
		defense.take_damage(step)
		forecast.hours += step

	forecast.attackers_win = attack.is_alive() and not defense.is_alive()
	forecast.attackers_left = attack.get_count()
	forecast.defenders_left = defense.get_count()
	forecast.attacker_health_left = attack.get_health() / maxf(attack.starting_health, ALMOST_ZERO)
	forecast.attacker_losses = attack.starting_value - attack.get_value()
	forecast.defender_losses = defense.starting_value - defense.get_value()
	return forecast

class Group:
	var type: UnitType
	var target_class: String
	var can_fight: bool
	var strength: float # Lower for units that are out of supply
	var speed_kmh: float
	var is_garrisoned: bool
	var distance_km: float = 0.0 # From the city being fought over
	var healths: Array[float] = [] # Weakest first, which is also the order they die in
	var front: int = 0
	var damage_taken: float = 0.0 # Per hour, by whoever is aiming at us
	var stop_km: float

	func is_alive() -> bool:
		return front < healths.size()

	func get_count() -> int:
		return healths.size() - front

	func get_health() -> float:
		var total := 0.0
		for i in range(front, healths.size()):
			total += healths[i]
		return total

class Army:
	var groups: Array[Group] = []
	var starting_health: float
	var starting_value: float

	func _init(units: Array[Unit], is_attacking: bool, garrisoned: bool) -> void:
		var by_kind := {}
		for unit in units:
			# Attacking aircraft will be in the air by then, even if they're still parked now
			var target_class := unit.type.target_class if is_attacking else unit.get_target_class()
			var kind := [unit.type, target_class, unit.can_fight(), unit.get_strength()]
			if kind not in by_kind:
				by_kind[kind] = _make_group(unit, target_class, garrisoned)
			by_kind[kind].healths.append(unit.health.current)
		for group in groups:
			group.healths.sort()
		starting_health = get_health()
		starting_value = get_value()

	func is_alive() -> bool:
		return groups.any(func(group: Group): return group.is_alive())

	func get_count() -> int:
		return groups.reduce(func(total: int, group: Group): return total + group.get_count(), 0)

	func get_health() -> float:
		return groups.reduce(func(total: float, group: Group): return total + group.get_health(), 0.0)

	func get_value() -> float:
		return groups.reduce(func(total: float, group: Group):
			return total + group.get_health() / group.type.max_health * group.type.get_price(), 0.0)

	func get_longest_range() -> float:
		return groups.reduce(func(longest: float, group: Group):
			return maxf(longest, group.type.attack_range_km), 0.0)

	# Every group aims at the front unit of one enemy group
	func pick_targets(enemies: Army) -> void:
		for enemy in enemies.groups:
			enemy.damage_taken = 0.0
		for group in groups:
			if not group.is_alive() or not group.can_fight:
				continue
			var target: Group = null
			var best_damage := 0.0
			for enemy in enemies.groups:
				if not enemy.is_alive() or absf(enemy.distance_km - group.distance_km) > group.type.attack_range_km + ALMOST_ZERO:
					continue
				var damage := group.strength * CombatRules.get_damage_per_hour(group.type, enemy.target_class, enemy.is_garrisoned)
				if CombatRules.is_better_target(damage, enemy.healths[enemy.front],
						best_damage, target.healths[target.front] if target else 0.0):
					target = enemy
					best_damage = damage
			if target != null:
				target.damage_taken += best_damage * group.get_count()

	func get_hours_to_death() -> float:
		var hours := MAX_HOURS
		for group in groups:
			if group.is_alive() and group.damage_taken > 0.0:
				hours = minf(hours, group.healths[group.front] / group.damage_taken)
		return hours

	# Until a group gets where it's going, or into range of an enemy
	func get_hours_to_change(enemies: Army) -> float:
		var hours := MAX_HOURS
		for group in groups:
			if not group.is_alive() or group.distance_km <= group.stop_km:
				continue
			hours = minf(hours, (group.distance_km - group.stop_km) / group.speed_kmh)
			for enemy in enemies.groups:
				var km_to_range := group.distance_km - enemy.type.attack_range_km
				if enemy.is_alive() and km_to_range > ALMOST_ZERO:
					hours = minf(hours, km_to_range / group.speed_kmh)
		return hours

	func advance(hours: float) -> void:
		for group in groups:
			group.distance_km = maxf(group.distance_km - group.speed_kmh * hours, minf(group.stop_km, group.distance_km))

	func take_damage(hours: float) -> void:
		for group in groups:
			if group.damage_taken > 0.0:
				group.healths[group.front] -= group.damage_taken * hours
				if group.healths[group.front] <= ALMOST_ZERO:
					group.front += 1

	func _make_group(unit: Unit, target_class: String, garrisoned: bool) -> Group:
		var group := Group.new()
		group.type = unit.type
		group.target_class = target_class
		group.can_fight = unit.can_fight()
		group.strength = unit.get_strength()
		group.speed_kmh = unit.get_speed_kmh()
		group.is_garrisoned = garrisoned
		group.stop_km = 0.0 if unit.type.flies else unit.type.attack_range_km
		groups.append(group)
		return group
