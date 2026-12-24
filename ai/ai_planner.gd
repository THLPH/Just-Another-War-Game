class_name AIPlanner
extends Node
## Decides what one nation does: look at the situation, simulate the options, pick the best.
## Gives the same commands players do, so it never needs special rules.

## Only attack when the forecast leaves at least this share of the attackers' health.
@export_range(0.0, 1.0) var min_health_left: float = 0.4
## The same for starting a whole new war, which it wants to be surer about.
@export_range(0.0, 1.0) var min_health_left_for_war: float = 0.6
## Chance per decision to start a war that looks good.
@export_range(0.0, 1.0) var war_chance: float = 0.04
## Chance per decision to look for a way out of a war, and for new allies.
@export_range(0.0, 1.0) var peace_chance: float = 0.1
@export_range(0.0, 1.0) var alliance_chance: float = 0.02
## Aircraft go out when they'd destroy this many times what they'd lose.
@export var min_strike_ratio: float = 1.5
## No new wars before this, so everyone gets a chance to settle in.
@export var peaceful_days: float = 1.0
## How much more a target is worth for every enemy unit that losing it would cut off.
@export var cut_off_bonus: float = 0.3
## How much more it's worth if taking it gets our own units back in supply.
@export var breakout_factor: float = 4.0

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var routes: RoutePlanner
@export var supply_network: SupplyNetwork
@export var diplomacy: Diplomacy
@export var negotiations: Negotiations
@export var negotiator: Negotiator
@export var budget: Budget
@export var commands: Commands
@export var clock: GameClock

# What each city is saving up for
var _wanted: Dictionary[City, UnitType] = {}

func plan(team: Team) -> void:
	var situation := Situation.new(team, world_map, roster, diplomacy)
	if situation.own_cities.is_empty() and situation.own_units.is_empty():
		return
	_negotiate(situation)
	_build_units(situation)
	_bring_home(situation)
	_send_aircraft(situation)
	_break_sieges(situation)
	_call_off_bad_attacks(situation)
	var spare := _get_spare_units(situation)
	_attack(situation, spare)
	_gather(situation, spare)
	if situation.get_front().is_empty():
		_consider_war(situation)

func _negotiate(situation: Situation) -> void:
	if randf() < peace_chance:
		for enemy in diplomacy.get_enemies(situation.team):
			if diplomacy.can_make_peace(situation.team, enemy):
				_send_offer(negotiator.find_peace_offer(situation.team, enemy))
	if randf() < alliance_chance:
		for partner in negotiator.find_allies(situation.team):
			_send_offer(Offer.new(Offer.Kind.ALLIANCE, situation.team, partner))

func _send_offer(offer: Offer) -> void:
	if offer != null and not negotiations.is_too_soon(offer):
		commands.send_offer(offer)

# After a war, some units are left in cities that aren't ours
func _bring_home(situation: Situation) -> void:
	for unit in situation.own_units:
		if not unit.is_moving() and unit.get_current_city().owner_team != situation.team:
			var home := _find_nearest_home(situation, unit.get_current_city())
			if home != null:
				commands.move(situation.team, unit, home)

func _find_nearest_home(situation: Situation, from: City) -> City:
	var nearest: City = null
	var nearest_km := INF
	for city in situation.own_cities:
		var route := routes.find_route(situation.team, from, city)
		if not route.is_empty() and routes.get_route_km(route) < nearest_km:
			nearest = city
			nearest_km = routes.get_route_km(route)
	return nearest

func _build_units(situation: Situation) -> void:
	for city in situation.own_cities:
		if city.can_build_units(situation.team) and city.production.queue.is_empty():
			var type := _wanted.get(city) as UnitType
			if type == null or type not in situation.team.unit_types:
				type = BuildAdvisor.pick_type(situation.team, situation.get_units_of(situation.team),
						situation.get_rivals(world_map.get_neighboring_teams(situation.team)))
			if type != null and budget.can_sustain(situation.team, type):
				_wanted[city] = type
				commands.build(situation.team, city, type)
			if not city.production.queue.is_empty():
				_wanted.erase(city)

# Aircraft from one city go together, to wherever they'd do the most damage for what they'd lose
func _send_aircraft(situation: Situation) -> void:
	var by_base := {}
	for unit in situation.own_aircraft:
		if not unit.movement.is_resting and not unit.movement.has_orders():
			by_base.get_or_add(unit.get_current_city(), []).append(unit)
	for base: City in by_base:
		var wing: Array[Unit] = []
		wing.assign(by_base[base])
		var target := _pick_strike_target(situation, wing)
		if target == null:
			target = _pick_forward_base(situation, wing)
		if target != null:
			for unit in wing:
				commands.move(situation.team, unit, target)

func _pick_strike_target(situation: Situation, wing: Array[Unit]) -> City:
	var best: City = null
	var best_score := 0.0
	for city in world_map.cities:
		if not situation.is_target(city) or not wing.all(func(unit: Unit): return unit.movement.can_strike(city)):
			continue
		var defenders := situation.get_defenders(city)
		if defenders.is_empty():
			continue
		var forecast := BattleForecast.run(wing, defenders, true, wing[0].type.hours_on_station)
		if forecast.defender_losses < forecast.attacker_losses * min_strike_ratio:
			continue
		var score := forecast.defender_losses - forecast.attacker_losses
		if city.neighbors.any(func(neighbor: City): return neighbor.owner_team == situation.team):
			score *= 2.0 # Where the army can make use of it
		if score > best_score:
			best = city
			best_score = score
	return best

# Nothing in reach? Move to our city closest to the front
func _pick_forward_base(situation: Situation, wing: Array[Unit]) -> City:
	var base := wing[0].get_current_city()
	if situation.get_front().is_empty() or base in situation.get_front():
		return null
	var nearest: City = null
	for city in situation.get_front():
		if nearest == null or base.position.distance_to(city.position) < base.position.distance_to(nearest.position):
			nearest = city
	return nearest

# Sitting still under fire from longer-ranged guns is a slow death, so charge them if that works out
func _break_sieges(situation: Situation) -> void:
	for city in situation.own_cities:
		var besiegers := situation.get_besiegers(city).filter(func(unit: Unit): return unit.movement.is_engaged)
		var garrison := situation.get_garrison(city)
		if besiegers.is_empty() or garrison.is_empty():
			continue
		if BattleForecast.run(besiegers, garrison, true).attackers_win \
				and BattleForecast.run(garrison, besiegers, false).attackers_win:
			for unit in garrison:
				commands.move(situation.team, unit, besiegers[0].get_current_city())

# Things change while units are on the road. If it doesn't look good anymore, turn around
func _call_off_bad_attacks(situation: Situation) -> void:
	var groups := {}
	for unit in situation.own_units:
		if unit.is_moving() and unit.movement.next_city.owner_team != situation.team \
				and unit.get_current_city().owner_team == situation.team:
			groups.get_or_add(unit.movement.next_city, []).append(unit)
	for city: City in groups:
		var group: Array[Unit] = []
		group.assign(groups[city])
		var is_worth_it := situation.is_target(city) and _simulate_attack(situation, group, city).attackers_win
		if not is_worth_it and not diplomacy.has_passage(situation.team, city.owner_team):
			for unit in group:
				commands.move(situation.team, unit, unit.get_current_city())

# Leaves just enough behind in every city to hold it, everyone else is free to go
func _get_spare_units(situation: Situation) -> Dictionary[City, Array]:
	var spare: Dictionary[City, Array] = {}
	for unit in situation.own_units:
		if not unit.is_moving() and unit.get_current_city() not in spare \
				and unit.get_current_city().owner_team == situation.team:
			var city := unit.get_current_city()
			var garrison := situation.get_garrison(city)
			var needed := _count_needed_to_hold(garrison, situation.get_threat(city))
			if city.homeland_team == situation.team:
				needed = maxi(needed, 1)
			spare[city] = garrison.slice(needed)
	return spare

func _count_needed_to_hold(garrison: Array[Unit], threat: Array[Unit]) -> int:
	if threat.is_empty():
		return 0
	for count in range(1, garrison.size() + 1):
		if not BattleForecast.run(threat, garrison.slice(0, count), true).attackers_win:
			return count
	return garrison.size()

func _attack(situation: Situation, spare: Dictionary[City, Array]) -> void:
	for city in spare:
		var force: Array[Unit] = spare[city]
		var target := _pick_target(situation, city, force)
		if target != null:
			for unit in force:
				commands.move(situation.team, unit, target)
			spare[city] = Situation.NO_UNITS

func _pick_target(situation: Situation, from: City, force: Array[Unit]) -> City:
	var best: City = null
	var best_score := 0.0
	if force.is_empty():
		return best
	for target in from.neighbors:
		if not situation.is_target(target):
			continue
		var forecast := _simulate_attack(situation, force, target)
		if not forecast.attackers_win or forecast.attacker_health_left < min_health_left:
			continue
		var hours := forecast.hours + world_map.get_distance_km(from.position, target.position) / force[0].type.speed_kmh
		var score := _get_value(target) * _get_supply_factor(situation, from, target) * forecast.attacker_health_left / hours
		if score > best_score:
			best = target
			best_score = score
	return best

# Simulates what taking the target does to supply lines, theirs and ours
func _get_supply_factor(situation: Situation, from: City, target: City) -> float:
	var factor := 1.0
	if target.owner_team != null:
		for city in supply_network.find_cut_off_by_losing(target):
			factor += cut_off_bonus * (1 + situation.get_defenders(city).size())
	if not supply_network.is_supplied(from) and target.neighbors.any(func(city: City):
			return city.owner_team == situation.team and supply_network.is_supplied(city)):
		factor *= breakout_factor
	return factor

func _simulate_attack(situation: Situation, force: Array[Unit], target: City) -> BattleForecast:
	return BattleForecast.run(force, situation.get_defenders(target), target.owner_team != null)

func _get_value(city: City) -> float:
	var value := 1.0
	for commodity in city.output_per_day:
		value += city.output_per_day[commodity]
	return value * (2.0 if city.is_capital else 1.0)

# Units that can't win anything alone go where they're needed, and add up to a force that can
func _gather(situation: Situation, spare: Dictionary[City, Array]) -> void:
	var rally_point := _pick_rally_point(situation)
	if rally_point == null:
		return
	for city in spare:
		if city != rally_point:
			for unit: Unit in spare[city]:
				commands.move(situation.team, unit, rally_point)

func _pick_rally_point(situation: Situation) -> City:
	var best: City = null
	var best_score := -INF
	for city in situation.get_front():
		var strength := situation.get_garrison(city).size() + situation.get_reinforcements(city).size()
		var is_falling := BattleForecast.run(
				situation.get_threat(city), situation.get_garrison(city), true).attackers_win
		# Help a city that would fall first, otherwise build on the biggest group we have
		var score := strength + (1000.0 if is_falling else 0.0) + _get_value(city) / 100000.0
		if score > best_score:
			best = city
			best_score = score
	return best

# Plays out our whole army against theirs and their allies', for every neighbor
func _consider_war(situation: Situation) -> void:
	if clock.hours < peaceful_days * 24.0 or randf() > war_chance:
		return
	var army := situation.own_units.slice(situation.own_cities.size()) # Minus who has to stay home
	var best: Team = null
	var best_health := min_health_left_for_war
	for other in world_map.get_neighboring_teams(situation.team):
		if not diplomacy.can_declare_war(situation.team, other):
			continue
		var defenders := situation.get_units_of(other).duplicate()
		for ally in diplomacy.get_allies(other):
			defenders.append_array(situation.get_units_of(ally))
		var forecast := BattleForecast.run(army, defenders, true)
		if forecast.attackers_win and forecast.attacker_health_left >= best_health:
			best = other
			best_health = forecast.attacker_health_left
	if best != null:
		commands.declare_war(situation.team, best)
