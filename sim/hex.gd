class_name Hex
## Axial hex coordinate math for pointy-top hexes.
## A hex is a plain Vector2i(q, r). This class holds only static helpers,
## so hexes stay value types and work as Dictionary keys.
## Pure simulation code: no scene tree, no pixels (pixel conversion lives in view/).

## Neighbor offsets in fixed order, starting east and going counter-clockwise.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),   # E
	Vector2i(1, -1),  # NE
	Vector2i(0, -1),  # NW
	Vector2i(-1, 0),  # W
	Vector2i(-1, 1),  # SW
	Vector2i(0, 1),   # SE
]


static func neighbor(hex: Vector2i, direction: int) -> Vector2i:
	return hex + DIRECTIONS[posmod(direction, 6)]


static func neighbors(hex: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir: Vector2i in DIRECTIONS:
		result.append(hex + dir)
	return result


static func distance(a: Vector2i, b: Vector2i) -> int:
	# Third cube coordinate is s = -q - r, so ds = -(dq + dr).
	var d: Vector2i = a - b
	return maxi(absi(d.x), maxi(absi(d.y), absi(d.x + d.y)))


## All hexes within radius (inclusive), center included.
static func in_range(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dq: int in range(-radius, radius + 1):
		for dr: int in range(maxi(-radius, -dq - radius), mini(radius, -dq + radius) + 1):
			result.append(center + Vector2i(dq, dr))
	return result


## Hexes at exactly radius. Radius 0 returns [center].
static func ring(center: Vector2i, radius: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if radius < 0:
		return result
	if radius == 0:
		result.append(center)
		return result
	# Start SW of center, then walk radius steps in each direction.
	var hex: Vector2i = center + DIRECTIONS[4] * radius
	for i: int in 6:
		for _step: int in radius:
			result.append(hex)
			hex = neighbor(hex, i)
	return result


## Nearest hex to a fractional axial position (e.g. from mouse picking).
static func round_axial(frac: Vector2) -> Vector2i:
	# Round in cube space, then fix the coordinate with the largest rounding
	# error so that q + r + s stays 0.
	var q: float = roundf(frac.x)
	var r: float = roundf(frac.y)
	var s: float = roundf(-frac.x - frac.y)
	var dq: float = absf(q - frac.x)
	var dr: float = absf(r - frac.y)
	var ds: float = absf(s - (-frac.x - frac.y))
	if dq > dr and dq > ds:
		q = -r - s
	elif dr > ds:
		r = -q - s
	return Vector2i(int(q), int(r))
