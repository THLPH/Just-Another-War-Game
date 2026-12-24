class_name Negotiations
extends Node
## Delivers offers and carries them out. The AI answers right away, players get theirs in
## the UI and can take their time.

signal local_offers_changed
signal refused(by: Team)

const OFFER_LASTS_HOURS = 48.0
## How long the AI waits before bothering someone who said no.
const ASK_AGAIN_HOURS = 72.0

@export var world_map: WorldMap
@export var diplomacy: Diplomacy
@export var seats: Seats
@export var clock: GameClock
@export var negotiator: Negotiator

## Offers waiting for the player on this machine.
var local_offers: Array[Offer] = []

# Host only
var _pending: Array[Offer] = []
var _refusals: Array[Offer] = [] # Recent ones, sent_at is when they were turned down

func _ready() -> void:
	clock.ticked.connect(_on_clock_ticked)
	seats.player_seated.connect(_send_offers_to)

## Host only.
func send(offer: Offer) -> void:
	if not offer.is_valid(diplomacy):
		return
	offer.sent_at = clock.hours
	if seats.is_ai_run(offer.to):
		_answer(offer, negotiator.would_accept(offer))
	else:
		_pending = _pending.filter(func(other: Offer): return not other.is_same_talk(offer))
		_pending.append(offer)
		_send_offers_to(offer.to)

## Host only. Answers the waiting offer of this kind from `from`.
func answer(team: Team, from: Team, kind: Offer.Kind, is_accepted: bool) -> void:
	for offer in _pending:
		if offer.to == team and offer.from == from and offer.kind == kind:
			_pending.erase(offer)
			_send_offers_to(team)
			_answer(offer, is_accepted)
			return

## Host only. Whether an offer like this one is waiting or was turned down recently.
func is_too_soon(offer: Offer) -> bool:
	return (_pending + _refusals).any(offer.is_same_talk)

func save_state() -> Array:
	return _pending.map(func(offer: Offer): return offer.to_state())

func load_state(state: Array) -> void:
	_pending.assign(state.map(func(entry: Array): return Offer.from_state(entry, world_map)))

func _answer(offer: Offer, is_accepted: bool) -> void:
	if not is_accepted:
		offer.sent_at = clock.hours
		_refusals.append(offer)
		var player := seats.get_player_of(offer.from)
		if player != 0:
			_report_refusal.rpc_id(player, offer.to.id)
	elif offer.is_valid(diplomacy):
		_carry_out(offer)

func _carry_out(offer: Offer) -> void:
	if offer.kind == Offer.Kind.ALLIANCE:
		diplomacy.make_alliance(offer.from, offer.to)
		return
	diplomacy.make_peace(offer.from, offer.to) # First, so nobody recaptures anything
	for city in offer.given:
		_hand_over(city, offer.to)
	for city in offer.demanded:
		_hand_over(city, offer.from)

func _hand_over(city: City, to: Team) -> void:
	city.owner_team = to
	city.production.clear()

func _on_clock_ticked(_hours: float) -> void:
	_refusals = _refusals.filter(func(offer: Offer): return clock.hours - offer.sent_at < ASK_AGAIN_HOURS)
	for offer in _pending.duplicate():
		if clock.hours - offer.sent_at > OFFER_LASTS_HOURS or not offer.is_valid(diplomacy):
			_pending.erase(offer)
			_send_offers_to(offer.to)

func _send_offers_to(team: Team) -> void:
	var player := seats.get_player_of(team)
	if player != 0:
		var offers := _pending.filter(func(offer: Offer): return offer.to == team)
		_set_local_offers.rpc_id(player, offers.map(func(offer: Offer): return offer.to_state()))

@rpc("authority", "call_local", "reliable")
func _set_local_offers(states: Array) -> void:
	local_offers.assign(states.map(func(state: Array): return Offer.from_state(state, world_map)))
	local_offers_changed.emit()

@rpc("authority", "call_local", "reliable")
func _report_refusal(team_id: String) -> void:
	refused.emit(world_map.get_team(team_id))
