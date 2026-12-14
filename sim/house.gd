class_name House
extends RefCounted
## One placed house. Residents are people whose `home` points here.

var id: int
var hex: Vector2i
var type: HouseType


func _init(p_id: int, p_type: HouseType, p_hex: Vector2i) -> void:
	id = p_id
	type = p_type
	hex = p_hex
