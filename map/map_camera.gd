class_name MapCamera
extends Camera2D
## Mouse wheel zooms, middle mouse drags, WASD and arrows scroll.

signal zoom_changed

const ZOOM_STEP = 1.15
const MAX_ZOOM = 3.0
const SCROLL_SPEED = 900.0 ## Pixels per second
const MARGIN = 0.15 ## Empty space around the map, as a share of its size
## Icons keep their size on screen down to this zoom, then shrink so they don't pile up.
const ICON_SHRINK_ZOOM = 0.45

@export var world_map: WorldMap

var _bounds: Rect2
var _min_zoom: float

func _ready() -> void:
	var map_bounds := world_map.get_bounds()
	_bounds = map_bounds.grow(maxf(map_bounds.size.x, map_bounds.size.y) * MARGIN)
	var fit := get_viewport_rect().size / _bounds.size
	_min_zoom = minf(minf(fit.x, fit.y), 1.0)
	position = _bounds.get_center()
	_set_zoom(_min_zoom)

func focus(point: Vector2, at_zoom: float) -> void:
	position = point
	_set_zoom(at_zoom)

## What to scale things by that should stay readable at any zoom.
func get_icon_scale() -> float:
	return 1.0 / maxf(zoom.x, ICON_SHRINK_ZOOM)

func _process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	direction.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if direction != Vector2.ZERO:
		_move_by(direction.limit_length() * SCROLL_SPEED * delta / zoom.x)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_move_by(-event.relative / zoom.x)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at_mouse(ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at_mouse(1.0 / ZOOM_STEP)

# Keeps the spot under the mouse where it is
func _zoom_at_mouse(factor: float) -> void:
	var from_center := get_viewport().get_mouse_position() - get_viewport_rect().size / 2.0
	var before := from_center / zoom.x
	_set_zoom(zoom.x * factor)
	_move_by(before - from_center / zoom.x)

func _move_by(offset_on_map: Vector2) -> void:
	position = (position + offset_on_map).clamp(_bounds.position, _bounds.end)

func _set_zoom(value: float) -> void:
	zoom = Vector2.ONE * clampf(value, _min_zoom, MAX_ZOOM)
	zoom_changed.emit()
