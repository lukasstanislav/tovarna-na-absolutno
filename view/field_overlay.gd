class_name FieldOverlay
extends Node2D
## Heatmap of the Absolute field (yellow to red) and of cult pressure
## (purple, drawn on top). Redraws only when either changes.

## Strength drawn at full color: the center of a large Karburátor.
## Stronger hexes (overlapping fields) are clamped to it.
const FULL_STRENGTH: float = 0.2
const WEAK_COLOR: Color = Color(0.96, 0.84, 0.26, 0.25)
const STRONG_COLOR: Color = Color(0.84, 0.25, 0.16, 0.7)
const CULT_WEAK_COLOR: Color = Color(0.61, 0.3, 0.79, 0.2)
const CULT_STRONG_COLOR: Color = Color(0.45, 0.12, 0.62, 0.65)

var _world: World


func setup(world: World) -> void:
	_world = world
	_world.field_changed.connect(queue_redraw)
	_world.cults_changed.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _world == null:
		return
	for hex: Vector2i in _world.field.affected_hexes():
		var t: float = clampf(_world.field.strength_at(hex) / FULL_STRENGTH, 0.0, 1.0)
		draw_colored_polygon(HexLayout.polygon(HexLayout.hex_to_pixel(hex)), WEAK_COLOR.lerp(STRONG_COLOR, t))
	for hex: Vector2i in _world.cult_field.affected_hexes():
		var t: float = clampf(_world.cult_field.strength_at(hex) / FULL_STRENGTH, 0.0, 1.0)
		draw_colored_polygon(HexLayout.polygon(HexLayout.hex_to_pixel(hex)), CULT_WEAK_COLOR.lerp(CULT_STRONG_COLOR, t))
