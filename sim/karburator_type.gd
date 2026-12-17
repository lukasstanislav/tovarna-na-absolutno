class_name KarburatorType
extends Resource
## Static data for one Karburátor size. Balancing happens in data/*.tres.

## Translation key of the name shown to the player.
@export var name_key: String = ""

## Faith gained per second on the reactor hex.
@export var peak_faith_rate: float = 0.0
## Hexes reached by the field. Strength falls linearly with distance and
## reaches zero one hex beyond this radius, so the edge ring still gets some.
@export var field_radius: int = 0
@export var cost: float = 0.0
## Energy produced while running, in MWh. Shown in the HUD.
@export var energy_mwh: float = 0.0
