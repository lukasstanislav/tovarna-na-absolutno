extends GutTest
## Tests for Pathfinder, MovementSystem and World.order_move.

var _map: HexMap
var _world: World
var _person_rules: PersonRules


func before_each() -> void:
	_map = HexMap.new(20, 20)
	_person_rules = PersonRules.new()
	_person_rules.walk_speed = 1.0
	_world = World.new(_map, GameRules.create(null, _person_rules))


func _ticks(count: int) -> void:
	for i: int in count:
		_world.tick()


# --- Pathfinder ---

func test_path_to_neighbor_is_one_step() -> void:
	var start: Vector2i = _map.center()
	var goal: Vector2i = Hex.neighbor(start, 0)
	assert_eq(_world.pathfinder.find_path(start, goal), [goal] as Array[Vector2i])


func test_path_length_equals_hex_distance() -> void:
	var start: Vector2i = HexMap.offset_to_axial(Vector2i(2, 3))
	for goal: Vector2i in [HexMap.offset_to_axial(Vector2i(15, 3)), HexMap.offset_to_axial(Vector2i(9, 17)), HexMap.offset_to_axial(Vector2i(0, 19))]:
		assert_eq(_world.pathfinder.find_path(start, goal).size(), Hex.distance(start, goal), "goal %s" % goal)


func test_path_is_a_chain_of_neighbors_ending_at_goal() -> void:
	var start: Vector2i = HexMap.offset_to_axial(Vector2i(1, 1))
	var goal: Vector2i = HexMap.offset_to_axial(Vector2i(17, 14))
	var path: Array[Vector2i] = _world.pathfinder.find_path(start, goal)
	var previous: Vector2i = start
	for hex: Vector2i in path:
		assert_eq(Hex.distance(previous, hex), 1)
		assert_true(_map.has_hex(hex))
		previous = hex
	assert_eq(path.back(), goal)


func test_path_to_self_or_outside_is_empty() -> void:
	var start: Vector2i = _map.center()
	assert_eq(_world.pathfinder.find_path(start, start).size(), 0)
	assert_eq(_world.pathfinder.find_path(start, Vector2i(-50, -50)).size(), 0)


# --- Movement ---

func test_person_walks_one_hex_per_second() -> void:
	var person: Person = _world.spawn_person(_map.center())
	var goal: Vector2i = _map.center() + Vector2i(3, 0)
	assert_true(_world.order_move(person, goal))
	_ticks(World.TICKS_PER_SECOND)
	assert_eq(person.hex, _map.center() + Vector2i(1, 0))
	_ticks(2 * World.TICKS_PER_SECOND)
	assert_eq(person.hex, goal)
	assert_false(person.is_moving())
	assert_eq(person.step_progress, 0.0)


func test_order_makes_person_idle() -> void:
	var person: Person = _world.spawn_person(_map.center())
	person.working = true
	_world.order_move(person, _map.center() + Vector2i(2, 0))
	assert_false(person.working)


func test_new_order_mid_step_finishes_the_step() -> void:
	var person: Person = _world.spawn_person(_map.center())
	var east: Vector2i = _map.center() + Vector2i(1, 0)
	_world.order_move(person, _map.center() + Vector2i(3, 0))
	_ticks(5)
	assert_almost_eq(person.step_progress, 0.5, 0.0001)
	# Turn around: the step to `east` is finished first, then back west.
	_world.order_move(person, _map.center() + Vector2i(-2, 0))
	assert_eq(person.path[0], east)
	assert_almost_eq(person.step_progress, 0.5, 0.0001)
	assert_eq(person.path.size(), 1 + 3)


func test_order_to_unreachable_target_fails() -> void:
	var person: Person = _world.spawn_person(_map.center())
	assert_false(_world.order_move(person, Vector2i(-50, -50)))
	assert_false(person.is_moving())


func test_converted_person_ignores_orders_and_goes_to_cult() -> void:
	var person: Person = _world.spawn_person(_map.center())
	_world.order_move(person, _map.center() + Vector2i(5, 0))
	person.faith = Person.MAX_FAITH
	assert_false(_world.order_move(person, _map.center()))
	_world.tick()
	assert_not_null(person.cult)
	assert_eq(Hex.distance(person.destination(), person.cult.shrine), 1)


func test_faith_uses_hex_being_left() -> void:
	var type: KarburatorType = KarburatorType.new()
	type.peak_faith_rate = 0.2
	type.field_radius = 0
	var person: Person = _world.spawn_person(_map.center())
	_world.build_karburator(type, _map.center())
	_world.order_move(person, _map.center() + Vector2i(1, 0))
	_ticks(5)
	assert_gt(person.faith, 0.0, "still on the reactor hex mid-step")


func test_person_rules_data_file_loads() -> void:
	var rules: PersonRules = load("res://data/person_rules.tres")
	assert_almost_eq(rules.walk_speed, 1.5, 0.0001)
