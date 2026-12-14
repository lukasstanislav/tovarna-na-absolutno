class_name Person
extends RefCounted
## One person on the map. Faith 0..100 decides the stage.
## Converted is final: at 100 Faith stops changing.

enum Stage { CALM, TOUCHED, CONVERTED }

const MAX_FAITH: float = 100.0
const TOUCHED_FAITH: float = 50.0

var id: int
var hex: Vector2i
var faith: float = 0.0
## Working people gain Faith at the base rate, idle people faster.
## Set by jobs (factories later); a prototype key toggles it for now.
var working: bool = false

## Traits act from the start but are hidden from the player until revealed.
var is_leader: bool = false
var is_disbeliever: bool = false
var leader_revealed: bool = false
var disbeliever_revealed: bool = false


func _init(p_id: int, p_hex: Vector2i, p_faith: float = 0.0) -> void:
	id = p_id
	hex = p_hex
	faith = clampf(p_faith, 0.0, MAX_FAITH)


func stage() -> Stage:
	if faith >= MAX_FAITH:
		return Stage.CONVERTED
	if faith >= TOUCHED_FAITH:
		return Stage.TOUCHED
	return Stage.CALM


func is_converted() -> bool:
	return faith >= MAX_FAITH
