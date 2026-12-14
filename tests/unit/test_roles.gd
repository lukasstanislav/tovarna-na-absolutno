extends GutTest
## Tests for roles: who may become gendarme or foreman, their Faith effects
## and their wages.

var _world: World
var _faith: FaithRules
var _economy: EconomyRules
var _factory_type: FactoryType


func before_each() -> void:
	_faith = FaithRules.new()
	_faith.idle_multiplier = 2.0
	_faith.gendarme_rate = 0.3
	_faith.gendarme_range = 3
	_faith.foreman_max_rate = 0.1
	_economy = EconomyRules.new()
	_economy.wage_per_second = 1.0
	_economy.gendarme_wage_multiplier = 2.0
	_economy.foreman_wage_multiplier = 1.5
	_economy.foreman_bonus_per_worker = 0.1
	_world = World.new(HexMap.new(30, 30), GameRules.create(_faith, null, null, _economy))
	_factory_type = FactoryType.new()
	_factory_type.worker_slots = 6
	_factory_type.max_karburator_distance = 5
	_factory_type.goods_per_worker_per_second = 1.0


func _center() -> Vector2i:
	return _world.map.center()


func _known_disbeliever(offset: Vector2i) -> Person:
	var person: Person = _world.spawn_person(_center() + offset)
	person.is_disbeliever = true
	person.disbeliever_revealed = true
	return person


func _team(size: int) -> Array:
	var factory: Factory = _world.build_factory(_factory_type, _center() + Vector2i(5, 0), true)
	var team: Array[Person] = []
	for i: int in size:
		team.append(_world.spawn_person(factory.hex + Vector2i(0, 1)))
	_world.assign_workers(team, factory)
	return [factory, team]


func _parts(person: Person) -> FaithBreakdown:
	return FaithSystem.breakdown_in(person, _world.people, _world.field, _faith, _world.cult_field)


# --- Gendarme ---

func test_only_known_disbelievers_become_gendarmes() -> void:
	var normal: Person = _world.spawn_person(_center())
	assert_false(_world.set_role(normal, Person.Role.GENDARME))
	var hidden: Person = _world.spawn_person(_center())
	hidden.is_disbeliever = true
	assert_false(_world.set_role(hidden, Person.Role.GENDARME), "trait not revealed yet")
	var known: Person = _known_disbeliever(Vector2i.ZERO)
	assert_true(_world.set_role(known, Person.Role.GENDARME))
	assert_eq(known.role, Person.Role.GENDARME)


func test_gendarme_leaves_factory_and_cannot_be_assigned() -> void:
	var setup: Array = _team(1)
	var factory: Factory = setup[0]
	var person: Person = _known_disbeliever(Vector2i(5, 1))
	_world.assign_workers([person] as Array[Person], factory)
	_world.set_role(person, Person.Role.GENDARME)
	assert_null(person.factory)
	assert_eq(_world.assign_workers([person] as Array[Person], factory), 0)


func test_gendarme_calms_people_in_range() -> void:
	var gendarme: Person = _known_disbeliever(Vector2i.ZERO)
	_world.set_role(gendarme, Person.Role.GENDARME)
	var near: Person = _world.spawn_person(_center() + Vector2i(3, 0))
	var far: Person = _world.spawn_person(_center() + Vector2i(4, 0))
	assert_almost_eq(_parts(near).gendarmes, -0.3, 0.0001)
	assert_eq(_parts(far).gendarmes, 0.0)
	assert_eq(_parts(gendarme).gendarmes, 0.0, "not on himself")


func test_gendarme_on_duty_is_not_idle() -> void:
	var karburator_type: KarburatorType = KarburatorType.new()
	karburator_type.peak_faith_rate = 0.2
	karburator_type.field_radius = 5
	_world.build_karburator(karburator_type, _center(), true)
	var gendarme: Person = _known_disbeliever(Vector2i(2, 0))
	_world.set_role(gendarme, Person.Role.GENDARME)
	assert_eq(_parts(gendarme).idle, 0.0)


func test_gendarme_wage() -> void:
	var gendarme: Person = _known_disbeliever(Vector2i.ZERO)
	_world.set_role(gendarme, Person.Role.GENDARME)
	assert_almost_eq(_world.wage_of(gendarme), 2.0, 0.0001)


# --- Foreman ---

func test_foreman_needs_a_factory() -> void:
	var person: Person = _world.spawn_person(_center())
	assert_false(_world.set_role(person, Person.Role.FOREMAN))


func test_one_foreman_per_factory() -> void:
	var team: Array[Person] = _team(3)[1]
	_world.set_role(team[0], Person.Role.FOREMAN)
	_world.set_role(team[1], Person.Role.FOREMAN)
	assert_eq(team[0].role, Person.Role.WORKER)
	assert_eq(team[1].role, Person.Role.FOREMAN)


func test_believing_foreman_raises_team_faith() -> void:
	var team: Array[Person] = _team(3)[1]
	team[0].faith = 75.0
	_world.set_role(team[0], Person.Role.FOREMAN)
	assert_almost_eq(_parts(team[1]).foreman, 0.05, 0.0001)
	assert_almost_eq(_parts(team[2]).foreman, 0.05, 0.0001)
	assert_eq(_parts(team[0]).foreman, 0.0, "not on himself")


func test_disbelieving_foreman_lowers_team_faith() -> void:
	var team: Array[Person] = _team(2)[1]
	team[0].faith = 0.0
	_world.set_role(team[0], Person.Role.FOREMAN)
	assert_almost_eq(_parts(team[1]).foreman, -0.1, 0.0001)


func test_foreman_has_no_effect_outside_team() -> void:
	var team: Array[Person] = _team(2)[1]
	team[0].faith = 100.0 - 0.01
	_world.set_role(team[0], Person.Role.FOREMAN)
	var stranger: Person = _world.spawn_person(team[1].hex)
	assert_eq(_parts(stranger).foreman, 0.0)


func test_foreman_leaving_factory_becomes_worker() -> void:
	var team: Array[Person] = _team(2)[1]
	_world.set_role(team[0], Person.Role.FOREMAN)
	_world.unassign([team[0]] as Array[Person])
	assert_eq(team[0].role, Person.Role.WORKER)


func test_foreman_moved_to_other_factory_becomes_worker() -> void:
	var team: Array[Person] = _team(2)[1]
	_world.set_role(team[0], Person.Role.FOREMAN)
	var other: Factory = _world.build_factory(_factory_type, _center() + Vector2i(-5, 0), true)
	_world.assign_workers([team[0]] as Array[Person], other)
	assert_eq(team[0].role, Person.Role.WORKER)
	assert_eq(team[0].factory, other)


func test_foreman_wage_grows_with_team() -> void:
	var team: Array[Person] = _team(4)[1]
	_world.set_role(team[0], Person.Role.FOREMAN)
	assert_almost_eq(_world.wage_of(team[0]), 1.5 + 3 * 0.1, 0.0001)
	assert_almost_eq(_world.wages_per_second(), 1.8 + 3.0, 0.0001)


func test_converted_take_no_roles_and_lose_theirs() -> void:
	var team: Array[Person] = _team(2)[1]
	_world.set_role(team[0], Person.Role.FOREMAN)
	team[0].faith = Person.MAX_FAITH
	_world.tick()
	assert_eq(team[0].role, Person.Role.WORKER)
	assert_false(_world.set_role(team[0], Person.Role.FOREMAN))


func test_role_data_values_load() -> void:
	var faith: FaithRules = load("res://data/faith_rules.tres")
	assert_almost_eq(faith.gendarme_rate, 0.3, 0.0001)
	assert_eq(faith.gendarme_range, 3)
	var economy: EconomyRules = load("res://data/economy_rules.tres")
	assert_gt(economy.gendarme_wage_multiplier, 1.0)
