extends Node2D
## Prototype entry scene: builds the world, runs the fixed tick and wires
## views, camera and input.
## Prototype controls:
##   left click   select a person, drag for a box, Shift adds
##   right click  send the selection to a hex
##   right click on a factory  assign the selection to it, U unassigns
##   G            selected known disbelievers become gendarmes, or back
##   O            the one selected person becomes foreman, or back
##   B            build or remove a large Karburátor on the hovered hex
##   K            start or stop the Karburátor on the hovered hex
##   F            build or remove a factory on the hovered hex
##   R            build or remove a house on the hovered hex
##   Q / E        close or open one worker slot of the hovered factory
##   P            hire a person into a free bed
##   T            debug: show hidden traits
##   H            toggle the heatmap
##   Space        pause, 1/2/3 game speed 1x/5x/20x
##   F1           show or hide the key legend
## Keep view/legend.gd and the LEGEND_* translations in step with this list.

const MAP_WIDTH: int = 40
const MAP_HEIGHT: int = 30
const START_MAX_FAITH: float = 20.0
const START_FACTORY_OFFSET: Vector2i = Vector2i(3, 1)
## Houses outside the field, west of the reactor. Filled with residents.
const START_HOUSE_OFFSETS: Array[Vector2i] = [Vector2i(-10, 0), Vector2i(-10, 3), Vector2i(-9, -3)]
const RANDOM_SEED: int = 1922
const SPEEDS: Array[int] = [1, 5, 20]
## Upper bound so a long frame cannot snowball into ever more ticks.
const MAX_TICKS_PER_FRAME: int = 40
const KARBURATOR_LARGE: KarburatorType = preload("res://data/karburator_large.tres")
const FAITH_RULES: FaithRules = preload("res://data/faith_rules.tres")
const PERSON_RULES: PersonRules = preload("res://data/person_rules.tres")
const FACTORY: FactoryType = preload("res://data/factory.tres")
const MARKET_RULES: MarketRules = preload("res://data/market_rules.tres")
const ECONOMY_RULES: EconomyRules = preload("res://data/economy_rules.tres")
const HOUSE: HouseType = preload("res://data/house.tres")
const DAY_RULES: DayRules = preload("res://data/day_rules.tres")
const CULT_RULES: CultRules = preload("res://data/cult_rules.tres")

var _world: World
var _tick_accumulator: float = 0.0
var _speed: int = 1
var _paused: bool = false
var _game_over: bool = false

@onready var _map_view: MapView = $MapView
@onready var _field_overlay: FieldOverlay = $FieldOverlay
@onready var _building_view: BuildingView = $BuildingView
@onready var _people_view: PeopleView = $PeopleView
@onready var _selection: SelectionController = $SelectionController
@onready var _hud: Hud = $Hud
@onready var _selection_panel: SelectionPanel = $SelectionPanel
@onready var _day_night_tint: DayNightTint = $DayNightTint
@onready var _game_over_screen: GameOver = $GameOver
@onready var _camera: CameraController = $Camera


func _ready() -> void:
	var rules: GameRules = GameRules.create(FAITH_RULES, PERSON_RULES, MARKET_RULES, ECONOMY_RULES, DAY_RULES, CULT_RULES)
	_world = World.new(HexMap.new(MAP_WIDTH, MAP_HEIGHT), rules, RANDOM_SEED)
	_map_view.setup(_world.map)
	_field_overlay.setup(_world)
	_building_view.setup(_world)
	_people_view.setup(_world)
	_selection.setup(_world, _people_view)
	_hud.setup(_world)
	_selection_panel.setup(_world, _selection, _people_view)
	_day_night_tint.setup(_world)
	_camera.bounds = HexLayout.bounds_of(_world.map.hexes())
	_camera.position = _camera.bounds.get_center()
	_world.build_karburator(KARBURATOR_LARGE, _world.map.center(), true)
	_start_houses()
	_start_factory()


func _process(delta: float) -> void:
	if _paused or _game_over:
		return
	if _world.is_lost():
		_game_over = true
		_game_over_screen.show_lost(_world.day_number())
		return
	_tick_accumulator += delta * _speed
	var ticks: int = 0
	while _tick_accumulator >= World.TICK_SECONDS and ticks < MAX_TICKS_PER_FRAME:
		_world.tick()
		_tick_accumulator -= World.TICK_SECONDS
		ticks += 1
	if ticks == MAX_TICKS_PER_FRAME:
		_tick_accumulator = 0.0
	_people_view.interpolation = _tick_accumulator / World.TICK_SECONDS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_heatmap"):
		_field_overlay.visible = not _field_overlay.visible
	elif event.is_action_pressed("toggle_pause"):
		_paused = not _paused
	elif event.is_action_pressed("speed_1"):
		_speed = SPEEDS[0]
	elif event.is_action_pressed("speed_2"):
		_speed = SPEEDS[1]
	elif event.is_action_pressed("speed_3"):
		_speed = SPEEDS[2]
	elif event.is_action_pressed("spawn_person"):
		_world.hire_person()
	elif event.is_action_pressed("build_house"):
		var house: House = _world.house_at(_hovered_hex())
		if house == null:
			_world.build_house(HOUSE, _hovered_hex())
		else:
			_world.remove_house(house)
	elif event.is_action_pressed("toggle_hidden_traits"):
		_people_view.set_show_hidden_traits(not _people_view.show_hidden_traits)
	elif event.is_action_pressed("build_karburator"):
		var karburator: Karburator = _world.karburator_at(_hovered_hex())
		if karburator == null:
			_world.build_karburator(KARBURATOR_LARGE, _hovered_hex())
		else:
			_world.remove_karburator(karburator)
	elif event.is_action_pressed("build_factory"):
		var factory: Factory = _world.factory_at(_hovered_hex())
		if factory == null:
			_world.build_factory(FACTORY, _hovered_hex())
		else:
			_world.remove_factory(factory)
	elif event.is_action_pressed("throttle_down") or event.is_action_pressed("throttle_up"):
		var factory: Factory = _world.factory_at(_hovered_hex())
		if factory != null:
			var step: int = 1 if event.is_action_pressed("throttle_up") else -1
			_world.set_factory_open_slots(factory, factory.open_slots + step)
	elif event.is_action_pressed("toggle_karburator"):
		var karburator: Karburator = _world.karburator_at(_hovered_hex())
		if karburator != null:
			_world.set_karburator_running(karburator, not karburator.running)


func _hovered_hex() -> Vector2i:
	return HexLayout.pixel_to_hex(get_local_mouse_position())


## Free starting houses, each full of residents standing around it.
func _start_houses() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = RANDOM_SEED
	for offset: Vector2i in START_HOUSE_OFFSETS:
		var house: House = _world.build_house(HOUSE, _world.map.center() + offset, true)
		var around: Array[Vector2i] = Hex.ring(house.hex, 1)
		for i: int in HOUSE.beds:
			var person: Person = _world.spawn_person(around[i % around.size()], rng.randf_range(0.0, START_MAX_FAITH))
			person.home = house


## One powered factory near the reactor, staffed by the nearest people.
func _start_factory() -> void:
	var factory: Factory = _world.build_factory(FACTORY, _world.map.center() + START_FACTORY_OFFSET, true)
	var by_distance: Array[Person] = _world.people.duplicate()
	by_distance.sort_custom(func(a: Person, b: Person) -> bool:
		return Hex.distance(a.hex, factory.hex) < Hex.distance(b.hex, factory.hex))
	var crew: Array[Person] = by_distance.slice(0, FACTORY.worker_slots)
	_world.assign_workers(crew, factory)
	# Design: about 10 % of the starting workforce are foremen.
	_world.set_role(crew[0], Person.Role.FOREMAN)
