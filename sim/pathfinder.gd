class_name Pathfinder
extends RefCounted
## Shortest paths on the hex map via AStar2D (AStarGrid2D has no hexes).
## Each hex is a point, edges connect the six neighbors.

## Graph positions place every neighbor at distance exactly 1, so the
## Euclidean heuristic of AStar2D never overestimates.
const SQRT3_HALF: float = 0.8660254

var _astar: AStar2D = AStar2D.new()
var _ids: Dictionary[Vector2i, int] = {}
var _hexes: Array[Vector2i] = []


func _init(map: HexMap) -> void:
	for hex: Vector2i in map.hexes():
		var id: int = _hexes.size()
		_ids[hex] = id
		_hexes.append(hex)
		_astar.add_point(id, Vector2(hex.x + hex.y * 0.5, hex.y * SQRT3_HALF))
	for hex: Vector2i in _hexes:
		for neighbor: Vector2i in Hex.neighbors(hex):
			if _ids.has(neighbor) and _ids[hex] < _ids[neighbor]:
				_astar.connect_points(_ids[hex], _ids[neighbor])


## Hexes to walk through, start excluded, goal included.
## Empty if start equals goal or no path exists.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from == to or not _ids.has(from) or not _ids.has(to):
		return result
	var ids: PackedInt64Array = _astar.get_id_path(_ids[from], _ids[to])
	for i: int in range(1, ids.size()):
		result.append(_hexes[ids[i]])
	return result
