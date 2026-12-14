class_name FaithBreakdown
extends RefCounted
## Where one person's Faith change comes from, in Faith per second.
## Positive raises Faith, negative lowers it. The parts add up to total().
## Influences from traits the player has not discovered yet are kept apart
## (`*_hidden`), so the view can show them without giving the trait away.

## Field gain at the base (working) rate.
var field: float = 0.0
## Extra field gain for being idle.
var idle: float = 0.0
## Loss for standing outside every field.
var outside_field: float = 0.0
## Faster loss for resting at home at night outside every field.
var resting: float = 0.0
## Pressure from nearby cult shrines.
var cult: float = 0.0
## Net pull of nearby leaders, revealed or not.
var leaders_known: float = 0.0
var leaders_hidden: float = 0.0
## Loss from nearby disbelievers, revealed or not.
var disbelievers_known: float = 0.0
var disbelievers_hidden: float = 0.0
## Loss from nearby gendarmes.
var gendarmes: float = 0.0
## Pull of the foreman of the person's team.
var foreman: float = 0.0
## Gains cut by the person's own disbelief (zero or negative).
var own_disbelief: float = 0.0
## True when the person's own disbeliever trait is not revealed.
var own_disbelief_hidden: bool = false


func total() -> float:
	return field + idle + outside_field + resting + cult + leaders_known + leaders_hidden \
		+ disbelievers_known + disbelievers_hidden + gendarmes + foreman + own_disbelief
