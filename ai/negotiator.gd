class_name Negotiator
extends Node
## Works out what a deal is worth to a nation, by simulating what happens without it.
## Everything is counted in money and manpower: a city is worth what it brings in over the
## next weeks plus a step closer to winning, a unit what it costs.
##
## A city brings its homeland much more than it brings an occupier. That gap is what makes
## deals possible: giving a city back can cost one side little and mean a lot to the other.

## How far ahead nations look.
const DAYS_AHEAD = 20.0
## What holding one more city is worth by itself, since that's how the war is won.
const CITY_PRIZE = 6000.0
## Even a won war only takes so much of the loser's land.
const CONQUEST_SHARE = 0.5
const MAX_AI_ALLIES = 1

@export var world_map: WorldMap
@export var roster: UnitRoster
@export var diplomacy: Diplomacy

func would_accept(offer: Offer) -> bool:
	if offer.kind == Offer.Kind.ALLIANCE:
		return wants_ally(offer.to, offer.from)
	return _get_worth(offer.given, offer.to) - _get_worth(offer.demanded, offer.to) \
			>= get_war_value(offer.to, offer.from)

## The best peace offer this team could make that the enemy would take, or null if fighting
## on is better.
func find_peace_offer(team: Team, enemy: Team) -> Offer:
	var offer := Offer.new(Offer.Kind.PEACE, team, enemy)
	var own_minimum := get_war_value(team, enemy)
	var their_minimum := get_war_value(enemy, team)
	var own_value := 0.0
	var their_value := 0.0

	# Give what means the most to them for what it costs us, until they'd stop fighting
	for city in _get_tradable(team, enemy):
		if their_value >= their_minimum:
			break
		var cost := _get_city_worth(city, team)
		if own_value - cost >= own_minimum:
			offer.given.append(city)
			own_value -= cost
			their_value += _get_city_worth(city, enemy)
	if their_value < their_minimum:
		return null

	# If they're desperate enough, ask for something instead
	if offer.given.is_empty():
		for city in _get_tradable(enemy, team):
			var cost := _get_city_worth(city, enemy)
			if their_value - cost >= their_minimum:
				offer.demanded.append(city)
				their_value -= cost
				own_value += _get_city_worth(city, team)
	return offer if own_value >= own_minimum else null

## What fighting on is worth to a team: what it stands to win minus what it stands to lose.
func get_war_value(team: Team, enemy: Team) -> float:
	var army := _get_army_against(enemy, team)
	var enemy_army := _get_army_against(team, enemy)
	var value := 0.0

	var attack := BattleForecast.run(army, enemy_army, true)
	if attack.attackers_win:
		var conquest := attack.attacker_health_left * CONQUEST_SHARE * _get_worth(world_map.get_team_cities(enemy), team)
		value += maxf(conquest - attack.attacker_losses, 0.0) # Or it could just not attack
	var defense := BattleForecast.run(enemy_army, army, true)
	if defense.attackers_win:
		value -= defense.attacker_health_left * CONQUEST_SHARE * _get_worth(world_map.get_team_cities(team), team)
	return value

## Whether this team would say yes to an alliance.
func wants_ally(team: Team, partner: Team) -> bool:
	return partner in _pick_useful_allies(team, [partner])

## Who this team would like to ally with.
func find_allies(team: Team) -> Array[Team]:
	return _pick_useful_allies(team, world_map.teams.filter(diplomacy.can_ally.bind(team)))

# Nations look for allies when they share an enemy, or when a neighbor would beat them alone
# but not together. Only someone close enough to help will do
func _pick_useful_allies(team: Team, candidates: Array[Team]) -> Array[Team]:
	if diplomacy.get_allies(team).size() >= MAX_AI_ALLIES:
		return []
	var enemies := diplomacy.get_enemies(team)
	var threats := get_threats(team)
	if enemies.is_empty() and threats.is_empty():
		return []
	var neighbors := world_map.get_neighboring_teams(team)
	var army := _get_army_with_allies(team)
	return candidates.filter(func(partner: Team):
		if not _is_nearby(partner, neighbors):
			return false
		if enemies.any(func(enemy: Team): return diplomacy.is_at_war(partner, enemy)):
			return true
		var joint_army := army + _get_army(partner)
		return threats.any(func(threat: Team):
			return threat != partner and not BattleForecast.run(_get_army(threat), joint_army, true).attackers_win))

## Neighbors that would beat this team and its allies.
func get_threats(team: Team) -> Array[Team]:
	var army := _get_army_with_allies(team)
	return world_map.get_neighboring_teams(team).filter(func(neighbor: Team):
		return not diplomacy.is_allied(team, neighbor) \
				and BattleForecast.run(_get_army(neighbor), army, true).attackers_win)

# One of our neighbors, or next to one
func _is_nearby(team: Team, our_neighbors: Array[Team]) -> bool:
	return team in our_neighbors or world_map.get_neighboring_teams(team).any(func(shared: Team):
		return shared in our_neighbors)

# Cities that could change hands, best deals first. Only ones the other side could hold:
# next to its land, or its own homeland
func _get_tradable(owner: Team, taker: Team) -> Array[City]:
	var cities := world_map.get_team_cities(owner).filter(func(city: City):
		return not (city.is_capital and city.homeland_team == owner) and (city.homeland_team == taker \
				or city.neighbors.any(func(neighbor: City): return neighbor.owner_team == taker)))
	cities.sort_custom(func(a: City, b: City):
		return _get_city_worth(a, taker) * _get_city_worth(b, owner) > _get_city_worth(b, taker) * _get_city_worth(a, owner))
	return cities

# A nation fighting on several fronts can only send part of its army to each
func _get_army_against(enemy: Team, team: Team) -> Array[Unit]:
	var fronts := maxi(diplomacy.get_enemies(team).size(), 1)
	if not diplomacy.is_at_war(team, enemy) or fronts == 1:
		return _get_army(team)
	var army: Array[Unit] = []
	for i in range(0, _get_army(team).size(), fronts):
		army.append(_get_army(team)[i])
	return army

func _get_army(team: Team) -> Array[Unit]:
	return roster.get_team_units(team).filter(func(unit: Unit): return not unit.type.flies)

func _get_army_with_allies(team: Team) -> Array[Unit]:
	var army := _get_army(team)
	for ally in diplomacy.get_allies(team):
		army += _get_army(ally)
	return army

func _get_worth(cities: Array[City], team: Team) -> float:
	return cities.reduce(func(total: float, city: City): return total + _get_city_worth(city, team), 0.0)

func _get_city_worth(city: City, team: Team) -> float:
	return city.get_output_for(team) * DAYS_AHEAD + CITY_PRIZE
