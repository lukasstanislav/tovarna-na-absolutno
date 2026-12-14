class_name Karburator
extends RefCounted
## One placed reactor. Emits the Absolute while running.

var hex: Vector2i
var type: KarburatorType
var running: bool = true
## How hard the reactor runs, 0..1. Scales energy and field strength.
var output: float = 1.0


func _init(p_type: KarburatorType, p_hex: Vector2i) -> void:
	type = p_type
	hex = p_hex


## Faith gain rate this reactor adds at `target`, in Faith per second.
func field_strength_at(target: Vector2i) -> float:
	if not running or output <= 0.0:
		return 0.0
	var distance: int = Hex.distance(hex, target)
	if distance > type.field_radius:
		return 0.0
	var falloff: float = 1.0 - float(distance) / float(type.field_radius + 1)
	return type.peak_faith_rate * output * falloff
