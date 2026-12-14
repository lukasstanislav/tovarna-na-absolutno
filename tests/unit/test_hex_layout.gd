extends GutTest
## Tests for view/hex_layout.gd - axial <-> pixel for the 32x32 pointy-top tile.


func test_origin_is_at_zero() -> void:
	assert_eq(HexLayout.hex_to_pixel(Vector2i.ZERO), Vector2.ZERO)


func test_east_neighbor_is_one_tile_right() -> void:
	assert_eq(HexLayout.hex_to_pixel(Vector2i(1, 0)), Vector2(32, 0))


func test_row_below_is_shifted_half_a_tile() -> void:
	assert_eq(HexLayout.hex_to_pixel(Vector2i(0, 1)), Vector2(16, 24))
	assert_eq(HexLayout.hex_to_pixel(Vector2i(-1, 1)), Vector2(-16, 24))


func test_round_trip_for_hex_centers() -> void:
	for hex: Vector2i in Hex.in_range(Vector2i(3, -2), 5):
		assert_eq(HexLayout.pixel_to_hex(HexLayout.hex_to_pixel(hex)), hex, "hex %s" % hex)


func test_points_inside_side_edges() -> void:
	assert_eq(HexLayout.pixel_to_hex(Vector2(15, 0)), Vector2i.ZERO)
	assert_eq(HexLayout.pixel_to_hex(Vector2(17, 0)), Vector2i(1, 0))
	assert_eq(HexLayout.pixel_to_hex(Vector2(-17, 0)), Vector2i(-1, 0))


func test_points_around_slanted_edge() -> void:
	# The NE edge runs from (0, -16) to (16, -8): at x = 8 it is at y = -12.
	assert_eq(HexLayout.pixel_to_hex(Vector2(8, -11)), Vector2i.ZERO)
	assert_eq(HexLayout.pixel_to_hex(Vector2(8, -13)), Vector2i(1, -1))
	# Mirror on the SW edge.
	assert_eq(HexLayout.pixel_to_hex(Vector2(-8, 11)), Vector2i.ZERO)
	assert_eq(HexLayout.pixel_to_hex(Vector2(-8, 13)), Vector2i(-1, 1))


func test_polygon_corners_have_two_to_one_slant() -> void:
	var points: PackedVector2Array = HexLayout.polygon(Vector2.ZERO)
	assert_eq(points.size(), 6)
	var slant: Vector2 = points[1] - points[0]
	assert_eq(slant, Vector2(16, 8))


func test_bounds_cover_whole_outlines() -> void:
	var hexes: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]
	assert_eq(HexLayout.bounds_of(hexes), Rect2(-16, -16, 64, 56))


func test_bounds_of_nothing_is_empty() -> void:
	assert_eq(HexLayout.bounds_of([] as Array[Vector2i]), Rect2())
