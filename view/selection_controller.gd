class_name SelectionController
extends Node2D
## Selects people with a click or a drag box (Shift adds) and orders the
## selection to walk to the right-clicked hex, or assigns it to the
## right-clicked factory. U unassigns, G toggles gendarme for everyone
## selected who qualifies, O toggles foreman for a single selected person.
## Clicking a building (with no person under the cursor) selects it
## instead; its details and buttons are in the selection panel.
## Selection is view state, the sim only sees commands.

const PICK_RADIUS: float = 6.0
## Mouse travel in pixels before a press becomes a drag box.
const DRAG_THRESHOLD: float = 4.0
const SELECTED_COLOR: Color = Color("7cf27c")
const BOX_FILL: Color = Color(0.49, 0.95, 0.49, 0.12)
const PATH_COLOR: Color = Color(0.49, 0.95, 0.49, 0.5)
const RING_RADIUS: float = 6.0
const ASSIGNMENT_COLOR: Color = Color(0.96, 0.63, 0.24, 0.5)
const BUILDING_OUTLINE_COLOR: Color = Color("f5d742")

var selected: Array[Person] = []
## The selected Karburator, Factory, House or Cult, or null. Never at the
## same time as selected people.
var selected_building: RefCounted = null
var _world: World
var _people_view: PeopleView
var _pressing: bool = false
var _dragging: bool = false
var _press_position: Vector2 = Vector2.ZERO


func setup(world: World, people_view: PeopleView) -> void:
	_world = world
	_people_view = people_view


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("unassign"):
		_world.unassign(selected)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_gendarme"):
		for person: Person in selected:
			var to: Person.Role = Person.Role.WORKER if person.role == Person.Role.GENDARME else Person.Role.GENDARME
			_world.set_role(person, to)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_foreman") and selected.size() == 1:
		var person: Person = selected[0]
		var to: Person.Role = Person.Role.WORKER if person.role == Person.Role.FOREMAN else Person.Role.FOREMAN
		_world.set_role(person, to)
		get_viewport().set_input_as_handled()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_pressing = true
				_dragging = false
				_press_position = get_local_mouse_position()
			elif _pressing:
				_pressing = false
				_finish_selection(button.shift_pressed)
			get_viewport().set_input_as_handled()
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed and not selected.is_empty():
			_order_move(HexLayout.pixel_to_hex(get_local_mouse_position()))
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and _pressing:
		if get_local_mouse_position().distance_to(_press_position) > DRAG_THRESHOLD:
			_dragging = true


func _process(_delta: float) -> void:
	# Converted people have left MEAS and can no longer be commanded;
	# unpaid people may have left the map.
	var still_ours: Array[Person] = []
	for person: Person in selected:
		if not person.is_converted() and _world.people.has(person):
			still_ours.append(person)
	selected = still_ours
	if selected_building != null and not _still_built(selected_building):
		selected_building = null
	queue_redraw()


## The building on a hex, whatever its kind, or null.
func building_at(hex: Vector2i) -> RefCounted:
	var karburator: Karburator = _world.karburator_at(hex)
	if karburator != null:
		return karburator
	var factory: Factory = _world.factory_at(hex)
	if factory != null:
		return factory
	var house: House = _world.house_at(hex)
	if house != null:
		return house
	return _world.cult_at(hex)


func _still_built(building: RefCounted) -> bool:
	if building is Karburator:
		return _world.karburators.has(building as Karburator)
	if building is Factory:
		return _world.factories.has(building as Factory)
	if building is House:
		return _world.houses.has(building as House)
	return _world.cults.has(building as Cult)


static func building_hex(building: RefCounted) -> Vector2i:
	if building is Karburator:
		return (building as Karburator).hex
	if building is Factory:
		return (building as Factory).hex
	if building is House:
		return (building as House).hex
	return (building as Cult).shrine


func _finish_selection(additive: bool) -> void:
	var picked: Array[Person] = []
	if _dragging:
		var box: Rect2 = _drag_box()
		for person: Person in _world.people:
			if not person.is_converted() and box.has_point(_people_view.drawn_position(person)):
				picked.append(person)
	else:
		var nearest: Person = _person_at(get_local_mouse_position())
		if nearest != null:
			picked.append(nearest)
		else:
			var building: RefCounted = building_at(HexLayout.pixel_to_hex(get_local_mouse_position()))
			if building != null:
				_dragging = false
				selected.clear()
				selected_building = building
				return
	_dragging = false
	selected_building = null
	if not additive:
		selected.clear()
	for person: Person in picked:
		if not selected.has(person):
			selected.append(person)


func _person_at(point: Vector2) -> Person:
	var best: Person = null
	var best_distance: float = PICK_RADIUS
	for person: Person in _world.people:
		if person.is_converted():
			continue
		var distance: float = _people_view.drawn_position(person).distance_to(point)
		if distance <= best_distance:
			best = person
			best_distance = distance
	return best


func _order_move(target: Vector2i) -> void:
	var factory: Factory = _world.factory_at(target)
	if factory != null:
		_world.assign_workers(selected, factory)
	else:
		_world.order_group_move(selected, target)


func _drag_box() -> Rect2:
	return Rect2(_press_position, Vector2.ZERO).expand(get_local_mouse_position())


func _draw() -> void:
	if selected_building != null:
		var outline: PackedVector2Array = HexLayout.polygon(HexLayout.hex_to_pixel(building_hex(selected_building)))
		outline.append(outline[0])
		draw_polyline(outline, BUILDING_OUTLINE_COLOR, 1.5)
	for person: Person in selected:
		var at: Vector2 = _people_view.drawn_position(person)
		draw_arc(at, RING_RADIUS, 0.0, TAU, 16, SELECTED_COLOR, 1.0)
		if person.factory != null:
			draw_line(at, HexLayout.hex_to_pixel(person.factory.hex), ASSIGNMENT_COLOR, 1.0)
		if person.is_moving():
			var points: PackedVector2Array = PackedVector2Array([at])
			for hex: Vector2i in person.path:
				points.append(HexLayout.hex_to_pixel(hex))
			draw_polyline(points, PATH_COLOR, 1.0)
	if _dragging:
		var box: Rect2 = _drag_box()
		draw_rect(box, BOX_FILL)
		draw_rect(box, SELECTED_COLOR, false, 1.0)
