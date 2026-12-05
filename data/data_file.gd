class_name DataFile
extends RefCounted
## A JSON file someone can write by hand, like a map or a unit set. Keeps a list of
## everything that's wrong with it, in words that help fix it.

const FORMAT_VERSION = 1

## What's wrong with the file. Don't use it unless this is empty.
var errors := PackedStringArray()
## The original file, for saves and for players who join.
var text: String
var display_name: String

## Fills this in from a file's text.
func parse(file_text: String) -> void:
	text = file_text
	var json := JSON.new()
	if json.parse(file_text) != OK:
		errors.append("line %d: %s" % [json.get_error_line(), json.get_error_message()])
	elif not json.data is Dictionary:
		errors.append("the file has to be one { } object")
	elif int(get_field(json.data, "format", TYPE_FLOAT, 0.0, "the file")) != FORMAT_VERSION:
		errors.append("format has to be %d" % FORMAT_VERSION)
	else:
		display_name = get_field(json.data, "name", TYPE_STRING, null, "the file")
		_read(json.data)

## Override this to read the rest.
func _read(_data: Dictionary) -> void:
	pass

## Gets one value and checks its type. A null fallback means it's required.
func get_field(data: Dictionary, key: String, type: int, fallback: Variant, where: String) -> Variant:
	if data.has(key) and typeof(data[key]) == type:
		return data[key]
	if data.has(key) or fallback == null:
		errors.append("%s: '%s' is missing or not a %s" % [where, key, type_string(type)])
	return type_convert(fallback, type)

## Gets a list where every entry has to be a { } object.
func get_objects(data: Dictionary, key: String) -> Array:
	return get_field(data, key, TYPE_ARRAY, [], "the file").filter(func(entry: Variant):
		if not entry is Dictionary:
			errors.append("%s: every entry has to be a { } object" % key)
		return entry is Dictionary)

## Gets {name: number} with every value checked.
func get_numbers(data: Dictionary, key: String, where: String) -> Dictionary[String, float]:
	var numbers: Dictionary[String, float] = {}
	var raw: Dictionary = get_field(data, key, TYPE_DICTIONARY, {}, where)
	for id in raw:
		numbers[id] = get_field(raw, id, TYPE_FLOAT, 0.0, "%s, %s" % [where, key])
	return numbers

## Gets {commodity: amount}.
func get_amounts(data: Dictionary, key: String, where: String) -> Dictionary[Commodity, float]:
	var numbers := get_numbers(data, key, where)
	for id in numbers:
		if Commodity.find(id) == null:
			errors.append("%s: no commodity '%s'" % [where, id])
	return Commodity.to_amounts(numbers)
