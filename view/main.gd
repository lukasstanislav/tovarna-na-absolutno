extends Node2D
## Prototype entry scene: builds the world, runs the fixed tick and wires
## views, camera and input.
## Prototype controls:
##   left click   select a person, drag for a box, Shift adds
##   right click  send the selection to a hex
##   B            build or remove a large Karburátor on the hovered hex
##   K            start or stop the Karburátor on the hovered hex
##   P            spawn a person on the hovered hex
##   J            toggle working for everyone on the hovered hex
##   T            debug: show hidden traits
##   H            toggle the heatmap
##   Space        pause, 1/2/3 game speed 1x/5x/20x
##   F1           show or hide the key legend
## Keep view/legend.gd and the LEGEND_* translations in step with this list.

const MAP_WIDTH: int = 40
const MAP_HEIGHT: int = 30
const START_PEOPLE: int = 40
const START_PEOPLE_RADIUS: int = 12
const START_MAX_FAITH: float = 20.0
const START_WORKING_CHANCE: float = 0.5
const RANDOM_SEED: int = 1922
const SPEEDS: Array[int] = [1, 5, 20]
## Upper bound so a long frame cannot snowball into ever more ticks.
const MAX_TICKS_PER_FRAME: int = 40
const KARBURATOR_LARGE: KarburatorType = preload("res://data/karburator_large.tres")
const FAITH_RULES: FaithRules = preload("res://data/faith_rules.tres")
const PERSON_RULES: PersonRules = preload("res://data/person_rules.tres")

var _world: World
var _tick_accumulator: float = 0.0
var _speed: int = 1
var _paused: bool = false

@onready var _map_view: MapView = $MapView
@onready var _field_overlay: FieldOverlay = $FieldOverlay
@onready var _building_view: BuildingView = $BuildingView
@onready var _people_view: PeopleView = $PeopleView
@onready var _selection: SelectionController = $SelectionController
@onready var _camera: CameraController = $Camera


func _ready() -> void:
	_world = World.new(HexMap.new(MAP_WIDTH, MAP_HEIGHT), FAITH_RULES, RANDOM_SEED, PERSON_RULES)
	_map_view.setup(_world.map)
	_field_overlay.setup(_world)
	_building_view.setup(_world)
	_people_view.setup(_world)
	_selection.setup(_world, _people_view)
	_camera.bounds = HexLayout.bounds_of(_world.map.hexes())
	_camera.position = _camera.bounds.get_center()
	_world.build_karburator(KARBURATOR_LARGE, _world.map.center())
	_spawn_start_people()


func _process(delta: float) -> void:
	if _paused:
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
		_world.spawn_person(_hovered_hex())
	elif event.is_action_pressed("toggle_hidden_traits"):
		_people_view.set_show_hidden_traits(not _people_view.show_hidden_traits)
	elif event.is_action_pressed("toggle_working"):
		_toggle_working_on_hex(_hovered_hex())
	elif event.is_action_pressed("build_karburator"):
		var karburator: Karburator = _world.karburator_at(_hovered_hex())
		if karburator == null:
			_world.build_karburator(KARBURATOR_LARGE, _hovered_hex())
		else:
			_world.remove_karburator(karburator)
	elif event.is_action_pressed("toggle_karburator"):
		var karburator: Karburator = _world.karburator_at(_hovered_hex())
		if karburator != null:
			_world.set_karburator_running(karburator, not karburator.running)


## If anyone on the hex is idle, puts everyone to work; otherwise makes all idle.
func _toggle_working_on_hex(hex: Vector2i) -> void:
	var on_hex: Array[Person] = []
	var any_idle: bool = false
	for person: Person in _world.people:
		if person.hex == hex:
			on_hex.append(person)
			any_idle = any_idle or not person.working
	for person: Person in on_hex:
		_world.set_person_working(person, any_idle)


func _hovered_hex() -> Vector2i:
	return HexLayout.pixel_to_hex(get_local_mouse_position())


## Scatters people around the map center, some inside the field, some outside.
func _spawn_start_people() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = RANDOM_SEED
	var candidates: Array[Vector2i] = Hex.in_range(_world.map.center(), START_PEOPLE_RADIUS)
	var spawned: int = 0
	while spawned < START_PEOPLE:
		var hex: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		var person: Person = _world.spawn_person(hex, rng.randf_range(0.0, START_MAX_FAITH))
		if person == null:
			continue
		spawned += 1
		_world.set_person_working(person, rng.randf() < START_WORKING_CHANCE)
