extends Label
## The latest wars and captures.

const MAX_LINES = 7

@export var world_map: WorldMap
@export var diplomacy: Diplomacy
@export var clock: GameClock

var _lines := PackedStringArray()

func _ready() -> void:
	# Whatever happened before we got here isn't news
	await get_tree().create_timer(1.0).timeout
	diplomacy.war_declared.connect(func(attacker: Team, defender: Team):
		_add("%s declares war on %s" % [attacker.display_name, defender.display_name]))
	for city in world_map.cities:
		city.owner_changed.connect(_on_city_owner_changed)

func _on_city_owner_changed(city: City) -> void:
	if city.owner_team != null:
		_add("%s takes %s" % [city.owner_team.display_name, city.display_name])

func _add(line: String) -> void:
	_lines.append("%s  %s" % [GameClock.format_time(clock.hours), line])
	_lines = _lines.slice(-MAX_LINES)
	text = "\n".join(_lines)
