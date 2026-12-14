class_name GameOver
extends CanvasLayer
## Centered message when the game is lost. Text comes from translation keys.

const TITLE_KEY: String = "GAME_OVER_TITLE"
const TEXT_KEY: String = "GAME_OVER_TEXT"
const KEYS: Array[String] = [TITLE_KEY, TEXT_KEY]
const TITLE_SIZE: int = 16
const TEXT_SIZE: int = 8
const TITLE_COLOR: Color = Color("9b4dca")
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.75)

var _panel: PanelContainer
var _text: Label


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	var title: Label = Label.new()
	title.text = TITLE_KEY
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", TITLE_SIZE)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	box.add_child(title)
	_text = Label.new()
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", TEXT_SIZE)
	box.add_child(_text)
	add_child(_panel)
	_panel.visible = false


func show_lost(day: int) -> void:
	_text.text = tr(TEXT_KEY) % day
	_panel.visible = true
	_panel.reset_size()
	_panel.position = (_panel.get_viewport_rect().size - _panel.size) * 0.5
