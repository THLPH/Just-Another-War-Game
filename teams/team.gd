class_name Team
extends Resource
## One side in the war. Make a new .tres from this to add a faction.
## Teams are compared by reference, so always use the shared .tres files.

@export var display_name: String = ""
@export var city_color: Color = Color.WHITE
@export var unit_color: Color = Color.WHITE
