extends RefCounted

const SAMPLE_RATE := 22050
static var _sounds: Dictionary = {}


static func material(color: Color, emission := 0.0, metallic := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.metallic = metallic
	result.roughness = 0.55
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = emission
	return result


static func part(parent: Node3D, mesh: Mesh, surface: Material, at := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = surface
	result.position = at
	result.scale = size
	parent.add_child(result)
	return result


static func orb(parent: Node3D, size: Vector3, surface: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return part(parent, mesh, surface, at, size)


static func gem(parent: Node3D, size: Vector3, surface: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = Vector3.ONE
	return part(parent, mesh, surface, at, size)


static func cylinder(parent: Node3D, length: float, top: float, base: float, surface: Material, at := Vector3.ZERO, facets := 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = length
	mesh.top_radius = top
	mesh.bottom_radius = base
	mesh.radial_segments = facets
	mesh.rings = 1
	return part(parent, mesh, surface, at)


static func ring(parent: Node3D, radius: float, width: float, surface: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width * 0.5
	mesh.outer_radius = radius + width * 0.5
	mesh.rings = 32
	mesh.ring_segments = 8
	return part(parent, mesh, surface, at)


static func burst(parent: Node3D, at: Vector3, color: Color, radius: float, count: int) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var effect := Node3D.new()
	parent.add_child(effect)
	effect.global_position = at
	var surface := material(color, 1.8)
	var wave := ring(effect, radius * 0.5, 0.065, surface)
	wave.scale *= 0.18
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var animation := effect.create_tween().set_parallel(true)
	animation.tween_property(wave, "scale", Vector3.ONE * 2.5, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.tween_property(wave.material_override, "albedo_color:a", 0.0, 0.28)
	for i in count:
		var spread := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var spark := orb(effect, Vector3(0.07, 0.22, 0.07) * pow(radius, 0.45), surface)
		spark.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var spark_time := rng.randf_range(0.18, 0.39)
		animation.tween_property(spark, "position", spread * radius * rng.randf_range(0.5, 1.25), spark_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		animation.tween_property(spark, "scale", Vector3.ZERO, spark_time)
	animation.chain().tween_callback(effect.queue_free)


static func play_sound(parent: Node3D, at: Vector3, cue: String, volume := -15.0) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	if not _sounds.has(cue):
		_sounds[cue] = _synthesize(cue)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = _sounds[cue]
	sound.volume_db = volume
	sound.unit_size = 7.0
	sound.max_distance = 90.0
	parent.add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free)
	sound.play()


static func warm_audio() -> void:
	for cue in ["cast", "hit", "shield", "warning", "clear"]:
		if not _sounds.has(cue):
			_sounds[cue] = _synthesize(cue)


static func _synthesize(cue: String) -> AudioStreamWAV:
	var duration := 0.22
	var base_hz := 360.0
	var slide := -900.0
	var grit := 0.11
	match cue:
		"shield":
			duration = 0.38
			base_hz = 320.0
			slide = 575.0
			grit = 0.0
		"hit":
			duration = 0.19
			base_hz = 186.0
			slide = -420.0
			grit = 0.45
		"warning":
			duration = 0.33
			base_hz = 230.0
			slide = 190.0
			grit = 0.03
		"clear":
			duration = 0.52
			base_hz = 400.0
			slide = 360.0
			grit = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 713
	var samples := PackedByteArray()
	var frames := int(duration * float(SAMPLE_RATE))
	samples.resize(2 * frames)
	for index in frames:
		var time := float(index) / float(SAMPLE_RATE)
		var angle := TAU * (base_hz * time + 0.5 * slide * time * time)
		var envelope := minf(1.0, time / 0.018) * pow(1.0 - time / duration, 2.0)
		var tone := 0.55 * sin(angle) + 0.24 * sin(angle * 1.48) + 0.12 * sin(angle * 2.01)
		var value := int((tone + rng.randf_range(-grit, grit)) * envelope * 21000.0)
		samples.encode_s16(index * 2, value)
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = SAMPLE_RATE
	result.data = samples
	return result
