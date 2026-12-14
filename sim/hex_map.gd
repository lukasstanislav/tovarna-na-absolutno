class_name HexMap
extends RefCounted
## The playable hex grid. Rectangular on screen: `height` rows of `width` hexes,
## odd rows shifted half a hex right (pointy-top "odd-r" layout).
## Stored in axial coordinates so all Hex math applies directly.

var width: int
var height: int
var _cells: Dictionary[Vector2i, bool] = {}


func _init(p_width: int, p_height: int) -> void:
	width = p_width
	height = p_height
	for row: int in height:
		for col: int in width:
			_cells[offset_to_axial(Vector2i(col, row))] = true


## Converts (column, row) to axial. Each row down shifts q back by half a step.
static func offset_to_axial(cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x - (cell.y >> 1), cell.y)


## Hex closest to the middle of the map.
func center() -> Vector2i:
	return offset_to_axial(Vector2i(width >> 1, height >> 1))


func has_hex(hex: Vector2i) -> bool:
	return _cells.has(hex)


func hexes() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(_cells.keys())
	return result


func size() -> int:
	return _cells.size()
