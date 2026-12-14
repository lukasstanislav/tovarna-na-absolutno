class_name PeopleView
extends Node2D
## Placeholder people: a dot colored by stage with a Faith bar above it.
## Positions are snapshotted every tick and drawn interpolated between the
## last two snapshots, so movement looks smooth at 10 ticks per second.
## Touched people glow, working people have a dark ring. Revealed traits
## show as a gold triangle (leader) or a blue square (disbeliever). Several people on one hex are spread out.

const DOT_RADIUS: float = 3.0
const GLOW_RADIUS: float = 6.0
const BAR_SIZE: Vector2 = Vector2(10, 2)
const BAR_OFFSET: Vector2 = Vector2(-5, -8)
const BAR_BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.6)
const STAGE_COLORS: Dictionary[Person.Stage, Color] = {
	Person.Stage.CALM: Color("dfe6ee"),
	Person.Stage.TOUCHED: Color("f2a03d"),
	Person.Stage.CONVERTED: Color("9b4dca"),
}
const GLOW_COLOR: Color = Color(1.0, 0.75, 0.3, 0.35)
## Trait markers to the right of the Faith bar.
const LEADER_COLOR: Color = Color("f5d742")
const DISBELIEVER_COLOR: Color = Color("4fc3e8")
const HIDDEN_ALPHA: float = 0.35
const MARKER_OFFSET: Vector2 = Vector2(7, -7)
## Working people get a dark ring, idle people none.
const WORK_RING_COLOR: Color = Color("1d1d24")
const WORK_RING_RADIUS: float = 4.0
## Positions inside a hex for the 1st, 2nd, ... person standing on it.
## One per place: World.MAX_PEOPLE_PER_HEX.
const SLOTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(-8, -4), Vector2(8, -4), Vector2(-8, 5),
	Vector2(8, 5), Vector2(0, -9), Vector2(0, 9),
]

## Debug: also draw hidden traits, faded.
var show_hidden_traits: bool = false
## 0..1, how far the current frame is between the last two ticks. Set by main.
var interpolation: float = 1.0
var _world: World
var _previous: Dictionary[int, Vector2] = {}
var _current: Dictionary[int, Vector2] = {}


func setup(world: World) -> void:
	_world = world
	_world.people_changed.connect(_snapshot)
	_world.ticked.connect(_on_ticked)
	_snapshot()


func set_show_hidden_traits(value: bool) -> void:
	show_hidden_traits = value


## Where the person is drawn this frame, in world pixels.
func drawn_position(person: Person) -> Vector2:
	if not _current.has(person.id):
		return HexLayout.hex_to_pixel(person.hex)
	return _previous[person.id].lerp(_current[person.id], interpolation)


func _process(_delta: float) -> void:
	queue_redraw()


func _on_ticked() -> void:
	_previous = _current
	_snapshot()


## Records where everyone is in the sim right now. People new since the
## last snapshot start without interpolation.
func _snapshot() -> void:
	var next: Dictionary[int, Vector2] = {}
	var used_slots: Dictionary[Vector2i, int] = {}
	for person: Person in _world.people:
		var slot: int = used_slots.get(person.hex, 0)
		used_slots[person.hex] = slot + 1
		var offset: Vector2 = SLOTS[slot % SLOTS.size()]
		var at: Vector2 = HexLayout.hex_to_pixel(person.hex) + offset
		if person.is_moving():
			var next_hex: Vector2 = HexLayout.hex_to_pixel(person.path[0]) + offset
			at = at.lerp(next_hex, person.step_progress)
		next[person.id] = at
	_current = next
	for id: int in _current:
		if not _previous.has(id):
			_previous[id] = _current[id]


func _draw() -> void:
	if _world == null:
		return
	for person: Person in _world.people:
		_draw_person(person, drawn_position(person))


func _draw_person(person: Person, at: Vector2) -> void:
	var stage: Person.Stage = person.stage()
	var color: Color = STAGE_COLORS[stage]
	if stage == Person.Stage.TOUCHED:
		draw_circle(at, GLOW_RADIUS, GLOW_COLOR)
	if person.working:
		draw_circle(at, WORK_RING_RADIUS, WORK_RING_COLOR)
	draw_circle(at, DOT_RADIUS, color)
	var bar_origin: Vector2 = at + BAR_OFFSET
	draw_rect(Rect2(bar_origin, BAR_SIZE), BAR_BACKGROUND)
	var fill: float = BAR_SIZE.x * person.faith / Person.MAX_FAITH
	draw_rect(Rect2(bar_origin, Vector2(fill, BAR_SIZE.y)), color)
	var marker: Vector2 = at + MARKER_OFFSET
	if person.is_leader and (person.leader_revealed or show_hidden_traits):
		_draw_leader_marker(marker, 1.0 if person.leader_revealed else HIDDEN_ALPHA)
		marker.x += 5
	if person.is_disbeliever and (person.disbeliever_revealed or show_hidden_traits):
		_draw_disbeliever_marker(marker, 1.0 if person.disbeliever_revealed else HIDDEN_ALPHA)


## Small upward triangle.
func _draw_leader_marker(at: Vector2, alpha: float) -> void:
	var points: PackedVector2Array = PackedVector2Array([at + Vector2(0, -2), at + Vector2(2, 2), at + Vector2(-2, 2)])
	draw_colored_polygon(points, Color(LEADER_COLOR, alpha))


## Small square.
func _draw_disbeliever_marker(at: Vector2, alpha: float) -> void:
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(DISBELIEVER_COLOR, alpha))
