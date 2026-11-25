class_name IconScaler
extends Node
## Keeps cities and units readable at any zoom.

@export var camera: MapCamera
@export var world_map: WorldMap
@export var roster: UnitRoster

func _ready() -> void:
	camera.zoom_changed.connect(_update_all)
	roster.unit_added.connect(_update)
	_update_all()

func _update_all() -> void:
	for city in world_map.cities:
		_update(city)
		city.is_name_shown = city.is_capital or camera.zoom.x >= MapCamera.ICON_SHRINK_ZOOM
	for unit in roster.units:
		_update(unit)

func _update(icon: Node2D) -> void:
	icon.scale = Vector2.ONE * camera.get_icon_scale()
