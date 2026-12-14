extends GutTest
## Tests for the per-hex capacity (World.MAX_PEOPLE_PER_HEX) and group orders.

var _map: HexMap
var _world: World


func before_each() -> void:
	_map = HexMap.new(20, 20)
	var person_rules: PersonRules = PersonRules.new()
	person_rules.walk_speed = 1.0
	_world = World.new(_map, GameRules.create(null, person_rules))


func _fill(hex: Vector2i, count: int) -> Array[Person]:
	var result: Array[Person] = []
	for i: int in count:
		result.append(_world.spawn_person(hex))
	return result


func _assert_no_hex_over_capacity() -> void:
	var occupancy: Dictionary[Vector2i, int] = _world.occupancy()
	for hex: Vector2i in occupancy:
		assert_lte(occupancy[hex], World.MAX_PEOPLE_PER_HEX, "hex %s" % hex)


func test_view_has_a_slot_for_every_place() -> void:
	assert_eq(PeopleView.SLOTS.size(), World.MAX_PEOPLE_PER_HEX)


func test_spawn_on_full_hex_fails() -> void:
	_fill(_map.center(), World.MAX_PEOPLE_PER_HEX)
	assert_null(_world.spawn_person(_map.center()))
	assert_eq(_world.people.size(), World.MAX_PEOPLE_PER_HEX)


func test_order_to_full_hex_fails() -> void:
	var full: Vector2i = _map.center()
	_fill(full, World.MAX_PEOPLE_PER_HEX)
	var person: Person = _world.spawn_person(full + Vector2i(3, 0))
	assert_false(_world.order_move(person, full))
	assert_false(person.is_moving())


func test_walking_toward_a_hex_reserves_a_place() -> void:
	var target: Vector2i = _map.center()
	var walkers: Array[Person] = _fill(target + Vector2i(4, 0), World.MAX_PEOPLE_PER_HEX)
	for person: Person in walkers:
		assert_true(_world.order_move(person, target))
	assert_false(_world.has_room(target))
	assert_null(_world.spawn_person(target))


func test_passing_through_a_full_hex_is_allowed() -> void:
	var middle: Vector2i = _map.center()
	_fill(middle, World.MAX_PEOPLE_PER_HEX)
	var person: Person = _world.spawn_person(middle + Vector2i(-1, 0))
	assert_true(_world.order_move(person, middle + Vector2i(1, 0)))
	assert_eq(person.path, [middle, middle + Vector2i(1, 0)] as Array[Vector2i])


func test_reordering_to_own_destination_is_allowed_when_full() -> void:
	var people: Array[Person] = _fill(_map.center(), World.MAX_PEOPLE_PER_HEX)
	assert_true(_world.order_move(people[0], _map.center()))


func test_group_overflow_spreads_to_nearest_hexes() -> void:
	var target: Vector2i = _map.center()
	var group: Array[Person] = _fill(target + Vector2i(-5, 0), World.MAX_PEOPLE_PER_HEX)
	group.append_array(_fill(target + Vector2i(-5, 1), 3))
	assert_eq(_world.order_group_move(group, target), 10)
	var at_target: int = 0
	for person: Person in group:
		var distance: int = Hex.distance(person.destination(), target)
		assert_lte(distance, 1, "person %d" % person.id)
		if distance == 0:
			at_target += 1
	assert_eq(at_target, World.MAX_PEOPLE_PER_HEX)
	_assert_no_hex_over_capacity()


func test_group_overflow_takes_hex_closest_to_the_person() -> void:
	var target: Vector2i = _map.center()
	_fill(target, World.MAX_PEOPLE_PER_HEX)
	var person: Person = _world.spawn_person(target + Vector2i(-4, 0))
	_world.order_group_move([person] as Array[Person], target)
	assert_eq(person.destination(), target + Vector2i(-1, 0))


func test_group_already_on_target_keeps_its_places() -> void:
	var target: Vector2i = _map.center()
	var group: Array[Person] = _fill(target, World.MAX_PEOPLE_PER_HEX)
	var newcomer: Person = _world.spawn_person(target + Vector2i(3, 0))
	group.append(newcomer)
	assert_eq(_world.order_group_move(group, target), 8)
	_assert_no_hex_over_capacity()
	assert_eq(Hex.distance(newcomer.destination(), target), 1)


func test_group_split_across_full_target_does_not_block_itself() -> void:
	# Members already standing on the target must not stop others in the
	# group from being placed there.
	var target: Vector2i = _map.center()
	var standing: Array[Person] = _fill(target, 4)
	var group: Array[Person] = _fill(target + Vector2i(0, 3), 3)
	group.append_array(standing)
	assert_eq(_world.order_group_move(group, target), 7)
	for person: Person in group:
		assert_eq(person.destination(), target)


func test_full_group_on_one_hex_map_stays_put() -> void:
	var tiny: HexMap = HexMap.new(1, 1)
	var world: World = World.new(tiny)
	var only: Vector2i = tiny.center()
	for i: int in World.MAX_PEOPLE_PER_HEX:
		world.spawn_person(only)
	var map_people: Array[Person] = world.people.duplicate()
	assert_eq(world.order_group_move(map_people, only), World.MAX_PEOPLE_PER_HEX)
	_assert_no_hex_over_capacity()
