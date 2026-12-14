class_name PeopleView
extends Node2D
## Placeholder people, drawn compact so 7 fit on one hex:
##   body    colored by stage (calm, touched, converted); shape by role:
##           dot = worker, triangle = foreman, square = gendarme
##   ring    Faith 0-100 as an arc clockwise from the top
##   outline trait: gold = leader, blue = disbeliever, half and half = both
##   center  dark dot while working
##   glow    touched people glow
## Positions are snapshotted every tick and drawn interpolated between the
## last two snapshots, so movement looks smooth at 10 ticks per second.

const BODY_RADIUS: float = 2.2
const RING_RADIUS: float = 4.0
const RING_WIDTH: float = 1.1
const RING_POINTS: int = 24
const RING_BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)
const GLOW_RADIUS: float = 5.3
const GLOW_COLOR: Color = Color(1.0, 0.75, 0.3, 0.35)
const STAGE_COLORS: Dictionary[Person.Stage, Color] = {
	Person.Stage.CALM: Color("dfe6ee"),
	Person.Stage.TOUCHED: Color("f2a03d"),
	Person.Stage.CONVERTED: Color("9b4dca"),
}
const LEADER_COLOR: Color = Color("f5d742")
const DISBELIEVER_COLOR: Color = Color("4fc3e8")
const TRAIT_WIDTH: float = 1.0
const HIDDEN_ALPHA: float = 0.35
const WORK_MARK_RADIUS: float = 1.0
const WORK_MARK_COLOR: Color = Color("1d1d24")
## Positions inside a hex for the 1st, 2nd, ... person standing on it:
## the center, then a hexagon around it, squashed like the tile.
## One per place: World.MAX_PEOPLE_PER_HEX.
const SLOTS: Array[Vector2] = [
	Vector2(0, 0), Vector2(11, 0), Vector2(-11, 0), Vector2(5.5, -8.5),
	Vector2(-5.5, 8.5), Vector2(-5.5, -8.5), Vector2(5.5, 8.5),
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
	draw_arc(at, RING_RADIUS, 0.0, TAU, RING_POINTS, RING_BACKGROUND, RING_WIDTH)
	if person.faith > 0.0:
		var sweep: float = TAU * person.faith / Person.MAX_FAITH
		draw_arc(at, RING_RADIUS, -PI * 0.5, -PI * 0.5 + sweep, RING_POINTS, color, RING_WIDTH)
	_draw_body(person.role, at, color)
	_draw_traits(person, at)
	if person.working:
		draw_circle(at, WORK_MARK_RADIUS, WORK_MARK_COLOR)


func _draw_body(role: Person.Role, at: Vector2, color: Color) -> void:
	match role:
		Person.Role.GENDARME:
			var half: float = BODY_RADIUS * 0.95
			draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), color)
		Person.Role.FOREMAN:
			var r: float = BODY_RADIUS * 1.25
			draw_colored_polygon(PackedVector2Array([
				at + Vector2(0, -r), at + Vector2(r, r * 0.75), at + Vector2(-r, r * 0.75),
			]), color)
		_:
			draw_circle(at, BODY_RADIUS, color)


func _draw_traits(person: Person, at: Vector2) -> void:
	var leader: bool = person.is_leader and (person.leader_revealed or show_hidden_traits)
	var disbeliever: bool = person.is_disbeliever and (person.disbeliever_revealed or show_hidden_traits)
	var leader_color: Color = Color(LEADER_COLOR, 1.0 if person.leader_revealed else HIDDEN_ALPHA)
	var disbeliever_color: Color = Color(DISBELIEVER_COLOR, 1.0 if person.disbeliever_revealed else HIDDEN_ALPHA)
	if leader and disbeliever:
		draw_arc(at, BODY_RADIUS, PI * 0.5, PI * 1.5, RING_POINTS, leader_color, TRAIT_WIDTH)
		draw_arc(at, BODY_RADIUS, -PI * 0.5, PI * 0.5, RING_POINTS, disbeliever_color, TRAIT_WIDTH)
	elif leader:
		draw_arc(at, BODY_RADIUS, 0.0, TAU, RING_POINTS, leader_color, TRAIT_WIDTH)
	elif disbeliever:
		draw_arc(at, BODY_RADIUS, 0.0, TAU, RING_POINTS, disbeliever_color, TRAIT_WIDTH)
