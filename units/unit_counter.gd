class_name UnitCounter
extends Node2D
## The piece on the map for a unit, or for a whole stack of them: box, count and health bar.
## UnitDisplay decides what it shows.

const BOX = Rect2(-14, -9, 28, 18)
const CLICK_MARGIN = 2.0
const HEALTH_BAR = Rect2(-14, 11, 28, 3)
const COUNT_SIZE = 14

var _color: Color
var _border_color: Color
var _count: int
var _health_fraction: float
var _is_selected: bool

func show_stack(color: Color, border_color: Color, count: int, health_fraction: float, is_selected: bool) -> void:
	visible = true
	# Snapped to what the bar can show, so a long fight doesn't redraw it all the time
	health_fraction = snappedf(health_fraction, 1.0 / HEALTH_BAR.size.x)
	if [color, border_color, count, health_fraction, is_selected] \
			!= [_color, _border_color, _count, _health_fraction, _is_selected]:
		_color = color
		_border_color = border_color
		_count = count
		_health_fraction = health_fraction
		_is_selected = is_selected
		queue_redraw()

func contains_point(point: Vector2) -> bool:
	return visible and BOX.grow(CLICK_MARGIN).has_point(to_local(point))

func _draw() -> void:
	if _is_selected:
		draw_rect(BOX.grow(4.0), Color.WHITE)
	draw_rect(BOX.grow(2.0), _border_color)
	draw_rect(BOX, _color)
	draw_string(ThemeDB.fallback_font, Vector2(BOX.position.x, 5.0), str(_count),
			HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x, COUNT_SIZE,
			Color.BLACK if _color.get_luminance() > 0.4 else Color.WHITE)
	if _health_fraction < 1.0:
		_draw_health_bar()

func _draw_health_bar() -> void:
	var filled := HEALTH_BAR
	filled.size.x *= _health_fraction
	draw_rect(HEALTH_BAR.grow(1.0), Color.BLACK)
	draw_rect(filled, Color.RED.lerp(Color.GREEN, _health_fraction))
