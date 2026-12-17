extends GutTest
## Tests for placing buildings: where building is allowed, the power check
## used by the placement preview, and the placement controller's build step.

var _world: World
var _karburator_type: KarburatorType
var _factory_type: FactoryType
var _house_type: HouseType


func before_each() -> void:
	var economy: EconomyRules = EconomyRules.new()
	economy.start_money = 1000.0
	_world = World.new(HexMap.new(20, 20), GameRules.create(null, null, null, economy))
	_karburator_type = KarburatorType.new()
	_karburator_type.field_radius = 4
	_karburator_type.cost = 500.0
	_factory_type = FactoryType.new()
	_factory_type.max_karburator_distance = 3
	_factory_type.cost = 250.0
	_house_type = HouseType.new()
	_house_type.cost = 100.0


func _center() -> Vector2i:
	return _world.map.center()


func test_can_build_on_free_hex_only() -> void:
	assert_true(_world.can_build_at(_center()))
	_world.build_house(_house_type, _center())
	assert_false(_world.can_build_at(_center()))
	assert_false(_world.can_build_at(Vector2i(-50, -50)))


func test_power_check_follows_running_karburators() -> void:
	assert_false(_world.is_powered_at(_center(), 3))
	var karburator: Karburator = _world.build_karburator(_karburator_type, _center() + Vector2i(3, 0))
	assert_true(_world.is_powered_at(_center(), 3))
	assert_false(_world.is_powered_at(_center(), 2))
	_world.set_karburator_running(karburator, false)
	assert_false(_world.is_powered_at(_center(), 3))


func test_controller_builds_each_type() -> void:
	var placement: PlacementController = PlacementController.new()
	placement.setup(_world)
	assert_true(placement._build(_house_type, _center()))
	assert_true(placement._build(_factory_type, _center() + Vector2i(2, 0)))
	assert_true(placement._build(_karburator_type, _center() + Vector2i(-2, 0)))
	assert_eq(_world.houses.size(), 1)
	assert_eq(_world.factories.size(), 1)
	assert_eq(_world.karburators.size(), 1)
	assert_almost_eq(_world.money, 150.0, 0.0001)
	placement.free()


func test_controller_fails_on_taken_hex_or_without_money() -> void:
	var placement: PlacementController = PlacementController.new()
	placement.setup(_world)
	_world.build_house(_house_type, _center())
	assert_false(placement._build(_factory_type, _center()))
	_world.money = 10.0
	assert_false(placement._build(_house_type, _center() + Vector2i(3, 0)))
	placement.free()


func test_start_and_cancel() -> void:
	var placement: PlacementController = PlacementController.new()
	placement.start(_house_type)
	assert_eq(placement.placing, _house_type)
	placement.cancel()
	assert_null(placement.placing)
	placement.free()


func test_energy_sums_running_karburators() -> void:
	assert_eq(_world.energy_mwh(), 0.0)
	var small: KarburatorType = KarburatorType.new()
	small.energy_mwh = 0.5
	_karburator_type.energy_mwh = 1.0
	var large: Karburator = _world.build_karburator(_karburator_type, _center(), true)
	_world.build_karburator(small, _center() + Vector2i(5, 0), true)
	_world.build_karburator(small, _center() + Vector2i(-5, 0), true)
	assert_almost_eq(_world.energy_mwh(), 2.0, 0.001)
	_world.set_karburator_running(large, false)
	assert_almost_eq(_world.energy_mwh(), 1.0, 0.001)
