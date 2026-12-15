extends CharacterBody3D

signal defeated
signal health_changed(current: float, maximum: float)

const Art := preload("res://flight/flight_art.gd")
const Spell := preload("res://flight/spell_projectile.gd")
const MOUSE_RATE := 0.00225
const CRUISE := 17.0
const BOOST := 31.0
const CAST_INTERVAL := 0.23
const SHIELD_DURATION := 1.15
const SHIELD_RECOVERY := 4.0
const INPUT_ACTIONS := ["flight_forward", "flight_back", "flight_left", "flight_right", "flight_up", "flight_down", "flight_boost", "flight_fire", "flight_shield"]

var heading := 0.0
var look_pitch := 0.0
var sensitivity := 1.0
var controls_enabled := true
var low_quality := false
var projectile_parent: Node3D
var max_health := 100.0
var health := 100.0
var shield_time := 0.0
var shield_cooldown := 0.0
var boost_active := false
var camera: Camera3D
var is_defeated := false

var _rig: Node3D
var _rider: Node3D
var _shell: Node3D
var _speed_trail: Node3D
var _camera_space := Vector3.ZERO
var _camera_reset := true
var _fire_cooldown := 0.0
var _damage_grace := 0.0
var _bank := 0.0
var _glide_clock := 0.0


func _ready() -> void:
	for action in INPUT_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	collision_layer = Spell.PLAYER_LAYER
	collision_mask = Spell.STATIC_LAYER
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var body_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.04
	body_shape.shape = capsule
	add_child(body_shape)
	_build_rider()
	camera = Camera3D.new()
	add_child(camera)
	camera.top_level = true
	camera.near = 0.08
	camera.far = 520.0
	camera.fov = 68.0
	camera.current = true
	Art.warm_audio()
	_update_camera(0.0, false)


func _unhandled_input(event: InputEvent) -> void:
	if controls_enabled and not is_defeated and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		heading = wrapf(heading - event.screen_relative.x * MOUSE_RATE * sensitivity, -PI, PI)
		look_pitch = clampf(look_pitch - event.screen_relative.y * MOUSE_RATE * sensitivity, -1.19, 1.19)


func aim_direction() -> Vector3:
	return -_aim_basis().z


func snap_camera() -> void:
	_camera_reset = true
	if is_instance_valid(camera) and is_inside_tree():
		_update_camera(0.0, false)
		# Re-evaluate wall clearance on the next physics step after teleporting.
		_camera_reset = true


func _aim_basis() -> Basis:
	return Basis.from_euler(Vector3(look_pitch, heading, 0.0))


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	shield_time = maxf(shield_time - delta, 0.0)
	shield_cooldown = maxf(shield_cooldown - delta, 0.0)
	_damage_grace = maxf(_damage_grace - delta, 0.0)
	_glide_clock += delta
	var steer := Vector2.ZERO
	var climb := 0.0
	var aim := _aim_basis()
	boost_active = false
	if controls_enabled and not is_defeated:
		# Read each direction independently so Shift/Ctrl can be held with WASD.
		if InputMap.has_action("flight_left") and InputMap.has_action("flight_right") and InputMap.has_action("flight_forward") and InputMap.has_action("flight_back"):
			steer = Vector2(
				Input.get_action_strength("flight_right") - Input.get_action_strength("flight_left"),
				Input.get_action_strength("flight_back") - Input.get_action_strength("flight_forward")
			).limit_length()
		if InputMap.has_action("flight_down") and InputMap.has_action("flight_up"):
			climb = Input.get_axis("flight_down", "flight_up")
		boost_active = InputMap.has_action("flight_boost") and Input.is_action_pressed("flight_boost") and (steer.length_squared() > 0.01 or absf(climb) > 0.01)
		if InputMap.has_action("flight_shield") and Input.is_action_just_pressed("flight_shield"):
			activate_shield()
	var wish := (aim.x * steer.x + aim.z * steer.y + Vector3.UP * climb).limit_length()
	var response := 1.0 - exp(-(5.7 if boost_active else 5.0 if wish.length_squared() > 0.01 else 3.1) * delta)
	velocity = velocity.lerp(wish * (BOOST if boost_active else CRUISE), response)
	var incoming := velocity
	if move_and_slide() and boost_active and not is_defeated:
		var strongest := 0.0
		for index in get_slide_collision_count():
			strongest = maxf(strongest, -incoming.dot(get_slide_collision(index).get_normal()))
		if strongest > 25.0:
			take_damage(8.0)
	if controls_enabled and not is_defeated and InputMap.has_action("flight_fire") and Input.is_action_pressed("flight_fire"):
		fire()
	_bank = lerpf(_bank, -steer.x * (0.35 if boost_active else 0.24), 1.0 - exp(-6.0 * delta))
	_rig.rotation = Vector3(look_pitch * 0.70 - climb * 0.12, heading, _bank)
	_rider.position.y = sin(_glide_clock * 4.0) * 0.032
	_shell.visible = shield_time > 0.0
	_shell.scale = Vector3.ONE * (1.0 + sin(_glide_clock * 20.0) * 0.035)
	_shell.rotate_y(delta * 1.9)
	_speed_trail.visible = boost_active and not low_quality
	_speed_trail.scale.z = 0.8 + sin(_glide_clock * 32.0) * 0.15
	_update_camera(delta)


func _update_camera(delta: float, check_walls := true) -> void:
	var aim := _aim_basis()
	var pivot := global_position + Vector3.UP * 0.30
	var shoulder := clampf(0.68 - absf(look_pitch) * 0.24, 0.32, 0.68)
	var offset := aim * Vector3(shoulder, 1.13, 6.0 + (0.55 if boost_active else 0.0))
	var safe_fraction := _camera_clear_fraction(pivot, offset) if check_walls else 1.0
	var destination := offset * safe_fraction
	if _camera_reset:
		_camera_space = destination
		_camera_reset = false
	else:
		var rate := 19.0 if destination.length_squared() < _camera_space.length_squared() else 8.5
		_camera_space = _camera_space.lerp(destination, 1.0 - exp(-rate * delta))
		if check_walls:
			_camera_space *= _camera_clear_fraction(pivot, _camera_space)
	camera.global_position = pivot + _camera_space
	camera.look_at(camera.global_position - aim.z * 20.0, aim.y)
	camera.fov = lerpf(camera.fov, 75.0 if boost_active else 68.0, 1.0 - exp(-6.0 * delta))


func _camera_clear_fraction(pivot: Vector3, offset: Vector3) -> float:
	if offset.length_squared() < 0.0001:
		return 1.0
	var state := get_world_3d().direct_space_state
	var right := Vector3.UP.cross(offset).normalized() * 0.17
	var up := offset.cross(right).normalized() * 0.14
	var fraction := 1.0
	for rim in [Vector3.ZERO, right, -right, up, -up]:
		var from := pivot + Vector3(rim)
		var query := PhysicsRayQueryParameters3D.create(from, from + offset, Spell.STATIC_LAYER)
		var hit := state.intersect_ray(query)
		if not hit.is_empty():
			var contact := from.distance_to(hit.position) - 0.22
			fraction = minf(fraction, clampf(contact / offset.length(), 0.028, 1.0))
	return fraction


func fire() -> bool:
	if not is_inside_tree() or is_defeated or _fire_cooldown > 0.0:
		return false
	var parent := _effect_parent()
	if not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():
		return false
	_fire_cooldown = CAST_INTERVAL
	var aim := _aim_basis()
	var muzzle := global_position + aim * Vector3(0.32, 0.10, -0.34)
	var spell := Spell.new()
	spell.direction = -aim.z
	if is_instance_valid(camera):
		# The projected reticle is on the camera centerline. Offset the muzzle
		# toward its hit point while the sweep still collides at the broom.
		var aim_mask := Spell.STATIC_LAYER
		for item in get_tree().get_nodes_in_group("battle_target"):
			if is_instance_valid(item) and item is CollisionObject3D:
				aim_mask |= item.collision_layer
		var cursor_ray := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - aim.z * 83.0, aim_mask)
		cursor_ray.collide_with_areas = true
		var cursor_hit := get_world_3d().direct_space_state.intersect_ray(cursor_ray)
		var focus: Vector3 = camera.global_position - aim.z * 24.0
		if not cursor_hit.is_empty() and cursor_hit.collider.has_method("take_damage"):
			focus = cursor_hit.position
		if (focus - muzzle).dot(-aim.z) > 0.75:
			spell.direction = (focus - muzzle).normalized()
	spell.source = self
	spell.speed = 69.0
	spell.damage = 20.0
	spell.position = parent.to_local(muzzle)
	parent.add_child(spell)
	if not low_quality:
		Art.burst(parent, muzzle, Color("68f6ff"), 0.32, 4)
	Art.play_sound(parent, muzzle, "cast", -20.0)
	return true


func activate_shield() -> bool:
	if not is_inside_tree() or is_defeated or shield_cooldown > 0.0:
		return false
	shield_time = SHIELD_DURATION
	shield_cooldown = SHIELD_RECOVERY
	if is_inside_tree():
		Art.burst(_effect_parent(), global_position, Color("81deff"), 1.4, 8 if not low_quality else 3)
		Art.play_sound(_effect_parent(), global_position, "shield", -17.0)
	return true


func take_damage(amount: float) -> bool:
	if is_defeated or amount <= 0.0 or _damage_grace > 0.0:
		return false
	if shield_time > 0.0:
		if is_inside_tree():
			Art.burst(_effect_parent(), global_position, Color("87eaff"), 1.15, 7)
			Art.play_sound(_effect_parent(), global_position, "shield", -22.0)
		return false
	_damage_grace = 0.32
	health = maxf(health - amount, 0.0)
	if is_inside_tree():
		Art.burst(_effect_parent(), global_position, Color("ff995f"), 1.2, 9 if not low_quality else 4)
		Art.play_sound(_effect_parent(), global_position, "hit", -11.0)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		is_defeated = true
		controls_enabled = false
		velocity = Vector3.ZERO
		defeated.emit()
	return true


func _effect_parent() -> Node3D:
	return projectile_parent if is_instance_valid(projectile_parent) else self


func _build_rider() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_rider = Node3D.new()
	_rig.add_child(_rider)
	var indigo := Art.material(Color("25304f"))
	var plum := Art.material(Color("814277"))
	var gold := Art.material(Color("edbb70"), 0.09, 0.55)
	var wood := Art.material(Color("703f32"))
	var amber := Art.material(Color("bc783a"))
	var straw := Art.material(Color("ebae60"))
	var skin := Art.material(Color("dc9f80"))
	var mint := Art.material(Color("7de7ce"), 1.55)
	var shaft := Art.cylinder(_rig, 2.65, 0.033, 0.053, wood, Vector3(0.0, -0.34, -0.10))
	shaft.rotation.x = PI * 0.5
	var tip := Art.gem(_rig, Vector3(0.11, 0.18, 0.11), mint, Vector3(0.0, -0.34, -1.42))
	tip.rotation.x = PI * 0.5
	for index in 9:
		var angle := TAU * float(index) / 9.0
		var bristle := Art.cylinder(_rig, 0.76 + (0.13 if index % 2 == 0 else 0.0), 0.019, 0.068, straw if index % 2 == 0 else amber, Vector3(cos(angle) * 0.11, -0.34 + sin(angle) * 0.1, 1.39), 5)
		bristle.rotation = Vector3(PI * 0.5 + sin(angle) * 0.25, 0.0, cos(angle) * 0.25)
	for index in 3:
		var band := Art.cylinder(_rig, 0.045, 0.112, 0.112, gold, Vector3(0.0, -0.34, 1.04 + 0.07 * index))
		band.rotation.x = PI * 0.5
	var torso := Art.orb(_rider, Vector3(0.57, 0.77, 0.44), plum, Vector3(0.0, 0.16, -0.10))
	torso.rotation.x = -0.32
	Art.orb(_rider, Vector3(0.44, 0.43, 0.43), indigo, Vector3(0.0, 0.62, -0.23))
	Art.orb(_rider, Vector3(0.29, 0.30, 0.22), skin, Vector3(0.0, 0.60, -0.36))
	var brim := Art.cylinder(_rider, 0.047, 0.40, 0.41, indigo, Vector3(0.0, 0.75, -0.19))
	brim.rotation.z = -0.11
	var hat := Art.cylinder(_rider, 0.57, 0.025, 0.225, indigo, Vector3(-0.07, 0.98, -0.12), 9)
	hat.rotation = Vector3(0.23, 0.0, 0.28)
	var hat_band := Art.cylinder(_rider, 0.040, 0.197, 0.204, gold, Vector3(-0.019, 0.80, -0.167), 12)
	hat_band.rotation.z = -0.11
	var cape := Art.gem(_rider, Vector3(0.63, 1.12, 0.14), indigo, Vector3(0.0, 0.13, 0.49))
	cape.rotation = Vector3(-1.12, 0.0, PI)
	Art.orb(_rider, Vector3(0.39, 0.15, 0.40), gold, Vector3(0.0, 0.42, -0.15))
	for side in [-1.0, 1.0]:
		var arm := Art.orb(_rider, Vector3(0.17, 0.43, 0.16), plum, Vector3(side * 0.24, 0.13, -0.34))
		arm.rotation = Vector3(-0.75, side * 0.15, -side * 0.14)
		Art.orb(_rider, Vector3(0.12, 0.13, 0.14), skin, Vector3(side * 0.23, 0.01, -0.50))
		var leg := Art.orb(_rider, Vector3(0.22, 0.36, 0.29), indigo, Vector3(side * 0.22, -0.25, 0.14))
		leg.rotation.x = 0.62
		Art.orb(_rider, Vector3(0.17, 0.19, 0.30), wood, Vector3(side * 0.22, -0.42, 0.30))
	_speed_trail = Node3D.new()
	_rig.add_child(_speed_trail)
	for index in 3:
		Art.orb(_speed_trail, Vector3(0.065, 0.065, 1.4 - 0.20 * index), mint, Vector3((float(index) - 1.0) * 0.16, -0.34, 2.23))
	_speed_trail.hide()
	_shell = Node3D.new()
	add_child(_shell)
	var shell_surface := Art.material(Color(0.28, 0.80, 0.99, 0.14), 0.52)
	shell_surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell_mesh := Art.orb(_shell, Vector3(1.84, 1.96, 2.86), shell_surface, Vector3(0.0, 0.10, 0.18))
	shell_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in 3:
		var arc := Art.ring(_shell, 1.06, 0.025, Art.material(Color(0.44, 0.86, 1.0, 0.65), 1.2))
		arc.rotation = Vector3(0.67 * index, 0.64 * index, 0.78 * index)
	_shell.hide()
