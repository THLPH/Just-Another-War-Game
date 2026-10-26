class_name UnitCounter
extends Node2D
## The unit's piece on the map: box, selection outline and health bar.
## Move this node (not the unit) to nudge how a unit looks without moving it for real.

const BOX = Rect2(-10, -10, 20, 20)
const CLICK_MARGIN = 2.0
const HEALTH_BAR = Rect2(-10, 14, 20, 4)

var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()
var health_fraction: float = 1.0:
	set(value):
		health_fraction = value
		queue_redraw()

func _draw() -> void:
	draw_rect(BOX, color)
	draw_rect(BOX, Color.BLACK, false, 2.0)
	if is_selected:
		draw_rect(BOX.grow(2.0), Color.WHITE, false, 2.0)
	if health_fraction < 1.0:
		_draw_health_bar()

func _draw_health_bar() -> void:
	var filled := HEALTH_BAR
	filled.size.x *= health_fraction
	draw_rect(HEALTH_BAR.grow(1.0), Color.BLACK)
	draw_rect(filled, Color.RED.lerp(Color.GREEN, health_fraction))

func contains_point(point: Vector2) -> bool:
	return BOX.grow(CLICK_MARGIN).has_point(to_local(point))
