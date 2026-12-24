class_name City
extends Node2D
## A city on the map. Knows who owns it, what it makes and where its roads lead.

signal owner_changed(city: City)

const RADIUS = 6.0
const CAPITAL_RADIUS = 8.0
const CLICK_RADIUS = 13.0
const NEUTRAL_COLOR = Color.GRAY
const NAME_SIZE = 13
const CUT_OFF_COLOR = Color(1.0, 0.6, 0.1)
## Share of its normal output a city gives to anyone but its homeland.
const OCCUPIED_OUTPUT = 0.25

@export var production: CityProduction

var display_name: String
var is_capital: bool
var population: int
var output_per_day: Dictionary[Commodity, float] = {}
var neighbors: Array[City] = []
## Whoever has it when the war starts, or null for a neutral city.
var homeland_team: Team
## The land around it, or null.
var region: Land

var owner_team: Team:
	set(value):
		if owner_team == value:
			return
		owner_team = value
		if region != null:
			region.color = _get_color()
		queue_redraw()
		owner_changed.emit(self)
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()
## Set by SupplyNetwork when its owner can't get supplies here.
var is_cut_off: bool = false:
	set(value):
		if is_cut_off != value:
			is_cut_off = value
			queue_redraw()
var is_name_shown: bool = true:
	set(value):
		if is_name_shown != value:
			is_name_shown = value
			queue_redraw()

## Sent over the network in place of `owner_team`. Empty for neutral.
var owner_id: String:
	get:
		return owner_team.id if owner_team else ""
	set(value):
		owner_team = _world_map.get_team(value)

var _world_map: WorldMap

func setup(data: MapData.CityData, world_map: WorldMap) -> void:
	_world_map = world_map
	name = data.id
	position = data.position
	display_name = data.display_name
	is_capital = data.is_capital
	population = data.population
	output_per_day = data.output_per_day
	homeland_team = data.team
	production.unit_set = world_map.unit_set
	owner_team = data.team

func _draw() -> void:
	var radius := CAPITAL_RADIUS if is_capital else RADIUS
	if is_cut_off:
		draw_circle(Vector2.ZERO, radius + 5.0, CUT_OFF_COLOR)
	draw_circle(Vector2.ZERO, radius + 2.0, Color.WHITE if is_selected else Color.BLACK)
	draw_circle(Vector2.ZERO, radius, _get_color().lightened(0.3))
	if is_capital:
		draw_circle(Vector2.ZERO, 3.0, Color.BLACK)
	if is_selected:
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 32, Color.WHITE, 2.0, true)
	if is_name_shown or is_selected:
		_draw_name(radius)

func _draw_name(radius: float) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var corner := Vector2(-width / 2.0, radius + 4.0 + NAME_SIZE)
	draw_string_outline(font, corner, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, 4, Color(0, 0, 0, 0.7))
	draw_string(font, corner, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE)

func contains_point(point: Vector2) -> bool:
	return to_local(point).length() <= CLICK_RADIUS

func is_occupied() -> bool:
	return owner_team != homeland_team

func can_build_units(team: Team) -> bool:
	return owner_team == team and not is_occupied()

## What the current owner really gets out of it.
func get_income_per_day(commodity: Commodity) -> float:
	return output_per_day.get(commodity, 0.0) * _get_output_share(owner_team)

## Everything a team would get out of it per day, added up.
func get_output_for(team: Team) -> float:
	var output := 0.0
	for commodity in output_per_day:
		output += output_per_day[commodity]
	return output * _get_output_share(team)

func save_state() -> Dictionary:
	return {"owner": owner_id, "production": production.save_state()}

func load_state(state: Dictionary) -> void:
	owner_id = state["owner"]
	production.load_state(state["production"])

func _get_output_share(team: Team) -> float:
	return 1.0 if team == homeland_team else OCCUPIED_OUTPUT

func _get_color() -> Color:
	return owner_team.color if owner_team else NEUTRAL_COLOR
