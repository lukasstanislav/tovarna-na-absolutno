class_name Person
extends RefCounted
## One person on the map. Faith 0..100 decides the stage.
## Converted is final: at 100 Faith stops changing.

enum Stage { CALM, TOUCHED, CONVERTED }
## Worker: default. Foreman: leads the team at their factory and still
## works. Gendarme: revealed disbelievers only, does not work, calms Faith
## around them.
enum Role { WORKER, FOREMAN, GENDARME }

const MAX_FAITH: float = 100.0
const TOUCHED_FAITH: float = 50.0

var id: int
var hex: Vector2i
var faith: float = 0.0
var role: Role = Role.WORKER
## Working people gain Faith at the base rate, idle people faster.
## Derived every tick from the assignment, see World._update_work.
var working: bool = false
## At home at night. Resting people are not idle. Set each tick.
var resting: bool = false
## The cult a converted person belongs to, or null.
var cult: Cult = null
## Assigned workplace, or null. Kept while the person is sent elsewhere.
var factory: Factory = null
## Where this person sleeps, or null when homeless.
var home: House = null
## Seconds spent standing away from the assigned factory.
var away_time: float = 0.0

## Hexes still to walk, next one first. Empty when standing.
var path: Array[Vector2i] = []
## 0..1, how far along the step from `hex` to `path[0]`.
var step_progress: float = 0.0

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


## Standing next to their house (nobody stands on a building hex).
func is_at_home() -> bool:
	return home != null and not is_moving() and Hex.distance(hex, home.hex) <= 1


func is_moving() -> bool:
	return not path.is_empty()


## The hex this person stands on or is walking to.
func destination() -> Vector2i:
	return path.back() if is_moving() else hex


func is_converted() -> bool:
	return faith >= MAX_FAITH
