class_name FactoryType
extends Resource
## Static data for one factory tier. Balancing happens in data/*.tres.

## Translation key of the name shown to the player.
@export var name_key: String = ""

@export var worker_slots: int = 0
## Needs a running Karburátor within this many hexes to have power.
@export var max_karburator_distance: int = 0
## Goods produced per second by each worker who is actually working.
@export var goods_per_worker_per_second: float = 0.0
@export var cost: float = 0.0
