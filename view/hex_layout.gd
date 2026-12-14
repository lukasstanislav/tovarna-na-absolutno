class_name HexLayout
## Converts between axial hex coordinates and pixel positions (pointy-top).
## Tile is 32x32 px, rows every 24 px, slanted edges at exactly 2:1.
## The tile is an affine-squashed regular hex, so cube rounding stays exact.

const TILE_WIDTH: float = 32.0
const ROW_HEIGHT: float = 24.0

## Corner offsets from the hex center, clockwise from the top point.
const CORNERS: Array[Vector2] = [
	Vector2(0, -16),
	Vector2(16, -8),
	Vector2(16, 8),
	Vector2(0, 16),
	Vector2(-16, 8),
	Vector2(-16, -8),
]


static func hex_to_pixel(hex: Vector2i) -> Vector2:
	return Vector2(TILE_WIDTH * (hex.x + hex.y * 0.5), ROW_HEIGHT * hex.y)


static func pixel_to_hex(point: Vector2) -> Vector2i:
	var r: float = point.y / ROW_HEIGHT
	var q: float = point.x / TILE_WIDTH - r * 0.5
	return Hex.round_axial(Vector2(q, r))


## Polygon of the hex outline around a center point.
static func polygon(center: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in CORNERS:
		points.append(center + corner)
	return points


## Smallest rectangle covering the full outlines of all given hexes.
static func bounds_of(hexes: Array[Vector2i]) -> Rect2:
	if hexes.is_empty():
		return Rect2()
	var rect: Rect2 = Rect2(hex_to_pixel(hexes[0]), Vector2.ZERO)
	for hex: Vector2i in hexes:
		rect = rect.expand(hex_to_pixel(hex))
	return rect.grow_individual(16, 16, 16, 16)
