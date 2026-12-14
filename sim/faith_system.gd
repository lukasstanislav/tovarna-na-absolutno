class_name FaithSystem
## Advances Faith of all people by one step. Pure function over sim state.
##
## All changes are computed from the Faith values at the start of the step
## and applied afterwards, so the order of people does not matter.
## Converted people do not change and exert no influence: they have left.


static func step(people: Array[Person], field: AbsoluteField, rules: FaithRules, delta: float) -> void:
	var leaders: Array[Person] = []
	var disbelievers: Array[Person] = []
	for person: Person in people:
		if person.is_converted():
			continue
		if person.is_leader:
			leaders.append(person)
		if person.is_disbeliever:
			disbelievers.append(person)

	var changes: Array[float] = []
	changes.resize(people.size())
	for i: int in people.size():
		changes[i] = _rate_for(people[i], field, rules, leaders, disbelievers) * delta

	for i: int in people.size():
		var person: Person = people[i]
		if not person.is_converted():
			person.faith = clampf(person.faith + changes[i], 0.0, Person.MAX_FAITH)


## Faith change per second for one person. Gains and losses are summed
## separately because disbelievers slow down gains only.
static func _rate_for(person: Person, field: AbsoluteField, rules: FaithRules,
		leaders: Array[Person], disbelievers: Array[Person]) -> float:
	if person.is_converted():
		return 0.0
	var gain: float = 0.0
	var loss: float = 0.0

	var strength: float = field.strength_at(person.hex)
	if strength > 0.0:
		gain += strength if person.working else strength * rules.idle_multiplier
	else:
		loss += rules.decay_outside_field

	for leader: Person in leaders:
		if leader == person or Hex.distance(leader.hex, person.hex) > rules.leader_range:
			continue
		var pull: float = leader_pull(leader.faith, rules)
		if pull > 0.0:
			gain += pull
		else:
			loss -= pull

	for disbeliever: Person in disbelievers:
		if disbeliever != person and Hex.distance(disbeliever.hex, person.hex) <= rules.disbeliever_range:
			loss += rules.disbeliever_rate

	if person.is_disbeliever:
		gain *= rules.disbeliever_gain_multiplier
	return gain - loss


## Signed pull of a leader on people in range, in Faith per second.
static func leader_pull(leader_faith: float, rules: FaithRules) -> float:
	var half: float = Person.MAX_FAITH * 0.5
	return rules.leader_max_rate * (leader_faith - half) / half
