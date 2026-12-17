class_name SelectionPanel
extends CanvasLayer
## Right-side panel for the current selection. One person: their details
## and what changes their Faith right now. Several: only the count. A
## building: its stats and buttons (start/stop, slots, demolish). Nothing
## selected: hidden. Text comes from translation keys; values are formatted
## here every frame.
##
## Influences from traits the player has not discovered are summed into
## one "unknown" line, so the panel never gives a hidden trait away. The
## hidden-traits debug view (T) labels everything.

const TITLE_KEY: String = "PANEL_PERSON"
const COUNT_KEY: String = "PANEL_SELECTED_COUNT"
const FAITH_KEY: String = "PANEL_FAITH"
const STAGE_KEY: String = "PANEL_STAGE"
const STATE_KEY: String = "PANEL_STATE"
const WORKPLACE_KEY: String = "PANEL_WORKPLACE"
const HOME_KEY: String = "PANEL_HOME"
const TRAITS_KEY: String = "PANEL_TRAITS"
const ROLE_KEY: String = "PANEL_ROLE"
const WAGE_KEY: String = "PANEL_WAGE"
const ROLE_KEYS: Dictionary[Person.Role, String] = {
	Person.Role.WORKER: "ROLE_WORKER",
	Person.Role.FOREMAN: "ROLE_FOREMAN",
	Person.Role.GENDARME: "ROLE_GENDARME",
}
const STAGE_KEYS: Dictionary[Person.Stage, String] = {
	Person.Stage.CALM: "STAGE_CALM",
	Person.Stage.TOUCHED: "STAGE_TOUCHED",
	Person.Stage.CONVERTED: "STAGE_CONVERTED",
}
const WORKING_KEY: String = "STATE_WORKING"
const IDLE_KEY: String = "STATE_IDLE"
const WALKING_KEY: String = "STATE_WALKING"
const RESTING_KEY: String = "STATE_RESTING"
const FACTORY_KEY: String = "WORKPLACE_FACTORY"
const NO_WORKPLACE_KEY: String = "WORKPLACE_NONE"
const HOUSE_KEY: String = "HOME_HOUSE"
const HOMELESS_KEY: String = "HOME_NONE"
const LEADER_KEY: String = "TRAIT_LEADER"
const DISBELIEVER_KEY: String = "TRAIT_DISBELIEVER"
const NO_TRAITS_KEY: String = "TRAITS_NONE_KNOWN"
const HIDDEN_KEY: String = "TRAIT_HIDDEN"
const TOTAL_KEY: String = "INFLUENCE_TOTAL"
const FIELD_KEY: String = "INFLUENCE_FIELD"
const IDLE_INFLUENCE_KEY: String = "INFLUENCE_IDLE"
const OUTSIDE_KEY: String = "INFLUENCE_OUTSIDE"
const RESTING_INFLUENCE_KEY: String = "INFLUENCE_RESTING"
const CULT_INFLUENCE_KEY: String = "INFLUENCE_CULT"
const GENDARMES_INFLUENCE_KEY: String = "INFLUENCE_GENDARMES"
const FOREMAN_INFLUENCE_KEY: String = "INFLUENCE_FOREMAN"
const LEADERS_KEY: String = "INFLUENCE_LEADERS"
const DISBELIEVERS_KEY: String = "INFLUENCE_DISBELIEVERS"
const OWN_DISBELIEF_KEY: String = "INFLUENCE_OWN_DISBELIEF"
const UNKNOWN_KEY: String = "INFLUENCE_UNKNOWN"
## Every key this panel uses, for the translation test.
const KEYS: Array[String] = [
	TITLE_KEY, COUNT_KEY, FAITH_KEY, STAGE_KEY, STATE_KEY, WORKPLACE_KEY,
	HOME_KEY, TRAITS_KEY, ROLE_KEY, WAGE_KEY, "ROLE_WORKER", "ROLE_FOREMAN", "ROLE_GENDARME",
	GENDARMES_INFLUENCE_KEY, FOREMAN_INFLUENCE_KEY, "STAGE_CALM", "STAGE_TOUCHED", "STAGE_CONVERTED",
	WORKING_KEY, IDLE_KEY, WALKING_KEY, RESTING_KEY, FACTORY_KEY, NO_WORKPLACE_KEY,
	HOUSE_KEY, HOMELESS_KEY, LEADER_KEY, DISBELIEVER_KEY, NO_TRAITS_KEY, HIDDEN_KEY,
	TOTAL_KEY, FIELD_KEY, IDLE_INFLUENCE_KEY, OUTSIDE_KEY, RESTING_INFLUENCE_KEY, CULT_INFLUENCE_KEY, LEADERS_KEY,
	DISBELIEVERS_KEY, OWN_DISBELIEF_KEY, UNKNOWN_KEY,
]
const BUILDING_KEYS: Array[String] = [
	"BUILDING_SHRINE", "BUILDING_TITLE", "BUILDING_RUNNING", "BUILDING_STOPPED",
	"BUILDING_FIELD", "BUILDING_POWERS", "BUILDING_POWER_ON", "BUILDING_POWER_OFF",
	"BUILDING_WORKERS", "BUILDING_WORKING", "BUILDING_OPEN_SLOTS", "BUILDING_FOREMAN",
	"BUILDING_NO_FOREMAN", "BUILDING_OUTPUT", "BUILDING_RESIDENTS", "BUILDING_AT_HOME",
	"BUILDING_MEMBERS", "BUILDING_PRESSURE", "BUTTON_START", "BUTTON_STOP",
	"BUTTON_DEMOLISH", "BUTTON_FEWER_SLOTS", "BUTTON_MORE_SLOTS",
]
## Influences smaller than this (Faith per second) are not listed.
const MIN_INFLUENCE: float = 0.0005
const RAISE_COLOR: Color = Color("f2a03d")
const LOWER_COLOR: Color = Color("7fd0f0")

const MARGIN: int = 4
const WIDTH: int = 120
const FONT_SIZE: int = 8
const TITLE_COLOR: Color = Color("f5d742")
const BACKGROUND: Color = Color(0.0, 0.0, 0.0, 0.55)

var _world: World
var _selection: SelectionController
var _people_view: PeopleView
var _panel: PanelContainer
var _box: VBoxContainer
var _title: Label
## Label pool below the title, grown on demand.
var _lines: Array[Label] = []
var _visible_lines: int = -1
## Buttons of the selected building, rebuilt when the selection changes.
var _buttons: HBoxContainer
var _buttons_for: RefCounted = null
var _start_stop: Button


func setup(world: World, selection: SelectionController, people_view: PeopleView) -> void:
	_world = world
	_selection = selection
	_people_view = people_view


func _ready() -> void:
	_panel = PanelContainer.new()
	# Clicks on the panel must not fall through to the map.
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.custom_minimum_size = Vector2(WIDTH, 0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BACKGROUND
	style.set_content_margin_all(4)
	_panel.add_theme_stylebox_override("panel", style)
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 0)
	_panel.add_child(_box)
	_title = _make_label(_box, TITLE_COLOR)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 2)
	_buttons.visible = false
	_box.add_child(_buttons)
	add_child(_panel)
	_panel.visible = false


func _process(_delta: float) -> void:
	if _selection == null:
		return
	var selected: Array[Person] = _selection.selected
	var building: RefCounted = _selection.selected_building
	_panel.visible = building != null or not selected.is_empty()
	_set_buttons_for(building)
	if building != null:
		_show_building(building)
	elif selected.is_empty():
		return
	elif selected.size() > 1:
		_show_count(selected.size())
	else:
		_show_person(selected[0])
	var screen: Vector2 = _panel.get_viewport_rect().size
	# Below the HUD clock in the top-right corner.
	_panel.position = Vector2(screen.x - _panel.size.x - MARGIN, Hud.TOP_BAR_HEIGHT + MARGIN)


func _show_count(count: int) -> void:
	_title.text = tr(COUNT_KEY) % count
	_finish_lines(0)


func _show_person(person: Person) -> void:
	_title.text = tr(TITLE_KEY) % person.id
	var line: int = 0
	line = _set_line(line, tr(FAITH_KEY) % int(person.faith))
	line = _set_line(line, tr(STAGE_KEY) % tr(STAGE_KEYS[person.stage()]))
	line = _set_line(line, tr(ROLE_KEY) % tr(ROLE_KEYS[person.role]))
	if _world != null:
		line = _set_line(line, tr(WAGE_KEY) % _world.wage_of(person))
	line = _set_line(line, tr(STATE_KEY) % tr(_state_key(person)))
	line = _set_line(line, tr(WORKPLACE_KEY) % (tr(FACTORY_KEY) % person.factory.id if person.factory != null else tr(NO_WORKPLACE_KEY)))
	line = _set_line(line, tr(HOME_KEY) % (tr(HOUSE_KEY) % person.home.id if person.home != null else tr(HOMELESS_KEY)))
	line = _set_line(line, tr(TRAITS_KEY) % _traits_text(person))
	line = _add_influences(line, person)
	_finish_lines(line)


func _show_building(building: RefCounted) -> void:
	var line: int = 0
	if building is Karburator:
		var karburator: Karburator = building
		_title.text = tr(karburator.type.name_key)
		line = _set_line(line, tr("BUILDING_RUNNING" if karburator.running else "BUILDING_STOPPED"))
		line = _set_line(line, tr("BUILDING_FIELD") % [karburator.type.peak_faith_rate, karburator.type.field_radius])
		line = _set_line(line, tr("BUILDING_POWERS") % _powered_by(karburator))
		_start_stop.text = "BUTTON_STOP" if karburator.running else "BUTTON_START"
	elif building is Factory:
		var factory: Factory = building
		_title.text = tr("BUILDING_TITLE") % [tr(factory.type.name_key), factory.id]
		var workers: Array[Person] = _world.factory_workers(factory)
		var working: int = 0
		for person: Person in workers:
			if person.working:
				working += 1
		var foreman: Person = _world.foreman_of(factory)
		line = _set_line(line, tr("BUILDING_POWER_ON" if factory.powered else "BUILDING_POWER_OFF"))
		line = _set_line(line, tr("BUILDING_WORKERS") % [workers.size(), factory.type.worker_slots])
		line = _set_line(line, tr("BUILDING_WORKING") % working)
		line = _set_line(line, tr("BUILDING_OPEN_SLOTS") % [factory.open_slots, factory.type.worker_slots])
		line = _set_line(line, tr("BUILDING_FOREMAN") % foreman.id if foreman != null else tr("BUILDING_NO_FOREMAN"))
		line = _set_line(line, tr("BUILDING_OUTPUT") % (working * factory.type.goods_per_worker_per_second))
	elif building is House:
		var house: House = building
		_title.text = tr("BUILDING_TITLE") % [tr(house.type.name_key), house.id]
		var residents: Array[Person] = _world.residents(house)
		var at_home: int = 0
		for person: Person in residents:
			if person.is_at_home():
				at_home += 1
		line = _set_line(line, tr("BUILDING_RESIDENTS") % [residents.size(), house.type.beds])
		line = _set_line(line, tr("BUILDING_AT_HOME") % at_home)
	elif building is Cult:
		var cult: Cult = building
		_title.text = tr("BUILDING_TITLE") % [tr("BUILDING_SHRINE"), cult.id]
		line = _set_line(line, tr("BUILDING_MEMBERS") % _world.cult_members(cult).size())
		line = _set_line(line, tr("BUILDING_PRESSURE") % _world.cult_field.strength_at(cult.shrine))
	_finish_lines(line)


func _powered_by(karburator: Karburator) -> int:
	if not karburator.running:
		return 0
	var count: int = 0
	for factory: Factory in _world.factories:
		if Hex.distance(factory.hex, karburator.hex) <= factory.type.max_karburator_distance:
			count += 1
	return count


## Builds the button row for a newly selected building. Buttons call World
## commands directly; the row is kept while the same building stays selected.
func _set_buttons_for(building: RefCounted) -> void:
	if building == _buttons_for:
		return
	_buttons_for = building
	for child: Node in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	_start_stop = null
	if building is Karburator:
		var karburator: Karburator = building
		_start_stop = _add_button("BUTTON_STOP", func() -> void:
			_world.set_karburator_running(karburator, not karburator.running))
		_add_button("BUTTON_DEMOLISH", func() -> void: _world.remove_karburator(karburator))
	elif building is Factory:
		var factory: Factory = building
		_add_button("BUTTON_FEWER_SLOTS", func() -> void:
			_world.set_factory_open_slots(factory, factory.open_slots - 1))
		_add_button("BUTTON_MORE_SLOTS", func() -> void:
			_world.set_factory_open_slots(factory, factory.open_slots + 1))
		_add_button("BUTTON_DEMOLISH", func() -> void: _world.remove_factory(factory))
	elif building is House:
		var house: House = building
		_add_button("BUTTON_DEMOLISH", func() -> void: _world.remove_house(house))
	_buttons.visible = _buttons.get_child_count() > 0
	_visible_lines = -1


func _add_button(key: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.pressed.connect(action)
	_buttons.add_child(button)
	return button


## Total Faith change as a heading, then every non-zero source.
func _add_influences(line: int, person: Person) -> int:
	if _world == null:
		return line
	var parts: FaithBreakdown = FaithSystem.breakdown_in(person, _world.people, _world.field, _world.rules, _world.cult_field)
	line = _set_line(line, " ")
	line = _set_line(line, tr(TOTAL_KEY) % parts.total(), TITLE_COLOR)
	var show_hidden: bool = _people_view != null and _people_view.show_hidden_traits
	var unknown: float = 0.0
	var leaders: float = parts.leaders_known
	var disbelievers: float = parts.disbelievers_known
	var own_disbelief: float = parts.own_disbelief
	if show_hidden:
		leaders += parts.leaders_hidden
		disbelievers += parts.disbelievers_hidden
	else:
		unknown += parts.leaders_hidden + parts.disbelievers_hidden
		if parts.own_disbelief_hidden:
			unknown += own_disbelief
			own_disbelief = 0.0
	var sources: Array = [
		[FIELD_KEY, parts.field],
		[IDLE_INFLUENCE_KEY, parts.idle],
		[OUTSIDE_KEY, parts.outside_field],
		[RESTING_INFLUENCE_KEY, parts.resting],
		[CULT_INFLUENCE_KEY, parts.cult],
		[GENDARMES_INFLUENCE_KEY, parts.gendarmes],
		[FOREMAN_INFLUENCE_KEY, parts.foreman],
		[LEADERS_KEY, leaders],
		[DISBELIEVERS_KEY, disbelievers],
		[OWN_DISBELIEF_KEY, own_disbelief],
		[UNKNOWN_KEY, unknown],
	]
	for source: Array in sources:
		var value: float = source[1]
		if absf(value) >= MIN_INFLUENCE:
			line = _set_line(line, tr(source[0]) % value, RAISE_COLOR if value > 0.0 else LOWER_COLOR)
	return line


## Writes one line below the title and returns the next line index.
func _set_line(index: int, text: String, color: Color = Color.WHITE) -> int:
	while _lines.size() <= index:
		_lines.append(_make_label(_box, Color.WHITE))
		# Keep the button row below every line.
		_box.move_child(_buttons, -1)
	var label: Label = _lines[index]
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.visible = true
	return index + 1


## Hides unused lines. Containers do not shrink on their own, so the panel
## is resized whenever the number of lines changes.
func _finish_lines(used: int) -> void:
	for i: int in range(used, _lines.size()):
		_lines[i].visible = false
	if used != _visible_lines:
		_visible_lines = used
		_panel.reset_size()


func _state_key(person: Person) -> String:
	if person.is_moving():
		return WALKING_KEY
	if person.resting:
		return RESTING_KEY
	return WORKING_KEY if person.working else IDLE_KEY


## Revealed traits only, unless the hidden-traits debug view is on.
func _traits_text(person: Person) -> String:
	var show_hidden: bool = _people_view != null and _people_view.show_hidden_traits
	var parts: Array[String] = []
	if person.is_leader and (person.leader_revealed or show_hidden):
		parts.append(tr(LEADER_KEY) + ("" if person.leader_revealed else " " + tr(HIDDEN_KEY)))
	if person.is_disbeliever and (person.disbeliever_revealed or show_hidden):
		parts.append(tr(DISBELIEVER_KEY) + ("" if person.disbeliever_revealed else " " + tr(HIDDEN_KEY)))
	return ", ".join(parts) if not parts.is_empty() else tr(NO_TRAITS_KEY)


func _make_label(parent: Control, color: Color) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The text is formatted here, so the label must not translate it again.
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
