class_name WallPainter
extends Control
## The hand behind the painted walls. Each picture is strokes, stencils and lettering on a clear sheet. WallArt puts the sheet on the bricks.
## The one story in all of them: somebody wore a crown, somebody dug, and the thaw brought it back up with new paint on.

const CREAM: Color = Color("cbbf9f")
const OXBLOOD: Color = Color("6b2119")
const NAVY: Color = Color("1f2b3c")
const SOOT: Color = Color("0d0c0d")
const CHALK: Color = Color("c9c8c0")
const BRASS: Color = Color("a47c2e")
const VERDIGRIS: Color = Color("4a7568")
const ICE: Color = Color("8fa5b3")

var art: String = ""

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _draw() -> void:
	_rng.seed = hash(art)
	match art:
		"ghost_sign": _ghost_sign()
		"stencil": _stencil()
		"tallies": _tallies()
		"crown": _crown_act()
		"shaft": _shaft_act()
		"thaw": _thaw_act()
		_: push_error("WallPainter: nobody ever painted '%s'" % art)


# ------------------------------------------------------------------- strokes
func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size


## A shape from fractions of the sheet.
func _shape(points: Array[Vector2], color: Color) -> void:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		out.append(p * size)
	draw_colored_polygon(out, color)


## Chalk: three thin goes at the same line, none of them quite on it, with gaps.
func _chalk(from: Vector2, to: Vector2, color: Color, wide: float) -> void:
	var pieces: int = maxi(2, int(from.distance_to(to) / (wide * 5.0)))
	for go: int in 3:
		var shake: Vector2 = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * wide * 0.45
		var last: Vector2 = from + shake
		for i: int in range(1, pieces + 1):
			var next: Vector2 = from.lerp(to, float(i) / pieces) + shake + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * wide * 0.3
			if _rng.randf() > 0.12:
				draw_line(last, next, Color(color, color.a * _rng.randf_range(0.5, 0.95)), wide * _rng.randf_range(0.5, 0.95), true)
			last = next


func _chalk_path(points: Array[Vector2], color: Color, wide: float, shut: bool = false) -> void:
	for i: int in points.size() - (0 if shut else 1):
		_chalk(points[i] * size, points[(i + 1) % points.size()] * size, color, wide)


## Dust rubbed on with the flat of a hand.
func _rub(middle: Vector2, reach: Vector2, color: Color, goes: int) -> void:
	for i: int in goes:
		var turn: float = _rng.randf() * TAU
		var far: float = sqrt(_rng.randf())
		var spot: Vector2 = middle + Vector2(cos(turn) * reach.x, sin(turn) * reach.y) * far
		draw_circle(spot, minf(reach.x, reach.y) * _rng.randf_range(0.12, 0.42), Color(color, color.a * _rng.randf_range(0.05, 0.2)), true, -1.0, true)


func _words(text: String, middle: Vector2, tall: float, color: Color, spread: float = 1.0) -> void:
	var font: FontVariation = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	var points: int = int(tall)
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_set_transform(middle, 0.0, Vector2(spread, 1.0))
	draw_string(font, Vector2(-wide * 0.5, tall * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
	draw_set_transform(Vector2.ZERO)


## Drips under fresh paint.
func _drips(from: float, to: float, down: float, color: Color, count: int) -> void:
	for i: int in count:
		var x: float = _rng.randf_range(from, to)
		var long: float = _rng.randf_range(0.02, 0.12)
		draw_line(_at(x, down), _at(x, down + long), color, size.x * 0.004, true)
		draw_circle(_at(x, down + long), size.x * 0.0035, color, true, -1.0, true)


func _crown(middle: Vector2, wide: float, tall: float, color: Color, turned: bool) -> void:
	var up: float = 1.0 if turned else -1.0
	var out: PackedVector2Array = PackedVector2Array([middle + Vector2(-wide * 0.42, 0.0), middle + Vector2(-wide * 0.5, up * tall * 0.8)])
	for i: int in 5:
		var x: float = lerpf(-0.5, 0.5, i / 4.0) * wide
		out.append(middle + Vector2(x, up * tall * (1.0 if i == 2 else 0.82)))
		if i < 4:
			out.append(middle + Vector2(x + wide * 0.125, up * tall * 0.36))
	out.append(middle + Vector2(wide * 0.42, 0.0))
	out.remove_at(1)
	draw_colored_polygon(out, color)
	draw_rect(Rect2(middle + Vector2(-wide * 0.42, minf(0.0, -up * tall * 0.24)), Vector2(wide * 0.84, tall * 0.17)), color)
	for i: int in 5:
		draw_circle(middle + Vector2(lerpf(-0.5, 0.5, i / 4.0) * wide, up * tall * (1.06 if i == 2 else 0.88)), wide * 0.035, color, true, -1.0, true)


## A pit-head: two legs, a brace, and the wheel.
func _headframe(foot: Vector2, tall: float, color: Color, wide: float) -> void:
	var top: Vector2 = foot + Vector2(0, -tall)
	for leg: float in [-0.2, 0.2]:
		draw_line(foot + Vector2(leg * tall, 0), top + Vector2(leg * tall * 0.3, 0), color, wide, true)
	draw_line(foot + Vector2(0.62 * tall, 0), top + Vector2(0.06 * tall, 0), color, wide, true)
	for i: int in 4:
		var a: float = i / 4.0
		var b: float = (i + 1) / 4.0
		var side: float = 1.0 if i % 2 == 0 else -1.0
		draw_line(foot + Vector2(-side * tall * lerpf(0.2, 0.06, a), -tall * a), foot + Vector2(side * tall * lerpf(0.2, 0.06, b), -tall * b), color, wide * 0.6, true)
	draw_arc(top + Vector2(0, -tall * 0.02), tall * 0.13, 0, TAU, 40, color, wide * 0.8, true)
	for i: int in 6:
		draw_line(top + Vector2(0, -tall * 0.02), top + Vector2(0, -tall * 0.02) + Vector2.from_angle(TAU * i / 6.0) * tall * 0.13, color, wide * 0.4, true)


## The courthouse, from the front: a pediment, columns, and steps.
func _courthouse(foot: Vector2, wide: float, tall: float, color: Color, columns: int = 6) -> void:
	draw_colored_polygon(PackedVector2Array([foot + Vector2(-wide * 0.54, -tall * 0.72), foot + Vector2(0, -tall), foot + Vector2(wide * 0.54, -tall * 0.72)]), color)
	draw_rect(Rect2(foot + Vector2(-wide * 0.52, -tall * 0.7), Vector2(wide * 1.04, tall * 0.07)), color)
	for i: int in columns:
		var x: float = lerpf(-0.46, 0.46, float(i) / (columns - 1)) * wide
		draw_rect(Rect2(foot + Vector2(x - wide * 0.035, -tall * 0.61), Vector2(wide * 0.07, tall * 0.5)), color)
	for i: int in 3:
		draw_rect(Rect2(foot + Vector2(-wide * (0.5 + i * 0.04), -tall * (0.1 - i * 0.035)), Vector2(wide * (1.0 + i * 0.08), tall * 0.026)), color)


## One wing, all feathers. `side` is -1 or 1, and it is raised, because he's falling.
func _wing(root: Vector2, long: float, side: float, color: Color) -> void:
	for i: int in 8:
		var t: float = i / 7.0
		var turn: float = lerpf(-1.02, 0.3, t)
		var reach: float = long * lerpf(1.0, 0.5, t)
		var tip: Vector2 = root + Vector2(cos(turn) * side, sin(turn)) * reach
		var across: Vector2 = (tip - root).orthogonal().normalized() * long * 0.055
		var middle: Vector2 = root.lerp(tip, 0.62)
		draw_colored_polygon(PackedVector2Array([root, middle + across, tip, middle - across]), color)


# ------------------------------------------------------------------ pictures
## The bank's own idea of itself, about 1954.
func _ghost_sign() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), NAVY)
	draw_rect(Rect2(_at(0.018, 0.028), size * Vector2(0.964, 0.944)), CREAM, false, size.x * 0.007, true)
	draw_rect(Rect2(_at(0.03, 0.046), size * Vector2(0.94, 0.908)), CREAM, false, size.x * 0.0025, true)
	_words("SAVE WITH", _at(0.5, 0.1), size.y * 0.07, CREAM)
	_words("FIRST ANTHRACITE", _at(0.5, 0.2), size.y * 0.125, CREAM)
	# A sun coming up over the breaker, as it always did on calendars.
	for i: int in 15:
		var turn: float = PI + PI * (i + 0.5) / 15.0
		var a: Vector2 = Vector2.from_angle(turn - 0.045)
		var b: Vector2 = Vector2.from_angle(turn + 0.045)
		draw_colored_polygon(PackedVector2Array([_at(0.5, 0.53) + a * size.y * 0.13, _at(0.5, 0.53) + a * size.y * 0.25, _at(0.5, 0.53) + b * size.y * 0.25, _at(0.5, 0.53) + b * size.y * 0.13]), BRASS)
	draw_circle(_at(0.5, 0.53), size.y * 0.115, BRASS, true, -1.0, true)
	draw_rect(Rect2(_at(0.05, 0.53), size * Vector2(0.9, 0.44 - 0.02)), NAVY)
	_headframe(_at(0.5, 0.53), size.y * 0.19, NAVY, size.x * 0.005)
	draw_rect(Rect2(_at(0.06, 0.525), size * Vector2(0.88, 0.012)), CREAM)
	_words("PROSPERITY", _at(0.5, 0.66), size.y * 0.2, CREAM, 1.02)
	_words("BUILT ON THE SEAM", _at(0.5, 0.845), size.y * 0.13, BRASS)
	# Seventy winters of rain down the front of it.
	for i: int in 46:
		var x: float = _rng.randf()
		draw_line(_at(x, _rng.randf_range(0.0, 0.5)), _at(x + _rng.randf_range(-0.004, 0.004), _rng.randf_range(0.6, 1.0)), Color(SOOT, _rng.randf_range(0.04, 0.16)), size.x * _rng.randf_range(0.002, 0.012), true)


## Sprayed through cardboard, over the bank's sign, in one night.
func _stencil() -> void:
	var white: Color = Color("cfcabd")
	_rub(_at(0.5, 0.52), size * Vector2(0.36, 0.3), Color(SOOT, 0.8), 260)
	# The courthouse stands in the smoke and stays clean.
	_courthouse(_at(0.5, 0.5), size.x * 0.66, size.y * 0.36, white)
	_rub(_at(0.5, 0.5), size * Vector2(0.4, 0.075), Color(SOOT, 1.0), 420)
	# The head of the shaft, and what is going down it.
	_headframe(_at(0.5, 0.97), size.y * 0.42, white, size.x * 0.018)
	draw_colored_polygon(PackedVector2Array([_at(0.4, 0.97), _at(0.6, 0.97), _at(0.56, 1.0), _at(0.44, 1.0)]), SOOT)
	var fall: Vector2 = _at(0.5, 0.67)
	for side: float in [-1.0, 1.0]:
		_wing(fall, size.x * 0.44, side, OXBLOOD)
	draw_colored_polygon(PackedVector2Array([fall + size * Vector2(-0.035, -0.02), fall + size * Vector2(0, -0.09), fall + size * Vector2(0.035, -0.02), fall + size * Vector2(0.022, 0.07), fall + size * Vector2(0, 0.1), fall + size * Vector2(-0.022, 0.07)]), OXBLOOD)
	_crown(_at(0.5, 0.835), size.x * 0.24, size.y * 0.09, BRASS, true)
	_drips(0.3, 0.7, 0.68, Color(OXBLOOD, 0.9), 9)
	_drips(0.4, 0.6, 0.915, Color(BRASS, 0.9), 4)


## One line for each bad thaw, at the height it got to.
func _tallies() -> void:
	var wide: float = size.x * 0.016
	var marks: Array[Array] = [[0.86, "'36"], [0.56, "'55"], [0.24, "'72"], [0.68, "'96"], [0.11, "?"]]
	for i: int in marks.size():
		var y: float = marks[i][0]
		var from: float = 0.05 + (i % 3) * 0.03
		_chalk(_at(from, y), _at(0.68 + (i % 2) * 0.05, y + _rng.randf_range(-0.012, 0.012)), CHALK, wide)
		_words(marks[i][1], _at(0.85, y), size.y * 0.1, Color(CHALK, 0.8))
		for wave: int in 3:
			_chalk(_at(from + 0.06 + wave * 0.16, y + 0.035), _at(from + 0.12 + wave * 0.16, y + 0.022), Color(CHALK, 0.5), wide * 0.6)
	# Bundles of five, down the side. Whatever they were counting, they stopped.
	for bundle: int in 4:
		var x: float = 0.1 + bundle * 0.13
		for bar: int in (4 if bundle < 3 else 2):
			_chalk(_at(x + bar * 0.02, 0.37), _at(x + bar * 0.02 + 0.004, 0.46), CHALK, wide * 0.7)
		if bundle < 3:
			_chalk(_at(x - 0.015, 0.45), _at(x + 0.08, 0.38), CHALK, wide * 0.7)


## The three acts share a ground, so they read as one wall.
func _ground_line() -> void:
	_rub(_at(0.5, 0.52), size * Vector2(0.46, 0.44), Color(CHALK, 0.3), 150)
	_chalk(_at(0.0, 0.72), _at(1.0, 0.72), Color(SOOT, 0.95), size.x * 0.012)
	_rub(_at(0.5, 0.88), size * Vector2(0.52, 0.12), Color(SOOT, 1.0), 260)


func _houses(from: float, to: float, foot: float, color: Color) -> void:
	var x: float = from
	while x < to:
		var wide: float = _rng.randf_range(0.05, 0.075)
		var tall: float = _rng.randf_range(0.055, 0.085)
		_shape([Vector2(x, foot), Vector2(x, foot - tall), Vector2(x + wide * 0.5, foot - tall * 1.6), Vector2(x + wide, foot - tall), Vector2(x + wide, foot)], color)
		draw_rect(Rect2(_at(x + wide * 0.36, foot - tall * 0.72), size * Vector2(wide * 0.26, tall * 0.32)), BRASS)
		x += wide * 1.12


## Act one. The crown, the rays, and a town with its back to the pit.
func _crown_act() -> void:
	_ground_line()
	for i: int in 17:
		var turn: float = lerpf(-PI * 0.97, -PI * 0.03, i / 16.0)
		_chalk(_at(0.5, 0.36) + Vector2.from_angle(turn) * size.x * 0.2, _at(0.5, 0.36) + Vector2.from_angle(turn) * size.x * _rng.randf_range(0.34, 0.42), Color(BRASS, 0.95), size.x * 0.01)
	_crown(_at(0.5, 0.42), size.x * 0.34, size.y * 0.22, BRASS, false)
	_chalk_path([Vector2(0.36, 0.42), Vector2(0.33, 0.24), Vector2(0.42, 0.33), Vector2(0.5, 0.18), Vector2(0.58, 0.33), Vector2(0.67, 0.24), Vector2(0.64, 0.42)], CHALK, size.x * 0.008, true)
	_houses(0.06, 0.4, 0.72, SOOT)
	_houses(0.62, 0.94, 0.72, SOOT)
	# The hole. Nobody in the picture has noticed it.
	_shape([Vector2(0.45, 0.72), Vector2(0.56, 0.72), Vector2(0.54, 1.0), Vector2(0.47, 1.0)], SOOT)
	_chalk_path([Vector2(0.44, 0.725), Vector2(0.47, 1.0)], CHALK, size.x * 0.006)
	_chalk_path([Vector2(0.57, 0.725), Vector2(0.54, 1.0)], CHALK, size.x * 0.006)


## Act two. All the way down, by lamplight, and the lamps get smaller.
func _shaft_act() -> void:
	_rub(_at(0.5, 0.55), size * Vector2(0.38, 0.36), Color(SOOT, 1.0), 520)
	_headframe(_at(0.5, 0.24), size.y * 0.2, CHALK, size.x * 0.009)
	_chalk(_at(0.05, 0.25), _at(0.4, 0.25), CHALK, size.x * 0.01)
	_chalk(_at(0.6, 0.25), _at(0.95, 0.25), CHALK, size.x * 0.01)
	_shape([Vector2(0.43, 0.25), Vector2(0.57, 0.25), Vector2(0.53, 0.97), Vector2(0.47, 0.97)], SOOT)
	for side: float in [-1.0, 1.0]:
		_chalk(_at(0.5 + side * 0.075, 0.25), _at(0.5 + side * 0.032, 0.97), Color(CHALK, 0.9), size.x * 0.008)
	for level: int in 5:
		var y: float = 0.36 + level * 0.13
		var side: float = 1.0 if level % 2 == 0 else -1.0
		var from: float = 0.5 + side * lerpf(0.07, 0.036, level / 4.0)
		_chalk(_at(from, y), _at(0.5 + side * 0.43, y + 0.035), Color(CHALK, 0.75), size.x * 0.006)
		_chalk(_at(from, y + 0.055), _at(0.5 + side * 0.43, y + 0.09), Color(CHALK, 0.45), size.x * 0.005)
		for lamp: int in 6 - level:
			var spot: Vector2 = _at(from + side * (0.06 + lamp * 0.065), y + 0.026 + lamp * 0.0055)
			var wide: float = size.x * lerpf(0.017, 0.005, level / 4.0)
			draw_circle(spot, wide * 2.6, Color(BRASS, 0.16), true, -1.0, true)
			draw_circle(spot, wide, Color("e0b45a"), true, -1.0, true)
	# One feather, on the way.
	_wing(_at(0.5, 0.86), size.x * 0.05, 1.0, OXBLOOD)


## Act three. The ice opens. Same crown, new paint, and it's the courthouse that is wearing it.
func _thaw_act() -> void:
	_ground_line()
	_shape([Vector2(0.06, 0.7), Vector2(0.38, 0.69), Vector2(0.3, 0.8), Vector2(0.36, 0.9), Vector2(0.17, 0.93), Vector2(0.09, 0.87), Vector2(0.03, 0.78)], Color(ICE, 0.9))
	_shape([Vector2(0.95, 0.7), Vector2(0.63, 0.69), Vector2(0.7, 0.79), Vector2(0.62, 0.9), Vector2(0.84, 0.92), Vector2(0.97, 0.83)], Color(ICE, 0.9))
	for i: int in 9:
		var x: float = _rng.randf_range(0.1, 0.28) if i % 2 == 0 else _rng.randf_range(0.73, 0.9)
		_chalk(_at(x, 0.71), _at(x + _rng.randf_range(-0.06, 0.06), 0.9), CHALK, size.x * 0.005)
	_courthouse(_at(0.5, 0.74), size.x * 0.44, size.y * 0.36, VERDIGRIS, 5)
	_drips(0.3, 0.7, 0.735, Color(VERDIGRIS, 0.95), 16)
	_crown(_at(0.5, 0.38), size.x * 0.22, size.y * 0.13, BRASS, false)
	_chalk_path([Vector2(0.41, 0.38), Vector2(0.39, 0.27), Vector2(0.45, 0.33), Vector2(0.5, 0.24), Vector2(0.55, 0.33), Vector2(0.61, 0.27), Vector2(0.59, 0.38)], OXBLOOD, size.x * 0.007, true)
	for side: float in [-1.0, 1.0]:
		_wing(_at(0.5 + side * 0.23, 0.6), size.x * 0.24, side, Color(CHALK, 0.8))
	# The water it came up out of has kept the soot.
	_rub(_at(0.5, 0.86), size * Vector2(0.17, 0.09), Color(SOOT, 1.0), 90)
