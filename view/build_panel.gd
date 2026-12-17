class_name BuildPanel
extends CanvasLayer
## Bottom-center row of build buttons, one per building type, with cost.
## Buttons are disabled while money does not cover the cost; the one being
## placed stays pressed. Clicking starts placement mode.

const BUTTON_KEY: String = "BUILD_BUTTON"
const KEYS: Array[String] = [BUTTON_KEY]
const MARGIN: int = 4
const FONT_SIZE: int = 8
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _world: World
var _placement: PlacementController
var _types: Array[Resource] = []
var _buttons: Array[Button] = []
var _panel: PanelContainer
var _row: HBoxContainer


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(4)
	_panel.add_theme_stylebox_override("panel", style)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 3)
	_panel.add_child(_row)
	add_child(_panel)


func setup(world: World, placement: PlacementController, types: Array[Resource]) -> void:
	_world = world
	_placement = placement
	_types = types
	for type: Resource in types:
		var button: Button = Button.new()
		# Formatted here, so the button must not translate the text again.
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.text = tr(BUTTON_KEY) % [tr(type.get("name_key")), int(type.get("cost"))]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", FONT_SIZE)
		button.pressed.connect(_on_pressed.bind(type))
		_row.add_child(button)
		_buttons.append(button)
	_panel.reset_size()


func _process(_delta: float) -> void:
	if _world == null:
		return
	for i: int in _types.size():
		var type: Resource = _types[i]
		_buttons[i].disabled = _world.money < float(type.get("cost"))
		_buttons[i].set_pressed_no_signal(_placement.placing == type)
	var screen: Vector2 = _panel.get_viewport_rect().size
	_panel.position = Vector2((screen.x - _panel.size.x) * 0.5, screen.y - _panel.size.y - MARGIN)


func _on_pressed(type: Resource) -> void:
	if _placement.placing == type:
		_placement.cancel()
	else:
		_placement.start(type)
