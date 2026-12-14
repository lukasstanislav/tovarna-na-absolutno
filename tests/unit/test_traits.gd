extends GutTest
## Tests for leader and disbeliever traits in FaithSystem and World.

var _rules: FaithRules
var _field: AbsoluteField
var _map: HexMap


func before_each() -> void:
	_rules = FaithRules.new()
	_rules.leader_max_rate = 0.1
	_rules.leader_range = 3
	_rules.disbeliever_gain_multiplier = 0.3
	_rules.disbeliever_rate = 0.05
	_rules.disbeliever_range = 2
	_field = AbsoluteField.new()
	_map = HexMap.new(20, 20)


func _person(hex: Vector2i, faith: float) -> Person:
	return Person.new(hex.x * 100 + hex.y, hex, faith)


func _leader(hex: Vector2i, faith: float) -> Person:
	var person: Person = _person(hex, faith)
	person.is_leader = true
	return person


func _disbeliever(hex: Vector2i, faith: float) -> Person:
	var person: Person = _person(hex, faith)
	person.is_disbeliever = true
	return person


func _step(people: Array[Person], seconds: float = 1.0) -> void:
	FaithSystem.step(people, _field, _rules, seconds)


# --- Leader pull ---

func test_leader_pull_scales_with_distance_from_fifty() -> void:
	assert_almost_eq(FaithSystem.leader_pull(100.0, _rules), 0.1, 0.0001)
	assert_almost_eq(FaithSystem.leader_pull(75.0, _rules), 0.05, 0.0001)
	assert_almost_eq(FaithSystem.leader_pull(50.0, _rules), 0.0, 0.0001)
	assert_almost_eq(FaithSystem.leader_pull(25.0, _rules), -0.05, 0.0001)
	assert_almost_eq(FaithSystem.leader_pull(0.0, _rules), -0.1, 0.0001)


func test_believing_leader_raises_faith_nearby() -> void:
	var follower: Person = _person(Vector2i(3, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 75.0), follower] as Array[Person])
	assert_almost_eq(follower.faith, 20.05, 0.0001)


func test_disbelieving_leader_lowers_faith_nearby() -> void:
	var follower: Person = _person(Vector2i(1, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 0.0), follower] as Array[Person])
	assert_almost_eq(follower.faith, 19.9, 0.0001)


func test_leader_out_of_range_has_no_effect() -> void:
	var follower: Person = _person(Vector2i(4, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 75.0), follower] as Array[Person])
	assert_eq(follower.faith, 20.0)


func test_leader_does_not_pull_himself() -> void:
	var leader: Person = _leader(Vector2i.ZERO, 80.0)
	_step([leader] as Array[Person])
	assert_eq(leader.faith, 80.0)


func test_leaders_stack() -> void:
	var follower: Person = _person(Vector2i(1, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 75.0), _leader(Vector2i(2, 0), 75.0), follower] as Array[Person])
	assert_almost_eq(follower.faith, 20.1, 0.0001)


# --- Disbeliever ---

func test_disbeliever_gains_field_faith_slower() -> void:
	var type: KarburatorType = KarburatorType.new()
	type.peak_faith_rate = 0.2
	type.field_radius = 4
	_field.rebuild(_map, [Karburator.new(type, _map.center())] as Array[Karburator])
	var normal: Person = _person(_map.center(), 0.0)
	var disbeliever: Person = _disbeliever(_map.center(), 0.0)
	normal.working = true
	disbeliever.working = true
	_rules.disbeliever_range = 0
	_rules.disbeliever_rate = 0.0
	_step([normal, disbeliever] as Array[Person])
	assert_almost_eq(normal.faith, 0.2, 0.0001)
	assert_almost_eq(disbeliever.faith, 0.06, 0.0001)


func test_disbeliever_slows_leader_gain_too() -> void:
	var disbeliever: Person = _disbeliever(Vector2i(1, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 75.0), disbeliever] as Array[Person])
	assert_almost_eq(disbeliever.faith, 20.015, 0.0001)


func test_disbeliever_lowers_faith_nearby() -> void:
	var near: Person = _person(Vector2i(2, 0), 20.0)
	var far: Person = _person(Vector2i(3, 0), 20.0)
	_step([_disbeliever(Vector2i.ZERO, 0.0), near, far] as Array[Person])
	assert_almost_eq(near.faith, 19.95, 0.0001)
	assert_eq(far.faith, 20.0)


func test_disbeliever_does_not_affect_himself() -> void:
	var disbeliever: Person = _disbeliever(Vector2i.ZERO, 20.0)
	_step([disbeliever] as Array[Person])
	assert_eq(disbeliever.faith, 20.0)


# --- Conversion and order ---

func test_converted_people_exert_no_influence() -> void:
	var follower: Person = _person(Vector2i(1, 0), 20.0)
	_step([_leader(Vector2i.ZERO, 100.0), _disbeliever(Vector2i(2, 0), 100.0), follower] as Array[Person])
	assert_eq(follower.faith, 20.0)


func test_result_does_not_depend_on_order() -> void:
	var a: Person = _leader(Vector2i.ZERO, 90.0)
	var b: Person = _leader(Vector2i(1, 0), 10.0)
	_step([a, b] as Array[Person], 10.0)
	var c: Person = _leader(Vector2i.ZERO, 90.0)
	var d: Person = _leader(Vector2i(1, 0), 10.0)
	_step([d, c] as Array[Person], 10.0)
	assert_almost_eq(a.faith, c.faith, 0.0001)
	assert_almost_eq(b.faith, d.faith, 0.0001)


# --- Rolling and revealing traits in World ---

func test_trait_chances_zero_and_one() -> void:
	_rules.leader_chance = 1.0
	_rules.disbeliever_chance = 0.0
	var world: World = World.new(_map, GameRules.create(_rules))
	for i: int in 20:
		var person: Person = world.spawn_person(_map.center() + Vector2i(i % 5, 0))
		assert_true(person.is_leader)
		assert_false(person.is_disbeliever)


func test_traits_start_hidden() -> void:
	_rules.leader_chance = 1.0
	var world: World = World.new(_map, GameRules.create(_rules))
	assert_false(world.spawn_person(_map.center()).leader_revealed)


func test_traits_get_revealed_over_time() -> void:
	_rules.leader_chance = 1.0
	_rules.disbeliever_chance = 1.0
	_rules.trait_reveal_per_second = 1000.0
	var world: World = World.new(_map, GameRules.create(_rules))
	var person: Person = world.spawn_person(_map.center())
	world.tick()
	assert_true(person.leader_revealed)
	assert_true(person.disbeliever_revealed)


func test_no_reveal_when_rate_is_zero() -> void:
	_rules.leader_chance = 1.0
	var world: World = World.new(_map, GameRules.create(_rules))
	var person: Person = world.spawn_person(_map.center())
	for i: int in 100:
		world.tick()
	assert_false(person.leader_revealed)


func test_same_seed_gives_same_traits() -> void:
	_rules.leader_chance = 0.3
	_rules.disbeliever_chance = 0.3
	var first: Array[String] = []
	var second: Array[String] = []
	for result: Array[String] in [first, second]:
		var world: World = World.new(_map, GameRules.create(_rules), 42)
		for i: int in 30:
			var person: Person = world.spawn_person(_map.center() + Vector2i(i % 5, 0))
			result.append("%s%s" % [int(person.is_leader), int(person.is_disbeliever)])
	assert_eq(first, second)
	assert_true(first.has("10") or first.has("11"), "some leaders rolled")


func test_rules_data_has_trait_values() -> void:
	var rules: FaithRules = load("res://data/faith_rules.tres")
	assert_almost_eq(rules.disbeliever_gain_multiplier, 0.3, 0.0001)
	assert_eq(rules.leader_range, 3)
	assert_eq(rules.disbeliever_range, 2)
