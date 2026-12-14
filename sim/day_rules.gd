class_name DayRules
extends Resource
## Day and night cycle. Edited in data/day_rules.tres.
## A day starts in the morning; the last `night_seconds` of it are night.

@export var day_length_seconds: float = 600.0
## Zero means there is never a night.
@export var night_seconds: float = 0.0
