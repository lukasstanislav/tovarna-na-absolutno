extends GutTest
## Tests for sim/hex.gd - axial hex coordinates (pointy-top).

const CENTER: Vector2i = Vector2i(2, -3)


func _hex_count_in_range(radius: int) -> int:
	return 3 * radius * (radius + 1) + 1


func _has_duplicates(hexes: Array[Vector2i]) -> bool:
	var seen: Dictionary[Vector2i, bool] = {}
	for hex: Vector2i in hexes:
		if seen.has(hex):
			return true
		seen[hex] = true
	return false


# --- Neighbors ---

func test_neighbors_returns_six_hexes() -> void:
	var result: Array[Vector2i] = Hex.neighbors(CENTER)
	assert_eq(result.size(), 6)
	assert_false(_has_duplicates(result), "neighbors must be unique")


func test_neighbors_are_all_at_distance_one() -> void:
	for hex: Vector2i in Hex.neighbors(CENTER):
		assert_eq(Hex.distance(CENTER, hex), 1, "neighbor %s" % hex)


func test_neighbor_directions_are_in_fixed_order() -> void:
	# E, NE, NW, W, SW, SE - ring() depends on this order.
	var expected: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
	]
	assert_eq(Hex.neighbors(Vector2i.ZERO), expected)
	for i: int in 6:
		assert_eq(Hex.neighbor(Vector2i.ZERO, i), expected[i], "direction %d" % i)


func test_neighbor_direction_wraps() -> void:
	assert_eq(Hex.neighbor(CENTER, 6), Hex.neighbor(CENTER, 0))
	assert_eq(Hex.neighbor(CENTER, -1), Hex.neighbor(CENTER, 5))


# --- Distance ---

func test_distance_to_self_is_zero() -> void:
	assert_eq(Hex.distance(CENTER, CENTER), 0)


func test_distance_is_symmetric() -> void:
	var a: Vector2i = Vector2i(-4, 7)
	var b: Vector2i = Vector2i(3, -1)
	assert_eq(Hex.distance(a, b), Hex.distance(b, a))


func test_distance_along_axis() -> void:
	assert_eq(Hex.distance(Vector2i.ZERO, Vector2i(5, 0)), 5)
	assert_eq(Hex.distance(Vector2i.ZERO, Vector2i(0, -4)), 4)
	assert_eq(Hex.distance(Vector2i.ZERO, Vector2i(3, -3)), 3)


func test_distance_diagonal() -> void:
	# (2, 1) is not on a straight line: 2 steps E + 1 step SE.
	assert_eq(Hex.distance(Vector2i.ZERO, Vector2i(2, 1)), 3)
	# (3, -1): 2 steps E + 1 step NE.
	assert_eq(Hex.distance(Vector2i.ZERO, Vector2i(3, -1)), 3)


func test_distance_with_negative_coordinates() -> void:
	assert_eq(Hex.distance(Vector2i(-2, 1), Vector2i(1, -3)), 4)
	assert_eq(Hex.distance(Vector2i(-5, -5), Vector2i(-5, -5)), 0)


# --- Range (all hexes within radius, used for the Faith field) ---

func test_range_zero_contains_only_center() -> void:
	assert_eq(Hex.in_range(CENTER, 0), [CENTER] as Array[Vector2i])


func test_range_count_matches_formula() -> void:
	# A range of radius n holds 3n(n+1)+1 hexes.
	for radius: int in 6:
		assert_eq(Hex.in_range(CENTER, radius).size(), _hex_count_in_range(radius), "radius %d" % radius)


func test_range_contains_no_duplicates() -> void:
	assert_false(_has_duplicates(Hex.in_range(CENTER, 4)))


func test_range_all_within_radius() -> void:
	var radius: int = 4
	for hex: Vector2i in Hex.in_range(CENTER, radius):
		assert_lte(Hex.distance(CENTER, hex), radius, "hex %s" % hex)


func test_range_negative_radius_is_empty() -> void:
	assert_eq(Hex.in_range(CENTER, -1).size(), 0)


# --- Ring (hexes at exactly radius n) ---

func test_ring_zero_is_center() -> void:
	assert_eq(Hex.ring(CENTER, 0), [CENTER] as Array[Vector2i])


func test_ring_count_is_six_times_radius() -> void:
	for radius: int in range(1, 6):
		var result: Array[Vector2i] = Hex.ring(CENTER, radius)
		assert_eq(result.size(), 6 * radius, "radius %d" % radius)
		assert_false(_has_duplicates(result), "radius %d" % radius)


func test_ring_all_at_exact_radius() -> void:
	var radius: int = 3
	for hex: Vector2i in Hex.ring(CENTER, radius):
		assert_eq(Hex.distance(CENTER, hex), radius, "hex %s" % hex)


func test_ring_negative_radius_is_empty() -> void:
	assert_eq(Hex.ring(CENTER, -1).size(), 0)


# --- Rounding (fractional axial -> nearest hex, needed for mouse picking) ---

func test_round_exact_hex_is_unchanged() -> void:
	assert_eq(Hex.round_axial(Vector2(2.0, -3.0)), Vector2i(2, -3))
	assert_eq(Hex.round_axial(Vector2(-4.0, 1.0)), Vector2i(-4, 1))


func test_round_point_near_center_snaps_to_hex() -> void:
	assert_eq(Hex.round_axial(Vector2(0.1, 0.1)), Vector2i.ZERO)
	assert_eq(Hex.round_axial(Vector2(-0.2, 0.15)), Vector2i.ZERO)
	assert_eq(Hex.round_axial(Vector2(2.9, -3.1)), Vector2i(3, -3))


func test_round_point_near_edge_picks_closer_hex() -> void:
	# Naive per-axis rounding of (0.4, 0.4) gives (0, 0), but s = -0.8 makes
	# the point closer to E (1, 0) and SE (0, 1), which tie. Either is valid.
	var picked: Vector2i = Hex.round_axial(Vector2(0.4, 0.4))
	assert_true(picked == Vector2i(1, 0) or picked == Vector2i(0, 1), "got %s" % picked)
	# Points a bit off center toward a neighbor go to that neighbor.
	assert_eq(Hex.round_axial(Vector2(0.7, 0.0)), Vector2i(1, 0))
	assert_eq(Hex.round_axial(Vector2(0.0, -0.7)), Vector2i(0, -1))
	assert_eq(Hex.round_axial(Vector2(-0.6, 0.6)), Vector2i(-1, 1))
