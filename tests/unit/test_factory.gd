extends GutTest
## Tests for factories: power by distance, assignment, working, goods,
## returning to work.

var _world: World
var _karburator_type: KarburatorType
var _factory_type: FactoryType


func before_each() -> void:
	var person_rules: PersonRules = PersonRules.new()
	person_rules.walk_speed = 1.0
	person_rules.return_after_seconds = 2.0
	_world = World.new(HexMap.new(30, 30), GameRules.create(null, person_rules))
	_karburator_type = KarburatorType.new()
	_karburator_type.peak_faith_rate = 0.2
	_karburator_type.field_radius = 8
	_factory_type = FactoryType.new()
	_factory_type.worker_slots = 3
	_factory_type.max_karburator_distance = 4
	_factory_type.goods_per_worker_per_second = 0.5


func _center() -> Vector2i:
	return _world.map.center()


func _ticks(count: int) -> void:
	for i: int in count:
		_world.tick()


func _powered_factory() -> Factory:
	_world.build_karburator(_karburator_type, _center())
	return _world.build_factory(_factory_type, _center() + Vector2i(3, 0))


## A hex next to the factory: people cannot stand on building hexes.
func _next_to(factory: Factory) -> Vector2i:
	return factory.hex + Vector2i(0, 1)


func _people_at(hex: Vector2i, count: int) -> Array[Person]:
	var result: Array[Person] = []
	for i: int in count:
		result.append(_world.spawn_person(hex))
	return result


# --- Building and power ---

func test_factory_within_distance_has_power() -> void:
	_world.build_karburator(_karburator_type, _center())
	assert_true(_world.build_factory(_factory_type, _center() + Vector2i(4, 0)).powered)


func test_factory_beyond_distance_has_no_power() -> void:
	_world.build_karburator(_karburator_type, _center())
	assert_false(_world.build_factory(_factory_type, _center() + Vector2i(5, 0)).powered)


func test_power_follows_karburator_state() -> void:
	var factory: Factory = _powered_factory()
	var karburator: Karburator = _world.karburator_at(_center())
	_world.set_karburator_running(karburator, false)
	assert_false(factory.powered)
	_world.set_karburator_running(karburator, true)
	assert_true(factory.powered)
	_world.remove_karburator(karburator)
	assert_false(factory.powered)


func test_new_karburator_powers_existing_factory() -> void:
	var factory: Factory = _world.build_factory(_factory_type, _center())
	assert_false(factory.powered)
	_world.build_karburator(_karburator_type, _center() + Vector2i(2, 0))
	assert_true(factory.powered)


func test_nobody_stands_on_building_hexes() -> void:
	var factory: Factory = _powered_factory()
	assert_null(_world.spawn_person(factory.hex))
	assert_null(_world.spawn_person(_center()), "Karburátor hex")
	var group: Array[Person] = _people_at(factory.hex + Vector2i(0, 3), 3)
	_world.assign_workers(group, factory)
	for person: Person in group:
		assert_eq(Hex.distance(person.destination(), factory.hex), 1)


func test_people_may_walk_through_building_hexes() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(factory.hex + Vector2i(-1, 0))
	assert_true(_world.order_move(person, factory.hex + Vector2i(1, 0)))
	assert_eq(person.path[0], factory.hex)


func test_one_building_per_hex() -> void:
	_world.build_karburator(_karburator_type, _center())
	assert_null(_world.build_factory(_factory_type, _center()))
	_world.build_factory(_factory_type, _center() + Vector2i(1, 0))
	assert_null(_world.build_karburator(_karburator_type, _center() + Vector2i(1, 0)))
	assert_null(_world.build_factory(_factory_type, _center() + Vector2i(1, 0)))


# --- Assignment and working ---

func test_assignment_respects_slots() -> void:
	var factory: Factory = _powered_factory()
	var group: Array[Person] = _people_at(_center() + Vector2i(0, 3), 5)
	assert_eq(_world.assign_workers(group, factory), 3)
	assert_eq(_world.factory_workers(factory).size(), 3)
	assert_null(group[3].factory)


func test_reassigning_same_people_takes_no_new_slots() -> void:
	var factory: Factory = _powered_factory()
	var group: Array[Person] = _people_at(_center() + Vector2i(0, 3), 3)
	_world.assign_workers(group, factory)
	assert_eq(_world.assign_workers(group, factory), 3)
	assert_eq(_world.factory_workers(factory).size(), 3)


func test_assigned_people_walk_there_and_work() -> void:
	var factory: Factory = _powered_factory()
	var group: Array[Person] = _people_at(factory.hex + Vector2i(0, 2), 2)
	_world.assign_workers(group, factory)
	assert_false(group[0].working, "still walking")
	_ticks(3 * World.TICKS_PER_SECOND)
	for person: Person in group:
		assert_true(person.working)


func test_no_work_without_power() -> void:
	var factory: Factory = _world.build_factory(_factory_type, _center())
	var person: Person = _world.spawn_person(_next_to(factory))
	_world.assign_workers([person] as Array[Person], factory)
	_ticks(2)
	assert_false(person.working)


func test_unassigned_people_never_work() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(_next_to(factory))
	_ticks(2)
	assert_false(person.working)


func test_working_produces_goods() -> void:
	var factory: Factory = _powered_factory()
	var group: Array[Person] = _people_at(_next_to(factory), 2)
	_world.assign_workers(group, factory)
	_ticks(World.TICKS_PER_SECOND)
	assert_almost_eq(_world.market.total_sold, 1.0, 0.0001)


func test_unpowered_workers_are_idle_and_gain_faith_faster() -> void:
	var rules: FaithRules = FaithRules.new()
	rules.idle_multiplier = 2.0
	_world.rules = rules
	_world.build_karburator(_karburator_type, _center())
	var powered: Factory = _world.build_factory(_factory_type, _center() + Vector2i(2, 0))
	var a: Person = _world.spawn_person(_next_to(powered))
	_world.assign_workers([a] as Array[Person], powered)
	var b: Person = _world.spawn_person(_next_to(powered))
	_ticks(10)
	assert_true(a.working)
	assert_false(b.working)
	assert_gt(b.faith, a.faith)


# --- Leaving and returning ---

func test_worker_sent_away_keeps_assignment_and_returns() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(_next_to(factory))
	_world.assign_workers([person] as Array[Person], factory)
	var away: Vector2i = factory.hex + Vector2i(0, 3)
	_world.order_move(person, away)
	_ticks(3 * World.TICKS_PER_SECOND)
	assert_eq(person.hex, away)
	assert_eq(person.factory, factory)
	_ticks(2 * World.TICKS_PER_SECOND)
	assert_true(person.is_moving(), "walking back after 2 s away")
	_ticks(4 * World.TICKS_PER_SECOND)
	assert_true(person.working)


func test_unassign_stops_work_and_return() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(_next_to(factory))
	_world.assign_workers([person] as Array[Person], factory)
	_world.unassign([person] as Array[Person])
	_world.order_move(person, factory.hex + Vector2i(0, 3))
	_ticks(8 * World.TICKS_PER_SECOND)
	assert_null(person.factory)
	assert_false(person.working)
	assert_eq(person.hex, factory.hex + Vector2i(0, 3))


func test_removing_factory_unassigns_workers() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(_next_to(factory))
	_world.assign_workers([person] as Array[Person], factory)
	_world.remove_factory(factory)
	assert_null(person.factory)
	_world.tick()
	assert_false(person.working)


func test_converted_worker_leaves_the_factory() -> void:
	var factory: Factory = _powered_factory()
	var person: Person = _world.spawn_person(_next_to(factory))
	_world.assign_workers([person] as Array[Person], factory)
	person.faith = Person.MAX_FAITH
	_world.tick()
	assert_null(person.factory)
	assert_false(person.working)
	assert_eq(_world.factory_workers(factory).size(), 0)


func test_factory_data_file_loads() -> void:
	var type: FactoryType = load("res://data/factory.tres")
	assert_eq(type.worker_slots, 6)
	assert_eq(type.max_karburator_distance, 5)
	var person_rules: PersonRules = load("res://data/person_rules.tres")
	assert_almost_eq(person_rules.return_after_seconds, 5.0, 0.0001)
