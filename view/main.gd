extends Node2D
## Prototype entry scene: builds the world and wires views, camera and input.
## Prototype controls: left click builds or removes a large Karburátor,
## right click starts or stops one, H toggles the heatmap.

const MAP_WIDTH: int = 40
const MAP_HEIGHT: int = 30
const KARBURATOR_LARGE: KarburatorType = preload("res://data/karburator_large.tres")

var _world: World

@onready var _map_view: MapView = $MapView
@onready var _field_overlay: FieldOverlay = $FieldOverlay
@onready var _building_view: BuildingView = $BuildingView
@onready var _camera: CameraController = $Camera


func _ready() -> void:
	_world = World.new(HexMap.new(MAP_WIDTH, MAP_HEIGHT))
	_map_view.setup(_world.map)
	_field_overlay.setup(_world)
	_building_view.setup(_world)
	_camera.bounds = HexLayout.bounds_of(_world.map.hexes())
	_camera.position = _camera.bounds.get_center()
	_world.build_karburator(KARBURATOR_LARGE, _world.map.center())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_heatmap"):
		_field_overlay.visible = not _field_overlay.visible
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	var hex: Vector2i = HexLayout.pixel_to_hex(get_local_mouse_position())
	var karburator: Karburator = _world.karburator_at(hex)
	if button.button_index == MOUSE_BUTTON_LEFT:
		if karburator == null:
			_world.build_karburator(KARBURATOR_LARGE, hex)
		else:
			_world.remove_karburator(karburator)
	elif button.button_index == MOUSE_BUTTON_RIGHT and karburator != null:
		_world.set_karburator_running(karburator, not karburator.running)
