extends GutTest
## Tests for money: building costs, houses and beds, hiring, wages and
## people leaving when wages go unpaid.

var _economy: EconomyRules
var _house_type: HouseType
var _factory_type: FactoryType
var _world: World


func before_each() -> void:
	_economy = EconomyRules.new()
	_economy.start_money = 1000.0
	_economy.wage_per_second = 1.0
	_economy.hire_cost = 30.0
	_economy.leave_interval_seconds = 2.0
	_house_type = HouseType.new()
	_house_type.beds = 3
	_house_type.cost = 100.0
	_factory_type = FactoryType.new()
	_factory_type.worker_slots = 2
	_factory_type.cost = 250.0
	_world = World.new(HexMap.new(20, 20), GameRules.create(null, null, null, _economy))


func _center() -> Vector2i:
	return _world.map.center()


func _ticks(count: int) -> void:
	for i: int in count:
		_world.tick()


# --- Building costs ---

func test_world_starts_with_start_money() -> void:
	assert_eq(_world.money, 1000.0)


func test_building_costs_money() -> void:
	_world.build_factory(_factory_type, _center())
	_world.build_house(_house_type, _center() + Vector2i(2, 0))
	assert_almost_eq(_world.money, 650.0, 0.0001)


func test_cannot_build_without_money() -> void:
	_world.money = 99.0
	assert_null(_world.build_house(_house_type, _center()))
	assert_eq(_world.houses.size(), 0)
	assert_eq(_world.money, 99.0)


func test_free_build_costs_nothing() -> void:
	_world.money = 0.0
	assert_not_null(_world.build_factory(_factory_type, _center(), true))
	assert_eq(_world.money, 0.0)


func test_house_counts_as_building() -> void:
	_world.build_house(_house_type, _center())
	assert_null(_world.build_factory(_factory_type, _center()))
	assert_null(_world.spawn_person(_center()))


# --- Hiring and beds ---

func test_hire_needs_a_free_bed() -> void:
	assert_null(_world.hire_person())
	_world.build_house(_house_type, _center())
	for i: int in 3:
		assert_not_null(_world.hire_person(), "hire %d" % i)
	assert_null(_world.hire_person(), "house full")
	assert_eq(_world.total_beds(), 3)


func test_hire_costs_money_and_gives_home_next_to_house() -> void:
	var house: House = _world.build_house(_house_type, _center())
	var money_before: float = _world.money
	var person: Person = _world.hire_person()
	assert_eq(person.home, house)
	assert_eq(Hex.distance(person.hex, house.hex), 1)
	assert_almost_eq(_world.money, money_before - 30.0, 0.0001)


func test_hire_needs_money() -> void:
	_world.build_house(_house_type, _center())
	_world.money = 29.0
	assert_null(_world.hire_person())
	assert_eq(_world.people.size(), 0)


func test_removing_house_makes_residents_homeless() -> void:
	var house: House = _world.build_house(_house_type, _center())
	var person: Person = _world.hire_person()
	_world.remove_house(house)
	assert_null(person.home)
	assert_eq(_world.total_beds(), 0)


func test_assign_home_picks_nearest_house_with_room() -> void:
	var near: House = _world.build_house(_house_type, _center() + Vector2i(2, 0))
	_world.build_house(_house_type, _center() + Vector2i(-6, 0))
	var person: Person = _world.spawn_person(_center())
	assert_true(_world.assign_home(person))
	assert_eq(person.home, near)


# --- Wages ---

func test_wages_are_paid_every_tick() -> void:
	for i: int in 4:
		_world.spawn_person(_center() + Vector2i(i, 0))
	_ticks(World.TICKS_PER_SECOND)
	assert_almost_eq(_world.money, 996.0, 0.0001)
	assert_almost_eq(_world.wages_per_second(), 4.0, 0.0001)


func test_converted_people_get_no_wages() -> void:
	var person: Person = _world.spawn_person(_center())
	person.faith = Person.MAX_FAITH
	assert_eq(_world.payroll_count(), 0)
	_ticks(World.TICKS_PER_SECOND)
	assert_eq(_world.money, 1000.0)


func test_sales_add_to_money() -> void:
	var market_rules: MarketRules = MarketRules.new()
	market_rules.base_price = 10.0
	market_rules.glut_scale = 1000.0
	var person_rules: PersonRules = PersonRules.new()
	var karburator_type: KarburatorType = KarburatorType.new()
	karburator_type.field_radius = 5
	_factory_type.max_karburator_distance = 5
	_factory_type.goods_per_worker_per_second = 1.0
	var world: World = World.new(HexMap.new(20, 20), GameRules.create(null, person_rules, market_rules))
	world.build_karburator(karburator_type, world.map.center())
	var factory: Factory = world.build_factory(_factory_type, world.map.center() + Vector2i(2, 0), true)
	var worker: Person = world.spawn_person(factory.hex + Vector2i(0, 1))
	world.assign_workers([worker] as Array[Person], factory)
	world.tick()
	assert_gt(world.money, 0.0)
	assert_almost_eq(world.money, world.market.income_total, 0.0001)


# --- Running out of money ---

func test_money_does_not_go_negative() -> void:
	_world.money = 0.5
	for i: int in 3:
		_world.spawn_person(_center() + Vector2i(i, 0))
	_ticks(World.TICKS_PER_SECOND)
	assert_eq(_world.money, 0.0)


func test_unpaid_people_leave_one_by_one() -> void:
	_world.money = 0.0
	for i: int in 3:
		_world.spawn_person(_center() + Vector2i(i, 0))
	_ticks(2 * World.TICKS_PER_SECOND - 1)
	assert_eq(_world.people.size(), 3, "not yet")
	_world.tick()
	assert_eq(_world.people.size(), 2)
	_ticks(2 * World.TICKS_PER_SECOND)
	assert_eq(_world.people.size(), 1)


func test_disbelievers_leave_first_then_newest() -> void:
	_world.money = 0.0
	var oldest: Person = _world.spawn_person(_center())
	var disbeliever: Person = _world.spawn_person(_center() + Vector2i(1, 0))
	disbeliever.is_disbeliever = true
	var newest: Person = _world.spawn_person(_center() + Vector2i(2, 0))
	_ticks(2 * World.TICKS_PER_SECOND)
	assert_false(_world.people.has(disbeliever))
	_ticks(2 * World.TICKS_PER_SECOND)
	assert_false(_world.people.has(newest))
	assert_true(_world.people.has(oldest))


func test_paying_again_resets_the_countdown() -> void:
	_world.money = 0.0
	_world.spawn_person(_center())
	_ticks(World.TICKS_PER_SECOND)
	_world.money = 100.0
	_ticks(World.TICKS_PER_SECOND)
	_world.money = 0.0
	_ticks(World.TICKS_PER_SECOND)
	assert_eq(_world.people.size(), 1)


func test_leaving_frees_bed_and_factory_slot() -> void:
	var house: House = _world.build_house(_house_type, _center() + Vector2i(-3, 0))
	var factory: Factory = _world.build_factory(_factory_type, _center() + Vector2i(3, 0))
	var person: Person = _world.hire_person()
	_world.assign_workers([person] as Array[Person], factory)
	_world.remove_person(person)
	assert_eq(_world.residents(house).size(), 0)
	assert_eq(_world.factory_workers(factory).size(), 0)


func test_data_files_load() -> void:
	var economy: EconomyRules = load("res://data/economy_rules.tres")
	assert_gt(economy.start_money, 0.0)
	assert_gt(economy.wage_per_second, 0.0)
	var house: HouseType = load("res://data/house.tres")
	assert_eq(house.beds, 6)
	var factory: FactoryType = load("res://data/factory.tres")
	assert_gt(factory.cost, 0.0)
