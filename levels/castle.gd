extends "res://levels/level_base.gd"

const STONE := Color("66717a")
const PALE := Color("99a5a8")
const DARK := Color("364550")
const ROOF := Color("3a4a59")
const COLD := Color("73dcdf")
const GOLD := Color("cdb886")
const LAKE := Color("436f8b")


func _create_level() -> void:
	rng.seed = 492744
	layout = {
		"bounds": Vector2(900, 700),
		"spawn": Vector3(0, 13, 288),
		"yaw": 0.0,
		"exit": Vector3(0, 42, -325),
		"stages": [
			stage("桥头防线", "沿湖面爬升，或绕城堡西侧崖道接近桥头，击破两架守卫飞行器。", Vector3(0, 41, 171), [target("drone", -15, 45, 142), target("drone", 17, 47, 119)]),
			stage("西塔结界", "越过桥头飞向西侧内庭，靠近塔顶的结界节点。", Vector3(-128, 55, 30), [target("ward", -194, 87, -4)]),
			stage("东塔结界", "穿过庭院转向东塔，在塔侧结界光柱附近低速飞过。", Vector3(104, 56, 35), [target("ward", 186, 88, -10)]),
			stage("山顶指挥机", "离开庭院、升至塔楼上方，在北侧山顶交战。击溃后重新进入第二阶段。", Vector3(13, 85, -169), [target("boss", 15, 96, -236)]),
		],
	}
	atmosphere(Color("415f82"), Color("a4b5b6"), Color("49545b"), Color("ffe4ba"), 850.0, Vector3(-41, -31, 0))
	_lake()
	_cliffs()
	_bridge_approach()
	_courtyard()
	_outer_ward()
	for location in [Vector3(-67, 0, 63), Vector3(69, 0, 64), Vector3(-105, 0, -54), Vector3(99, 0, -63), Vector3(-21, 0, -93), Vector3(27, 0, -103)]:
		_hall(location, rng.randf_range(15, 25), rng.randf_range(17, 27), rng.randf_range(18, 28))
	_towers()
	_highland()
	_skyways()


func _lake() -> void:
	box(Vector3(0, -3.2, 290), Vector3(1060, 1.3, 269), LAKE, true)
	for i in range(23 if low_detail else 42):
		var x := rng.randf_range(-440, 438)
		var z := rng.randf_range(165, 392)
		var len := rng.randf_range(8, 35)
		box(Vector3(x, -2.40 + rng.randf_range(-0.06, 0.06), z), Vector3(rng.randf_range(3, 16), 0.045, len), Color("9cc1c2"), false, rng.randf_range(-0.12, 0.12), true)
	for x in [-468, -420, -371, 370, 420, 468]:
		var size := rng.randf_range(21, 36)
		faceted(&"rock", Vector3(x, -0.4, 217), Vector3(size, rng.randf_range(9, 20), rng.randf_range(21, 40)), Color("66777b"), true)
		faceted(&"rock", Vector3(x + 7, 7, 135), Vector3(size * 0.9, 46, 44), Color("707c7d"), true)


func _cliffs() -> void:
	for side in [-1.0, 1.0]:
		for i in range(8):
			var x := side * (242 + i * 45)
			var z := 120 - i * 51
			var height := rng.randf_range(76, 145)
			faceted(&"rock", Vector3(x, height * 0.34, z), Vector3(rng.randf_range(58, 93), height, rng.randf_range(48, 81)), Color("677681"), true, side * rng.randf_range(-0.24, 0.24))
			faceted(&"rock", Vector3(x - side * 12, height * 0.11, z + 24), Vector3(66, 27, 57), Color("586a62"), true, rng.randf_range(-0.3, 0.3))
	# Moss patches, solitary pines and a visible west-side bypass.
	for i in range(36 if low_detail else 68):
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(205, 405)
		var z := rng.randf_range(-173, 124)
		if absf(z - 48) < 48 and absf(x) < 294:
			continue
		if i % 3 == 0:
			tree(Vector3(x, 0, z), rng.randf_range(12, 21), Color("506a60"), true)
		else:
			faceted(&"rock", Vector3(x, 1.0, z), Vector3(rng.randf_range(31, 64), 2, rng.randf_range(28, 55)), Color("71806b"))


func _bridge_approach() -> void:
	var road := Color("9e9b94")
	paving([Vector3(0, 0.18, 296), Vector3(0, 0.18, 196), Vector3(0, 0.18, 108)], 26, Color("8c9190"), Color("535f69"), 0.22)
	paving([Vector3(-43, 0.15, 202), Vector3(-99, 0.15, 171), Vector3(-170, 0.15, 139), Vector3(-237, 0.15, 107), Vector3(-263, 0.15, 54)], 14, Color("7f8584"), Color("58656d"), 0.17)
	paving([Vector3(27, 0.18, 62), Vector3(34, 0.18, 12), Vector3(0, 0.18, -59)], 20, road, Color("4f5d66"), 0.2)
	bridge(Vector3(0, 9, 85), 27, 78, 0, Color("6a747d"), PALE, 18)
	for x in [-21.0, 21.0]:
		box(Vector3(x, 28.5, 43), Vector3(4.6, 3.3, 86), STONE)
		box(Vector3(x, 35, 43), Vector3(7.8, 10, 9), STONE, true)
		faceted(&"cone", Vector3(x, 42, 43), Vector3(11, 6, 11), ROOF, true)
	for x in [-15.0, 15.0]:
		for z in [48.0, 91.0, 133.0, 169.0]:
			bollard(Vector3(x, 0.23, z), STONE, COLD, 3.3)
	paving([Vector3(0, 0.17, 123), Vector3(-18, 0.17, 106), Vector3(-39, 0.17, 92)], 6.5, Color("c9bd9c"), Color("647078"), 0.12)
	for i in range(7):
		var z := -155.0 - i * 22.0
		trim_pair(Vector3(0, 0.2, z), 18, STONE, COLD)


func _courtyard() -> void:
	box(Vector3(0, -0.35, -26), Vector3(272, 0.55, 187), Color("56616a"), true)
	box(Vector3(0, 0.02, -26), Vector3(261, 0.2, 178), Color("9e9d94"))
	for i in range(18):
		var x := -116.0 + i * 13.7
		box(Vector3(x, 0.16, -25), Vector3(0.20, 0.08, 165), Color("8e9391"))
		box(Vector3(0, 0.16, -106 + i * 9.4), Vector3(250, 0.08, 0.20), Color("8e9391"))
	for x in [-106.0, 106.0]:
		for z in [-83.0, 24.0]:
			box(Vector3(x, 0.8, z), Vector3(15, 1.5, 15), STONE, true)
			faceted(&"cylinder", Vector3(x, 5.8, z), Vector3(4, 10, 4), PALE, true)
			faceted(&"cone", Vector3(x, 13.7, z), Vector3(8, 7, 8), ROOF, true)
	for x in [-196.0, 196.0]:
		for z in [-48.0, 4.0]:
			trim_pair(Vector3(x, 0.22, z), 8, STONE, COLD)
	for z in [-89.0, 43.0]:
		for x in range(-84, 85, 28):
			faceted(&"rock", Vector3(x, 2.5, z), Vector3(8, 5, 8), Color("827d71"))
	for x in [-69.0, -35.0, 35.0, 69.0]:
		box(Vector3(x, 1.8, -28), Vector3(0.65, 3.6, 0.65), STONE)
		faceted(&"cone", Vector3(x, 4.3, -28), Vector3(1.8, 2.4, 1.8), GOLD)
	for x in [-127.0, 127.0]:
		for z in [-21.0, 70.0]:
			faceted(&"rock", Vector3(x, 9, z), Vector3(34, 21, 37), Color("748076"), true, x * 0.003)


func _outer_ward() -> void:
	for center in [Vector3(-190, 0, -9), Vector3(190, 0, -14)]:
		var stone := Color("536775")
		for side in [-1.0, 1.0]:
			var x := center.x + side * 18
			box(Vector3(x, 22, center.z + 5), Vector3(6.8, 44, 11), stone, true)
			box(Vector3(x, 44, center.z + 5), Vector3(10.4, 2.2, 14), PALE)
			faceted(&"cone", Vector3(x, 51, center.z + 5), Vector3(14, 14, 14), ROOF, true)
			box(Vector3(x, 25, center.z + 11), Vector3(0.28, 16, 0.48), COLD, false, 0, true)
		var apex := center + Vector3.UP * 52
		for y in [6.0, 12.0, 18.0, 24.0, 30.0, 36.0]:
			for side in [-1.0, 1.0]:
				var x := center.x + side * 18
				box(Vector3(x + side * 3.55, y, center.z + 6), Vector3(0.40, 0.55, 3.0), GOLD)
		box(Vector3(center.x, 0.35, center.z + 4), Vector3(38, 0.7, 20), Color("748087"))
		for i in range(12):
			var angle := TAU * i / 12.0
			var a := center + Vector3(cos(angle) * 24, 38, sin(angle) * 24)
			var b := center + Vector3(cos(angle + TAU / 12.0) * 24, 38, sin(angle + TAU / 12.0) * 24)
			beam(a, b, 0.58, 0.62, COLD, false, true)
			beam(b, apex, 0.58, 0.62, COLD, false, true)
		for corner in [-1.0, 1.0]:
			beam(center + Vector3(corner * 18, 38, center.z - 18), apex, 0.58, 0.62, COLD, false, true)
		faceted(&"cylinder", center + Vector3.UP * 1.1, Vector3(4.2, 2.2, 4.2), GOLD)


func _hall(at: Vector3, width: float, height: float, depth: float) -> void:
	var wall := STONE.lightened(rng.randf_range(-0.10, 0.14))
	var roof := ROOF.lightened(rng.randf_range(-0.08, 0.08))
	box(at + Vector3.UP * height * 0.5, Vector3(width, height, depth), wall, true, rng.randf_range(-0.09, 0.09))
	box(at + Vector3.UP * (height - 0.45), Vector3(width + 1.5, 0.9, depth + 1.5), PALE)
	faceted(&"gable", at + Vector3.UP * (height + 3.3), Vector3(width + 2.1, 6.5, depth + 2.0), roof, true)
	for z in [-0.32, 0.0, 0.32]:
		var window := at + Vector3(width * 0.5 + 0.12, height * 0.62, depth * z)
		box(window, Vector3(0.25, 3.6, 2.8), DARK)
		box(window + Vector3(0.15, 0, 0), Vector3(0.14, 2.9, 2.1), COLD, false, 0, true)
		box(window + Vector3(0.2, 0, 0), Vector3(0.18, 3.1, 0.22), PALE)
		box(window + Vector3(0.22, 0, 0), Vector3(0.18, 0.22, 2.42), PALE)
		faceted(&"cone", window + Vector3(0.7, 2.2, 0), Vector3(4.2, 3.1, 4.1), ROOF)
	box(at + Vector3(width * 0.5 + 0.3, 1.8, 0), Vector3(0.46, 3.6, 3.5), DARK)
	box(at + Vector3(width * 0.5 + 0.55, 1.88, 0), Vector3(0.18, 2.6, 2.5), COLD, false, 0, true)
	for corner in [-1.0, 1.0]:
		faceted(&"cylinder", at + Vector3(corner * width * 0.49, height * 0.55, depth * 0.51), Vector3(2.0, height * 1.08, 2.1), PALE, true)
	for i in range(9):
		var a := TAU * i / 9
		var finial := at + Vector3(cos(a) * (width * 0.36), height + 4.4, sin(a) * (depth * 0.36))
		faceted(&"cone", finial, Vector3(1.3, 2.1, 1.3), GOLD)
	box(at + Vector3(-width * 0.15, height + 2, -depth * 0.2), Vector3(1.4, 4, 1.4), wall, true)
	box(at + Vector3(-width * 0.15, height + 4, -depth * 0.2), Vector3(1.8, 0.3, 1.8), ROOF)


func _towers() -> void:
	_tower(Vector3(-192, 0, -5), 30, 116, Color("8da0a5"), Color("348e99"), Color("3d515f"), true)
	_tower(Vector3(189, 0, -11), 32, 121, Color("93989c"), Color("a46f58"), Color("45525f"), false)
	# Detached gatehouse and narrow keep make the skyline legible from the lake.
	_tower(Vector3(-63, 0, 6), 23, 85, Color("788690"), Color("736771"), Color("344656"), true)
	_tower(Vector3(64, 0, -40), 26, 92, Color("899195"), Color("81745f"), Color("3c4652"), true)
	var keep := Vector3(0, 0, -50)
	box(keep + Vector3.UP * 26, Vector3(61, 52, 63), Color("78858a"), true)
	box(keep + Vector3.UP * 53, Vector3(66, 2.2, 68), PALE)
	faceted(&"gable", keep + Vector3.UP * 62, Vector3(62, 17, 65), ROOF, true)
	for side in [-1.0, 1.0]:
		box(keep + Vector3(side * 18, 47, 32), Vector3(1.5, 14, 0.28), GOLD)
	for corner_x in [-1.0, 1.0]:
		for corner_z in [-1.0, 1.0]:
			var pos := keep + Vector3(corner_x * 26, 57, corner_z * 27)
			faceted(&"cylinder", pos, Vector3(3.2, 9, 3.2), PALE, true)
			faceted(&"cone", pos + Vector3.UP * 7.5, Vector3(8, 8, 8), ROOF, true)


func _tower(center: Vector3, radius: float, height: float, stone: Color, accent: Color, roof: Color, west: bool) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 12
	cylinder.rings = 1
	var transform_ := Transform3D(Basis.IDENTITY.scaled_local(Vector3(radius * 2, height, radius * 2)), center + Vector3.UP * height * 0.5)
	_queue_mesh(&"tower_%s" % str(center), cylinder, transform_, stone)
	var collider := CylinderShape3D.new()
	collider.radius = radius
	collider.height = height
	_add_collider(center + Vector3.UP * height * 0.5, Basis.IDENTITY, collider)
	faceted(&"cylinder", center + Vector3.UP * height, Vector3(radius * 1.85, 3.1, radius * 1.85), PALE, true)
	faceted(&"cone", center + Vector3.UP * (height + 11), Vector3(radius * 1.78, 20, radius * 1.78), roof, true)
	for y in [height * 0.25, height * 0.48, height * 0.70]:
		faceted(&"cylinder", center + Vector3.UP * y, Vector3(radius * 1.88, 1.45, radius * 1.88), PALE)
	for i in range(8):
		var angle := TAU * i / 8.0
		var x := cos(angle) * radius * 0.78
		var z := sin(angle) * radius * 0.78
		var window_y := height * 0.74
		box(center + Vector3(x, window_y, z), Vector3(1.15, 11.5, 1.15), DARK)
		box(center + Vector3(x * 1.04, window_y + 0.2, z * 1.04), Vector3(0.3, 8.2, 0.3), accent, false, 0, true)
		faceted(&"gable", center + Vector3(x, window_y + 6.7, z), Vector3(3.8, 3.2, 3.8), accent)
	for i in range(12):
		var angle := TAU * i / 12.0
		var spire := center + Vector3(cos(angle) * radius * 0.70, height + 3.2, sin(angle) * radius * 0.70)
		faceted(&"cylinder", spire + Vector3.UP * 4.5, Vector3(1.8, 9, 1.8), stone)
		faceted(&"cone", spire + Vector3.UP * 10, Vector3(4.2, 6.5, 4.2), accent, false, angle)
	var node_pos := center + Vector3.UP * (height + 25)
	box(node_pos, Vector3(1.9, 20, 1.9), COLD, false, 0, true)
	box(node_pos + Vector3.UP * 10.5, Vector3(7, 1.7, 1.7), PALE)
	box(node_pos + Vector3.UP * 10.5, Vector3(1.7, 7, 1.7), PALE)
	for i in range(9):
		var angle := TAU * i / 9.0
		var a := center + Vector3(cos(angle) * radius * 1.21, height + 25, sin(angle) * radius * 1.21)
		var b := center + Vector3(cos(angle + TAU / 9.0) * radius * 1.21, height + 25, sin(angle + TAU / 9.0) * radius * 1.21)
		beam(a, b, 0.62, 0.62, accent, false, true)
	var shield_top := center + Vector3.UP * (height + 43)
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var base := center + Vector3(cos(angle) * radius * 1.16, height + 3, sin(angle) * radius * 1.16)
		beam(base, shield_top, 0.7, 0.68, accent, false, true)
	for point in [center + Vector3(radius + 4, 3, 0), center + Vector3(-radius - 4, 3, 0), center + Vector3(0, 3, radius + 4), center + Vector3(0, 3, -radius - 4)]:
		faceted(&"cylinder", point, Vector3(4.2, 6, 4.2), accent)


func _highland() -> void:
	var green := Color("687861")
	for z in [-149.0, -216.0, -280.0, -337.0]:
		for x in range(-422, 423, 54):
			if absf(x) < 235 and z < -220:
				continue
			var scale := rng.randf_range(44, 75)
			faceted(&"rock", Vector3(x + rng.randf_range(-16, 16), rng.randf_range(3, 19), z + rng.randf_range(-18, 18)), Vector3(scale, rng.randf_range(32, 74), scale * rng.randf_range(0.6, 1.2)), Color("64737a"), true, rng.randf_range(-0.25, 0.25))
	for i in range(42 if low_detail else 73):
		var x := rng.randf_range(-421, 420)
		var z := rng.randf_range(-198, -119)
		var size := rng.randf_range(11, 23)
		if i % 4 == 0:
			tree(Vector3(x, 0, z), size, Color("4f6a5e") if i % 2 == 0 else Color("65755d"), true)
	for x in [-84.0, -62.0, 0.0, 62.0, 84.0]:
		faceted(&"rock", Vector3(x, 10, -178 - rng.randf_range(0, 20)), Vector3(25, 34, 35), green, true)
	for x in [-43.0, -22.0, 0.0, 22.0, 43.0]:
		box(Vector3(x, 4.8, -325), Vector3(0.82, 7, 0.65), GOLD, false, 0, true)
		box(Vector3(x, 9, -325), Vector3(1.4, 0.42, 1.3), PALE)


func _skyways() -> void:
	# Visible alternate route climbs the western saddle and rejoins the north garden.
	beam(Vector3(-318, 31, 188), Vector3(-348, 58, 116), 11, 9, Color("6a7477"), true)
	beam(Vector3(-348, 58, 116), Vector3(-365, 83, 35), 10, 9, Color("7b827c"), true)
	beam(Vector3(-365, 83, 35), Vector3(-335, 108, -42), 9, 8, Color("879087"), true)
	beam(Vector3(-335, 108, -42), Vector3(-279, 70, -117), 9, 8, Color("75817c"), true)
	for position in [Vector3(-318, 37, 165), Vector3(-345, 65, 94), Vector3(-358, 90, 6), Vector3(-326, 114, -61), Vector3(-291, 77, -103)]:
		trim_pair(position, 8, STONE, COLD, deg_to_rad(-21))
