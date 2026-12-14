class_name BuildingView
extends Node2D
## Placeholder shapes for buildings. Only Karburátors for now.

const KARBURATOR_COLOR: Color = Color("2b2b33")
const KARBURATOR_STOPPED_COLOR: Color = Color("77777f")
const KARBURATOR_RADIUS: float = 9.0

var _world: World


func setup(world: World) -> void:
	_world = world
	_world.karburators_changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	for karburator: Karburator in _world.karburators:
		var color: Color = KARBURATOR_COLOR if karburator.running else KARBURATOR_STOPPED_COLOR
		draw_circle(HexLayout.hex_to_pixel(karburator.hex), KARBURATOR_RADIUS, color)
