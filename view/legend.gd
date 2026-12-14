class_name Legend
extends CanvasLayer
## Key legend in the bottom-left corner. Text comes from translation keys.
## Never takes mouse input, so clicks pass through to the map.

const LINES: Array[String] = [
	"LEGEND_SELECT",
	"LEGEND_MOVE",
	"LEGEND_CAMERA",
	"LEGEND_ZOOM",
	"LEGEND_ASSIGN",
	"LEGEND_UNASSIGN",
	"LEGEND_GENDARME",
	"LEGEND_FOREMAN",
	"LEGEND_BUILD",
	"LEGEND_KARBURATOR",
	"LEGEND_FACTORY",
	"LEGEND_THROTTLE",
	"LEGEND_HOUSE",
	"LEGEND_SPAWN",
	"LEGEND_HEATMAP",
	"LEGEND_TRAITS",
	"LEGEND_TIME",
	"LEGEND_HIDE",
]
const TITLE: String = "LEGEND_TITLE"
const MARGIN: int = 4
const PADDING: int = 4
const FONT_SIZE: int = 8
const TITLE_COLOR: Color = Color("f5d742")
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _panel: PanelContainer


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(PADDING)
	_panel.add_theme_stylebox_override("panel", style)

	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 0)
	_panel.add_child(lines)
	lines.add_child(_make_label(TITLE, TITLE_COLOR))
	for key: String in LINES:
		lines.add_child(_make_label(key, Color.WHITE))

	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _make_label(key: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	return label
