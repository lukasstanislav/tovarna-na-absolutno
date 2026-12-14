extends GutTest
## Tests for World commands and their effect on the field.

var _type: KarburatorType
var _world: World


func before_each() -> void:
	_type = KarburatorType.new()
	_type.peak_faith_rate = 0.2
	_type.field_radius = 3
	_world = World.new(HexMap.new(20, 20))


func test_build_adds_reactor_and_field() -> void:
	var hex: Vector2i = _world.map.center()
	var k: Karburator = _world.build_karburator(_type, hex)
	assert_not_null(k)
	assert_eq(_world.karburator_at(hex), k)
	assert_gt(_world.field.strength_at(hex), 0.0)


func test_build_outside_map_fails() -> void:
	assert_null(_world.build_karburator(_type, Vector2i(-50, -50)))
	assert_eq(_world.karburators.size(), 0)


func test_build_on_taken_hex_fails() -> void:
	var hex: Vector2i = _world.map.center()
	_world.build_karburator(_type, hex)
	assert_null(_world.build_karburator(_type, hex))
	assert_eq(_world.karburators.size(), 1)


func test_remove_clears_field() -> void:
	var k: Karburator = _world.build_karburator(_type, _world.map.center())
	_world.remove_karburator(k)
	assert_eq(_world.karburators.size(), 0)
	assert_eq(_world.field.affected_hexes().size(), 0)


func test_stopping_removes_field_and_starting_restores_it() -> void:
	var hex: Vector2i = _world.map.center()
	var k: Karburator = _world.build_karburator(_type, hex)
	_world.set_karburator_running(k, false)
	assert_eq(_world.field.strength_at(hex), 0.0)
	_world.set_karburator_running(k, true)
	assert_almost_eq(_world.field.strength_at(hex), 0.2, 0.0001)


func test_output_is_clamped() -> void:
	var k: Karburator = _world.build_karburator(_type, _world.map.center())
	_world.set_karburator_output(k, 1.5)
	assert_eq(k.output, 1.0)
	_world.set_karburator_output(k, -1.0)
	assert_eq(k.output, 0.0)


func test_commands_emit_signals() -> void:
	watch_signals(_world)
	var k: Karburator = _world.build_karburator(_type, _world.map.center())
	_world.set_karburator_running(k, false)
	assert_signal_emit_count(_world, "field_changed", 2)
	assert_signal_emit_count(_world, "karburators_changed", 2)


func test_unchanged_command_emits_nothing() -> void:
	var k: Karburator = _world.build_karburator(_type, _world.map.center())
	watch_signals(_world)
	_world.set_karburator_running(k, true)
	_world.set_karburator_output(k, 1.0)
	assert_signal_not_emitted(_world, "field_changed")


func test_data_files_load() -> void:
	var large: KarburatorType = load("res://data/karburator_large.tres")
	var small: KarburatorType = load("res://data/karburator_small.tres")
	assert_eq(large.field_radius, 8)
	assert_eq(small.field_radius, 4)
	assert_gt(large.peak_faith_rate, small.peak_faith_rate)
