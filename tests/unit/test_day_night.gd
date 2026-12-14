extends GutTest
## Tests for the day and night cycle: timing, walking home, resting,
## no work at night and returning to work in the morning.

var _world: World
var _faith: FaithRules
var _house_type: HouseType
var _factory_type: FactoryType
var _karburator_type: KarburatorType


func before_each() -> void:
	var day: DayRules = DayRules.new()
	day.day_length_seconds = 20.0
	day.night_seconds = 5.0
	_faith = FaithRules.new()
	_faith.decay_outside_field = 0.1
	_faith.decay_resting_at_home = 0.3
	_faith.idle_multiplier = 2.0
	var person_rules: PersonRules = PersonRules.new()
	person_rules.walk_speed = 2.0
	person_rules.return_after_seconds = 1.0
	_world = World.new(HexMap.new(30, 30), GameRules.create(_faith, person_rules, null, null, day))
	_house_type = HouseType.new()
	_house_type.beds = 6
	_factory_type = FactoryType.new()
	_factory_type.worker_slots = 6
	_factory_type.max_karburator_distance = 6
	_factory_type.goods_per_worker_per_second = 1.0
	_karburator_type = KarburatorType.new()
	_karburator_type.peak_faith_rate = 0.2
	_karburator_type.field_radius = 4


func _center() -> Vector2i:
	return _world.map.center()


func _seconds(seconds: float) -> void:
	for i: int in roundi(seconds * World.TICKS_PER_SECOND):
		_world.tick()


func _resident(house: House, offset: Vector2i) -> Person:
	var person: Person = _world.spawn_person(house.hex + offset)
	person.home = house
	return person


# --- Timing ---

func test_day_starts_in_the_morning() -> void:
	assert_false(_world.is_night())
	assert_eq(_world.day_number(), 1)
	assert_almost_eq(_world.seconds_to_switch(), 15.0, 0.0001)


func test_night_comes_and_goes() -> void:
	_seconds(15.0)
	assert_true(_world.is_night())
	assert_almost_eq(_world.seconds_to_switch(), 5.0, 0.0001)
	_seconds(5.0)
	assert_false(_world.is_night())
	assert_eq(_world.day_number(), 2)


func test_no_night_when_night_is_zero() -> void:
	var world: World = World.new(HexMap.new(5, 5))
	for i: int in 10000:
		world.tick()
		assert_false(world.is_night())


# --- Walking home and resting ---
# is_night() turns true after the tick that ends the day; the next tick is
# the first night tick. Hence 15.1 s, not 15 s, to see night effects.

func test_everyone_walks_home_at_nightfall() -> void:
	var house: House = _world.build_house(_house_type, _center(), true)
	var person: Person = _resident(house, Vector2i(6, 0))
	_seconds(15.1)
	assert_true(person.is_moving())
	assert_eq(Hex.distance(person.destination(), house.hex), 1)
	_seconds(4.0)
	assert_true(person.is_at_home())
	assert_true(person.resting)


func test_homeless_people_stay_and_do_not_rest() -> void:
	var person: Person = _world.spawn_person(_center())
	_seconds(16.0)
	assert_false(person.is_moving())
	assert_false(person.resting)


func test_resting_outside_field_loses_faith_faster() -> void:
	var house: House = _world.build_house(_house_type, _center(), true)
	var person: Person = _resident(house, Vector2i(1, 0))
	person.faith = 50.0
	_seconds(15.0)
	var before_night: float = person.faith
	assert_almost_eq(before_night, 50.0 - 15.0 * 0.1, 0.01)
	_seconds(2.0)
	assert_almost_eq(person.faith, before_night - 2.0 * 0.3, 0.01)


func test_resting_in_the_field_gains_at_base_rate() -> void:
	_world.build_karburator(_karburator_type, _center(), true)
	var house: House = _world.build_house(_house_type, _center() + Vector2i(2, 0), true)
	var person: Person = _resident(house, Vector2i(1, 0))
	_seconds(15.1)
	assert_true(person.resting)
	var parts: FaithBreakdown = FaithSystem.breakdown_in(person, _world.people, _world.field, _faith)
	assert_eq(parts.idle, 0.0, "resting is not idling")
	assert_eq(parts.resting, 0.0, "no rest bonus inside a field")
	assert_gt(parts.field, 0.0)


func test_rest_part_in_breakdown() -> void:
	var house: House = _world.build_house(_house_type, _center(), true)
	var person: Person = _resident(house, Vector2i(1, 0))
	_seconds(15.1)
	var parts: FaithBreakdown = FaithSystem.breakdown_in(person, _world.people, _world.field, _faith)
	assert_almost_eq(parts.resting, -0.3, 0.0001)
	assert_eq(parts.outside_field, 0.0)


# --- Work ---

func _worker_setup() -> Array:
	_world.build_karburator(_karburator_type, _center(), true)
	var factory: Factory = _world.build_factory(_factory_type, _center() + Vector2i(3, 0), true)
	var house: House = _world.build_house(_house_type, _center() + Vector2i(3, 4), true)
	var worker: Person = _resident(house, Vector2i(0, -1))
	_world.assign_workers([worker] as Array[Person], factory)
	return [factory, house, worker]


func test_nobody_works_at_night() -> void:
	var setup: Array = _worker_setup()
	var worker: Person = setup[2]
	_seconds(10.0)
	assert_true(worker.working)
	_seconds(5.1)
	assert_false(worker.working)
	_seconds(4.0)
	assert_false(worker.working)
	assert_eq(_world.market.sales_rate, 0.0)


func test_workers_return_to_factory_in_the_morning() -> void:
	var setup: Array = _worker_setup()
	var factory: Factory = setup[0]
	var worker: Person = setup[2]
	_seconds(20.0)
	assert_true(worker.is_at_home(), "spent the night at home")
	assert_eq(worker.factory, factory, "keeps the assignment")
	_seconds(5.0)
	assert_true(worker.working, "back at work")


func test_day_rules_data_file_loads() -> void:
	var day: DayRules = load("res://data/day_rules.tres")
	assert_almost_eq(day.day_length_seconds, 600.0, 0.0001)
	assert_almost_eq(day.night_seconds, 120.0, 0.0001)
	var faith: FaithRules = load("res://data/faith_rules.tres")
	assert_almost_eq(faith.decay_resting_at_home, 0.3, 0.0001)
