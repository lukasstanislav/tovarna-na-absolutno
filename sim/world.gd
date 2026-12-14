class_name World
extends RefCounted
## Root of the simulation state. The view reads it and changes it only
## through the command methods below.

signal karburators_changed
signal field_changed

var map: HexMap
var karburators: Array[Karburator] = []
var field: AbsoluteField = AbsoluteField.new()


func _init(p_map: HexMap) -> void:
	map = p_map


func karburator_at(hex: Vector2i) -> Karburator:
	for karburator: Karburator in karburators:
		if karburator.hex == hex:
			return karburator
	return null


# --- Commands ---

## Returns the new reactor, or null if the hex is outside the map or taken.
func build_karburator(type: KarburatorType, hex: Vector2i) -> Karburator:
	if not map.has_hex(hex) or karburator_at(hex) != null:
		return null
	var karburator: Karburator = Karburator.new(type, hex)
	karburators.append(karburator)
	_on_karburators_changed()
	return karburator


func remove_karburator(karburator: Karburator) -> void:
	if karburators.has(karburator):
		karburators.erase(karburator)
		_on_karburators_changed()


func set_karburator_running(karburator: Karburator, running: bool) -> void:
	if karburator.running != running:
		karburator.running = running
		_on_karburators_changed()


func set_karburator_output(karburator: Karburator, output: float) -> void:
	output = clampf(output, 0.0, 1.0)
	if not is_equal_approx(karburator.output, output):
		karburator.output = output
		_on_karburators_changed()


func _on_karburators_changed() -> void:
	field.rebuild(map, karburators)
	karburators_changed.emit()
	field_changed.emit()
