extends "res://levels/level_base.gd"

const EARTH := Color("493d40")
const STONE := Color("82777d")
const ROOF := Color("3e3445")
const BEAM := Color("51464c")
const AMBER := Color("f6c478")
const WATER := Color("487f92")
const CHIMNEY := Color("65575a")
const WALLS := [Color("93877b"), Color("786e78"), Color("9b8978"), Color("727984"), Color("a18c76"), Color("877b6a")]
const ROOFS := [Color("493944"), Color("543f3c"), Color("39424a"), Color("64473d")]


func _create_level() -> void:
	rng.seed = 249031
	layout = {
		"bounds": Vector2(750, 550),
		"spawn": Vector3(0, 13, 228),
		"yaw": 0.0,
		"exit": Vector3(0, 24, -264),
		"stages": [
			stage("河岸撤离点", "沿广场北行，从磨坊桥或东侧草坡越过溪谷，解除封锁。", Vector3(0, 16, 168), [target("ward", -54, 15, 87)]),
			stage("钟楼撤离点", "前往钟楼脚下的避风坡，贴近结界节点将其恢复。", Vector3(-9, 18, 38), [target("ward", 10, 20, -49)]),
			stage("山口追击机", "飞过村北石墙进入林缘，击退两架巡弋飞行器。", Vector3(9, 23, -117), [target("drone", -23, 28, -169), target("drone", 27, 31, -198)]),
		],
	}
	atmosphere(Color("526e91"), Color("c3a985"), Color("554e50"), Color("ffe0aa"), 710.0, Vector3(-43, 28, 0))
	box(Vector3(0, -1.5, 0), Vector3(810, 3, 610), EARTH, true)
	_river()
	_pasture()
	_road_and_bridges()
	_town_square()
	_clock_tower()
	_mill()
	for z in range(184, 231, 17):
		_house(Vector3(-34 + rng.randf_range(-4, 3), 0, z), rng.randf_range(12, 18), rng.randf_range(15, 23), rng.randf_range(14, 19))
		_house(Vector3(39 + rng.randf_range(-3, 4), 0, z - 5), rng.randf_range(13, 19), rng.randf_range(16, 25), rng.randf_range(14, 20))
	for location in [Vector3(-67, 0, 75), Vector3(-80, 0, 43), Vector3(-74, 0, 10), Vector3(-101, 0, 55), Vector3(73, 0, 83), Vector3(81, 0, 46), Vector3(79, 0, 12), Vector3(101, 0, 66)]:
		_house(location, rng.randf_range(12, 17), rng.randf_range(15, 23), rng.randf_range(13, 17))
	_fields()
	_forest()
	_ridge()
	_village_wall()


func _river() -> void:
	var aqua := Color("99c0b3")
	var foam := Color("c5d4c6")
	for z in range(-68, 64, 16):
		var x := 161.0 + sin(z * 0.023) * 18.0
		var width := 26.0 + cos(z * 0.035) * 4.5
		box(Vector3(x, -3.1, z), Vector3(width, 1.8, 18), WATER, true, -0.10)
		box(Vector3(x - 2.0, -2.12, z - 1), Vector3(width * 0.50, 0.15, 6.5), aqua.lightened(0.18), false, -0.10, true)
		if not low_detail:
			box(Vector3(x + 4.0, -2.07, z + 4), Vector3(width * 0.25, 0.12, 2.2), foam.darkened(0.2), false, -0.10, true)
	for z in [-52, -16, 22, 52]:
		for side in [-1.0, 1.0]:
			var x := 161.0 + sin(z * 0.023) * 18.0 + side * 17.0
			faceted(&"rock", Vector3(x, -1.5, z), Vector3(rng.randf_range(5.5, 10), 3.0, 5.4), Color("6e7780"), true)


func _pasture() -> void:
	var meadow := [Color("657455"), Color("75815b"), Color("867d58")]
	for i in range(16):
		var x := rng.randf_range(-260, 278)
		var z := rng.randf_range(-170, 182)
		if Vector2(x, z).length() < 112 or (absf(x - 155) < 34 and absf(z) < 68):
			continue
		faceted(&"rock", Vector3(x, -0.15, z), Vector3(rng.randf_range(36, 90), rng.randf_range(1.6, 3.4), rng.randf_range(32, 78)), meadow[rng.randi_range(0, 2)], false, rng.randf_range(0, TAU))


func _road_and_bridges() -> void:
	var route := Color("b2a187")
	paving([Vector3(0, 0.15, 243), Vector3(0, 0.15, 160), Vector3(-17, 0.15, 100), Vector3(0, 0.15, 33), Vector3(-7, 0.15, -75), Vector3(15, 0.15, -155), Vector3(0, 0.15, -264)], 11.0, route, Color("766c65"), 0.18)
	paving([Vector3(-47, 0.12, 111), Vector3(-76, 0.12, 91), Vector3(-121, 0.12, 78)], 8.0, Color("a7957a"), Color("756c68"), 0.15)
	paving([Vector3(1, 0.16, 37), Vector3(37, 0.16, 31), Vector3(76, 0.16, 20), Vector3(123, 0.16, 13)], 7.5, route.darkened(0.06), Color("756c68"), 0.16)
	bridge(Vector3(-43, 0.4, 109), 15, 53, deg_to_rad(-25), Color("786f72"), Color("c3a784"), 4.8)
	bridge(Vector3(0, 0.9, 117), 19, 50, deg_to_rad(12), Color("746f77"), Color("c6af89"), 7.0)
	bridge(Vector3(58, 0.25, 18), 15, 45, deg_to_rad(80), Color("756a67"), Color("ad9270"), 3.8)
	for at in [Vector3(-15, 0.25, 170), Vector3(13, 0.25, 166), Vector3(-24, 0.22, 94), Vector3(20, 0.24, 96), Vector3(-18, 0.23, 29), Vector3(21, 0.24, 18), Vector3(-20, 0.22, -79), Vector3(20, 0.24, -94), Vector3(-15, 0.25, -173), Vector3(17, 0.25, -209)]:
		trim_pair(at, 9, Color("82776f"), AMBER)


func _town_square() -> void:
	var square := Color("aca08c")
	box(Vector3(-4, -0.05, 66), Vector3(113, 0.24, 73), Color("857968"))
	box(Vector3(-4, 0.1, 66), Vector3(108, 0.12, 68), square)
	for i in range(11):
		box(Vector3(-54 + i * 10, 0.18, 45), Vector3(0.22, 0.08, 39), Color("92877a"))
		box(Vector3(-56, 0.18, 48 + i * 3.6), Vector3(106, 0.08, 0.18), Color("92877a"))
	for at, width, height, depth in [[Vector3(-45, 0, 17), 18, 19, 18], [Vector3(43, 0, 20), 18, 22, 20], [Vector3(-41, 0, 115), 17, 20, 17], [Vector3(43, 0, 114), 18, 23, 18], [Vector3(-117, 0, 52), 20, 18, 22], [Vector3(105, 0, 63), 17, 20, 17]]:
		_house(at, width, height, depth)
	for at in [Vector3(-50, 0.2, 57), Vector3(49, 0.2, 66), Vector3(-17, 0.2, 94), Vector3(27, 0.2, 38)]:
		for side in [-1.0, 1.0]:
			bollard(at + Vector3(side * 4.0, 0, 0), Color("8a7d6e"), AMBER, 2.4)
	_facets_and_herbs()


func _facets_and_herbs() -> void:
	for i in range(11):
		var x := rng.randf_range(-50, 46)
		var z := rng.randf_range(-170, 173)
		if Vector2(x, z - 66).length() < 90:
			continue
		faceted(&"rock", Vector3(x, 1.4, z), Vector3(1.4, rng.randf_range(1.0, 4), 1.4), Color("5d7251"))


func _house(at: Vector3, width: float, height: float, depth: float) -> void:
	var wall: Color = WALLS[rng.randi_range(0, WALLS.size() - 1)]
	var roof: Color = ROOFS[rng.randi_range(0, ROOFS.size() - 1)]
	var roof_height := rng.randf_range(3.8, 6.5)
	var rotation := rng.randf_range(-0.10, 0.10)
	box(at + Vector3.UP * height * 0.5, Vector3(width, height, depth), wall, true, rotation)
	faceted(&"gable", at + Vector3.UP * (height + roof_height * 0.44), Vector3(width + 1.0, roof_height, depth + 1.0), roof, true, rotation)
	var chimney := at + Vector3(-width * 0.23, height + roof_height * 0.95, depth * 0.16)
	box(chimney + Vector3.UP * 1.35, Vector3(1.4, 2.7, 1.5), CHIMNEY, true)
	box(chimney + Vector3.UP * 2.76, Vector3(1.82, 0.35, 1.9), roof)
	for z in [-0.28, 0.28]:
		var window := at + Vector3(width * 0.506, height * 0.59, depth * z)
		box(window, Vector3(0.23, 2.7, 2.4), CHIMNEY)
		box(window + Vector3(0.14, 0, 0), Vector3(0.14, 2.1, 1.8), AMBER, false, 0, true)
		box(window + Vector3(0.17, 0, 0), Vector3(0.18, 2.20, 0.15), CHIMNEY)
		box(window + Vector3(0.3, -1.28, 0), Vector3(0.75, 0.22, 2.65), roof)
	box(at + Vector3(width * 0.5, 1.45, 0), Vector3(0.30, 2.9, 2.45), CHIMNEY)
	box(at + Vector3(width * 0.5 + 0.18, 1.60, 0), Vector3(0.16, 2.15, 1.75), AMBER, false, 0, true)
	box(at + Vector3(width * 0.5 + 0.55, 3.4, 0), Vector3(1.1, 0.26, depth + 0.4), roof)
	for side in [-1.0, 1.0]:
		var fence := at + Vector3(width * 0.36, 0, side * (depth * 0.68))
		box(fence + Vector3(2.0, 0.55, 0), Vector3(0.32, 1.1, 2.6), BEAM)
		box(fence + Vector3(2.0, 1.09, 0), Vector3(0.45, 0.16, 2.6), Color("aa9275"))


func _clock_tower() -> void:
	var base := Vector3(9, 0, -52)
	var stone := Color("918984")
	var dark := Color("53535b")
	box(base + Vector3.UP * 18, Vector3(23, 36, 24), stone, true)
	box(base + Vector3.UP * 5.5, Vector3(28, 1.5, 28), Color("c0ae8f"), true)
	box(base + Vector3.UP * 37, Vector3(26, 2, 27), stone)
	box(base + Vector3.UP * 51, Vector3(15, 27, 17), stone, true)
	box(base + Vector3.UP * 66, Vector3(18, 2, 20), Color("7b7070"))
	for side in [-1.0, 1.0]:
		for face in [-1.0, 1.0]:
			var x := base.x + side * 11.6
			var z := base.z + face * 12.5
			faceted(&"gable", Vector3(x, 39, z), Vector3(4.1, 8.0, 4.4), Color("78747b"), true, PI * 0.5 if side != face else 0)
	for y in [25.0, 57.0]:
		for face in [-1.0, 1.0]:
			var x := base.x + face * 7.6
			var z := base.z + face * 8.2
			box(Vector3(x, y, z), Vector3(0.34, 10.2, 0.5), dark)
			box(Vector3(x, y + face * 5, z), Vector3(0.34, 0.40, 0.5), dark)
			box(Vector3(x + 0.22, y, z + 0.22), Vector3(0.2, 8.4, 0.2), AMBER, false, 0, true)
	for corner_x in [-1.0, 1.0]:
		for corner_z in [-1.0, 1.0]:
			faceted(&"cylinder", base + Vector3(corner_x * 8.0, 71.5, corner_z * 8.4), Vector3(1.7, 9, 1.7), stone, true)
			faceted(&"cone", base + Vector3(corner_x * 8.0, 78, corner_z * 8.4), Vector3(3.4, 5.0, 3.4), ROOF[2], true)
	for x in [-12.0, 12.0]:
		for z in [-13.0, 13.0]:
			box(base + Vector3(x, 11, z), Vector3(1.8, 21, 1.8), Color("5c6061"), true)
			box(base + Vector3(x, 21.5, z), Vector3(2.65, 1.0, 2.65), Color("c3ae89"))
	faceted(&"cone", base + Vector3(0, 72.0, 0), Vector3(17, 21, 17), ROOF[0], true)
	faceted(&"cylinder", base + Vector3(0, 83.0, 0), Vector3(1.8, 4.0, 1.8), Color("a58358"))


func _mill() -> void:
	var hub := Vector3(-72, 0, 152)
	var tan := Color("ab9273")
	box(hub + Vector3.UP * 7.0, Vector3(22, 14, 21), tan, true)
	faceted(&"gable", hub + Vector3.UP * 15.4, Vector3(24, 5.0, 23), Color("54434a"), true)
	faceted(&"cylinder", hub + Vector3(0, 14.4, 11.0), Vector3(2.1, 2.1, 2.1), Color("5a4c44"))
	for i in range(4):
		var angle := PI * 0.25 + i * PI * 0.5
		var end := hub + Vector3(cos(angle) * 14, 14 + sin(angle) * 14, 12)
		beam(hub + Vector3(0, 14.0, 12), end, 2.3, 0.65, Color("9e8261"), true)
		for r in range(1, 6):
			var u := r / 6.0
			var point := hub + Vector3(cos(angle) * 14 * u, 14 + sin(angle) * 14 * u, 12)
			var tangent := Vector3(-sin(angle), cos(angle), 0)
			beam(point - tangent * 1.1, point + tangent * 1.1, 0.45, 0.22, Color("c0a57c"))
	for z in [136.0, 166.0]:
		_house(Vector3(-115, 0, z), 13, 17, 14)


func _fields() -> void:
	for x in range(-253, -109, 22):
		for z in range(104, 202, 17):
			box(Vector3(x, 0.08, z), Vector3(1.1, 0.16, 13), Color("b6a273"))
	for x in [-279, -256, -233, -210, -187, -164, -141, -118]:
		beam(Vector3(x, 0.5, 79), Vector3(x, 0.5, 211), 0.38, 0.38, Color("85765f"))
		for z in [79.0, 145.0, 211.0]:
			box(Vector3(x, 0.46, z), Vector3(23, 0.36, 0.38), Color("988365"))
	for at in [Vector3(-264, 0, 97), Vector3(-149, 0, 104), Vector3(-260, 0, 194), Vector3(-126, 0, 192), Vector3(263, 0, 142), Vector3(290, 0, -34), Vector3(-238, 0, -106)]:
		tree(at, rng.randf_range(9, 15), Color("75835c"), rng.randf() < 0.26)


func _forest() -> void:
	for i in range(26 if low_detail else 44):
		var x := rng.randf_range(-339, 335)
		var z := rng.randf_range(-246, -128)
		if absf(x) < 85 and z > -211:
			continue
		var size := rng.randf_range(11.0, 18.0)
		tree(Vector3(x, 0, z), size, Color("425b4e") if i % 2 == 0 else Color("596a50"), rng.randf() < 0.78)


func _ridge() -> void:
	var slope := Color("837d76")
	for x in [-338.0, -275.0, -213.0, -151.0, -89.0, -28.0, 36.0, 99.0, 162.0, 225.0, 289.0, 352.0]:
		var jitter := rng.randf_range(-14, 14)
		var height := rng.randf_range(66, 121)
		faceted(&"rock", Vector3(x, height * 0.34, -273 + jitter), Vector3(rng.randf_range(58, 87), height, rng.randf_range(58, 88)), slope.lightened(rng.randf_range(-0.12, 0.12)), true, rng.randf_range(-0.2, 0.2))
		faceted(&"rock", Vector3(x + 17, height * 0.12, -235 + jitter), Vector3(62, 28, 56), Color("62715c"), true, rng.randf_range(-0.4, 0.4))
	# Flanking rock towers form a deliberate fly-through mountain pass.
	for side in [-1.0, 1.0]:
		faceted(&"rock", Vector3(side * 57, 49, -278), Vector3(68, 115, 72), Color("817a75"), true, side * 0.12)
		faceted(&"rock", Vector3(side * 95, 29, -253), Vector3(74, 63, 52), Color("646e5c"), true, side * 0.16)
	for x in [-41, -21, 0, 21, 42]:
		box(Vector3(x, 21, -263), Vector3(1.0, 13, 0.8), Color("dec891"), false, 0.0, true)


func _village_wall() -> void:
	var stone := Color("7b7877")
	for x in range(-216, 217, 9):
		if absf(x) < 50:
			continue
		box(Vector3(x, 6.5, -112), Vector3(9.2, 13, 2.5), stone, true)
		box(Vector3(x, 13.35, -112), Vector3(9.6, 0.9, 2.9), Color("a59276"))
		for side in [-1.0, 1.0]:
			box(Vector3(x + side * 3, 14.3, -112), Vector3(1.6, 1.5, 3.0), stone)
	for x in [-56.0, -44.0, 44.0, 56.0]:
		faceted(&"rock", Vector3(x, 10, -112), Vector3(14, 21, 10), stone, true)
