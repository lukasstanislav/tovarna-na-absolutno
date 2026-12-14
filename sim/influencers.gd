class_name Influencers
extends RefCounted
## People who change the Faith of others, collected once per step.
## Converted people have left MEAS and influence nobody this way.

var leaders: Array[Person] = []
var disbelievers: Array[Person] = []
var gendarmes: Array[Person] = []
## The foreman of each factory that has one.
var foremen: Dictionary[Factory, Person] = {}


static func collect(people: Array[Person]) -> Influencers:
	var result: Influencers = Influencers.new()
	for person: Person in people:
		if person.is_converted():
			continue
		if person.is_leader:
			result.leaders.append(person)
		if person.is_disbeliever:
			result.disbelievers.append(person)
		if person.role == Person.Role.GENDARME:
			result.gendarmes.append(person)
		elif person.role == Person.Role.FOREMAN and person.factory != null:
			result.foremen[person.factory] = person
	return result
