class_name Cult
extends RefCounted
## A group of converted people around a shrine. Members are the people
## whose `cult` points here; the cult keeps no list, avoiding a cycle.

var id: int
## The shrine hex. It counts as a building: nobody stands on it.
var shrine: Vector2i


func _init(p_id: int, p_shrine: Vector2i) -> void:
	id = p_id
	shrine = p_shrine
