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

var map: HexMap
var rules: FaithRules
var karburators: Array[Karburator] = []
var field: AbsoluteField = AbsoluteField.new()
var people: Array[Person] = []
var tick_count: int = 0
## All randomness in the sim goes through this, so a seed replays a match.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_person_id: int = 1


func _init(p_map: HexMap, p_rules: FaithRules = null, p_seed: int = 0) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FaithRules.new()
	rng.seed = p_seed


## Advances the simulation by exactly one tick.
func tick() -> void:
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


## Returns the new person, or null if the hex is outside the map.
## Several people may share a hex. Traits are rolled from the rules.
func spawn_person(hex: Vector2i, faith: float = 0.0) -> Person:
	if not map.has_hex(hex):
		return null
	var person: Person = Person.new(_next_person_id, hex, faith)
	_next_person_id += 1
	person.is_leader = rng.randf() < rules.leader_chance
	person.is_disbeliever = rng.randf() < rules.disbeliever_chance
	people.append(person)
	people_changed.emit()
	return person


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
