extends Node3D
## Procedural architecture and atmosphere shared by the flight maps.

var layout: Dictionary = {}
var low_detail: bool
var rng := RandomNumberGenerator.new()
var geometry: Node3D
var palette: Dictionary = {}
var batches: Dictionary = {}
var meshes: Dictionary = {}


func build(low: bool) -> void:
	if is_instance_valid(geometry):
		return
	low_detail = low
	geometry = Node3D.new()
	geometry.name = "EnvironmentGeometry"
	add_child(geometry)
	_create_level()
	_flush_geometry()


func _create_level() -> void:
	pass


func stage(title: String, hint: String, checkpoint: Vector3, targets: Array) -> Dictionary:
	return {"title": title, "hint": hint, "checkpoint": checkpoint, "targets": targets}


func target(kind: String, x: float, y: float, z: float) -> Dictionary:
	return {"kind": kind, "pos": Vector3(x, y, z)}


func atmosphere(top: Color, horizon: Color, floor_tone: Color, sun: Color, distance: float, angle: Vector3) -> void:
	var colors := ProceduralSkyMaterial.new()
	colors.sky_top_color = top
	colors.sky_horizon_color = horizon
	colors.sky_curve = 0.24
	colors.ground_horizon_color = horizon
	colors.ground_bottom_color = floor_tone
	colors.ground_curve = 0.16
	colors.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = colors
	var map_environment := Environment.new()
	map_environment.background_mode = Environment.BG_SKY
	map_environment.sky = sky
	map_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	map_environment.ambient_light_color = horizon.lerp(Color.WHITE, 0.27)
	map_environment.ambient_light_energy = 0.67
	map_environment.fog_enabled = true
	map_environment.fog_mode = Environment.FOG_MODE_DEPTH
	map_environment.fog_light_color = horizon
	map_environment.fog_density = 0.73
	map_environment.fog_depth_begin = distance * 0.27
	map_environment.fog_depth_end = distance
	map_environment.fog_depth_curve = 1.65
	var world := WorldEnvironment.new()
	world.environment = map_environment
	geometry.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = sun
	key.light_energy = 1.08
	key.rotation_degrees = angle
	key.shadow_enabled = not low_detail
	key.directional_shadow_max_distance = minf(260.0, distance * 0.5)
	geometry.add_child(key)


func box(at: Vector3, size: Vector3, color: Color, solid: bool = false, yaw: float = 0.0, lit: bool = false) -> void:
	var transform_ := Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), at)
	_queue(&"box", transform_, color, lit)
	if solid:
		var collider := BoxShape3D.new()
		collider.size = size
		_add_collider(at, Basis(Vector3.UP, yaw), collider)


func faceted(kind: StringName, at: Vector3, size: Vector3, color: Color, solid: bool = false, yaw: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw).scaled_local(size)
	_queue(kind, Transform3D(basis, at), color, false)
	if solid:
		if kind == &"cylinder":
			var cylinder := CylinderShape3D.new()
			cylinder.radius = maxf(size.x, size.z) * 0.5
			cylinder.height = size.y
			_add_collider(at, Basis.IDENTITY, cylinder)
		else:
			var shape := _mesh(kind).create_convex_shape()
			var points := shape.points
			for i in points.size():
				points[i] = basis * points[i]
			shape.points = points
			_add_collider(at, Basis.IDENTITY, shape)


func _add_collider(at: Vector3, basis: Basis, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = Transform3D(basis, at)
	var boundary := CollisionShape3D.new()
	boundary.shape = shape
	body.add_child(boundary)
	geometry.add_child(body)


func _queue(kind: StringName, transform_: Transform3D, color: Color, lit: bool) -> void:
	var id := "%s:%s:%s" % [kind, color.to_html(), lit]
	if not batches.has(id):
		batches[id] = {"kind": kind, "color": color, "lit": lit, "transforms": []}
	batches[id].transforms.append(transform_)


func _queue_mesh(kind: StringName, mesh: Mesh, transform_: Transform3D, color: Color) -> void:
	var id := "%s:%s" % [kind, color.to_html()]
	if not batches.has(id):
		batches[id] = {"kind": kind, "mesh": mesh, "color": color, "lit": false, "transforms": []}
	batches[id].transforms.append(transform_)


func _flush_geometry() -> void:
	for id in batches:
		var data: Dictionary = batches[id]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = data.get("mesh", _mesh(data.kind))
		multimesh.instance_count = data.transforms.size()
		for i in multimesh.instance_count:
			multimesh.set_instance_transform(i, data.transforms[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = multimesh
		visual.material_override = _material(data.color, data.lit)
		if data.lit or low_detail:
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geometry.add_child(visual)
	batches.clear()


func _material(color: Color, lit: bool) -> StandardMaterial3D:
	var id := "%s:%s" % [color.to_html(), lit]
	if not palette.has(id):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.95
		if lit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		palette[id] = material
	return palette[id]


func _mesh(kind: StringName) -> Mesh:
	if meshes.has(kind):
		return meshes[kind]
	var mesh: Mesh
	match kind:
		&"box":
			mesh = BoxMesh.new()
		&"cylinder", &"cone", &"frustum":
			var primitive := CylinderMesh.new()
			primitive.top_radius = 0.5 if kind == &"cylinder" else (0.0 if kind == &"cone" else 0.38)
			primitive.bottom_radius = 0.5
			primitive.height = 1.0
			primitive.radial_segments = 9 if kind != &"frustum" else 7
			primitive.rings = 0
			mesh = primitive
		&"gable":
			mesh = _facets([
				Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(0, 0.5, -0.5),
				Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, 0.5), Vector3(0, 0.5, 0.5),
			], [[0, 1, 2], [3, 5, 4], [0, 2, 5, 3], [1, 4, 5, 2], [0, 3, 4, 1]])
		_:
			mesh = _facets([
				Vector3(0.05, 0.5, 0.03), Vector3(-0.48, 0.02, 0.08), Vector3(-0.12, 0.08, -0.49),
				Vector3(0.46, -0.04, -0.05), Vector3(0.08, 0.04, 0.49), Vector3(0, -0.5, 0),
			], [[0, 2, 1], [0, 3, 2], [0, 4, 3], [0, 1, 4], [5, 1, 2], [5, 2, 3], [5, 3, 4], [5, 4, 1]])
	meshes[kind] = mesh
	return mesh


func _facets(vertices: Array, faces: Array) -> ArrayMesh:
	var buffer := SurfaceTool.new()
	buffer.begin(Mesh.PRIMITIVE_TRIANGLES)
	buffer.set_smooth_group(-1)
	for face in faces:
		for i in range(1, face.size() - 1):
			var a: Vector3 = vertices[face[0]]
			var b: Vector3 = vertices[face[i]]
			var c: Vector3 = vertices[face[i + 1]]
			# Godot's triangle front faces use clockwise winding.
			var outward := (a + b + c) / 3.0
			if (c - a).cross(b - a).dot(outward) < 0.0:
				var swap := b
				b = c
				c = swap
			buffer.add_vertex(a)
			buffer.add_vertex(b)
			buffer.add_vertex(c)
	buffer.generate_normals()
	return buffer.commit()


func beam(from: Vector3, to: Vector3, width: float, depth: float, color: Color, solid: bool = false, lit: bool = false) -> void:
	var delta := to - from
	var along := delta.normalized()
	var across := Vector3.RIGHT if absf(along.dot(Vector3.RIGHT)) > 0.98 else Vector3.FORWARD
	var face := across.cross(along).normalized()
	var basis := Basis(along.cross(face), along, face)
	var size := Vector3(width, delta.length(), depth)
	var midpoint := (from + to) * 0.5
	_queue(&"box", Transform3D(basis.scaled_local(size), midpoint), color, lit)
	if solid:
		var collider := BoxShape3D.new()
		collider.size = size
		_add_collider(midpoint, basis, collider)


func paving(points: Array, width: float, color: Color, edge: Color, thickness: float = 0.12) -> void:
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var delta := b - a
		var yaw := atan2(delta.x, delta.z)
		var center := (a + b) * 0.5
		box(center, Vector3(width + 1.1, thickness, delta.length() + width), edge, false, yaw)
		box(center + Vector3.UP * 0.035, Vector3(width, thickness, delta.length() + width - 0.5), color, false, yaw)


func bridge(at: Vector3, width: float, length: float, yaw: float, stone: Color, cap: Color, supports: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	box(at, Vector3(width, 1.0, length), stone, true, yaw)
	box(at + Vector3.UP * 0.54, Vector3(width - 0.55, 0.18, length), cap, false, yaw)
	for side in [-1.0, 1.0]:
		box(at + turn * Vector3(side * (width * 0.5 - 0.25), 1.19, 0), Vector3(0.5, 1.45, length), stone, true, yaw)
		box(at + turn * Vector3(side * (width * 0.5 - 0.25), 1.97, 0), Vector3(0.82, 0.22, length), cap, false, yaw)
		for i in range(5):
			var z := (i / 4.0 - 0.5) * (length - 1.1)
			box(at + turn * Vector3(side * (width * 0.5 - 0.25), 1.33, z), Vector3(0.85, 1.84, 0.8), cap, false, yaw)
	for offset in [-0.39, 0.39]:
		box(at + turn * Vector3(0, -supports * 0.5, length * offset), Vector3(width - 0.8, supports, maxf(3.2, length * 0.12)), stone, true, yaw)
	var half := length * 0.35
	for side in [-1.0, 1.0]:
		for i in range(8):
			var first := PI * i / 8.0
			var second := PI * (i + 1) / 8.0
			var x: float = side * (width * 0.5 - 0.56)
			var a := at + turn * Vector3(x, sin(first) * supports * 0.57 - supports * 0.68, cos(first) * half)
			var b := at + turn * Vector3(x, sin(second) * supports * 0.57 - supports * 0.68, cos(second) * half)
			beam(a, b, 0.88, 0.82, cap)


func bollard(at: Vector3, stone: Color, glow: Color, height: float = 3.0) -> void:
	box(at + Vector3.UP * 0.16, Vector3(0.85, 0.32, 0.85), stone)
	box(at + Vector3.UP * (height * 0.5), Vector3(0.23, height, 0.23), stone)
	box(at + Vector3.UP * (height - 0.02), Vector3(0.56, 0.64, 0.56), glow, false, 0.0, true)
	box(at + Vector3.UP * (height + 0.35), Vector3(0.82, 0.16, 0.82), stone)


func tree(at: Vector3, height: float, color: Color, pine: bool = false) -> void:
	var trunk := Color("584339")
	box(at + Vector3.UP * height * 0.25, Vector3(height * 0.10, height * 0.5, height * 0.10), trunk)
	if pine:
		for tier in range(2 if low_detail else 3):
			var base := height * (0.48 - tier * 0.10)
			faceted(&"cone", at + Vector3.UP * height * (0.5 + tier * 0.16), Vector3(base, height * 0.54, base), color.lightened(0.08 * tier), false, tier * 0.42)
	else:
		var crown := Vector3(height * 0.78, height * 0.70, height * 0.75)
		faceted(&"rock", at + Vector3.UP * height * 0.70, crown, color, false, rng.randf_range(0.0, TAU))
		if not low_detail:
			faceted(&"rock", at + Vector3(height * 0.23, height * 0.65, 0), crown * 0.72, color.lightened(0.10))


func trim_pair(at: Vector3, route_width: float, color: Color, glow: Color, yaw: float = 0.0) -> void:
	var across := Basis(Vector3.UP, yaw) * Vector3.RIGHT * (route_width * 0.5 + 0.3)
	bollard(at + across, color, glow)
	bollard(at - across, color, glow)
