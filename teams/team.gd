class_name Team
extends RefCounted
## One nation in the war, run by a person or the AI. Comes from the map.

var id: String
var display_name: String
var color: Color
## What this team can build.
var unit_types: Array[UnitType] = []
## What this team calls them, like "Leclerc" for a tank.
var unit_names: Dictionary[UnitType, String] = {}
