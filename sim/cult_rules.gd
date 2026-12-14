class_name CultRules
extends Resource
## Balancing values for cults. Edited in data/cult_rules.tres.

## A converted person joins the nearest cult whose shrine is this close;
## otherwise they found a new cult where they stand.
@export var join_range: int = 0
## Faith per second each member adds on the shrine hex.
@export var pressure_per_member: float = 0.0
## Hexes reached around the shrine. Falls linearly like the Absolute field.
@export var pressure_radius: int = 0
## Cap on one cult's pressure on the shrine hex, however many members.
@export var max_pressure: float = 0.0
