extends Label
## The latest wars, deals and captures.

const MAX_LINES = 7

@export var world_map: WorldMap
@export var diplomacy: Diplomacy
@export var negotiations: Negotiations
@export var clock: GameClock

var _lines := PackedStringArray()

func _ready() -> void:
	# Whatever happened before we got here isn't news
	await get_tree().create_timer(1.0).timeout
	diplomacy.war_declared.connect(func(attacker: Team, defender: Team):
		_add("%s declares war on %s" % [attacker.display_name, defender.display_name]))
	diplomacy.peace_made.connect(func(a: Team, b: Team):
		_add("%s and %s make peace" % [a.display_name, b.display_name]))
	diplomacy.alliance_made.connect(func(a: Team, b: Team):
		_add("%s and %s are now allies" % [a.display_name, b.display_name]))
	diplomacy.alliance_ended.connect(func(a: Team, b: Team):
		_add("%s and %s end their alliance" % [a.display_name, b.display_name]))
	negotiations.refused.connect(func(by: Team): _add("%s turns down your offer" % by.display_name))
	for city in world_map.cities:
		city.owner_changed.connect(_on_city_owner_changed)

func _on_city_owner_changed(city: City) -> void:
	if city.owner_team != null:
		_add("%s takes %s" % [city.owner_team.display_name, city.display_name])

func _add(line: String) -> void:
	_lines.append("%s  %s" % [GameClock.format_time(clock.hours), line])
	_lines = _lines.slice(-MAX_LINES)
	text = "\n".join(_lines)
