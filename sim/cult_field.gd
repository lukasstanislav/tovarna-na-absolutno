class_name CultField
extends RefCounted
## Faith pressure of all cults per hex, in Faith per second. Grows with
## members and falls linearly with distance from each shrine. Rebuilt when
## membership changes, not every tick.

var _strength: Dictionary[Vector2i, float] = {}


func rebuild(map: HexMap, cults: Array[Cult], members: Dictionary[Cult, int], rules: CultRules) -> void:
	_strength.clear()
	for cult: Cult in cults:
		var peak: float = minf(members.get(cult, 0) * rules.pressure_per_member, rules.max_pressure)
		if peak <= 0.0:
			continue
		for hex: Vector2i in Hex.in_range(cult.shrine, rules.pressure_radius):
			if not map.has_hex(hex):
				continue
			var distance: int = Hex.distance(cult.shrine, hex)
			var strength: float = peak * (1.0 - float(distance) / float(rules.pressure_radius + 1))
			_strength[hex] = strength_at(hex) + strength


func strength_at(hex: Vector2i) -> float:
	if _strength.has(hex):
		return _strength[hex]
	return 0.0


func affected_hexes() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(_strength.keys())
	return result
