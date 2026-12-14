extends GutTest
## Tests for conversion consequences: leaving MEAS, founding and joining
## cults, cult pressure and losing the game.

var _world: World
var _cult_rules: CultRules
var _faith: FaithRules


func before_each() -> void:
	_cult_rules = CultRules.new()
	_cult_rules.join_range = 5
	_cult_rules.pressure_per_member = 0.02
	_cult_rules.pressure_radius = 3
	_cult_rules.max_pressure = 0.1
	_faith = FaithRules.new()
	_faith.disbeliever_gain_multiplier = 0.5
	var person_rules: PersonRules = PersonRules.new()
	person_rules.walk_speed = 2.0
	_world = World.new(HexMap.new(40, 30), GameRules.create(_faith, person_rules, null, null, null, _cult_rules))


func _center() -> Vector2i:
	return _world.map.center()


func _convert(person: Person) -> void:
	person.faith = Person.MAX_FAITH
	_world.tick()


# --- Leaving MEAS ---

func test_converted_person_leaves_job_and_home() -> void:
	var house_type: HouseType = HouseType.new()
	house_type.beds = 2
	var house: House = _world.build_house(house_type, _center() + Vector2i(-3, 0), true)
	var factory_type: FactoryType = FactoryType.new()
	factory_type.worker_slots = 2
	var factory: Factory = _world.build_factory(factory_type, _center() + Vector2i(3, 0), true)
	var person: Person = _world.spawn_person(_center())
	person.home = house
	_world.assign_workers([person] as Array[Person], factory)
	_convert(person)
	assert_null(person.home)
	assert_null(person.factory)
	assert_eq(_world.residents(house).size(), 0)
	assert_eq(_world.payroll_count(), 0)


func test_first_convert_founds_a_cult_where_they_stand() -> void:
	var person: Person = _world.spawn_person(_center())
	_convert(person)
	assert_eq(_world.cults.size(), 1)
	assert_eq(person.cult, _world.cults[0])
	assert_eq(person.cult.shrine, _center())
	assert_true(_world.has_building(_center()), "shrine blocks the hex")


func test_shrine_avoids_buildings() -> void:
	var house_type: HouseType = HouseType.new()
	_world.build_house(house_type, _center(), true)
	var person: Person = _world.spawn_person(_center() + Vector2i(1, 0))
	_world.build_house(house_type, _center() + Vector2i(1, 0), true)
	_convert(person)
	assert_eq(Hex.distance(person.cult.shrine, _center() + Vector2i(1, 0)), 1)
	assert_null(_world.house_at(person.cult.shrine))


func test_nearby_convert_joins_existing_cult() -> void:
	var first: Person = _world.spawn_person(_center())
	_convert(first)
	var second: Person = _world.spawn_person(_center() + Vector2i(4, 0))
	_convert(second)
	assert_eq(_world.cults.size(), 1)
	assert_eq(second.cult, first.cult)
	assert_eq(_world.cult_members(first.cult).size(), 2)


func test_distant_convert_founds_another_cult() -> void:
	var first: Person = _world.spawn_person(_center())
	_convert(first)
	var second: Person = _world.spawn_person(_center() + Vector2i(10, 0))
	_convert(second)
	assert_eq(_world.cults.size(), 2)
	assert_ne(second.cult, first.cult)


func test_members_gather_around_the_shrine() -> void:
	var first: Person = _world.spawn_person(_center())
	_convert(first)
	var second: Person = _world.spawn_person(_center() + Vector2i(4, 0))
	_convert(second)
	for i: int in 40:
		_world.tick()
	for person: Person in [first, second]:
		assert_eq(Hex.distance(person.hex, person.cult.shrine), 1)


# --- Pressure ---

func test_pressure_grows_with_members_and_falls_with_distance() -> void:
	var first: Person = _world.spawn_person(_center())
	_convert(first)
	var shrine: Vector2i = first.cult.shrine
	assert_almost_eq(_world.cult_field.strength_at(shrine), 0.02, 0.0001)
	_convert(_world.spawn_person(_center() + Vector2i(2, 0)))
	assert_almost_eq(_world.cult_field.strength_at(shrine), 0.04, 0.0001)
	assert_almost_eq(_world.cult_field.strength_at(shrine + Vector2i(2, 0)), 0.04 * 0.5, 0.0001)
	assert_eq(_world.cult_field.strength_at(shrine + Vector2i(4, 0)), 0.0)


func test_pressure_is_capped() -> void:
	for i: int in 8:
		_convert(_world.spawn_person(_center() + Vector2i(i % 4, i / 4)))
	assert_almost_eq(_world.cult_field.strength_at(_world.cults[0].shrine), 0.1, 0.0001)


func test_pressure_raises_faith_of_meas_people() -> void:
	_convert(_world.spawn_person(_center()))
	var worker: Person = _world.spawn_person(_center() + Vector2i(1, 0))
	var before: float = worker.faith
	_world.tick()
	assert_gt(worker.faith, before)
	var parts: FaithBreakdown = FaithSystem.breakdown_in(worker, _world.people, _world.field, _faith, _world.cult_field)
	assert_almost_eq(parts.cult, 0.02 * 0.75, 0.0001)


func test_disbelief_cuts_cult_pressure() -> void:
	_convert(_world.spawn_person(_center()))
	var disbeliever: Person = _world.spawn_person(_center() + Vector2i(1, 0))
	disbeliever.is_disbeliever = true
	var parts: FaithBreakdown = FaithSystem.breakdown_in(disbeliever, _world.people, _world.field, _faith, _world.cult_field)
	assert_almost_eq(parts.cult + parts.own_disbelief, 0.015 * 0.5, 0.0001)


# --- Losing ---

func test_game_is_lost_when_nobody_works_for_meas() -> void:
	var a: Person = _world.spawn_person(_center())
	var b: Person = _world.spawn_person(_center() + Vector2i(3, 0))
	assert_false(_world.is_lost())
	_convert(a)
	assert_false(_world.is_lost())
	_convert(b)
	assert_true(_world.is_lost())


func test_cult_data_file_loads() -> void:
	var rules: CultRules = load("res://data/cult_rules.tres")
	assert_eq(rules.join_range, 8)
	assert_gt(rules.pressure_per_member, 0.0)
	assert_gt(rules.max_pressure, rules.pressure_per_member)
