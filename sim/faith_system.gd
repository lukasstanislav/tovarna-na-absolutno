class_name FaithSystem
## Advances Faith of all people by one step. Pure function over sim state.
##
## All changes are computed from the Faith values at the start of the step
## and applied afterwards, so the order of people does not matter.
## Converted people do not change and exert no influence: they have left.


static func step(people: Array[Person], field: AbsoluteField, rules: FaithRules, delta: float,
		cult_field: CultField = null) -> void:
	var influencers: Influencers = Influencers.collect(people)
	var changes: Array[float] = []
	changes.resize(people.size())
	for i: int in people.size():
		changes[i] = breakdown(people[i], field, rules, influencers, cult_field).total() * delta

	for i: int in people.size():
		var person: Person = people[i]
		if not person.is_converted():
			person.faith = clampf(person.faith + changes[i], 0.0, Person.MAX_FAITH)


## Breakdown for one person against everyone in `people`. For display; the
## step itself collects the influencers once for all people.
static func breakdown_in(person: Person, people: Array[Person], field: AbsoluteField, rules: FaithRules,
		cult_field: CultField = null) -> FaithBreakdown:
	return breakdown(person, field, rules, Influencers.collect(people), cult_field)


## Faith change per second for one person, split by source. Disbelief cuts
## gains only, so it is applied to the sum of all gains.
static func breakdown(person: Person, field: AbsoluteField, rules: FaithRules,
		influencers: Influencers, cult_field: CultField = null) -> FaithBreakdown:
	var result: FaithBreakdown = FaithBreakdown.new()
	if person.is_converted():
		return result

	var strength: float = field.strength_at(person.hex)
	if strength > 0.0:
		result.field = strength
		var on_duty: bool = person.working or person.resting or person.role == Person.Role.GENDARME
		if not on_duty:
			result.idle = strength * (rules.idle_multiplier - 1.0)
	elif person.resting:
		result.resting = -rules.decay_resting_at_home
	else:
		result.outside_field = -rules.decay_outside_field

	if cult_field != null:
		result.cult = cult_field.strength_at(person.hex)

	var leader_gain: float = 0.0
	for leader: Person in influencers.leaders:
		if leader == person or Hex.distance(leader.hex, person.hex) > rules.leader_range:
			continue
		var pull: float = leader_pull(leader.faith, rules)
		leader_gain += maxf(pull, 0.0)
		if leader.leader_revealed:
			result.leaders_known += pull
		else:
			result.leaders_hidden += pull

	for disbeliever: Person in influencers.disbelievers:
		if disbeliever == person or Hex.distance(disbeliever.hex, person.hex) > rules.disbeliever_range:
			continue
		if disbeliever.disbeliever_revealed:
			result.disbelievers_known -= rules.disbeliever_rate
		else:
			result.disbelievers_hidden -= rules.disbeliever_rate

	for gendarme: Person in influencers.gendarmes:
		if gendarme != person and Hex.distance(gendarme.hex, person.hex) <= rules.gendarme_range:
			result.gendarmes -= rules.gendarme_rate

	var foreman_gain: float = 0.0
	if person.factory != null and person.role != Person.Role.FOREMAN \
			and influencers.foremen.has(person.factory):
		var foreman: Person = influencers.foremen[person.factory]
		result.foreman = foreman_pull(foreman.faith, rules)
		foreman_gain = maxf(result.foreman, 0.0)

	if person.is_disbeliever:
		var gain: float = result.field + result.idle + result.cult + leader_gain + foreman_gain
		result.own_disbelief = gain * (rules.disbeliever_gain_multiplier - 1.0)
		result.own_disbelief_hidden = not person.disbeliever_revealed
	return result


## Signed pull of a leader on people in range, in Faith per second.
static func leader_pull(leader_faith: float, rules: FaithRules) -> float:
	return rules.leader_max_rate * _from_middle(leader_faith)


## Signed pull of a foreman on his team, in Faith per second.
static func foreman_pull(foreman_faith: float, rules: FaithRules) -> float:
	return rules.foreman_max_rate * _from_middle(foreman_faith)


## -1 at Faith 0, 0 at 50, +1 at 100.
static func _from_middle(faith: float) -> float:
	var half: float = Person.MAX_FAITH * 0.5
	return (faith - half) / half
