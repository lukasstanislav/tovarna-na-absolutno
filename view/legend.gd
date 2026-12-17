class_name Legend
extends CanvasLayer
## Big Help button in the top-left corner. It opens a window with the key
## legend. F1 does the same. Text comes from translation keys.

const LINES: Array[String] = [
	"LEGEND_SELECT",
	"LEGEND_MOVE",
	"LEGEND_CAMERA",
	"LEGEND_ZOOM",
	"LEGEND_ASSIGN",
	"LEGEND_UNASSIGN",
	"LEGEND_GENDARME",
	"LEGEND_FOREMAN",
	"LEGEND_SELECT_BUILDING",
	"LEGEND_BUILD",
	"LEGEND_PLACE",
	"LEGEND_THROTTLE",
	"LEGEND_SPAWN",
	"LEGEND_HEATMAP",
	"LEGEND_TRAITS",
	"LEGEND_TIME",
	"LEGEND_HIDE",
]
const TITLE: String = "LEGEND_TITLE"
const BUTTON_KEY: String = "HELP_BUTTON"
const MARGIN: int = 4
const BUTTON_FONT_SIZE: int = 12

var _window: InfoWindow


func _ready() -> void:
	var button: Button = Button.new()
	button.text = BUTTON_KEY
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.position = Vector2(MARGIN, MARGIN)
	add_child(button)

	_window = InfoWindow.new(TITLE)
	for key: String in LINES:
		_window.add_line(key, true)
	add_child(_window)
	button.pressed.connect(_window.toggle)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_window.toggle()
		get_viewport().set_input_as_handled()
