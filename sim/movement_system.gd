class_name MovementSystem
## Moves people along their paths. Pure function over sim state.
## A person stays on `hex` until fully arrived at the next one, so Faith
## uses the hex they are leaving.


## Tolerance for float sums like 10 x 0.1, which land just below 1.0.
const ARRIVAL_EPSILON: float = 0.000001


static func step(people: Array[Person], rules: PersonRules, delta: float) -> void:
	for person: Person in people:
		if person.path.is_empty():
			continue
		if person.is_converted():
			person.path.clear()
			person.step_progress = 0.0
			continue
		person.step_progress += rules.walk_speed * delta
		while person.step_progress >= 1.0 - ARRIVAL_EPSILON and not person.path.is_empty():
			person.hex = person.path.pop_front()
			person.step_progress = maxf(person.step_progress - 1.0, 0.0)
		if person.path.is_empty():
			person.step_progress = 0.0
