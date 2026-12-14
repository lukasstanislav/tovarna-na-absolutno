class_name Factory
extends RefCounted
## One placed factory. Its workers are the people whose `factory` points
## here. The factory keeps no list of them, which avoids a reference cycle.

var id: int
var hex: Vector2i
var type: FactoryType
## True while a running Karburátor is within type.max_karburator_distance.
var powered: bool = false
## Throttle: how many slots may work, 0..type.worker_slots. Workers in
## closed slots stand idle. Starts fully open.
var open_slots: int = 0


func _init(p_id: int, p_type: FactoryType, p_hex: Vector2i) -> void:
	id = p_id
	type = p_type
	hex = p_hex
	open_slots = p_type.worker_slots
