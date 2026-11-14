class_name Team
extends Resource
## One side in the war, run by a person or the AI. Make a new .tres from this to add
## a faction, then list it in a map's `teams`.
## Teams are compared by reference, so always use the shared .tres files.

@export var display_name: String = ""
@export var city_color: Color = Color.WHITE
@export var unit_color: Color = Color.WHITE
## What this team can build.
@export var unit_types: Array[UnitType] = []
