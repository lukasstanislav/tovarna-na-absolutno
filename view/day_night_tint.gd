class_name DayNightTint
extends CanvasModulate
## Darkens the map at night. Only the world canvas is tinted; HUD panels
## live on their own canvas layers and stay readable.

const NIGHT_COLOR: Color = Color(0.42, 0.47, 0.72)
## Seconds the tint takes to fade in at dusk and out at dawn.
const FADE_SECONDS: float = 6.0

var _world: World


func setup(world: World) -> void:
	_world = world


func _process(_delta: float) -> void:
	if _world == null:
		return
	color = Color.WHITE.lerp(NIGHT_COLOR, _darkness())


## 0 in full day, 1 in full night. Fades in after dusk and out after dawn.
## The very first morning starts bright.
func _darkness() -> float:
	var rules: DayRules = _world.day_rules
	var time_of_day: float = fmod(_world.time_seconds(), rules.day_length_seconds)
	if _world.is_night():
		var night_start: float = rules.day_length_seconds - rules.night_seconds
		return clampf((time_of_day - night_start) / FADE_SECONDS, 0.0, 1.0)
	if _world.day_number() == 1 or rules.night_seconds <= 0.0:
		return 0.0
	return 1.0 - clampf(time_of_day / FADE_SECONDS, 0.0, 1.0)
