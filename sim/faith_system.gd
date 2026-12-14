class_name FaithSystem
## Advances Faith of all people by one step. Pure function over sim state.
##
## All changes are computed from the Faith values at the start of the step
## and applied afterwards, so the order of people does not matter.
## Converted people do not change and exert no influence: they have left.


static func step(people: Array[Person], field: AbsoluteField, rules: FaithRules, delta: float,
		cult_field: CultField = null) -> void:
	var leaders: Array[Person] = []
	var disbelievers: Array[Person] = []
	_collect_influencers(people, leaders, disbelievers)

	var changes: Array[float] = []
	changes.resize(people.size())
	for i: int in people.size():
		changes[i] = breakdown(people[i], field, rules, leaders, disbelievers, cult_field).total() * delta

	for i: int in people.size():
		var person: Person = people[i]
		if not person.is_converted():
			person.faith = clampf(person.faith + changes[i], 0.0, Person.MAX_FAITH)


## Breakdown for one person against everyone in `people`. For display; the
## step itself collects the influencers once for all people.
static func breakdown_in(person: Person, people: Array[Person], field: AbsoluteField, rules: FaithRules,
		cult_field: CultField = null) -> FaithBreakdown:
	var leaders: Array[Person] = []
	var disbelievers: Array[Person] = []
	_collect_influencers(people, leaders, disbelievers)
	return breakdown(person, field, rules, leaders, disbelievers, cult_field)


## Faith change per second for one person, split by source. Disbelief cuts
## gains only, so it is applied to the sum of all gains.
static func breakdown(person: Person, field: AbsoluteField, rules: FaithRules,
		leaders: Array[Person], disbelievers: Array[Person], cult_field: CultField = null) -> FaithBreakdown:
	var result: FaithBreakdown = FaithBreakdown.new()
	if person.is_converted():
		return result

	var strength: float = field.strength_at(person.hex)
	if strength > 0.0:
		result.field = strength
		if not person.working and not person.resting:
			result.idle = strength * (rules.idle_multiplier - 1.0)
	elif person.resting:
		result.resting = -rules.decay_resting_at_home
	else:
		result.outside_field = -rules.decay_outside_field

	if cult_field != null:
		result.cult = cult_field.strength_at(person.hex)

	var leader_gain: float = 0.0
	for leader: Person in leaders:
		if leader == person or Hex.distance(leader.hex, person.hex) > rules.leader_range:
			continue
		var pull: float = leader_pull(leader.faith, rules)
		leader_gain += maxf(pull, 0.0)
		if leader.leader_revealed:
			result.leaders_known += pull
		else:
			result.leaders_hidden += pull

	for disbeliever: Person in disbelievers:
		if disbeliever == person or Hex.distance(disbeliever.hex, person.hex) > rules.disbeliever_range:
			continue
		if disbeliever.disbeliever_revealed:
			result.disbelievers_known -= rules.disbeliever_rate
		else:
			result.disbelievers_hidden -= rules.disbeliever_rate

	if person.is_disbeliever:
		var gain: float = result.field + result.idle + result.cult + leader_gain
		result.own_disbelief = gain * (rules.disbeliever_gain_multiplier - 1.0)
		result.own_disbelief_hidden = not person.disbeliever_revealed
	return result


## Signed pull of a leader on people in range, in Faith per second.
static func leader_pull(leader_faith: float, rules: FaithRules) -> float:
	var half: float = Person.MAX_FAITH * 0.5
	return rules.leader_max_rate * (leader_faith - half) / half


static func _collect_influencers(people: Array[Person], leaders: Array[Person], disbelievers: Array[Person]) -> void:
	for person: Person in people:
		if person.is_converted():
			continue
		if person.is_leader:
			leaders.append(person)
		if person.is_disbeliever:
			disbelievers.append(person)
