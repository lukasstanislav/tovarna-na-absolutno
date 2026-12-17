class_name World
extends RefCounted
## Root of the simulation state. The view reads it and changes it only
## through the command methods below.

signal karburators_changed
signal factories_changed
signal houses_changed
signal cults_changed
signal field_changed
signal people_changed
signal ticked

const TICKS_PER_SECOND: int = 10
const TICK_SECONDS: float = 1.0 / TICKS_PER_SECOND
## A hex holds at most this many people. Standing people and people walking
## to it both take a place; people only passing through do not. Building
## hexes hold nobody: people stand around buildings and may walk through.
const MAX_PEOPLE_PER_HEX: int = 7
## How far a group order looks for free hexes around a full target.
const MAX_SPREAD_RADIUS: int = 4
const NO_HEX: Vector2i = Vector2i(2147483647, 2147483647)

var map: HexMap
var rules: FaithRules
var person_rules: PersonRules
var economy_rules: EconomyRules
var day_rules: DayRules
var cult_rules: CultRules
var pathfinder: Pathfinder
var money: float = 0.0
var karburators: Array[Karburator] = []
var factories: Array[Factory] = []
var houses: Array[House] = []
var cults: Array[Cult] = []
var cult_field: CultField = CultField.new()
var market: Market
var field: AbsoluteField = AbsoluteField.new()
var people: Array[Person] = []
var tick_count: int = 0
## All randomness in the sim goes through this, so a seed replays a match.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_person_id: int = 1
var _next_factory_id: int = 1
var _next_house_id: int = 1
var _next_cult_id: int = 1
var _unpaid_time: float = 0.0
var _was_night: bool = false


func _init(p_map: HexMap, p_rules: GameRules = null, p_seed: int = 0) -> void:
	var game_rules: GameRules = p_rules if p_rules != null else GameRules.create()
	map = p_map
	rules = game_rules.faith
	person_rules = game_rules.person
	economy_rules = game_rules.economy
	day_rules = game_rules.day
	cult_rules = game_rules.cult
	market = Market.new(game_rules.market)
	money = economy_rules.start_money
	pathfinder = Pathfinder.new(map)
	rng.seed = p_seed


## Advances the simulation by exactly one tick.
func tick() -> void:
	var night: bool = is_night()
	if night and not _was_night:
		_send_everyone_home()
	_was_night = night
	MovementSystem.step(people, person_rules, TICK_SECONDS)
	money += market.step(_update_work(TICK_SECONDS, night), TICK_SECONDS)
	_pay_wages(TICK_SECONDS)
	FaithSystem.step(people, field, rules, TICK_SECONDS, cult_field)
	_handle_conversions()
	_reveal_traits()
	tick_count += 1
	ticked.emit()


# --- Time ---

func time_seconds() -> float:
	return tick_count * TICK_SECONDS


## 1 on the first day.
func day_number() -> int:
	return int(time_seconds() / day_rules.day_length_seconds) + 1


func is_night() -> bool:
	if day_rules.night_seconds <= 0.0:
		return false
	return _time_of_day() >= day_rules.day_length_seconds - day_rules.night_seconds


## Seconds until night falls, or until morning while it is night.
func seconds_to_switch() -> float:
	var night_start: float = day_rules.day_length_seconds - day_rules.night_seconds
	if is_night():
		return day_rules.day_length_seconds - _time_of_day()
	return night_start - _time_of_day()


func _time_of_day() -> float:
	return fmod(time_seconds(), day_rules.day_length_seconds)


func factory_at(hex: Vector2i) -> Factory:
	for factory: Factory in factories:
		if factory.hex == hex:
			return factory
	return null


func house_at(hex: Vector2i) -> House:
	for house: House in houses:
		if house.hex == hex:
			return house
	return null


func cult_at(hex: Vector2i) -> Cult:
	for cult: Cult in cults:
		if cult.shrine == hex:
			return cult
	return null


## True if a building may go on the hex (money aside).
func can_build_at(hex: Vector2i) -> bool:
	return map.has_hex(hex) and not has_building(hex)


## True if a running Karburátor is within `max_distance` of the hex.
func is_powered_at(hex: Vector2i, max_distance: int) -> bool:
	for karburator: Karburator in karburators:
		if karburator.running and Hex.distance(karburator.hex, hex) <= max_distance:
			return true
	return false


## One building per hex. Cult shrines count as buildings.
func has_building(hex: Vector2i) -> bool:
	return karburator_at(hex) != null or factory_at(hex) != null \
		or house_at(hex) != null or cult_at(hex) != null


func cult_members(cult: Cult) -> Array[Person]:
	var result: Array[Person] = []
	for person: Person in people:
		if person.cult == cult:
			result.append(person)
	return result


## The game is lost when nobody works for MEAS any more.
func is_lost() -> bool:
	return payroll_count() == 0


func residents(house: House) -> Array[Person]:
	var result: Array[Person] = []
	for person: Person in people:
		if person.home == house:
			result.append(person)
	return result


func total_beds() -> int:
	var beds: int = 0
	for house: House in houses:
		beds += house.type.beds
	return beds


## Energy of all running Karburátors.
func energy_mwh() -> float:
	var total: float = 0.0
	for karburator: Karburator in karburators:
		if karburator.running:
			total += karburator.type.energy_mwh
	return total


## People who still work for MEAS and draw a wage.
func payroll_count() -> int:
	var count: int = 0
	for person: Person in people:
		if not person.is_converted():
			count += 1
	return count


func wages_per_second() -> float:
	var total: float = 0.0
	for person: Person in people:
		if not person.is_converted():
			total += wage_of(person)
	return total


func wage_of(person: Person) -> float:
	var base: float = economy_rules.wage_per_second
	match person.role:
		Person.Role.GENDARME:
			return base * economy_rules.gendarme_wage_multiplier
		Person.Role.FOREMAN:
			var team: int = 0
			if person.factory != null:
				team = factory_workers(person.factory).size() - 1
			return base * (economy_rules.foreman_wage_multiplier + team * economy_rules.foreman_bonus_per_worker)
	return base


func foreman_of(factory: Factory) -> Person:
	for person: Person in people:
		if person.factory == factory and person.role == Person.Role.FOREMAN:
			return person
	return null


## Changes a person's role. Returns false when not allowed:
## converted people take no roles, gendarmes must be revealed
## disbelievers, foremen must be assigned to a factory. A new foreman
## replaces the old one at that factory. Gendarmes leave their factory.
func set_role(person: Person, role: Person.Role) -> bool:
	if person.is_converted():
		return false
	match role:
		Person.Role.GENDARME:
			if not (person.is_disbeliever and person.disbeliever_revealed):
				return false
			person.factory = null
			person.away_time = 0.0
		Person.Role.FOREMAN:
			if person.factory == null:
				return false
			var current: Person = foreman_of(person.factory)
			if current != null and current != person:
				current.role = Person.Role.WORKER
	person.role = role
	people_changed.emit()
	return true


func factory_workers(factory: Factory) -> Array[Person]:
	var result: Array[Person] = []
	for person: Person in people:
		if person.factory == factory:
			result.append(person)
	return result


func karburator_at(hex: Vector2i) -> Karburator:
	for karburator: Karburator in karburators:
		if karburator.hex == hex:
			return karburator
	return null


# --- Commands ---

## Returns the new reactor, or null if the hex is outside the map or taken,
## or money does not cover the cost. `free` skips the cost (scenario setup).
func build_karburator(type: KarburatorType, hex: Vector2i, free: bool = false) -> Karburator:
	if not map.has_hex(hex) or has_building(hex) or not _pay(type.cost, free):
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
	return _has_room(hex, occupancy())


func _has_room(hex: Vector2i, taken: Dictionary[Vector2i, int]) -> bool:
	return map.has_hex(hex) and not has_building(hex) and taken.get(hex, 0) < MAX_PEOPLE_PER_HEX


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
			if not _has_room(hex, taken):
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
	if target != person.destination() and not has_room(target):
		return false
	return _assign_path(person, target)


func _assign_path(person: Person, target: Vector2i) -> bool:
	if person.is_converted():
		return false
	return _set_path(person, target)


## Path assignment without the player-order checks; also used to walk
## converted people to their cult.
func _set_path(person: Person, target: Vector2i) -> bool:
	if not map.has_hex(target):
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


## Returns the new factory, or null if the hex is outside the map or taken,
## or money does not cover the cost. `free` skips the cost (scenario setup).
func build_factory(type: FactoryType, hex: Vector2i, free: bool = false) -> Factory:
	if not map.has_hex(hex) or has_building(hex) or not _pay(type.cost, free):
		return null
	var factory: Factory = Factory.new(_next_factory_id, type, hex)
	_next_factory_id += 1
	factories.append(factory)
	_update_power()
	factories_changed.emit()
	return factory


## Returns the new house, or null if the hex is outside the map or taken,
## or money does not cover the cost. `free` skips the cost (scenario setup).
func build_house(type: HouseType, hex: Vector2i, free: bool = false) -> House:
	if not map.has_hex(hex) or has_building(hex) or not _pay(type.cost, free):
		return null
	var house: House = House.new(_next_house_id, type, hex)
	_next_house_id += 1
	houses.append(house)
	houses_changed.emit()
	return house


## Residents become homeless. No refund.
func remove_house(house: House) -> void:
	if not houses.has(house):
		return
	for person: Person in residents(house):
		person.home = null
	houses.erase(house)
	houses_changed.emit()
	people_changed.emit()


## Gives the person a bed in the nearest house with room. False if none.
func assign_home(person: Person) -> bool:
	var best: House = null
	for house: House in houses:
		if residents(house).size() >= house.type.beds:
			continue
		if best == null or Hex.distance(person.hex, house.hex) < Hex.distance(person.hex, best.hex):
			best = house
	if best == null:
		return false
	person.home = best
	people_changed.emit()
	return true


## Hires a new person into a free bed: they appear next to that house.
## Returns null if money does not cover the hire cost or no bed is free.
func hire_person() -> Person:
	if money < economy_rules.hire_cost:
		return null
	for house: House in houses:
		if residents(house).size() >= house.type.beds:
			continue
		var hex: Vector2i = _nearest_free_hex(house.hex, house.hex, occupancy())
		if hex == NO_HEX:
			continue
		var person: Person = spawn_person(hex)
		person.home = house
		money -= economy_rules.hire_cost
		return person
	return null


## The person leaves the map for good: frees their bed and factory slot.
func remove_person(person: Person) -> void:
	if people.has(person):
		people.erase(person)
		people_changed.emit()


func remove_factory(factory: Factory) -> void:
	if not factories.has(factory):
		return
	for person: Person in factory_workers(factory):
		_leave_factory(person)
	factories.erase(factory)
	factories_changed.emit()
	people_changed.emit()


## Assigns people to the factory while it has free slots and sends them
## there. People already assigned to it count without taking a new slot.
## Returns how many of the group are now assigned to it.
func assign_workers(group: Array[Person], factory: Factory) -> int:
	var free_slots: int = factory.type.worker_slots - factory_workers(factory).size()
	var assigned: Array[Person] = []
	for person: Person in group:
		if person.is_converted() or person.role == Person.Role.GENDARME:
			continue
		if person.factory == factory:
			assigned.append(person)
			continue
		if free_slots <= 0:
			continue
		_leave_factory(person)
		person.factory = factory
		person.away_time = 0.0
		free_slots -= 1
		assigned.append(person)
	order_group_move(assigned, factory.hex)
	people_changed.emit()
	return assigned.size()


## Throttles a factory: only `open_slots` of its workers may work.
func set_factory_open_slots(factory: Factory, open_slots: int) -> void:
	factory.open_slots = clampi(open_slots, 0, factory.type.worker_slots)
	factories_changed.emit()


func unassign(group: Array[Person]) -> void:
	for person: Person in group:
		_leave_factory(person)
	people_changed.emit()


## Clears the assignment. A foreman leaving his factory is a worker again.
func _leave_factory(person: Person) -> void:
	person.factory = null
	person.away_time = 0.0
	if person.role == Person.Role.FOREMAN:
		person.role = Person.Role.WORKER


## Who works or rests this tick, and workers walking back after standing
## elsewhere too long. Working means standing next to the assigned factory
## while it has power and an open slot; slots go to workers in list order.
## At night nobody works and nobody walks back; people at home rest.
## Returns the goods produced.
func _update_work(delta: float, night: bool) -> float:
	var produced: float = 0.0
	var to_return: Array[Person] = []
	var slots_used: Dictionary[Factory, int] = {}
	for person: Person in people:
		var factory: Factory = person.factory
		if person.is_converted():
			person.working = false
			person.resting = false
			person.factory = null
			continue
		person.resting = night and person.is_at_home()
		if night:
			person.working = false
			person.away_time = 0.0
			continue
		if factory == null:
			person.working = false
			continue
		var at_work: bool = not person.is_moving() and Hex.distance(person.hex, factory.hex) <= 1
		var used: int = slots_used.get(factory, 0)
		person.working = at_work and factory.powered and used < factory.open_slots
		if person.working:
			slots_used[factory] = used + 1
			produced += factory.type.goods_per_worker_per_second * delta
		if at_work or person.is_moving():
			person.away_time = 0.0
			continue
		person.away_time += delta
		if person.away_time >= person_rules.return_after_seconds:
			person.away_time = 0.0
			to_return.append(person)
	for person: Person in to_return:
		order_group_move([person] as Array[Person], person.factory.hex)
	return produced


## Newly converted people leave MEAS: they give up their job and bed,
## then join the nearest cult in range or found a new one where they stand.
func _handle_conversions() -> void:
	var changed: bool = false
	for person: Person in people:
		if not person.is_converted() or person.cult != null:
			continue
		_leave_factory(person)
		person.role = Person.Role.WORKER
		person.home = null
		person.working = false
		person.resting = false
		person.cult = _nearest_cult(person.hex)
		if person.cult == null:
			person.cult = _found_cult(person.hex)
		_walk_to_shrine(person)
		changed = true
	if changed:
		_rebuild_cult_field()
		people_changed.emit()
		cults_changed.emit()


func _nearest_cult(hex: Vector2i) -> Cult:
	var best: Cult = null
	for cult: Cult in cults:
		var distance: int = Hex.distance(hex, cult.shrine)
		if distance <= cult_rules.join_range and (best == null or distance < Hex.distance(hex, best.shrine)):
			best = cult
	return best


## The shrine goes on the nearest hex without a building.
func _found_cult(hex: Vector2i) -> Cult:
	var shrine: Vector2i = hex
	for radius: int in MAX_SPREAD_RADIUS + 1:
		var found: bool = false
		for candidate: Vector2i in Hex.ring(hex, radius):
			if map.has_hex(candidate) and not has_building(candidate):
				shrine = candidate
				found = true
				break
		if found:
			break
	var cult: Cult = Cult.new(_next_cult_id, shrine)
	_next_cult_id += 1
	cults.append(cult)
	return cult


func _walk_to_shrine(person: Person) -> void:
	person.path.clear()
	person.step_progress = 0.0
	var hex: Vector2i = _nearest_free_hex(person.cult.shrine, person.hex, occupancy())
	if hex != NO_HEX:
		_set_path(person, hex)


func _rebuild_cult_field() -> void:
	var members: Dictionary[Cult, int] = {}
	for person: Person in people:
		if person.cult != null:
			members[person.cult] = members.get(person.cult, 0) + 1
	cult_field.rebuild(map, cults, members, cult_rules)


## Nightfall: everyone with a home walks to it. People without a home
## stay where they are.
func _send_everyone_home() -> void:
	for house: House in houses:
		var group: Array[Person] = []
		for person: Person in residents(house):
			if not person.is_converted():
				group.append(person)
		order_group_move(group, house.hex)


func _pay(cost: float, free: bool) -> bool:
	if free:
		return true
	if money < cost:
		return false
	money -= cost
	return true


## Pays wages. When money runs out, one unpaid person leaves every
## leave_interval_seconds: disbelievers first, newest hires first.
func _pay_wages(delta: float) -> void:
	var due: float = wages_per_second() * delta
	if due <= 0.0:
		return
	if money >= due:
		money -= due
		_unpaid_time = 0.0
		return
	money = 0.0
	_unpaid_time += delta
	if _unpaid_time >= economy_rules.leave_interval_seconds:
		_unpaid_time = 0.0
		var leaving: Person = _next_to_leave()
		if leaving != null:
			remove_person(leaving)


func _next_to_leave() -> Person:
	var best: Person = null
	for person: Person in people:
		if person.is_converted():
			continue
		if best == null \
				or (person.is_disbeliever and not best.is_disbeliever) \
				or (person.is_disbeliever == best.is_disbeliever and person.id > best.id):
			best = person
	return best


func _update_power() -> void:
	for factory: Factory in factories:
		factory.powered = is_powered_at(factory.hex, factory.type.max_karburator_distance)


func remove_karburator(karburator: Karburator) -> void:
	if karburators.has(karburator):
		karburators.erase(karburator)
		_on_karburators_changed()


func set_karburator_running(karburator: Karburator, running: bool) -> void:
	if karburator.running != running:
		karburator.running = running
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
	_update_power()
	karburators_changed.emit()
	field_changed.emit()
	factories_changed.emit()
