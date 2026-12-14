class_name Hud
extends CanvasLayer
## Small top-left readout of sim numbers. Text comes from translation keys.

const GOODS_KEY: String = "HUD_GOODS"
const MARGIN: int = 4
const FONT_SIZE: int = 8
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _world: World
var _goods: Label


func setup(world: World) -> void:
	_world = world


func _ready() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	_goods = Label.new()
	_goods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The text is formatted here, so the label must not translate it again.
	_goods.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_goods.add_theme_font_size_override("font_size", FONT_SIZE)
	panel.add_child(_goods)
	add_child(panel)
	panel.position = Vector2(MARGIN, MARGIN)


func _process(_delta: float) -> void:
	if _world != null:
		_goods.text = tr(GOODS_KEY) % int(_world.goods)
