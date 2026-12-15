class_name UnitCounter
extends Node2D
## The piece on the map for a unit, or for a whole stack of them: box, kind, count and
## health bar, with a mark in the corner when supplies are running down.
## UnitDisplay decides what it shows.

const BOX = Rect2(-18, -9, 36, 18)
const CLICK_MARGIN = 2.0
const HEALTH_BAR = Rect2(-18, 11, 36, 3)
const COUNT_SIZE = 14
const LOW_SUPPLY_COLOR = Color(1.0, 0.6, 0.1)

var _color: Color
var _border_color: Color
var _label: String
var _health_fraction: float
var _is_low_on_supply: bool
var _is_selected: bool

func show_stack(color: Color, border_color: Color, symbol: String, count: int,
		health_fraction: float, is_low_on_supply: bool, is_selected: bool) -> void:
	visible = true
	# Snapped to what the bar can show, so a long fight doesn't redraw it all the time
	health_fraction = snappedf(health_fraction, 1.0 / HEALTH_BAR.size.x)
	var label := "%s %d" % [symbol, count]
	if [color, border_color, label, health_fraction, is_low_on_supply, is_selected] \
			!= [_color, _border_color, _label, _health_fraction, _is_low_on_supply, _is_selected]:
		_color = color
		_border_color = border_color
		_label = label
		_health_fraction = health_fraction
		_is_low_on_supply = is_low_on_supply
		_is_selected = is_selected
		queue_redraw()

func contains_point(point: Vector2) -> bool:
	return visible and BOX.grow(CLICK_MARGIN).has_point(to_local(point))

func _draw() -> void:
	if _is_selected:
		draw_rect(BOX.grow(4.0), Color.WHITE)
	draw_rect(BOX.grow(2.0), _border_color)
	draw_rect(BOX, _color)
	draw_string(ThemeDB.fallback_font, Vector2(BOX.position.x, 5.0), _label,
			HORIZONTAL_ALIGNMENT_CENTER, BOX.size.x, COUNT_SIZE,
			Color.BLACK if _color.get_luminance() > 0.4 else Color.WHITE)
	if _is_low_on_supply:
		var corner := Vector2(BOX.end.x, BOX.position.y)
		draw_circle(corner, 6.0, Color.BLACK)
		draw_circle(corner, 4.5, LOW_SUPPLY_COLOR)
	if _health_fraction < 1.0:
		_draw_health_bar()

func _draw_health_bar() -> void:
	var filled := HEALTH_BAR
	filled.size.x *= _health_fraction
	draw_rect(HEALTH_BAR.grow(1.0), Color.BLACK)
	draw_rect(filled, Color.RED.lerp(Color.GREEN, _health_fraction))
