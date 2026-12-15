extends "res://levels/level_base.gd"

const STONE := Color("544459")
const TRIM := Color("ae8690")
const STREET := Color("423444")
const LAMP := Color("ffd58e")
const AQUA := Color("72bfb4")
const FACADE_COLORS := [Color("77565d"), Color("555271"), Color("4b656a"), Color("8d665f"), Color("6f546c")]
const ROOF_COLORS := [Color("352d48"), Color("412e48"), Color("31434c")]


func _create_level() -> void:
	rng.seed = 11755
	layout = {
		"bounds": Vector2(450, 300),
		"spawn": Vector3(0, 9, 116),
		"yaw": 0.0,
		"exit": Vector3(0, 10, -139),
		"stages": [
			stage("主街封锁", "顺着金色街灯飞入主街，摧毁悬在街心的封锁装置。", Vector3(0, 9, 116), [target("seal", 0, 9, 48)]),
			stage("后巷封锁", "飞越左侧屋顶，或在青灯路口左转，沿后巷摧毁第二处封锁装置。", Vector3(-46, 10, 11), [target("seal", -46, 11, -62)]),
		],
	}
	atmosphere(Color("30264e"), Color("a47786"), Color("49374e"), Color("ffd0ac"), 360.0, Vector3(-35, -38, 0))
	box(Vector3(0, -1.5, 0), Vector3(495, 3, 350), STREET, true)
	paving([Vector3(0, 0.11, 143), Vector3(0, 0.11, -148)], 20, Color("635066"), TRIM)
	paving([Vector3(-46, 0.13, 107), Vector3(-46, 0.13, -100), Vector3(0, 0.13, -100)], 12, Color("625365"), STONE)
	paving([Vector3(-46, 0.17, -25), Vector3(38, 0.17, -25)], 9, Color("625365"), STONE)
	for z in range(-141, 143, 7):
		box(Vector3(0, 0.25, z), Vector3(0.33, 0.08, 1.6), Color("a88484"))
		if not low_detail:
			for x in [-8.9, -5.7, 5.7, 8.9]:
				box(Vector3(x, 0.24, z + x * 0.18), Vector3(2.7, 0.055, 0.10), Color("917481"))
	for z in range(-73, 134, 22):
		trim_pair(Vector3(0, 0.22, z), 20, STONE, LAMP)
	for z in range(-91, 106, 18):
		trim_pair(Vector3(-46, 0.23, z), 12, STONE, AQUA)
	for z in [-43, -4]:
		for x in [-31, -22, -13]:
			bollard(Vector3(x, 0.22, z + (13 if z < 0 else -13)), STONE, AQUA, 2.45)
	for z in [-79, -52, -4, 19, 43, 68, 94, 120]:
		_shop(Vector3(-24, 0, z), 23, rng.randf_range(13, 23), rng.randf_range(13.5, 19), 1)
	for z in [-106, -83, -57, -32, -8, 16, 42, 67, 93, 119]:
		_shop(Vector3(-65, 0, z), 24, rng.randf_range(13, 26), rng.randf_range(14, 20), 1)
	for z in [-43, -4, 21, 47, 72, 98, 123]:
		_shop(Vector3(25, 0, z), 24, rng.randf_range(13, 23), rng.randf_range(14, 21), -1)
	_bank()
	for z in [-103.0, -120.0, -136.0]:
		_arcade(z)
	for x in [-155, -119, -93, 64, 94, 127, 164, 199]:
		for z in range(-128, 145, 29):
			var location := Vector3(x + rng.randf_range(-5, 5), 0, z + rng.randf_range(-4.5, 4.5))
			_shop(location, rng.randf_range(13, 25), rng.randf_range(13, 38), rng.randf_range(16, 24), -1 if x > 0 else 1, false)


func _shop(at: Vector3, width: float, height: float, depth: float, front: int, detail: bool = true) -> void:
	var wall: Color = FACADE_COLORS[rng.randi_range(0, FACADE_COLORS.size() - 1)]
	var roof: Color = ROOF_COLORS[rng.randi_range(0, ROOF_COLORS.size() - 1)]
	var roof_height := rng.randf_range(4.0, 8.5)
	box(at + Vector3.UP * height * 0.5, Vector3(width, height, depth), wall, true)
	box(at + Vector3.UP * (height - 0.3), Vector3(width + 0.64, 0.68, depth + 0.64), TRIM.darkened(0.19))
	faceted(&"gable", at + Vector3.UP * (height + roof_height * 0.5), Vector3(width + 1.3, roof_height, depth + 1.2), roof, true)
	var chimney := at + Vector3(width * -0.13, height + roof_height, depth * -0.24)
	box(chimney, Vector3(1.55, 4.0, 1.7), wall.darkened(0.13), detail)
	box(chimney + Vector3.UP * 2, Vector3(1.87, 0.35, 2.02), roof)
	var face_x := front * (width * 0.5 + 0.10)
	if not detail:
		for z in [-0.28, 0.28]:
			box(at + Vector3(face_x, height * 0.64, depth * z), Vector3(0.22, 2.7, 1.8), Color("e3a578"), false, 0, true)
		return
	for floor_number in range(1, floori((height - 1.0) / 4.1)):
		var y := 3.8 + floor_number * 3.7
		for z in [-0.33, -0.11, 0.11, 0.33]:
			var window_at := at + Vector3(face_x, y, depth * z)
			box(window_at, Vector3(0.28, 2.5, 2.2), roof)
			var glow := LAMP if rng.randf() > 0.25 else Color("947fa0")
			box(window_at + Vector3(front * 0.15, 0, 0), Vector3(0.15, 1.96, 1.63), glow, false, 0, true)
			box(window_at + Vector3(front * 0.25, 0, 0), Vector3(0.17, 2.08, 0.16), roof)
			box(window_at + Vector3(front * 0.31, -1.24, 0), Vector3(0.70, 0.24, 2.34), TRIM)
	var awning := wall.lightened(0.18)
	box(at + Vector3(face_x, 3.7, 0), Vector3(0.5, 0.86, depth - 1.6), roof)
	for z in [-0.29, 0.29]:
		box(at + Vector3(face_x, 1.77, depth * z), Vector3(0.35, 2.83, depth * 0.25), roof)
		box(at + Vector3(face_x + front * 0.25, 1.90, depth * z), Vector3(0.22, 2.17, depth * 0.20), LAMP, false, 0, true)
	for i in range(8):
		box(at + Vector3(face_x + front * 0.85, 3.22, (i - 3.5) * depth * 0.11), Vector3(1.55, 0.22, depth * 0.113), awning if i % 2 == 0 else roof)
	box(at + Vector3(face_x, 1.52, 0), Vector3(0.2, 3.0, 2.0), roof)


func _bank() -> void:
	var at := Vector3(39, 0, -78)
	var marble := Color("b9a7a2")
	var copper := Color("4f8078")
	box(at + Vector3(0, 9, 0), Vector3(37, 18, 40), marble, true)
	box(at + Vector3(-7, 1.05, 0), Vector3(39, 2.1, 44), Color("887681"), true)
	box(at + Vector3(0, 18.8, 0), Vector3(41, 1.7, 43), marble)
	faceted(&"frustum", at + Vector3(4, 23.7, 0), Vector3(36, 8.7, 36), copper, true)
	faceted(&"cone", at + Vector3(4, 30.7, 0), Vector3(27, 7.0, 27), copper.darkened(0.12), true)
	for z in range(-17, 18, 7):
		faceted(&"cylinder", at + Vector3(-21.5, 9.56, z), Vector3(2.30, 15.0, 2.30), marble, true)
		box(at + Vector3(-21.5, 17.0, z), Vector3(3.2, 0.65, 3.12), marble)
		box(at + Vector3(-18.6, 9.2, z), Vector3(0.20, 6.0, 2.2), LAMP, false, 0, true)
	box(at + Vector3(-21.5, 18.0, 0), Vector3(5, 1.9, 39), TRIM, true)


func _arcade(z: float) -> void:
	for x in [-10.4, 10.4]:
		box(Vector3(x, 7, z), Vector3(3.0, 14, 3.7), STONE, true)
		box(Vector3(x, 6, z), Vector3(3.65, 0.58, 4.21), TRIM)
		box(Vector3(x * 0.89, 5.7, z + 1.9), Vector3(0.51, 1.4, 0.46), AQUA, false, 0, true)
	for i in range(9):
		var angle_a := PI * i / 9.0
		var angle_b := PI * (i + 1) / 9.0
		var a := Vector3(cos(angle_a) * 10.4, 13.5 + sin(angle_a) * 6.5, z)
		var b := Vector3(cos(angle_b) * 10.4, 13.5 + sin(angle_b) * 6.5, z)
		beam(a, b, 2.33, 3.5, TRIM if i % 2 == 0 else STONE, true)
		beam(a + Vector3(0, 0, 1.86), b + Vector3(0, 0, 1.86), 0.51, 0.22, AQUA, false, true)
	box(Vector3(0, 21.9, z), Vector3(23.5, 1.15, 4.1), STONE, true)
	for x in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
		box(Vector3(x, 22.9, z), Vector3(1.65, 1.25, 3.3), STONE)
