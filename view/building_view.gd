class_name BuildingView
extends Node2D
## Placeholder shapes for buildings.
## Karburátor: dark circle, grey when stopped.
## Factory: brown block, grey with a red outline without power. Pips below
## show its slots: white = working, grey = assigned but not working,
## dark = free, red = closed by throttling.
## House: pale block with a roof. Pips below: white = bed taken, dark = free.
## Cult shrine: purple diamond.

const KARBURATOR_COLOR: Color = Color("2b2b33")
const KARBURATOR_STOPPED_COLOR: Color = Color("77777f")
const KARBURATOR_RADIUS: float = 9.0

const FACTORY_SIZE: Vector2 = Vector2(18, 12)
const FACTORY_COLOR: Color = Color("8a6a4a")
const FACTORY_UNPOWERED_COLOR: Color = Color("6b6b6b")
const NO_POWER_COLOR: Color = Color("d6402a")
const PIP_SIZE: float = 2.0
const PIP_STEP: float = 3.0
const PIP_OFFSET_Y: float = 8.0
const PIP_WORKING: Color = Color.WHITE
const PIP_ASSIGNED: Color = Color("9a9aa0")
const PIP_FREE: Color = Color(0.0, 0.0, 0.0, 0.5)
const PIP_CLOSED: Color = Color("d6402a")

const HOUSE_SIZE: Vector2 = Vector2(14, 9)
const HOUSE_COLOR: Color = Color("c9b79a")
const ROOF_COLOR: Color = Color("8c4a3a")
const ROOF_HEIGHT: float = 5.0
const PIP_TAKEN: Color = Color.WHITE

const SHRINE_COLOR: Color = Color("9b4dca")
const SHRINE_OUTLINE: Color = Color("2b1236")
const SHRINE_SIZE: Vector2 = Vector2(8, 10)

var _world: World


func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	# Worker pips change every tick, so redraw every frame. Few buildings.
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	for karburator: Karburator in _world.karburators:
		var color: Color = KARBURATOR_COLOR if karburator.running else KARBURATOR_STOPPED_COLOR
		draw_circle(HexLayout.hex_to_pixel(karburator.hex), KARBURATOR_RADIUS, color)
	for factory: Factory in _world.factories:
		_draw_factory(factory)
	for house: House in _world.houses:
		_draw_house(house)
	for cult: Cult in _world.cults:
		_draw_shrine(cult)


func _draw_shrine(cult: Cult) -> void:
	var center: Vector2 = HexLayout.hex_to_pixel(cult.shrine)
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(0, -SHRINE_SIZE.y), center + Vector2(SHRINE_SIZE.x, 0),
		center + Vector2(0, SHRINE_SIZE.y), center + Vector2(-SHRINE_SIZE.x, 0),
	])
	draw_colored_polygon(points, SHRINE_COLOR)
	points.append(points[0])
	draw_polyline(points, SHRINE_OUTLINE, 1.0)


func _draw_house(house: House) -> void:
	var center: Vector2 = HexLayout.hex_to_pixel(house.hex)
	var body: Rect2 = Rect2(center - HOUSE_SIZE * 0.5 + Vector2(0, 2), HOUSE_SIZE)
	draw_rect(body, HOUSE_COLOR)
	var roof: PackedVector2Array = PackedVector2Array([
		Vector2(body.position.x - 1, body.position.y),
		Vector2(body.end.x + 1, body.position.y),
		Vector2(center.x, body.position.y - ROOF_HEIGHT),
	])
	draw_colored_polygon(roof, ROOF_COLOR)
	var taken: int = _world.residents(house).size()
	var colors: Array[Color] = []
	for i: int in house.type.beds:
		colors.append(PIP_TAKEN if i < taken else PIP_FREE)
	_draw_pips(center, colors)


## A row of small squares under a building.
func _draw_pips(center: Vector2, colors: Array[Color]) -> void:
	var left: float = center.x - (colors.size() - 1) * PIP_STEP * 0.5
	for i: int in colors.size():
		var pip_center: Vector2 = Vector2(left + i * PIP_STEP, center.y + PIP_OFFSET_Y)
		draw_rect(Rect2(pip_center - Vector2.ONE * PIP_SIZE * 0.5, Vector2.ONE * PIP_SIZE), colors[i])


func _draw_factory(factory: Factory) -> void:
	var center: Vector2 = HexLayout.hex_to_pixel(factory.hex)
	var rect: Rect2 = Rect2(center - FACTORY_SIZE * 0.5, FACTORY_SIZE)
	draw_rect(rect, FACTORY_COLOR if factory.powered else FACTORY_UNPOWERED_COLOR)
	if not factory.powered:
		draw_rect(rect, NO_POWER_COLOR, false, 1.0)

	var workers: Array[Person] = _world.factory_workers(factory)
	var working: int = 0
	for person: Person in workers:
		if person.working:
			working += 1
	var colors: Array[Color] = []
	for i: int in factory.type.worker_slots:
		var color: Color = PIP_FREE
		if i >= factory.open_slots:
			color = PIP_CLOSED
		elif i < working:
			color = PIP_WORKING
		elif i < workers.size():
			color = PIP_ASSIGNED
		colors.append(color)
	_draw_pips(center, colors)
