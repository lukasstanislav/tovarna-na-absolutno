extends GutTest
## Tests for Karburator.field_strength_at and AbsoluteField.

var _type: KarburatorType
var _map: HexMap


func before_each() -> void:
	_type = KarburatorType.new()
	_type.peak_faith_rate = 0.2
	_type.field_radius = 4
	_map = HexMap.new(30, 30)


func _center() -> Vector2i:
	return _map.center()


# --- Single reactor ---

func test_strength_at_reactor_is_peak() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	assert_almost_eq(k.field_strength_at(_center()), 0.2, 0.0001)


func test_strength_falls_linearly() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	# Radius 4: steps of 1/5 of peak per hex.
	for distance: int in range(0, 5):
		var hex: Vector2i = _center() + Vector2i(distance, 0)
		assert_almost_eq(k.field_strength_at(hex), 0.2 * (1.0 - distance / 5.0), 0.0001, "distance %d" % distance)


func test_edge_ring_is_still_affected() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	assert_gt(k.field_strength_at(_center() + Vector2i(4, 0)), 0.0)


func test_beyond_radius_is_zero() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	assert_eq(k.field_strength_at(_center() + Vector2i(5, 0)), 0.0)


func test_output_scales_strength() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	k.output = 0.5
	assert_almost_eq(k.field_strength_at(_center()), 0.1, 0.0001)


func test_stopped_reactor_has_no_field() -> void:
	var k: Karburator = Karburator.new(_type, _center())
	k.running = false
	assert_eq(k.field_strength_at(_center()), 0.0)


# --- Combined field ---

func test_field_covers_range_of_one_reactor() -> void:
	var field: AbsoluteField = AbsoluteField.new()
	field.rebuild(_map, [Karburator.new(_type, _center())] as Array[Karburator])
	assert_eq(field.affected_hexes().size(), 61)  # 3*4*5+1


func test_overlapping_fields_add_up() -> void:
	var a: Karburator = Karburator.new(_type, _center())
	var b: Karburator = Karburator.new(_type, _center() + Vector2i(2, 0))
	var field: AbsoluteField = AbsoluteField.new()
	field.rebuild(_map, [a, b] as Array[Karburator])
	var between: Vector2i = _center() + Vector2i(1, 0)
	assert_almost_eq(field.strength_at(between), a.field_strength_at(between) + b.field_strength_at(between), 0.0001)


func test_field_is_clipped_to_map() -> void:
	var corner: Vector2i = HexMap.offset_to_axial(Vector2i(0, 0))
	var field: AbsoluteField = AbsoluteField.new()
	field.rebuild(_map, [Karburator.new(_type, corner)] as Array[Karburator])
	for hex: Vector2i in field.affected_hexes():
		assert_true(_map.has_hex(hex), "hex %s" % hex)
	assert_lt(field.affected_hexes().size(), 61)


func test_rebuild_clears_old_values() -> void:
	var field: AbsoluteField = AbsoluteField.new()
	field.rebuild(_map, [Karburator.new(_type, _center())] as Array[Karburator])
	field.rebuild(_map, [] as Array[Karburator])
	assert_eq(field.strength_at(_center()), 0.0)
	assert_eq(field.affected_hexes().size(), 0)


func test_unaffected_hex_is_zero() -> void:
	assert_eq(AbsoluteField.new().strength_at(Vector2i(3, 3)), 0.0)
