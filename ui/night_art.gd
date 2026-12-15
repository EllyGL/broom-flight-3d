extends Control
## Custom two-dimensional ornaments for menus, chapter titles and flight instruments.

const BRASS := Color("d9af73")
const SEA := Color("75d7ca")
const PAPER := Color("f6ecd4")
const DIM := Color("a5bab7")
const EMBER := Color("ffa087")

var mode := "menu"
var chapter := 0
var art_font: Font
var mono: Font
var flight: Dictionary = {}
var clock := 0.0
var chip_time := 0.0
var stars := PackedVector2Array()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 89113
	for i in range(160):
		stars.append(Vector2(rng.randf_range(35.0, 1245.0), rng.randf_range(36.0, 610.0)))


func _process(delta: float) -> void:
	clock += delta
	if chip_time > 0.0:
		chip_time = maxf(0.0, chip_time - delta)
	if mode == "menu" or mode == "game":
		queue_redraw()


func _draw() -> void:
	if mode == "game":
		_draw_flight()
	elif mode == "menu":
		_draw_menu()
	else:
		_draw_veil()


func _tint(color: Color, alpha: float) -> Color:
	return Color(color, alpha)


func _shape(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _diamond(point: Vector2, radius: float, color: Color, solid := true) -> void:
	var vertices := PackedVector2Array([
		point + Vector2(0, -radius), point + Vector2(radius, 0),
		point + Vector2(0, radius), point + Vector2(-radius, 0),
	])
	if solid:
		draw_colored_polygon(vertices, color)
	else:
		vertices.append(vertices[0])
		draw_polyline(vertices, color, 1.4, true)


func _caption(value: String, baseline: Vector2, font: Font, size_px: int, color: Color, centered := false) -> void:
	if font == null or value.is_empty():
		return
	if centered:
		baseline.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x * 0.5
	draw_string_outline(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 3, Color(0.025, 0.06, 0.085, color.a * 0.8))
	draw_string(font, baseline, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)


func _draw_veil() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.018, 0.043, 0.064, 0.79))
	for r in [180.0, 260.0, 350.0, 455.0]:
		draw_arc(Vector2(1000, 450), r, PI * 0.77, TAU * 0.92, 120, _tint(SEA, 0.16), 1.0, true)
	for i in range(35):
		_diamond(stars[i], 1.7, _tint(BRASS, 0.32))
	_frame()


func _frame() -> void:
	var color := _tint(BRASS, 0.41)
	for x in [27.0, 1253.0]:
		for y in [26.0, 694.0]:
			var dir := Vector2(1 if x < 100.0 else -1, 1 if y < 100.0 else -1)
			draw_line(Vector2(x, y), Vector2(x + dir.x * 52, y), color, 1.0, true)
			draw_line(Vector2(x, y), Vector2(x, y + dir.y * 36), color, 1.0, true)
			_diamond(Vector2(x, y), 3.0, BRASS)


func _draw_menu() -> void:
	var dark := Color("071321")
	var teal := Color("14343c")
	draw_rect(Rect2(0, 0, 1280, 720), dark)
	# A diffuse layered glow beneath the map, without shader dependencies.
	for layer in range(24):
		var r := 580.0 - float(layer) * 20.0
		draw_circle(Vector2(918, 326), r, _tint(teal, 0.079))
	for i in range(stars.size()):
		var alpha := 0.18 + 0.30 * (0.5 + 0.5 * sin(clock * 0.7 + i * 2.83))
		var radius := 1.0 if i % 7 != 0 else 2.3
		if stars[i].x > 415.0:
			_diamond(stars[i], radius, _tint(SEA if i % 4 == 0 else BRASS, alpha))
	var moon := Vector2(935, 302)
	for layer in range(14):
		draw_circle(moon, 165.0 - layer * 4.0, _tint(BRASS, 0.022), true, -1, true)
	draw_circle(moon, 104.0, Color("c0b283"), true, -1, true)
	draw_circle(moon + Vector2(-32, -28), 96.0, Color("798b75"), true, -1, true)
	draw_circle(moon + Vector2(-41, -34), 97.0, Color("102b34"), true, -1, true)
	for r in [147.0, 175.0, 221.0, 264.0]:
		draw_arc(moon, r, 0.1, TAU + 0.1, 124, _tint(BRASS, 0.25 if r == 221.0 else 0.14), 1.0, true)
	for i in range(64):
		var axis := Vector2.from_angle(i * TAU / 64.0)
		var radius := 221.0
		draw_line(moon + axis * radius, moon + axis * (radius + (12.0 if i % 8 == 0 else 4.0)), _tint(BRASS, 0.46), 1.0, true)
	for radius in [198.0, 225.0, 258.0]:
		var path := PackedVector2Array()
		for i in range(100):
			var angle := i * TAU / 99.0
			path.append(moon + Vector2(cos(angle) * radius * 1.45, sin(angle) * radius * 0.37).rotated(-0.62))
		draw_polyline(path, _tint(SEA, 0.22), 1.0, true)
	for tick in range(9):
		var angle := tick * TAU / 9.0 + clock * 0.014
		var point := moon + Vector2(cos(angle) * 368.0, sin(angle) * 96.0).rotated(-0.62)
		_diamond(point, 3.0, _tint(SEA, 0.68))
	_draw_rider(Vector2(896, 292))
	_draw_skyline()
	_frame()


func _draw_rider(origin: Vector2) -> void:
	# A silhouette traced from original polygons. The orbit lines serve as a flight trail.
	var axis := Vector2(1.0, -0.48).normalized()
	var shadow := Color("061320")
	draw_line(origin - axis * 117.0, origin + axis * 96.0, BRASS, 3.0, true)
	draw_line(origin - axis * 115.0 + Vector2(0, 2), origin + axis * 96.0 + Vector2(0, 2), shadow, 5.0, true)
	_shape([origin + Vector2(-91, 37), origin + Vector2(-137, 39), origin + Vector2(-165, 59), origin + Vector2(-118, 54), origin + Vector2(-153, 73)], shadow)
	for i in range(4):
		draw_line(origin + Vector2(-119, 42 + i * 3), origin + Vector2(-161 + i * 7, 59 + i * 4), _tint(BRASS, 0.64), 1.3, true)
	_shape([origin + Vector2(-8, -36), origin + Vector2(20, -37), origin + Vector2(37, -39), origin + Vector2(57, -51), origin + Vector2(64, -45), origin + Vector2(41, -28), origin + Vector2(15, -20), origin + Vector2(-4, 5), origin + Vector2(-16, 7), origin + Vector2(-26, 26), origin + Vector2(-39, 27), origin + Vector2(-31, 3), origin + Vector2(-23, -27)], shadow)
	_shape([origin + Vector2(0, -36), origin + Vector2(-24, -39), origin + Vector2(-64, -14), origin + Vector2(-111, -1), origin + Vector2(-84, 2), origin + Vector2(-97, 16), origin + Vector2(-54, 7), origin + Vector2(-18, -2)], shadow)
	draw_circle(origin + Vector2(21, -46), 11.0, shadow, true, -1, true)
	_shape([origin + Vector2(4, -49), origin + Vector2(37, -50), origin + Vector2(25, -58), origin + Vector2(21, -74), origin + Vector2(13, -66), origin + Vector2(12, -54)], shadow)
	draw_line(origin + Vector2(67, -54), origin + Vector2(89, -72), BRASS, 2.0, true)
	_diamond(origin + Vector2(94, -76), 5.0 + sin(clock * 2.5), SEA)


func _draw_skyline() -> void:
	_shape([Vector2(0, 660), Vector2(420, 643), Vector2(616, 610), Vector2(815, 596), Vector2(970, 575), Vector2(1111, 569), Vector2(1280, 595), Vector2(1280, 720), Vector2(0, 720)], Color("081721"))
	_shape([Vector2(0, 682), Vector2(532, 668), Vector2(719, 649), Vector2(914, 615), Vector2(1154, 613), Vector2(1280, 623), Vector2(1280, 720), Vector2(0, 720)], Color("06101b"))
	for i in range(9):
		var x := 845.0 + float(i) * 38.0
		var w := 33.0 if i % 3 == 0 else 28.0
		var base := 635.0 - float(i) * 3.0
		var h := 53.0 + float((i * 37) % 64)
		var roof := 23.0 if i % 2 == 1 else 42.0
		_shape([Vector2(x, base), Vector2(x, base - h), Vector2(x + w * 0.5, base - h - roof), Vector2(x + w, base - h), Vector2(x + w, base)], Color("06121d"))
		for j in range(2):
			var p := Vector2(x + 8.0 + j * 12.0, base - h + 18.0 + i % 4 * 4.0)
			draw_rect(Rect2(p, Vector2(3, 8)), _tint(BRASS, 0.52 if (i + j) % 3 == 0 else 0.24))


func _draw_flight() -> void:
	var mark_color := _tint(PAPER, 0.81)
	var center := Vector2(640, 360)
	_diamond(center, 2.5, mark_color)
	for i in range(4):
		var axis := Vector2.from_angle(i * PI / 2.0)
		draw_line(center + axis * 7, center + axis * 13, Color(0.04, 0.10, 0.13, 0.85), 4.0, true)
		draw_line(center + axis * 7, center + axis * 13, mark_color, 1.4, true)
	if float(flight.get("shield", 0.0)) > 0.0:
		for edge_center in [Vector2(60, 360), Vector2(1220, 360)]:
			var offset := PI if edge_center.x < 100.0 else 0.0
			draw_arc(edge_center, 150.0, -1.1 + offset, 1.1 + offset, 50, _tint(SEA, 0.24 + 0.12 * sin(clock * 6.0)), 3.0, true)
	if not str(flight.get("warning", "")).is_empty():
		var pulse := 0.42 + sin(clock * 7.0) * 0.14
		for x in [10.0, 1270.0]:
			draw_line(Vector2(x, 248), Vector2(x, 470), _tint(EMBER, pulse), 3.0, true)
	if flight.has("marker") and flight.marker is Vector2:
		_draw_waypoint(flight.marker)


func _draw_waypoint(raw: Vector2) -> void:
	if not raw.is_finite():
		return
	var point := raw.clamp(Vector2(80, 178), Vector2(1200, 552))
	var tint := _tint(SEA, 0.88 + sin(clock * 4.2) * 0.11)
	_diamond(point, 13.0, Color(0.02, 0.07, 0.105, 0.78))
	_diamond(point, 13.0, tint, false)
	_diamond(point, 3.0, tint)
	if bool(flight.get("marker_offscreen", false)) or not raw.is_equal_approx(point):
		var axis := (raw - point).normalized()
		if axis.is_zero_approx():
			axis = (point - Vector2(640, 360)).normalized()
		if axis.is_zero_approx():
			axis = Vector2.UP
		var tip := point + axis * 24.0
		var normal := axis.orthogonal()
		_shape([tip + axis * 5.0, tip - axis * 5.0 + normal * 5.0, tip - axis * 5.0 - normal * 5.0], tint)
	var label := str(flight.get("next_label", ""))
	if flight.has("distance"):
		label = (label + "  %dm" % roundi(maxf(0.0, float(flight.distance)))).strip_edges()
	_caption(label, point + Vector2(0, 36), art_font, 14, PAPER, true)

