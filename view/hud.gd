class_name Hud
extends CanvasLayer
## Top bar: clock in the top-right corner, three resource buttons in the top
## center. Each button opens a large details window (see InfoWindow).
## Text comes from translation keys.

const MONEY_KEY: String = "HUD_MONEY"
const PRICE_KEY: String = "HUD_PRICE"
const SALES_KEY: String = "HUD_SALES"
const PEOPLE_KEY: String = "HUD_PEOPLE"
const ENERGY_KEY: String = "HUD_ENERGY"
const WAGES_KEY: String = "HUD_WAGES"
const DAY_KEY: String = "HUD_DAY"
const NIGHT_KEY: String = "HUD_NIGHT"
const CULTS_KEY: String = "HUD_CULTS"
const ECONOMY_TITLE_KEY: String = "HUD_ECONOMY_TITLE"
const PEOPLE_TITLE_KEY: String = "HUD_PEOPLE_TITLE"
const ENERGY_TITLE_KEY: String = "HUD_ENERGY_TITLE"
const KARBURATOR_LINE_KEY: String = "HUD_KARBURATOR_LINE"
const KEYS: Array[String] = [
	MONEY_KEY, PRICE_KEY, SALES_KEY, PEOPLE_KEY, ENERGY_KEY, WAGES_KEY,
	DAY_KEY, NIGHT_KEY, CULTS_KEY, ECONOMY_TITLE_KEY, PEOPLE_TITLE_KEY,
	ENERGY_TITLE_KEY, KARBURATOR_LINE_KEY,
]
const MARGIN: int = 4
## Space the clock takes, so the selection panel can start below it.
const TOP_BAR_HEIGHT: int = 20
const FONT_SIZE: int = 8
const BUTTON_GAP: int = 3
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _world: World
var _karburator_types: Array[KarburatorType] = []
var _clock_panel: PanelContainer
var _resources_panel: PanelContainer
var _time: Label
var _money: Button
var _people: Button
var _energy: Button

var _economy_window: InfoWindow
var _price: Label
var _sales: Label
var _wages: Label
var _people_window: InfoWindow
var _cults: Label
var _energy_window: InfoWindow
var _karburator_lines: Array[Label] = []


## `karburator_types` are the sizes listed in the Energy window.
func setup(world: World, karburator_types: Array[KarburatorType]) -> void:
	_world = world
	_karburator_types = karburator_types
	for type: KarburatorType in karburator_types:
		_karburator_lines.append(_energy_window.add_line())


func _ready() -> void:
	_clock_panel = _make_panel(Control.MOUSE_FILTER_IGNORE)
	_time = Label.new()
	_time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_time.add_theme_font_size_override("font_size", FONT_SIZE)
	_clock_panel.add_child(_time)

	_resources_panel = _make_panel(Control.MOUSE_FILTER_STOP)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", BUTTON_GAP)
	_resources_panel.add_child(row)

	_economy_window = _make_window(ECONOMY_TITLE_KEY)
	_price = _economy_window.add_line()
	_sales = _economy_window.add_line()
	_wages = _economy_window.add_line()
	_people_window = _make_window(PEOPLE_TITLE_KEY)
	_cults = _people_window.add_line()
	_energy_window = _make_window(ENERGY_TITLE_KEY)

	_money = _make_button(row, _economy_window)
	_people = _make_button(row, _people_window)
	_energy = _make_button(row, _energy_window)


func _process(_delta: float) -> void:
	if _world == null:
		return
	var left: int = ceili(_world.seconds_to_switch())
	var time_key: String = NIGHT_KEY if _world.is_night() else DAY_KEY
	_time.text = tr(time_key) % [_world.day_number(), left / 60, left % 60]
	_money.text = tr(MONEY_KEY) % int(_world.money)
	_people.text = tr(PEOPLE_KEY) % [_world.payroll_count(), _world.total_beds()]
	_energy.text = tr(ENERGY_KEY) % _world.energy_mwh()
	if _economy_window.is_open():
		var market: Market = _world.market
		_price.text = tr(PRICE_KEY) % market.price()
		_sales.text = tr(SALES_KEY) % [market.sales_rate, market.sales_rate * market.price()]
		_wages.text = tr(WAGES_KEY) % _world.wages_per_second()
	if _people_window.is_open():
		_cults.text = tr(CULTS_KEY) % [_world.cults.size(), _world.people.size() - _world.payroll_count()]
	if _energy_window.is_open():
		_update_energy_window()
	_layout()


func _update_energy_window() -> void:
	for i: int in _karburator_types.size():
		var type: KarburatorType = _karburator_types[i]
		var built: int = 0
		var running: int = 0
		for karburator: Karburator in _world.karburators:
			if karburator.type == type:
				built += 1
				if karburator.running:
					running += 1
		_karburator_lines[i].text = tr(KARBURATOR_LINE_KEY) % [tr(type.name_key), built, running, running * type.energy_mwh]


func _layout() -> void:
	var screen: Vector2 = _clock_panel.get_viewport_rect().size
	# Text changes width every frame, so shrink the panels back to fit.
	_clock_panel.reset_size()
	_resources_panel.reset_size()
	_clock_panel.position = Vector2(screen.x - _clock_panel.size.x - MARGIN, MARGIN)
	_resources_panel.position = Vector2(roundf((screen.x - _resources_panel.size.x) * 0.5), MARGIN)


func _make_window(title_key: String) -> InfoWindow:
	var window: InfoWindow = InfoWindow.new(title_key)
	add_child(window)
	return window


func _make_panel(filter: Control.MouseFilter) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = filter
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	return panel


## A button styled like the build panel's; pressing it toggles `window`.
func _make_button(parent: Control, window: InfoWindow) -> Button:
	var button: Button = Button.new()
	button.focus_mode = Control.FOCUS_NONE
	# Formatted here, so the button must not translate the text again.
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.pressed.connect(window.toggle)
	parent.add_child(button)
	return button
