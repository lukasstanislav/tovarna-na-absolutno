class_name Hud
extends CanvasLayer
## Small top-left readout of sim numbers. Text comes from translation keys.

const MONEY_KEY: String = "HUD_MONEY"
const PRICE_KEY: String = "HUD_PRICE"
const SALES_KEY: String = "HUD_SALES"
const PEOPLE_KEY: String = "HUD_PEOPLE"
const WAGES_KEY: String = "HUD_WAGES"
const DAY_KEY: String = "HUD_DAY"
const NIGHT_KEY: String = "HUD_NIGHT"
const CULTS_KEY: String = "HUD_CULTS"
const KEYS: Array[String] = [MONEY_KEY, PRICE_KEY, SALES_KEY, PEOPLE_KEY, WAGES_KEY, DAY_KEY, NIGHT_KEY, CULTS_KEY]
const MARGIN: int = 4
const FONT_SIZE: int = 8
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _world: World
var _time: Label
var _money: Label
var _price: Label
var _sales: Label
var _people: Label
var _wages: Label
var _cults: Label


func setup(world: World) -> void:
	_world = world


func _ready() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 0)
	panel.add_child(lines)
	_time = _make_label(lines)
	_money = _make_label(lines)
	_price = _make_label(lines)
	_sales = _make_label(lines)
	_people = _make_label(lines)
	_wages = _make_label(lines)
	_cults = _make_label(lines)
	add_child(panel)
	panel.position = Vector2(MARGIN, MARGIN)


func _process(_delta: float) -> void:
	if _world == null:
		return
	var market: Market = _world.market
	var left: int = ceili(_world.seconds_to_switch())
	var time_key: String = NIGHT_KEY if _world.is_night() else DAY_KEY
	_time.text = tr(time_key) % [_world.day_number(), left / 60, left % 60]
	_money.text = tr(MONEY_KEY) % int(_world.money)
	_price.text = tr(PRICE_KEY) % market.price()
	_sales.text = tr(SALES_KEY) % [market.sales_rate, market.sales_rate * market.price()]
	_people.text = tr(PEOPLE_KEY) % [_world.payroll_count(), _world.total_beds()]
	_wages.text = tr(WAGES_KEY) % _world.wages_per_second()
	_cults.text = tr(CULTS_KEY) % [_world.cults.size(), _world.people.size() - _world.payroll_count()]


func _make_label(parent: Control) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The text is formatted here, so the label must not translate it again.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	parent.add_child(label)
	return label
