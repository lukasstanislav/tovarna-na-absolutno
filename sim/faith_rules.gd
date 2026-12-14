class_name FaithRules
extends Resource
## Balancing values for Faith change. Edited in data/faith_rules.tres.
## Rates are Faith per second.

## Loss per second for people standing outside every field.
@export var decay_outside_field: float = 0.0
## Multiplier on field gain for people who are not working.
@export var idle_multiplier: float = 1.0
