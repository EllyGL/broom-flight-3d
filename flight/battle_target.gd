extends Area3D

signal defeated(target: Node3D)
signal health_changed(current: float, maximum: float)
signal warning_changed(text: String)
signal phase_changed(phase: int)

const Art := preload("res://flight/flight_art.gd")
const Spell := preload("res://flight/spell_projectile.gd")

const STATS := {
	"seal": {"health": 30.0, "radius": 0.64, "color": Color("f3be65"), "name": "Seal"},
	"ward": {"health": 1.0, "radius": 1.2, "color": Color("61e6cf"), "name": "Ward"},
	"drone": {"health": 60.0, "radius": 0.78, "color": Color("73c7f7"), "name": "Sentinel"},
	"boss": {"health": 240.0, "radius": 1.85, "color": Color("f76fbb"), "name": "Warden"},
}

var kind := "drone"
var health := 60.0
var max_health := 60.0
var phase := 1
var warning_text := ""
var is_defeated := false
var target_name := "Sentinel"
var activation_radius := 3.7
var projectile_parent: Node3D
var player: Node3D
var home_position := Vector3.ZERO
var phase_two_started := false

var _body: Node3D
var _warning: Node3D
var _warning_ring: MeshInstance3D
var _health_display: Node3D
var _health_fill: MeshInstance3D
var _health_track_width := 1.06
var _attack_clock := 2.0
var _age := 0.0
var _warn_clock := 0.0
var _warn_direction := Vector3.FORWARD
var _flashes := 0
var _base_scale := 1.0


func configure(target_kind: String, follow_player: Node3D = null, effects_parent: Node3D = null) -> void:
	kind = target_kind.to_lower()
	if not STATS.has(kind):
		kind = "drone"
	var info: Dictionary = STATS[kind]
	max_health = float(info.health)
	health = max_health
	target_name = String(info.name)
	player = follow_player
	projectile_parent = effects_parent
	attack_radius = float(info.radius)


var attack_radius := 0.78


func _ready() -> void:
	add_to_group("battle_target")
	if not STATS.has(kind):
		configure(kind, player, projectile_parent)
	if max_health <= 0.0:
		configure(kind, player, projectile_parent)
	home_position = global_position
	collision_layer = Spell.TARGET_LAYER
	collision_mask = Spell.PLAYER_LAYER
	monitoring = kind == "ward"
	monitorable = true
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = attack_radius if kind != "ward" else activation_radius
	collision.shape = shape
	add_child(collision)
	if kind == "ward":
		_body = Node3D.new()
		add_child(_body)
		_build_ward()
		body_entered.connect(_on_ward_body_entered)
	else:
		_body = Node3D.new()
		add_child(_body)
		_base_scale = 0.88 if kind == "seal" else 1.0 if kind == "drone" else 1.60
		_body.scale = Vector3.ONE * _base_scale
		_build_combatant()
		_build_health_billboard()
		if kind == "boss":
			phase_two_started = false
			_set_phase(1)
	if kind in ["drone", "boss"]:
		attack_radius = 0.0


func _physics_process(delta: float) -> void:
	if is_defeated:
		return
	_age += delta
	if kind == "ward":
		_rotate_ward(delta)
		return
	if kind == "seal":
		_body.rotation.y = sin(_age * 0.8) * 0.08
		_body.rotation.x = sin(_age * 0.6) * 0.045
		return
	global_position = home_position + Vector3(0.0, sin(_age * 1.35) * (0.36 if kind == "boss" else 0.25), cos(_age * 0.54) * 0.24)
	_body.rotation.y = _age * (0.47 if kind == "drone" else 0.22)
	_body.rotation.z = sin(_age * 1.2) * (0.07 if kind == "boss" else 0.10)
	_attack_clock -= delta
	if _warn_clock > 0.0:
		_warn_clock -= delta
		_update_warning()
		if _warn_clock <= 0.0:
			_set_warning("")
			_shoot_hostile()
	elif _attack_clock <= 0.0:
		_begin_attack()
	_update_health_billboard()


func take_damage(amount: float) -> bool:
	if is_defeated or kind == "ward" or amount <= 0.0:
		return false
	if not is_inside_tree():
		return false
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	if is_instance_valid(_health_display):
		_update_health_billboard()
	var color: Color = STATS[kind].color
	Art.burst(_effect_parent(), global_position, color, 0.74 if kind != "boss" else 1.0, 6)
	Art.play_sound(_effect_parent(), global_position, "hit", -18.0)
	_flashes = 2
	var flash_tween := create_tween()
	flash_tween.tween_property(_body, "scale", Vector3.ONE * _base_scale * 1.22, 0.055)
	flash_tween.tween_property(_body, "scale", Vector3.ONE * _base_scale, 0.11)
	if kind == "boss" and health <= max_health * 0.5 and not phase_two_started:
		phase_two_started = true
		_set_phase(2)
	if health <= 0.0:
		is_defeated = true
		monitoring = false
		monitorable = false
		_set_warning("")
		Art.burst(_effect_parent(), global_position, color, 2.2 if kind == "boss" else 1.4, 22 if kind == "boss" else 12)
		Art.play_sound(_effect_parent(), global_position, "clear", -12.0)
		_body.hide()
		call_deferred("_disable_hitbox")
		defeated.emit(self)
		# Keep the node around briefly so the signal and defeat burst are visible;
		# the stage may still queue_free it immediately when advancing.
		var cleanup := create_tween()
		cleanup.tween_interval(0.65)
		cleanup.tween_callback(queue_free)
	return true


func _disable_hitbox() -> void:
	if is_instance_valid(get_node_or_null("CollisionShape3D")):
		get_node("CollisionShape3D").set_deferred("disabled", true)


func _begin_attack() -> void:
	if not _can_target_player():
		return
	_warn_direction = (player.global_position - global_position).normalized()
	if _warn_direction.length_squared() < 0.01:
		_warn_direction = Vector3.FORWARD
	_warn_clock = 1.35 if kind == "boss" else 1.05
	_attack_clock = (2.9 if kind == "boss" else 2.25) / (1.0 if phase == 1 else 1.43)
	_set_warning("WARDEN CHARGING  •  EVADE" if kind == "boss" else "SENTINEL AIMING")
	Art.play_sound(_effect_parent(), global_position, "warning", -13.0)
	_spawn_telegraph()


func _spawn_telegraph() -> void:
	_warning = Node3D.new()
	var parent := _effect_parent()
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	parent.add_child(_warning)
	_warning.global_position = global_position + Vector3.UP * (0.06 if kind != "boss" else 0.22)
	var glow := Art.material(Color(1.0, 0.34, 0.57, 0.20), 1.15)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shaft := Art.part(_warning, _warning_box(), glow, Vector3(0.0, 0.0, -5.0), Vector3(0.32, 0.025, 10.0))
	shaft.rotation = Vector3.ZERO
	var bright := Art.material(Color(1.0, 0.74, 0.31, 0.88), 1.9)
	var pulse := Art.ring(_warning, 0.35, 0.09, bright)
	pulse.rotation.x = PI * 0.5
	_warning_ring = pulse
	var warn_tween := _warning.create_tween().set_loops()
	warn_tween.tween_property(pulse, "scale", Vector3.ONE * 2.0, 0.30).set_trans(Tween.TRANS_SINE)
	warn_tween.tween_property(pulse, "scale", Vector3.ONE, 0.30).set_trans(Tween.TRANS_SINE)
	_update_warning()


func _warning_box() -> BoxMesh:
	var result := BoxMesh.new()
	result.size = Vector3.ONE
	return result


func _update_warning() -> void:
	if not is_instance_valid(_warning) or not is_instance_valid(player):
		return
	var new_direction := (player.global_position - global_position).normalized()
	if new_direction.length_squared() < 0.01:
		return
	_warn_direction = new_direction
	_warning.global_position = global_position + Vector3.UP * (0.06 if kind != "boss" else 0.22)
	var flat := Vector3(_warn_direction.x, 0.0, _warn_direction.z).normalized()
	if flat.length_squared() > 0.001:
		_warning.rotation.y = atan2(-flat.x, -flat.z)
	if is_instance_valid(_warning_ring):
		_warning_ring.rotation.x = PI * 0.5
		_warning_ring.scale = Vector3.ONE * (0.88 + (_warn_clock / 1.35) * 0.55)


func _shoot_hostile() -> void:
	if not _can_target_player():
		return
	var parent := _effect_parent()
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var shot_count := 3 if kind == "boss" and phase == 2 else 1
	for index in shot_count:
		var shot := Spell.new()
		shot.hostile = true
		shot.tint = Color("ff7ba8") if kind == "boss" else Color("ffad68")
		shot.source = self
		shot.speed = 20.5 if kind == "boss" else 17.0
		shot.damage = 16.0 if kind == "boss" else 12.0
		shot.lifetime = 4.4
		var aim := (player.global_position + Vector3.UP * 0.15 - global_position).normalized()
		if shot_count > 1:
			aim = aim.rotated(Vector3.UP, deg_to_rad((index - 1) * 12.0))
		shot.direction = aim
		shot.position = parent.to_local(global_position + aim * (float(STATS[kind].radius) * 0.7 + 0.3))
		parent.add_child(shot)
	if not low_quality:
		Art.burst(parent, global_position, Color("ff819c"), 0.6, 5)
	Art.play_sound(parent, global_position, "cast", -16.0)


var low_quality := false


func _can_target_player() -> bool:
	return is_instance_valid(player) and player.is_inside_tree() and is_instance_valid(projectile_parent) and projectile_parent.is_inside_tree() and not player.is_defeated


func _effect_parent() -> Node3D:
	if is_instance_valid(projectile_parent):
		return projectile_parent
	return get_parent() as Node3D


func _set_warning(text: String) -> void:
	if warning_text == text:
		return
	warning_text = text
	warning_changed.emit(text)
	if text == "" and is_instance_valid(_warning):
		_warning.queue_free()
		_warning = null
		_warning_ring = null


func _set_phase(value: int) -> void:
	phase = value
	phase_changed.emit(phase)
	if phase == 2 and is_inside_tree():
		_set_warning("WARDEN ENRAGED  •  TRIPLE SHOT")
		var phase_parent := _effect_parent()
		Art.burst(phase_parent, global_position, Color("ff70a9"), 2.3, 18)
		var tween := create_tween()
		_body.scale = Vector3.ONE * _base_scale * 0.72
		tween.tween_property(_body, "scale", Vector3.ONE * _base_scale * 1.24, 0.17)
		tween.tween_property(_body, "scale", Vector3.ONE * _base_scale, 0.23)
		get_tree().create_timer(1.15).timeout.connect(func():
			if not is_defeated:
				_set_warning("")
		)


func _on_ward_body_entered(body: Node3D) -> void:
	if is_defeated or body != player:
		return
	is_defeated = true
	monitoring = false
	if is_inside_tree():
		Art.burst(_effect_parent(), global_position, Color("61e6cf"), 3.2, 28)
		Art.play_sound(_effect_parent(), global_position, "clear", -9.0)
	_set_warning("WARD STABILIZED")
	defeated.emit(self)
	if not is_inside_tree():
		return
	var fade := create_tween().set_parallel(true)
	fade.tween_property(_body, "scale", Vector3.ONE * 1.6, 0.30)
	fade.tween_property(_body, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.32)
	fade.chain().tween_callback(queue_free)


func _build_health_billboard() -> void:
	_health_display = Node3D.new()
	_health_display.name = "HealthDisplay"
	add_child(_health_display)
	var offset := attack_radius + (0.95 if kind == "boss" else 0.70)
	_health_track_width = 2.45 if kind == "boss" else 1.35
	var background := Art.part(_health_display, _health_bar_mesh(), Art.material(Color("29263b")), Vector3(0.0, offset, 0.0), Vector3(_health_track_width, 1.0, 0.055))
	background.name = "HealthTrack"
	_health_fill = Art.part(_health_display, _health_bar_mesh(), Art.material(STATS[kind].color, 0.55), Vector3(0.0, offset + 0.003, -0.037), Vector3(_health_track_width - 0.10, 0.67, 0.045))
	_health_fill.name = "HealthFill"
	_update_health_billboard()


func _health_bar_mesh() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	return mesh


func _update_health_billboard() -> void:
	if not is_instance_valid(_health_fill):
		return
	var fraction := clampf(health / max_health, 0.0, 1.0)
	var width := _health_track_width - 0.10
	_health_fill.scale.x = width * fraction
	_health_fill.position.x = -width * (1.0 - fraction) * 0.5
	_health_display.visible = kind != "seal"


func _build_combatant() -> void:
	var color: Color = STATS[kind].color
	var shell := Art.material(color, 0.12 if kind != "seal" else 0.0, 0.23)
	var dark := Art.material(Color("1b243e"))
	var metal := Art.material(Color("dfd5c1"), 0.2, 0.7)
	var glow := Art.material(color.lightened(0.3), 1.8)
	var core := Art.orb(_body, Vector3.ONE * (0.78 if kind == "boss" else 0.57), shell)
	core.rotation.y = PI * 0.25
	if kind == "seal":
		var disk := Art.cylinder(_body, 0.24, 0.7, 0.7, Art.material(Color("27385b")), Vector3.ZERO, 8)
		disk.rotation.x = PI * 0.5
		var jewel := Art.gem(_body, Vector3(0.36, 0.48, 0.27), Art.material(color, 0.8), Vector3(0.0, 0.0, -0.24))
		jewel.rotation = Vector3(0.3, 0.0, PI * 0.25)
		for side in [-1.0, 1.0]:
			var blade := Art.gem(_body, Vector3(0.16, 0.68, 0.10), metal, Vector3(side * 0.40, 0.02, 0.0))
			blade.rotation.z = side * 0.32
		Art.ring(_body, 0.72, 0.045, Art.material(color, 0.4), Vector3.ZERO).rotation.x = PI * 0.5
	elif kind == "drone":
		Art.orb(_body, Vector3(0.34, 0.34, 0.34), glow, Vector3(0.0, 0.0, -0.23))
		for index in 4:
			var angle := TAU * float(index) / 4.0 + PI * 0.25
			var pod := Art.orb(_body, Vector3(0.27, 0.35, 0.31), dark, Vector3(cos(angle) * 0.66, sin(angle) * 0.66, 0.0))
			pod.rotation.z = -angle
			Art.orb(_body, Vector3(0.12, 0.12, 0.12), glow, pod.position + Vector3(0.0, 0.0, -0.10))
			var blade := Art.part(_body, _drone_blade_mesh(), metal, Vector3(cos(angle) * 0.82, sin(angle) * 0.82, 0.09), Vector3(0.50, 0.045, 0.07))
			blade.rotation.z = angle
		Art.ring(_body, 0.89, 0.035, Art.material(color, 0.5))
		var eye := Art.orb(_body, Vector3(0.16, 0.12, 0.045), Art.material(Color("fff2c4"), 3.0), Vector3(0.0, 0.05, -0.35))
		_eye_blink = eye
	else:
		# Two unmistakable shoulder horns, heavy mantle plates and a glowing core.
		Art.orb(_body, Vector3(1.44, 0.50, 0.70), dark, Vector3(0.0, -0.36, 0.02))
		Art.orb(_body, Vector3(0.83, 1.04, 0.74), shell, Vector3(0.0, 0.0, -0.12))
		Art.orb(_body, Vector3(0.49, 0.55, 0.23), glow, Vector3(0.0, 0.0, -0.54))
		for side in [-1.0, 1.0]:
			var pad := Art.orb(_body, Vector3(0.56, 0.62, 0.66), shell, Vector3(side * 0.73, -0.10, 0.0))
			pad.rotation.z = -side * 0.22
			var horn := Art.gem(_body, Vector3(0.25, 0.78, 0.25), Art.material(Color("f6cf9a"), 0.35, 0.22), Vector3(side * 0.86, 0.47, -0.02))
			horn.rotation.z = -side * 0.34
			var foot := Art.orb(_body, Vector3(0.43, 0.59, 0.46), dark, Vector3(side * 0.38, -0.76, 0.0))
			foot.rotation.z = side * 0.15
			var eye := Art.orb(_body, Vector3(0.13, 0.16, 0.052), glow, Vector3(side * 0.20, 0.12, -0.54))
			_eye_blink = eye
		Art.ring(_body, 1.28, 0.045, Art.material(color, 1.2))
		Art.ring(_body, 1.42, 0.022, metal).rotation.x = 0.6


var _eye_blink: MeshInstance3D


func _drone_blade_mesh() -> BoxMesh:
	var result := BoxMesh.new()
	result.size = Vector3.ONE
	return result


func _build_ward() -> void:
	var mint := Art.material(Color("5ce5d0"), 1.4)
	var gold := Art.material(Color("eac177"), 0.6)
	for index in 4:
		var pylon := Node3D.new()
		add_child(pylon)
		var angle := TAU * float(index) / 4.0 + PI * 0.25
		pylon.position = Vector3(cos(angle) * 2.0, 0.0, sin(angle) * 2.0)
		pylon.name = "Pylon%d" % index
		Art.cylinder(pylon, 1.50, 0.16, 0.23, gold, Vector3.UP * 0.75, 8)
		Art.gem(pylon, Vector3(0.42, 0.45, 0.42), mint, Vector3.UP * 1.55)
		var cap := Art.orb(pylon, Vector3(0.19, 0.19, 0.19), Art.material(Color.WHITE, 2.6), Vector3.UP * 1.55)
		cap.name = "Beacon"
	var bottom := Art.ring(_body, 1.55, 0.08, mint, Vector3.UP * 0.06)
	bottom.rotation.x = PI * 0.5
	var top := Art.ring(_body, 1.10, 0.065, gold, Vector3.UP * 2.8)
	top.rotation.x = PI * 0.5
	var glyph := Art.gem(_body, Vector3(0.50, 1.12, 0.12), mint, Vector3.UP * 1.55)
	glyph.rotation.z = PI * 0.25
	var core := Art.orb(_body, Vector3(0.40, 0.58, 0.40), Art.material(Color("87fff1"), 1.8), Vector3.UP * 1.55)
	core.name = "WardCore"
	for index in 3:
		var pulse := Art.ring(_body, 1.65 + index * 0.33, 0.018, Art.material(Color(0.42, 0.94, 0.82, 0.27), 0.7), Vector3.UP * (0.13 + index * 0.12))
		pulse.rotation.x = PI * 0.5


func _rotate_ward(delta: float) -> void:
	_body.rotation.y += delta * 0.32
	for child in get_children():
		if child is Node3D and child.name.begins_with("Pylon"):
			child.rotation.y += delta * 0.15
	var core := _body.get_node_or_null("WardCore") as MeshInstance3D
	if is_instance_valid(core):
		core.position.y = 1.55 + sin(_age * 2.0) * 0.12
