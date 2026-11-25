class_name Land
extends Node2D
## A piece of land in one color: a city's region, or scenery.

const BORDER_COLOR = Color(0.0, 0.0, 0.0, 0.35)

var outlines: Array = []
var color: Color:
	set(value):
		if color != value:
			color = value
			queue_redraw()

func _init(land_outlines: Array, land_color: Color) -> void:
	outlines = land_outlines
	color = land_color

func _draw() -> void:
	for outline: PackedVector2Array in outlines:
		if outline.size() >= 3:
			draw_colored_polygon(outline, color)
			draw_polyline(outline + PackedVector2Array([outline[0]]), BORDER_COLOR, -1.0)
