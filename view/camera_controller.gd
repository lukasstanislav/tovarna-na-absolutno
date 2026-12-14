class_name CameraController
extends Camera2D
## RTS camera: keyboard pan, middle-mouse drag, integer zoom toward the cursor.
## Trackpad (macOS sends gestures, not wheel events): two-finger scroll pans,
## pinch zooms.
## Keeps the view inside `bounds` (world pixels); centers on an axis where
## the map is smaller than the view.

## Pan speed in viewport pixels per second, so it feels the same at any zoom.
const PAN_SPEED: float = 400.0
const MIN_ZOOM: int = 1
const MAX_ZOOM: int = 3
## Viewport pixels per unit of trackpad pan gesture delta.
const PAN_GESTURE_SPEED: float = 8.0
## How far a pinch must go (sum of factor - 1) before zoom changes one step.
const PINCH_STEP: float = 0.25

var bounds: Rect2 = Rect2()
var _zoom_level: int = 1
var _pinch: float = 0.0


func _process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if direction != Vector2.ZERO:
		position += direction * PAN_SPEED * delta / _zoom_level
		_clamp_to_bounds()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		position -= motion.relative / _zoom_level
		_clamp_to_bounds()
		return
	var pan: InputEventPanGesture = event as InputEventPanGesture
	if pan != null:
		position += pan.delta * PAN_GESTURE_SPEED / _zoom_level
		_clamp_to_bounds()
		return
	var pinch: InputEventMagnifyGesture = event as InputEventMagnifyGesture
	if pinch != null:
		_pinch += pinch.factor - 1.0
		if absf(_pinch) >= PINCH_STEP:
			_zoom_at(_zoom_level + (1 if _pinch > 0.0 else -1), pinch.position)
			_pinch = 0.0
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(_zoom_level + 1, button.position)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(_zoom_level - 1, button.position)


## Changes zoom while keeping the world point under `screen_point` in place.
func _zoom_at(level: int, screen_point: Vector2) -> void:
	level = clampi(level, MIN_ZOOM, MAX_ZOOM)
	if level == _zoom_level:
		return
	var from_center: Vector2 = screen_point - get_viewport_rect().size * 0.5
	var world_point: Vector2 = position + from_center / _zoom_level
	_zoom_level = level
	zoom = Vector2(level, level)
	position = world_point - from_center / level
	_clamp_to_bounds()


func _clamp_to_bounds() -> void:
	if not bounds.has_area():
		return
	var half_view: Vector2 = get_viewport_rect().size * 0.5 / _zoom_level
	var low: Vector2 = bounds.position + half_view
	var high: Vector2 = bounds.end - half_view
	var center: Vector2 = bounds.get_center()
	position.x = center.x if low.x > high.x else clampf(position.x, low.x, high.x)
	position.y = center.y if low.y > high.y else clampf(position.y, low.y, high.y)
