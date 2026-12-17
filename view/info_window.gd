class_name InfoWindow
extends CanvasLayer
## Large fixed window covering 80% of the viewport, with a title and a close
## button. It cannot be moved. Only one window is open at a time: opening one
## closes the others. Esc closes it. Fill `body` with content.

const GROUP: StringName = &"info_windows"
const CLOSE_KEY: String = "HUD_CLOSE"
const KEYS: Array[String] = [CLOSE_KEY]
## Above other panels, below the game over screen.
const LAYER: int = 5
const SCREEN_FRACTION: float = 0.8
const FONT_SIZE: int = 8
const TITLE_FONT_SIZE: int = 12
const PADDING: int = 8
const TITLE_COLOR: Color = Color(1.0, 0.85, 0.4)
const BACKGROUND: Color = Color(0.08, 0.08, 0.1, 0.92)

## Container for the window's content, below the title row.
var body: VBoxContainer
var _panel: PanelContainer


func _init(title_key: String) -> void:
	layer = LAYER
	visible = false
	add_to_group(GROUP)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(PADDING)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.text = title_key
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button: Button = Button.new()
	close_button.text = CLOSE_KEY
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", FONT_SIZE)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(close)
	header.add_child(close_button)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	column.add_child(body)


func is_open() -> bool:
	return visible


func open() -> void:
	if is_inside_tree():
		for other: Node in get_tree().get_nodes_in_group(GROUP):
			if other != self:
				(other as InfoWindow).close()
	visible = true


func close() -> void:
	visible = false


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Adds a white text line to the body. Pass `translate = false` for text that
## is formatted in code, so it is not translated a second time.
func add_line(text: String = "", translate: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = text
	if not translate:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	body.add_child(label)
	return label


func _process(_delta: float) -> void:
	if not visible:
		return
	var screen: Vector2 = _panel.get_viewport_rect().size
	var window_size: Vector2 = (screen * SCREEN_FRACTION).round()
	_panel.size = window_size
	_panel.position = ((screen - window_size) * 0.5).round()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
