class_name World
extends RefCounted
## Root of the simulation state. The view reads it and changes it only
## through the command methods below.

signal karburators_changed
signal field_changed
signal people_changed
signal ticked

const TICKS_PER_SECOND: int = 10
const TICK_SECONDS: float = 1.0 / TICKS_PER_SECOND
## A hex holds at most this many people. Standing people and people walking
## to it both take a place; people only passing through do not.
const MAX_PEOPLE_PER_HEX: int = 7
## How far a group order looks for free hexes around a full target.
const MAX_SPREAD_RADIUS: int = 4
const NO_HEX: Vector2i = Vector2i(2147483647, 2147483647)

var map: HexMap
var rules: FaithRules
var person_rules: PersonRules
var pathfinder: Pathfinder
var karburators: Array[Karburator] = []
var field: AbsoluteField = AbsoluteField.new()
var people: Array[Person] = []
var tick_count: int = 0
## All randomness in the sim goes through this, so a seed replays a match.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_person_id: int = 1


func _init(p_map: HexMap, p_rules: FaithRules = null, p_seed: int = 0,
		p_person_rules: PersonRules = null) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FaithRules.new()
	person_rules = p_person_rules if p_person_rules != null else PersonRules.new()
	pathfinder = Pathfinder.new(map)
	rng.seed = p_seed


## Advances the simulation by exactly one tick.
func tick() -> void:
	MovementSystem.step(people, person_rules, TICK_SECONDS)
	FaithSystem.step(people, field, rules, TICK_SECONDS)
	_reveal_traits()
	tick_count += 1
	ticked.emit()


func karburator_at(hex: Vector2i) -> Karburator:
	for karburator: Karburator in karburators:
		if karburator.hex == hex:
			return karburator
	return null


# --- Commands ---

## Returns the new reactor, or null if the hex is outside the map or taken.
func build_karburator(type: KarburatorType, hex: Vector2i) -> Karburator:
	if not map.has_hex(hex) or karburator_at(hex) != null:
		return null
	var karburator: Karburator = Karburator.new(type, hex)
	karburators.append(karburator)
	_on_karburators_changed()
	return karburator


## People standing on or walking to each hex.
func occupancy() -> Dictionary[Vector2i, int]:
	var result: Dictionary[Vector2i, int] = {}
	for person: Person in people:
		var hex: Vector2i = person.destination()
		result[hex] = result.get(hex, 0) + 1
	return result


func has_room(hex: Vector2i) -> bool:
	return map.has_hex(hex) and occupancy().get(hex, 0) < MAX_PEOPLE_PER_HEX


## Returns the new person, or null if the hex is outside the map or full.
## Traits are rolled from the rules.
func spawn_person(hex: Vector2i, faith: float = 0.0) -> Person:
	if not has_room(hex):
		return null
	var person: Person = Person.new(_next_person_id, hex, faith)
	_next_person_id += 1
	person.is_leader = rng.randf() < rules.leader_chance
	person.is_disbeliever = rng.randf() < rules.disbeliever_chance
	people.append(person)
	people_changed.emit()
	return person


## Sends people to `target`. Who does not fit there goes to the free hex
## nearest to the target (within MAX_SPREAD_RADIUS), and among equally near
## hexes to the one closest to them. Returns how many people got an order.
func order_group_move(group: Array[Person], target: Vector2i) -> int:
	var taken: Dictionary[Vector2i, int] = occupancy()
	for person: Person in group:
		taken[person.destination()] -= 1
	var ordered: int = 0
	for person: Person in group:
		if person.is_converted():
			taken[person.destination()] += 1
			continue
		var hex: Vector2i = _nearest_free_hex(target, person.hex, taken)
		# Capacity is tracked in `taken`, which already ignores the group's
		# old places, so the path is assigned without order_move's check.
		if hex != NO_HEX and _assign_path(person, hex):
			ordered += 1
		taken[person.destination()] = taken.get(person.destination(), 0) + 1
	return ordered


func _nearest_free_hex(target: Vector2i, from: Vector2i, taken: Dictionary[Vector2i, int]) -> Vector2i:
	for radius: int in MAX_SPREAD_RADIUS + 1:
		var best: Vector2i = NO_HEX
		for hex: Vector2i in Hex.ring(target, radius):
			if not map.has_hex(hex) or taken.get(hex, 0) >= MAX_PEOPLE_PER_HEX:
				continue
			if best == NO_HEX or Hex.distance(from, hex) < Hex.distance(from, best):
				best = hex
		if best != NO_HEX:
			return best
	return NO_HEX


## Sends a person to `target`. Walking people are idle. A person in the
## middle of a step finishes it first. Returns false if the person is
## converted (no longer takes orders), the target is full or it cannot be
## reached.
func order_move(person: Person, target: Vector2i) -> bool:
	if person.is_converted() or not map.has_hex(target):
		return false
	if target != person.destination() and occupancy().get(target, 0) >= MAX_PEOPLE_PER_HEX:
		return false
	return _assign_path(person, target)


func _assign_path(person: Person, target: Vector2i) -> bool:
	if person.is_converted() or not map.has_hex(target):
		return false
	var new_path: Array[Vector2i] = []
	var start: Vector2i = person.hex
	if person.is_moving() and person.step_progress > 0.0:
		start = person.path[0]
		new_path.append(start)
	else:
		person.step_progress = 0.0
	var rest: Array[Vector2i] = pathfinder.find_path(start, target)
	if rest.is_empty() and start != target:
		return false
	new_path.append_array(rest)
	person.path = new_path
	person.working = false
	people_changed.emit()
	return true


func set_person_working(person: Person, working: bool) -> void:
	if person.working != working:
		person.working = working
		people_changed.emit()


func remove_karburator(karburator: Karburator) -> void:
	if karburators.has(karburator):
		karburators.erase(karburator)
		_on_karburators_changed()


func set_karburator_running(karburator: Karburator, running: bool) -> void:
	if karburator.running != running:
		karburator.running = running
		_on_karburators_changed()


func set_karburator_output(karburator: Karburator, output: float) -> void:
	output = clampf(output, 0.0, 1.0)
	if not is_equal_approx(karburator.output, output):
		karburator.output = output
		_on_karburators_changed()


func _reveal_traits() -> void:
	var chance: float = rules.trait_reveal_per_second * TICK_SECONDS
	if chance <= 0.0:
		return
	for person: Person in people:
		if person.is_leader and not person.leader_revealed and rng.randf() < chance:
			person.leader_revealed = true
		if person.is_disbeliever and not person.disbeliever_revealed and rng.randf() < chance:
			person.disbeliever_revealed = true


func _on_karburators_changed() -> void:
	field.rebuild(map, karburators)
	karburators_changed.emit()
	field_changed.emit()
