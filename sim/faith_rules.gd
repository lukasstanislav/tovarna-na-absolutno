class_name FaithRules
extends Resource
## Balancing values for Faith change and traits. Edited in data/faith_rules.tres.
## Rates are Faith per second, ranges are in hexes. Defaults are neutral
## (no effect), so every real value lives in the data file.

@export_group("Field")
## Loss per second for people standing outside every field.
@export var decay_outside_field: float = 0.0
## Multiplier on field gain for people who are not working.
@export var idle_multiplier: float = 1.0
## Loss per second while resting at home at night outside every field.
## Replaces decay_outside_field for that time.
@export var decay_resting_at_home: float = 0.0

@export_group("Leader")
## Share of new people who are leaders, 0..1.
@export var leader_chance: float = 0.0
## Pull on others when the leader's Faith is 0 or 100. Scales linearly
## to zero at Faith 50. Above 50 raises others' Faith, below 50 lowers it.
@export var leader_max_rate: float = 0.0
@export var leader_range: int = 0

@export_group("Disbeliever")
## Share of new people who are disbelievers, 0..1.
@export var disbeliever_chance: float = 0.0
## Multiplier on every Faith gain of a disbeliever.
@export var disbeliever_gain_multiplier: float = 1.0
## Loss per second for others near a disbeliever.
@export var disbeliever_rate: float = 0.0
@export var disbeliever_range: int = 0

@export_group("Gendarme")
## Loss per second for MEAS people near a gendarme.
@export var gendarme_rate: float = 0.0
@export var gendarme_range: int = 0

@export_group("Foreman")
## Pull on the foreman's team when his Faith is 0 or 100, like a leader
## but for the whole team regardless of distance.
@export var foreman_max_rate: float = 0.0

@export_group("Reveal")
## Chance per second that a hidden trait becomes visible.
@export var trait_reveal_per_second: float = 0.0
