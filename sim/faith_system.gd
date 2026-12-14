class_name FaithSystem
## Advances Faith of all people by one step. Pure function over sim state.
## Later milestones add idle multiplier, leaders, disbelievers, gendarmes.


static func step(people: Array[Person], field: AbsoluteField, rules: FaithRules, delta: float) -> void:
	for person: Person in people:
		if person.is_converted():
			continue
		var strength: float = field.strength_at(person.hex)
		var rate: float = strength if strength > 0.0 else -rules.decay_outside_field
		person.faith = clampf(person.faith + rate * delta, 0.0, Person.MAX_FAITH)
