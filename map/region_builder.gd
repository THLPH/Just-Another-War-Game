class_name RegionBuilder
## Splits a nation's land between its cities, every spot going to the closest one.

## Splitting can leave slivers behind that are too thin to draw.
const MIN_AREA = 4.0

static func split(outlines: Array, cities: Array[City]) -> Dictionary[City, Array]:
	var regions: Dictionary[City, Array] = {}
	for city in cities:
		regions[city] = []
		for outline in outlines:
			if cities.size() == 1:
				regions[city].append(outline)
			else:
				var pieces := Geometry2D.intersect_polygons(outline, _get_cell(city, cities, _get_bounds(outline)))
				regions[city].append_array(pieces.filter(func(piece: PackedVector2Array):
					return _get_area(piece) >= MIN_AREA))
	return regions

# The part of `bounds` that's closer to this city than to any other
static func _get_cell(city: City, cities: Array[City], bounds: Rect2) -> PackedVector2Array:
	var cell := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
			bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	for other in cities:
		if other != city:
			var middle := (city.position + other.position) / 2.0
			cell = _cut(cell, middle, city.position.direction_to(other.position))
	return cell

# Cuts off everything past `middle` in the given direction
static func _cut(cell: PackedVector2Array, middle: Vector2, direction: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in cell.size():
		var a := cell[i]
		var b := cell[(i + 1) % cell.size()]
		var a_depth := (a - middle).dot(direction)
		var b_depth := (b - middle).dot(direction)
		if a_depth <= 0.0:
			result.append(a)
		if (a_depth < 0.0 and b_depth > 0.0) or (a_depth > 0.0 and b_depth < 0.0):
			result.append(a.lerp(b, a_depth / (a_depth - b_depth)))
	return result

static func _get_bounds(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	return bounds.grow(10.0)

static func _get_area(outline: PackedVector2Array) -> float:
	var doubled := 0.0
	for i in outline.size():
		doubled += outline[i].cross(outline[(i + 1) % outline.size()])
	return absf(doubled) / 2.0
