extends GutTest
## Tests for FaithSystem.breakdown: the parts must add up to the change the
## step applies, and hidden traits must stay in the hidden parts.

var _rules: FaithRules
var _field: AbsoluteField
var _map: HexMap


func before_each() -> void:
	_rules = FaithRules.new()
	_rules.decay_outside_field = 0.1
	_rules.idle_multiplier = 2.0
	_rules.leader_max_rate = 0.1
	_rules.leader_range = 3
	_rules.disbeliever_gain_multiplier = 0.3
	_rules.disbeliever_rate = 0.05
	_rules.disbeliever_range = 2
	_map = HexMap.new(20, 20)
	_field = AbsoluteField.new()
	var type: KarburatorType = KarburatorType.new()
	type.peak_faith_rate = 0.2
	type.field_radius = 4
	_field.rebuild(_map, [Karburator.new(type, _map.center())] as Array[Karburator])


func _person(offset: Vector2i, faith: float = 20.0) -> Person:
	var hex: Vector2i = _map.center() + offset
	return Person.new(hex.x * 1000 + hex.y + int(faith), hex, faith)


func _parts(person: Person, people: Array[Person]) -> FaithBreakdown:
	return FaithSystem.breakdown_in(person, people, _field, _rules)


## The breakdown total must be exactly what one step applies.
func _assert_total_matches_step(person: Person, people: Array[Person]) -> void:
	var expected: float = _parts(person, people).total()
	var before: float = person.faith
	FaithSystem.step(people, _field, _rules, 1.0)
	assert_almost_eq(person.faith - before, expected, 0.0001)


func test_idle_person_in_field() -> void:
	var person: Person = _person(Vector2i(1, 0))
	var parts: FaithBreakdown = _parts(person, [person] as Array[Person])
	assert_almost_eq(parts.field, 0.16, 0.0001)
	assert_almost_eq(parts.idle, 0.16, 0.0001)
	assert_eq(parts.outside_field, 0.0)
	_assert_total_matches_step(person, [person] as Array[Person])


func test_working_person_has_no_idle_part() -> void:
	var person: Person = _person(Vector2i(1, 0))
	person.working = true
	assert_eq(_parts(person, [person] as Array[Person]).idle, 0.0)


func test_outside_field_decays() -> void:
	var person: Person = _person(Vector2i(8, 0))
	var parts: FaithBreakdown = _parts(person, [person] as Array[Person])
	assert_almost_eq(parts.outside_field, -0.1, 0.0001)
	assert_eq(parts.field, 0.0)
	_assert_total_matches_step(person, [person] as Array[Person])


func test_known_and_hidden_leaders_are_split() -> void:
	var person: Person = _person(Vector2i(8, 0))
	var known: Person = _person(Vector2i(9, 0), 75.0)
	known.is_leader = true
	known.leader_revealed = true
	var hidden: Person = _person(Vector2i(7, 0), 25.0)
	hidden.is_leader = true
	var people: Array[Person] = [person, known, hidden]
	var parts: FaithBreakdown = _parts(person, people)
	assert_almost_eq(parts.leaders_known, 0.05, 0.0001)
	assert_almost_eq(parts.leaders_hidden, -0.05, 0.0001)
	_assert_total_matches_step(person, people)


func test_known_and_hidden_disbelievers_are_split() -> void:
	var person: Person = _person(Vector2i(8, 0))
	var known: Person = _person(Vector2i(9, 0), 0.0)
	known.is_disbeliever = true
	known.disbeliever_revealed = true
	var hidden: Person = _person(Vector2i(7, 0), 0.0)
	hidden.is_disbeliever = true
	var people: Array[Person] = [person, known, hidden]
	var parts: FaithBreakdown = _parts(person, people)
	assert_almost_eq(parts.disbelievers_known, -0.05, 0.0001)
	assert_almost_eq(parts.disbelievers_hidden, -0.05, 0.0001)
	_assert_total_matches_step(person, people)


func test_own_disbelief_cuts_all_gains() -> void:
	var person: Person = _person(Vector2i(1, 0))
	person.is_disbeliever = true
	var leader: Person = _person(Vector2i(2, 0), 75.0)
	leader.is_leader = true
	leader.working = true
	var people: Array[Person] = [person, leader]
	var parts: FaithBreakdown = _parts(person, people)
	# Gains: field 0.16 + idle 0.16 + leader 0.05 = 0.37, cut to 30 %.
	assert_almost_eq(parts.own_disbelief, -0.37 * 0.7, 0.0001)
	assert_true(parts.own_disbelief_hidden)
	person.disbeliever_revealed = true
	assert_false(_parts(person, people).own_disbelief_hidden)
	_assert_total_matches_step(person, people)


func test_converted_person_has_no_change() -> void:
	var person: Person = _person(Vector2i(1, 0), Person.MAX_FAITH)
	assert_eq(_parts(person, [person] as Array[Person]).total(), 0.0)


func test_signed_format_works() -> void:
	# The panel relies on the + flag in translated format strings.
	assert_eq("%+.2f/s" % 0.5, "+0.50/s")
	assert_eq("%+.2f/s" % -0.25, "-0.25/s")
