extends Node2D
## Prototype entry scene: builds the map and wires the view and camera.

const MAP_WIDTH: int = 40
const MAP_HEIGHT: int = 30

var _map: HexMap

@onready var _map_view: MapView = $MapView
@onready var _camera: CameraController = $Camera


func _ready() -> void:
	_map = HexMap.new(MAP_WIDTH, MAP_HEIGHT)
	_map_view.setup(_map)
	_camera.bounds = HexLayout.bounds_of(_map.hexes())
	_camera.position = _camera.bounds.get_center()
