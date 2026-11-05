class_name City
extends Node2D
## A city on the map. Knows who owns it and which cities its roads lead to.

signal owner_changed(city: City)

const RADIUS = 16.0
const CLICK_RADIUS = 20.0
const NEUTRAL_COLOR = Color.GRAY

@export var display_name: String = ""
## Leave empty for a neutral city.
@export var owner_team: Team:
	set(value):
		if owner_team == value:
			return
		owner_team = value
		queue_redraw()
		owner_changed.emit(self)
## Roads go both ways, so each one only needs to be listed on one of its cities.
@export var roads_to: Array[City] = []

## Sent over the network in place of `owner_team`. Empty for neutral.
var owner_team_path: String:
	get:
		return owner_team.resource_path if owner_team else ""
	set(value):
		owner_team = null if value.is_empty() else load(value) as Team

func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS, owner_team.city_color if owner_team else NEUTRAL_COLOR)

func contains_point(point: Vector2) -> bool:
	return global_position.distance_to(point) <= CLICK_RADIUS
