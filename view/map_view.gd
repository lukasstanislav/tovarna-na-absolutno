class_name MapView
extends Node2D
## Draws the hex map as flat placeholder polygons and outlines the hex
## under the mouse.

## Three tints so no two neighbors share a color: (q - r) mod 3 differs
## for every neighbor direction.
const TILE_COLORS: Array[Color] = [Color("5d7a4a"), Color("6b8a55"), Color("53703f")]
const HIGHLIGHT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.8)

var hovered_hex: Vector2i = Vector2i.ZERO
var _map: HexMap
var _highlight: Line2D


func setup(map: HexMap) -> void:
	_map = map
	queue_redraw()


func _ready() -> void:
	_highlight = Line2D.new()
	_highlight.width = 1.0
	_highlight.default_color = HIGHLIGHT_COLOR
	_highlight.closed = true
	_highlight.points = HexLayout.polygon(Vector2.ZERO)
	_highlight.visible = false
	_highlight.z_index = 10
	add_child(_highlight)


func _process(_delta: float) -> void:
	if _map == null:
		return
	# Checked every frame so the outline also follows when the camera moves.
	hovered_hex = HexLayout.pixel_to_hex(get_local_mouse_position())
	_highlight.visible = _map.has_hex(hovered_hex)
	_highlight.position = HexLayout.hex_to_pixel(hovered_hex)


func _draw() -> void:
	if _map == null:
		return
	for hex: Vector2i in _map.hexes():
		var color: Color = TILE_COLORS[posmod(hex.x - hex.y, 3)]
		draw_colored_polygon(HexLayout.polygon(HexLayout.hex_to_pixel(hex)), color)
