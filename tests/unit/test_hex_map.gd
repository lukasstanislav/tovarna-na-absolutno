extends GutTest
## Tests for sim/hex_map.gd - rectangular odd-r map in axial coordinates.


func test_size_is_width_times_height() -> void:
	assert_eq(HexMap.new(7, 5).size(), 35)


func test_offset_to_axial_shifts_every_second_row() -> void:
	assert_eq(HexMap.offset_to_axial(Vector2i(0, 0)), Vector2i(0, 0))
	assert_eq(HexMap.offset_to_axial(Vector2i(0, 1)), Vector2i(0, 1))
	assert_eq(HexMap.offset_to_axial(Vector2i(0, 2)), Vector2i(-1, 2))
	assert_eq(HexMap.offset_to_axial(Vector2i(3, 3)), Vector2i(2, 3))


func test_rows_line_up_on_screen() -> void:
	# The first hex of every even row sits at x = 0, odd rows at x = 16.
	for row: int in 6:
		var first: Vector2i = HexMap.offset_to_axial(Vector2i(0, row))
		var expected_x: float = 16.0 if row % 2 == 1 else 0.0
		assert_eq(HexLayout.hex_to_pixel(first).x, expected_x, "row %d" % row)


func test_has_corner_hexes() -> void:
	var map: HexMap = HexMap.new(4, 3)
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 2), Vector2i(3, 2)]:
		assert_true(map.has_hex(HexMap.offset_to_axial(cell)), "cell %s" % cell)


func test_excludes_hexes_outside() -> void:
	var map: HexMap = HexMap.new(4, 3)
	assert_false(map.has_hex(Vector2i(-1, 0)))
	assert_false(map.has_hex(Vector2i(4, 0)))
	assert_false(map.has_hex(Vector2i(0, -1)))
	assert_false(map.has_hex(Vector2i(0, 3)))
