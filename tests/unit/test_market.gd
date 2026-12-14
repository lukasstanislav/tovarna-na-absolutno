extends GutTest
## Tests for the market price curve and factory throttling.

var _rules: MarketRules


func before_each() -> void:
	_rules = MarketRules.new()
	_rules.base_price = 10.0
	_rules.glut_scale = 30.0
	_rules.absorption_rate = 0.1


## Money per second after running at a steady production rate long enough
## for the glut to settle.
func _steady_income(goods_per_second: float) -> float:
	var market: Market = Market.new(_rules)
	var delta: float = World.TICK_SECONDS
	for i: int in 3000:
		market.step(goods_per_second * delta, delta)
	var before: float = market.income_total
	for i: int in World.TICKS_PER_SECOND:
		market.step(goods_per_second * delta, delta)
	return market.income_total - before


# --- Price curve ---

func test_empty_market_pays_base_price() -> void:
	assert_almost_eq(Market.new(_rules).price(), 10.0, 0.0001)


func test_price_falls_as_glut_grows() -> void:
	var market: Market = Market.new(_rules)
	var last: float = market.price()
	for i: int in 5:
		market.step(10.0, 0.0)
		assert_lt(market.price(), last)
		last = market.price()


func test_price_at_glut_scale_is_one_over_e() -> void:
	var market: Market = Market.new(_rules)
	market.glut = 30.0
	assert_almost_eq(market.price(), 10.0 / exp(1.0), 0.0001)


func test_glut_is_absorbed_over_time() -> void:
	var market: Market = Market.new(_rules)
	market.step(30.0, 0.0)
	for i: int in 100:
		market.step(0.0, World.TICK_SECONDS)
	assert_lt(market.glut, 30.0 * 0.4)
	assert_gt(market.price(), 10.0 / exp(1.0))


func test_selling_earns_current_price() -> void:
	var market: Market = Market.new(_rules)
	market.step(1.0, World.TICK_SECONDS)
	assert_almost_eq(market.income_total, 10.0, 0.0001)
	assert_almost_eq(market.total_sold, 1.0, 0.0001)


func test_income_peaks_then_falls_with_overproduction() -> void:
	# Peak is at absorption_rate * glut_scale = 3 goods per second.
	var low: float = _steady_income(1.5)
	var peak: float = _steady_income(3.0)
	var double: float = _steady_income(6.0)
	assert_gt(peak, low)
	assert_gt(peak, double, "twice the output earns less")


func test_market_data_file_loads() -> void:
	var rules: MarketRules = load("res://data/market_rules.tres")
	assert_almost_eq(rules.base_price, 10.0, 0.0001)
	assert_almost_eq(rules.glut_scale * rules.absorption_rate, 3.0, 0.0001)


# --- Throttling ---

func _factory_world() -> Array:
	var person_rules: PersonRules = PersonRules.new()
	person_rules.walk_speed = 1.0
	var world: World = World.new(HexMap.new(30, 30), GameRules.create(null, person_rules, _rules))
	var karburator_type: KarburatorType = KarburatorType.new()
	karburator_type.field_radius = 8
	karburator_type.peak_faith_rate = 0.2
	world.build_karburator(karburator_type, world.map.center())
	var factory_type: FactoryType = FactoryType.new()
	factory_type.worker_slots = 4
	factory_type.max_karburator_distance = 5
	factory_type.goods_per_worker_per_second = 0.5
	var factory: Factory = world.build_factory(factory_type, world.map.center() + Vector2i(3, 0))
	var workers: Array[Person] = []
	for i: int in 4:
		workers.append(world.spawn_person(factory.hex + Vector2i(0, 1)))
	world.assign_workers(workers, factory)
	return [world, factory, workers]


func _working_count(workers: Array[Person]) -> int:
	var count: int = 0
	for person: Person in workers:
		if person.working:
			count += 1
	return count


func test_new_factory_is_fully_open() -> void:
	var setup: Array = _factory_world()
	var factory: Factory = setup[1]
	assert_eq(factory.open_slots, 4)


func test_throttling_idles_workers() -> void:
	var setup: Array = _factory_world()
	var world: World = setup[0]
	var factory: Factory = setup[1]
	var workers: Array[Person] = setup[2]
	world.tick()
	assert_eq(_working_count(workers), 4)
	world.set_factory_open_slots(factory, 1)
	world.tick()
	assert_eq(_working_count(workers), 1)
	world.set_factory_open_slots(factory, 0)
	world.tick()
	assert_eq(_working_count(workers), 0)


func test_throttling_reduces_sales() -> void:
	var setup: Array = _factory_world()
	var world: World = setup[0]
	var factory: Factory = setup[1]
	world.tick()
	assert_almost_eq(world.market.sales_rate, 2.0, 0.0001)
	world.set_factory_open_slots(factory, 2)
	world.tick()
	assert_almost_eq(world.market.sales_rate, 1.0, 0.0001)


func test_open_slots_are_clamped() -> void:
	var setup: Array = _factory_world()
	var world: World = setup[0]
	var factory: Factory = setup[1]
	world.set_factory_open_slots(factory, 99)
	assert_eq(factory.open_slots, 4)
	world.set_factory_open_slots(factory, -3)
	assert_eq(factory.open_slots, 0)


func test_throttled_workers_gain_faith_faster() -> void:
	var setup: Array = _factory_world()
	var world: World = setup[0]
	var factory: Factory = setup[1]
	var workers: Array[Person] = setup[2]
	var rules: FaithRules = FaithRules.new()
	rules.idle_multiplier = 2.0
	world.rules = rules
	world.set_factory_open_slots(factory, 2)
	for i: int in World.TICKS_PER_SECOND:
		world.tick()
	var working: Array[Person] = []
	var idle: Array[Person] = []
	for person: Person in workers:
		if person.working:
			working.append(person)
		else:
			idle.append(person)
	assert_eq(working.size(), 2)
	assert_gt(idle[0].faith, working[0].faith)
