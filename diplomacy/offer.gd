class_name Offer
extends RefCounted
## One nation's proposal to another. Peace can come with cities changing hands.

enum Kind { PEACE, ALLIANCE }

var kind: Kind
var from: Team
var to: Team
## Cities the sender hands over, and cities it wants in return.
var given: Array[City] = []
var demanded: Array[City] = []
var sent_at: float = 0.0

func _init(offer_kind: Kind, sender: Team, recipient: Team) -> void:
	kind = offer_kind
	from = sender
	to = recipient

## Null if it makes no sense, which can happen with one from another player.
static func from_state(state: Array, world_map: WorldMap) -> Offer:
	if state.size() != 6 or not state[0] in Kind.values():
		return null
	var offer := Offer.new(state[0], world_map.get_team(str(state[1])), world_map.get_team(str(state[2])))
	for i in 2:
		if not state[3 + i] is PackedStringArray:
			return null
		for id: String in state[3 + i]:
			(offer.given if i == 0 else offer.demanded).append(world_map.get_city(id))
	offer.sent_at = float(state[5])
	return offer

func to_state() -> Array:
	return [kind, from.id, to.id, _get_ids(given), _get_ids(demanded), sent_at]

## Whether it can still go through the way it's written.
func is_valid(diplomacy: Diplomacy) -> bool:
	if from == null or to == null or from == to:
		return false
	if kind == Kind.ALLIANCE:
		return given.is_empty() and demanded.is_empty() and diplomacy.can_ally(from, to)
	return diplomacy.can_make_peace(from, to) \
			and given.all(func(city: City): return city != null and city.owner_team == from) \
			and demanded.all(func(city: City): return city != null and city.owner_team == to)

func is_same_talk(other: Offer) -> bool:
	return kind == other.kind and from == other.from and to == other.to

func _get_ids(cities: Array[City]) -> PackedStringArray:
	return PackedStringArray(cities.map(func(city: City): return city.name))
