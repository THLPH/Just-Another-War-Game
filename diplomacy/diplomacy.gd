class_name Diplomacy
extends Node
## Where every pair of nations stands: at war, in a truce, or allied. Pairs without a
## relation are simply at peace. Neutral cities have no friends or enemies.
##
## A truce follows every war and every broken alliance. Both sides can't attack until it's
## over, but can still cross each other's land, so everyone gets home.
## Allies can cross each other's land too, share supply, and join when the other is attacked.

signal changed
signal war_declared(attacker: Team, defender: Team)
signal peace_made(a: Team, b: Team)
signal alliance_made(a: Team, b: Team)
signal alliance_ended(a: Team, b: Team)

enum Status { WAR, TRUCE, ALLIANCE }

## Nobody wants to hear about peace right after a war starts.
const MIN_WAR_HOURS = 24.0
const TRUCE_AFTER_WAR = 7 * 24.0
const TRUCE_AFTER_ALLIANCE = 2 * 24.0

@export var world_map: WorldMap
@export var clock: GameClock

## Sent over the network and saved, one "status>side>side>hours" for every relation.
var relations := PackedStringArray():
	set(value):
		var known := _by_pair
		relations = value
		_by_pair = {}
		for text in relations:
			var relation := Relation.from_text(text, world_map)
			_by_pair[_get_key(relation.a, relation.b)] = relation
		changed.emit()
		for pair in _by_pair:
			_announce(known.get(pair), _by_pair[pair])

var _by_pair: Dictionary[String, Relation] = {}

class Relation:
	var status: Status
	var a: Team ## For a war, the attacker
	var b: Team
	var hours: float ## When it began, or for a truce when it ends

	func _init(new_status: Status, first: Team, second: Team, at_hours: float) -> void:
		status = new_status
		a = first
		b = second
		hours = at_hours

	static func from_text(text: String, map: WorldMap) -> Relation:
		var parts := text.split(">")
		return Relation.new(int(parts[0]) as Status, map.get_team(parts[1]), map.get_team(parts[2]), float(parts[3]))

	func to_text() -> String:
		return "%d>%s>%s>%.3f" % [status, a.id, b.id, hours]

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)

func is_at_war(a: Team, b: Team) -> bool:
	return _has_status(a, b, Status.WAR)

func is_in_truce(a: Team, b: Team) -> bool:
	return _has_status(a, b, Status.TRUCE)

func is_allied(a: Team, b: Team) -> bool:
	return _has_status(a, b, Status.ALLIANCE)

## Whether units may cross each other's land without a fight.
func has_passage(a: Team, b: Team) -> bool:
	return a == b or is_allied(a, b) or is_in_truce(a, b)

func get_enemies(team: Team) -> Array[Team]:
	return world_map.teams.filter(func(other: Team): return is_at_war(team, other))

func get_allies(team: Team) -> Array[Team]:
	return world_map.teams.filter(func(other: Team): return is_allied(team, other))

## Hours since a war or alliance began, or until a truce ends.
func get_hours(a: Team, b: Team) -> float:
	return absf(clock.hours - _by_pair[_get_key(a, b)].hours)

func can_declare_war(attacker: Team, defender: Team) -> bool:
	return attacker != null and defender != null and attacker != defender \
			and _get_key(attacker, defender) not in _by_pair

func can_make_peace(a: Team, b: Team) -> bool:
	return is_at_war(a, b) and get_hours(a, b) >= MIN_WAR_HOURS

## Not with an enemy, and not with an enemy of an ally.
func can_ally(a: Team, b: Team) -> bool:
	return can_declare_war(a, b) \
			and not get_allies(a).any(func(ally: Team): return is_at_war(ally, b)) \
			and not get_allies(b).any(func(ally: Team): return is_at_war(ally, a))

## Host only. Brings the defender's allies in too, except those allied with both.
func declare_war(attacker: Team, defender: Team) -> void:
	if not can_declare_war(attacker, defender):
		return
	var sides: Array[Relation] = [Relation.new(Status.WAR, attacker, defender, clock.hours)]
	for ally in get_allies(defender):
		if ally != attacker and not is_at_war(attacker, ally) and not is_allied(attacker, ally):
			sides.append(Relation.new(Status.WAR, attacker, ally, clock.hours))
	_set_relations(sides)

## Host only.
func make_peace(a: Team, b: Team) -> void:
	if is_at_war(a, b):
		_set_relations([Relation.new(Status.TRUCE, a, b, clock.hours + TRUCE_AFTER_WAR)])

## Host only.
func make_alliance(a: Team, b: Team) -> void:
	if can_ally(a, b):
		_set_relations([Relation.new(Status.ALLIANCE, a, b, clock.hours)])

## Host only.
func end_alliance(a: Team, b: Team) -> void:
	if is_allied(a, b):
		_set_relations([Relation.new(Status.TRUCE, a, b, clock.hours + TRUCE_AFTER_ALLIANCE)])

## Wars from before there was anything else, as "attacker>defender".
func load_old_wars(wars: PackedStringArray) -> void:
	relations = PackedStringArray(Array(wars).map(func(war: String): return "%d>%s>0" % [Status.WAR, war]))

func _on_clock_ticked(_hours: float) -> void:
	var is_over := func(relation: Relation): return relation.status == Status.TRUCE and relation.hours <= clock.hours
	if _by_pair.values().any(is_over):
		relations = _to_texts(_by_pair.values().filter(func(relation: Relation): return not is_over.call(relation)))

func _set_relations(new_relations: Array[Relation]) -> void:
	var updated := _by_pair.duplicate()
	for relation in new_relations:
		updated[_get_key(relation.a, relation.b)] = relation
	relations = _to_texts(updated.values())

func _to_texts(list: Array) -> PackedStringArray:
	return PackedStringArray(list.map(func(relation: Relation): return relation.to_text()))

func _announce(before: Relation, now: Relation) -> void:
	if before != null and before.status == now.status:
		return
	match now.status:
		Status.WAR:
			war_declared.emit(now.a, now.b)
		Status.ALLIANCE:
			alliance_made.emit(now.a, now.b)
		Status.TRUCE when before != null and before.status == Status.ALLIANCE:
			alliance_ended.emit(now.a, now.b)
		Status.TRUCE:
			peace_made.emit(now.a, now.b)

func _has_status(a: Team, b: Team, status: Status) -> bool:
	if a == null or b == null or a == b:
		return false
	var relation: Relation = _by_pair.get(_get_key(a, b))
	return relation != null and relation.status == status

func _get_key(a: Team, b: Team) -> String:
	return "%s|%s" % ([a.id, b.id] if a.id < b.id else [b.id, a.id])
