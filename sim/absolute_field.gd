class_name AbsoluteField
extends RefCounted
## Combined field of all Karburátors: Faith gain rate per hex, in Faith per
## second. Rebuilt when a reactor changes, not every tick.

var _strength: Dictionary[Vector2i, float] = {}


func rebuild(map: HexMap, karburators: Array[Karburator]) -> void:
	_strength.clear()
	for karburator: Karburator in karburators:
		for hex: Vector2i in Hex.in_range(karburator.hex, karburator.type.field_radius):
			if not map.has_hex(hex):
				continue
			var strength: float = karburator.field_strength_at(hex)
			if strength <= 0.0:
				continue
			_strength[hex] = strength_at(hex) + strength


func strength_at(hex: Vector2i) -> float:
	if _strength.has(hex):
		return _strength[hex]
	return 0.0


## Hexes with non-zero strength.
func affected_hexes() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(_strength.keys())
	return result
