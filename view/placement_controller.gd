class_name PlacementController
extends Node2D
## Placing a new building. Started from the build panel or a key: a ghost
## hex follows the cursor, green where it can be built, red where not,
## orange where a factory would get no power. Karburátors show the edge of
## their field, factories the edge of the area a Karburátor must be in.
## Left click builds (Shift keeps placing), right click or Esc cancels.
## Must come after SelectionController in the scene so it sees clicks first.

const VALID_COLOR: Color = Color(0.49, 0.95, 0.49, 0.35)
const INVALID_COLOR: Color = Color(0.9, 0.3, 0.25, 0.4)
const NO_POWER_COLOR: Color = Color(0.96, 0.63, 0.24, 0.4)
const OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const RANGE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.35)

## The building type being placed, or null.
var placing: Resource = null
var _world: World


func setup(world: World) -> void:
	_world = world


func start(type: Resource) -> void:
	placing = type


func cancel() -> void:
	placing = null


func _process(_delta: float) -> void:
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if placing == null:
		return
	if event.is_action_pressed("ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		cancel()
		get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_LEFT:
		if _build(placing, _hovered_hex()) and not button.shift_pressed:
			cancel()
		get_viewport().set_input_as_handled()


func _build(type: Resource, hex: Vector2i) -> bool:
	if type is KarburatorType:
		return _world.build_karburator(type as KarburatorType, hex) != null
	if type is FactoryType:
		return _world.build_factory(type as FactoryType, hex) != null
	if type is HouseType:
		return _world.build_house(type as HouseType, hex) != null
	return false


func _hovered_hex() -> Vector2i:
	return HexLayout.pixel_to_hex(get_local_mouse_position())


func _draw() -> void:
	if placing == null or _world == null:
		return
	var hex: Vector2i = _hovered_hex()
	var color: Color = VALID_COLOR
	var cost: float = placing.get("cost")
	if not _world.can_build_at(hex) or _world.money < cost:
		color = INVALID_COLOR
	elif placing is FactoryType and not _world.is_powered_at(hex, (placing as FactoryType).max_karburator_distance):
		color = NO_POWER_COLOR
	var outline: PackedVector2Array = HexLayout.polygon(HexLayout.hex_to_pixel(hex))
	draw_colored_polygon(outline, color)
	outline.append(outline[0])
	draw_polyline(outline, OUTLINE_COLOR, 1.0)

	var reach: int = 0
	if placing is KarburatorType:
		reach = (placing as KarburatorType).field_radius
	elif placing is FactoryType:
		reach = (placing as FactoryType).max_karburator_distance
	if reach > 0:
		for edge_hex: Vector2i in Hex.ring(hex, reach):
			var edge: PackedVector2Array = HexLayout.polygon(HexLayout.hex_to_pixel(edge_hex))
			edge.append(edge[0])
			draw_polyline(edge, RANGE_COLOR, 1.0)
