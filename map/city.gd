class_name City
extends Node2D
## A city on the map. Knows who owns it, what it makes and where its roads lead.

signal owner_changed(city: City)

const RADIUS = 16.0
const CLICK_RADIUS = 20.0
const NEUTRAL_COLOR = Color.GRAY
## Share of its normal output a city gives to anyone but its homeland.
const OCCUPIED_OUTPUT = 0.25

@export var display_name: String = ""
## Leave empty for a neutral city. Whoever starts with a city has it as homeland.
@export var owner_team: Team:
	set(value):
		if owner_team == value:
			return
		owner_team = value
		queue_redraw()
		owner_changed.emit(self)
## Roads go both ways, so each one only needs to be listed on one of its cities.
@export var roads_to: Array[City] = []
@export var output_per_day: Dictionary[Commodity, float] = {}
@export var production: CityProduction

var homeland_team: Team
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()

## Sent over the network in place of `owner_team`. Empty for neutral.
var owner_team_path: String:
	get:
		return owner_team.resource_path if owner_team else ""
	set(value):
		owner_team = null if value.is_empty() else load(value) as Team

func _ready() -> void:
	homeland_team = owner_team

func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, owner_team.city_color if owner_team else NEUTRAL_COLOR)
	if is_selected:
		draw_arc(Vector2.ZERO, RADIUS + 5.0, 0.0, TAU, 48, Color.WHITE, 2.0, true)

func contains_point(point: Vector2) -> bool:
	return global_position.distance_to(point) <= CLICK_RADIUS

func is_occupied() -> bool:
	return owner_team != homeland_team

func can_build_units(team: Team) -> bool:
	return owner_team == team and not is_occupied()

## What the current owner really gets out of it.
func get_income_per_day(commodity: Commodity) -> float:
	var output: float = output_per_day.get(commodity, 0.0)
	return output * OCCUPIED_OUTPUT if is_occupied() else output

func save_state() -> Dictionary:
	return {"owner": owner_team_path, "production": production.save_state()}

func load_state(state: Dictionary) -> void:
	owner_team_path = state["owner"]
	production.load_state(state["production"])
