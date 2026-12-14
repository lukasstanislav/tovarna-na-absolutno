extends GutTest
## Tests for Person stages, FaithSystem and the World tick.

var _type: KarburatorType
var _rules: FaithRules
var _world: World


func before_each() -> void:
	_type = KarburatorType.new()
	_type.peak_faith_rate = 0.2
	_type.field_radius = 4
	_rules = FaithRules.new()
	_rules.decay_outside_field = 0.1
	_world = World.new(HexMap.new(30, 30), _rules)


func _far_hex() -> Vector2i:
	return HexMap.offset_to_axial(Vector2i(0, 0))


# --- Person ---

func test_stage_thresholds() -> void:
	var person: Person = Person.new(1, Vector2i.ZERO)
	var cases: Dictionary[float, Person.Stage] = {
		0.0: Person.Stage.CALM,
		49.9: Person.Stage.CALM,
		50.0: Person.Stage.TOUCHED,
		99.9: Person.Stage.TOUCHED,
		100.0: Person.Stage.CONVERTED,
	}
	for faith: float in cases:
		person.faith = faith
		assert_eq(person.stage(), cases[faith], "faith %s" % faith)


func test_start_faith_is_clamped() -> void:
	assert_eq(Person.new(1, Vector2i.ZERO, 150.0).faith, 100.0)
	assert_eq(Person.new(1, Vector2i.ZERO, -5.0).faith, 0.0)


# --- FaithSystem ---

func test_faith_rises_by_field_strength() -> void:
	var center: Vector2i = _world.map.center()
	_world.build_karburator(_type, center)
	var person: Person = _world.spawn_person(center)
	FaithSystem.step(_world.people, _world.field, _rules, 1.0)
	assert_almost_eq(person.faith, 0.2, 0.0001)


func test_faith_rises_slower_farther_away() -> void:
	var center: Vector2i = _world.map.center()
	_world.build_karburator(_type, center)
	var near: Person = _world.spawn_person(center + Vector2i(1, 0))
	var far: Person = _world.spawn_person(center + Vector2i(3, 0))
	FaithSystem.step(_world.people, _world.field, _rules, 10.0)
	assert_gt(near.faith, far.faith)
	assert_gt(far.faith, 0.0)


func test_faith_decays_outside_field() -> void:
	var person: Person = _world.spawn_person(_far_hex(), 30.0)
	FaithSystem.step(_world.people, _world.field, _rules, 10.0)
	assert_almost_eq(person.faith, 29.0, 0.0001)


func test_faith_does_not_go_below_zero() -> void:
	var person: Person = _world.spawn_person(_far_hex(), 0.05)
	FaithSystem.step(_world.people, _world.field, _rules, 10.0)
	assert_eq(person.faith, 0.0)


func test_faith_caps_at_hundred_and_conversion_is_final() -> void:
	var center: Vector2i = _world.map.center()
	var karburator: Karburator = _world.build_karburator(_type, center)
	var person: Person = _world.spawn_person(center, 99.99)
	FaithSystem.step(_world.people, _world.field, _rules, 1.0)
	assert_eq(person.faith, 100.0)
	assert_true(person.is_converted())
	# Even without any field, a converted person stays converted.
	_world.remove_karburator(karburator)
	FaithSystem.step(_world.people, _world.field, _rules, 100.0)
	assert_eq(person.stage(), Person.Stage.CONVERTED)


func test_stopped_karburator_lets_faith_decay() -> void:
	var center: Vector2i = _world.map.center()
	var karburator: Karburator = _world.build_karburator(_type, center)
	var person: Person = _world.spawn_person(center, 40.0)
	_world.set_karburator_running(karburator, false)
	FaithSystem.step(_world.people, _world.field, _rules, 10.0)
	assert_almost_eq(person.faith, 39.0, 0.0001)


# --- World tick and spawning ---

func test_tick_advances_one_tenth_of_a_second() -> void:
	var center: Vector2i = _world.map.center()
	_world.build_karburator(_type, center)
	var person: Person = _world.spawn_person(center)
	for i: int in World.TICKS_PER_SECOND:
		_world.tick()
	assert_eq(_world.tick_count, 10)
	assert_almost_eq(person.faith, 0.2, 0.0001)


func test_tick_emits_signal() -> void:
	watch_signals(_world)
	_world.tick()
	assert_signal_emitted(_world, "ticked")


func test_spawn_outside_map_fails() -> void:
	assert_null(_world.spawn_person(Vector2i(-50, -50)))
	assert_eq(_world.people.size(), 0)


func test_spawn_gives_unique_ids() -> void:
	var a: Person = _world.spawn_person(_world.map.center())
	var b: Person = _world.spawn_person(_world.map.center())
	assert_ne(a.id, b.id)


func test_rules_data_file_loads() -> void:
	var rules: FaithRules = load("res://data/faith_rules.tres")
	assert_almost_eq(rules.decay_outside_field, 0.1, 0.0001)


# --- Idle vs working (milestone 4) ---

func test_idle_gains_faster_than_working() -> void:
	_rules.idle_multiplier = 2.0
	var center: Vector2i = _world.map.center()
	_world.build_karburator(_type, center)
	var idle: Person = _world.spawn_person(center)
	var worker: Person = _world.spawn_person(center)
	_world.set_person_working(worker, true)
	FaithSystem.step(_world.people, _world.field, _rules, 1.0)
	assert_almost_eq(worker.faith, 0.2, 0.0001)
	assert_almost_eq(idle.faith, 0.4, 0.0001)


func test_idle_multiplier_does_not_change_decay() -> void:
	_rules.idle_multiplier = 2.0
	var idle: Person = _world.spawn_person(_far_hex(), 30.0)
	FaithSystem.step(_world.people, _world.field, _rules, 10.0)
	assert_almost_eq(idle.faith, 29.0, 0.0001)


func test_set_working_emits_only_on_change() -> void:
	var person: Person = _world.spawn_person(_world.map.center())
	watch_signals(_world)
	_world.set_person_working(person, false)
	assert_signal_not_emitted(_world, "people_changed")
	_world.set_person_working(person, true)
	assert_true(person.working)
	assert_signal_emit_count(_world, "people_changed", 1)


func test_rules_data_has_idle_multiplier() -> void:
	var rules: FaithRules = load("res://data/faith_rules.tres")
	assert_almost_eq(rules.idle_multiplier, 2.0, 0.0001)
