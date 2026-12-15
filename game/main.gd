extends Node

const PlayerScript = preload("res://flight/flight_player.gd")
const TargetScript = preload("res://flight/battle_target.gd")
const UI = preload("res://ui/interface.gd")
const LEVELS = [
	preload("res://levels/street.tscn"),
	preload("res://levels/village.tscn"),
	preload("res://levels/castle.tscn"),
]
const MISSIONS := ["古灵阁一条街", "霍格沃兹外小镇", "霍格沃兹"]
const SAVE_PATH := "user://broom_escape.cfg"

var world: Node3D
var ui: CanvasLayer
var player: CharacterBody3D
var level: Node3D
var stage_root: Node3D
var exit_marker: Node3D
var targets: Array[Node3D] = []
var current_level := 0
var stage_index := 0
var unlocked := 0
var resume_index := -1
var completed := false
var sensitivity := 1.0
var volume := 0.8
var low_quality := true
var paused := false
var dead := false
var victory := false
var elapsed := 0.0
var prompt := ""
var prompt_time := 0.0
var _save := ConfigFile.new()

func _ready() -> void:
	_load_save()
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	ui = UI.new()
	add_child(ui)
	ui.new_requested.connect(_new_campaign)
	ui.continue_requested.connect(_continue_campaign)
	ui.level_requested.connect(_start_level)
	ui.resume_requested.connect(_resume)
	ui.retry_requested.connect(_retry)
	ui.menu_requested.connect(_return_menu)
	ui.next_requested.connect(_next_level)
	ui.settings_changed.connect(_settings_changed)
	ui.set_settings(sensitivity, volume, low_quality)
	ui.show_menu(unlocked, resume_index, completed)
	get_tree().root.focus_exited.connect(_on_focus_exited)

func _process(delta: float) -> void:
	if level != null and not paused and not dead and not victory:
		elapsed += delta
		prompt_time = maxf(0.0, prompt_time - delta)
		_check_stage()
		_check_exit()
		_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if level != null and not dead and not victory:
			_toggle_pause()
	elif event is InputEventWindow and event.type == Window.NOTIFICATION_APPLICATION_FOCUS_OUT:
		if level != null and not paused:
			_pause()

func _new_campaign() -> void:
	_start_level(0)

func _continue_campaign() -> void:
	_start_level(maxi(0, resume_index if resume_index >= 0 else unlocked))

func _start_level(index: int) -> void:
	if index < 0 or index > unlocked:
		return
	current_level = index
	stage_index = 0
	elapsed = 0.0
	dead = false
	victory = false
	paused = false
	_free_world()
	level = LEVELS[current_level].instantiate()
	world.add_child(level)
	level.build(low_quality)
	var layout: Dictionary = level.layout
	player = PlayerScript.new()
	player.name = "BroomRider"
	player.position = layout.spawn
	player.heading = float(layout.get("yaw", 0.0))
	player.look_pitch = 0.0
	player.sensitivity = sensitivity
	player.low_quality = low_quality
	player.projectile_parent = world
	world.add_child(player)
	player.defeated.connect(_on_defeated)
	player.health_changed.connect(func(_h, _m): _update_hud())
	player.position = layout.stages[0].checkpoint
	player.snap_camera()
	_spawn_exit(layout.exit)
	_build_stage()
	set_process(true)
	ui.show_game()
	ui.show_mission(current_level)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_hud()
	_save_campaign()

func _build_stage() -> void:
	if is_instance_valid(stage_root):
		stage_root.queue_free()
	stage_root = Node3D.new()
	stage_root.name = "MissionStage_%02d" % stage_index
	world.add_child(stage_root)
	targets.clear()
	var stages: Array = level.layout.stages
	if stage_index >= stages.size():
		_finish_level()
		return
	var data: Dictionary = stages[stage_index]
	for target_data in data.targets:
		var target: CharacterBody3D = TargetScript.new()
		target.name = "Target_%s" % target_data.kind
		target.configure(target_data.kind, player, world)
		target.position = target_data.pos
		stage_root.add_child(target)
		target.defeated.connect(_on_target_defeated.bind(target))
		targets.append(target)
	exit_marker.visible = stage_index >= stages.size() - 1
	if player != null:
		player.projectile_parent = world
		player.controls_enabled = true

func _on_target_defeated(_which = null, target: Node = null) -> void:
	if target != null:
		targets.erase(target)
	if targets.is_empty():
		var stages: Array = level.layout.stages
		if stage_index < stages.size() - 1:
			stage_index += 1
			var checkpoint: Vector3 = stages[stage_index].checkpoint
			player.global_position = checkpoint
			player.velocity = Vector3.ZERO
			player.snap_camera()
			_set_prompt("阶段完成 · 检查点已更新")
			_save_campaign()
			_build_stage()
		_update_hud()
		else:
			exit_marker.visible = true

func _check_stage() -> void:
	if stage_root == null or targets.is_empty():
		return
	for target in targets:
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			continue
		if target.is_defeated:
			targets.erase(target)
	if targets.is_empty():
		_on_target_defeated()

func _spawn_exit(position_: Vector3) -> void:
	exit_marker = Node3D.new()
	exit_marker.name = "EvacuationGate"
	world.add_child(exit_marker)
	exit_marker.position = position_
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 4.4
	mesh.outer_radius = 4.9
	ring.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("7fead7")
	mat.emission_enabled = true
	mat.emission = Color("3acbb8")
	mat.emission_energy_multiplier = 1.8
	ring.material_override = mat
	exit_marker.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color("72e6d5")
	light.light_energy = 1.3
	light.omni_range = 19.0
	exit_marker.add_child(light)
	exit_marker.visible = false

func _check_exit() -> void:
	if not is_instance_valid(exit_marker) or not exit_marker.visible:
		return
	var distance := player.global_position.distance_to(exit_marker.global_position)
	if distance < 7.0:
		_finish_level()

func _finish_level() -> void:
	if victory:
		return
	victory = true
	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if current_level < 2:
		unlocked = maxi(unlocked, current_level + 1)
		resume_index = current_level + 1
	else:
		completed = true
		resume_index = -1
	_save_campaign()
	ui.show_victory(current_level)

func _on_defeated() -> void:
	if dead:
		return
	dead = true
	player.controls_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_defeat(current_level)

func _retry() -> void:
	if level != null:
		_start_level(current_level)
	else:
		_start_level(maxi(0, resume_index if resume_index >= 0 else unlocked))

func _next_level() -> void:
	_start_level(mini(current_level + 1, 2))

func _return_menu() -> void:
	paused = false
	dead = false
	victory = false
	_free_world()
	ui.show_menu(unlocked, resume_index, completed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _free_world() -> void:
	if is_instance_valid(player):
		player.queue_free()
	if is_instance_valid(level):
		level.queue_free()
	if is_instance_valid(exit_marker):
		exit_marker.queue_free()
	if is_instance_valid(stage_root):
		stage_root.queue_free()
	player = null
	level = null
	stage_root = null
	exit_marker = null
	targets.clear()

func _toggle_pause() -> void:
	if paused:
		_resume()
	else:
		_pause()

func _pause() -> void:
	if paused or dead or victory or level == null:
		return
	paused = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_pause()

func _resume() -> void:
	paused = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ui.show_game()

func _on_focus_exited() -> void:
	if level != null and not paused and not dead and not victory:
		_pause()

func _settings_changed(new_sensitivity: float, new_volume: float, new_low: bool) -> void:
	sensitivity = clampf(new_sensitivity, 0.35, 2.5)
	volume = clampf(new_volume, 0.0, 1.0)
	low_quality = new_low
	if is_instance_valid(player):
		player.sensitivity = sensitivity
		player.low_quality = low_quality
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))
	if is_instance_valid(level):
		# Rebuild level visuals only when a stage is restarted; current scene remains stable.
		pass
	_save_campaign()

func _update_hud() -> void:
	if not is_instance_valid(ui) or not is_instance_valid(player) or not is_instance_valid(level):
		return
	var stages: Array = level.layout.stages
	var stage_data: Dictionary = stages[min(stage_index, stages.size() - 1)]
	var active_target: Node = targets[0] if not targets.is_empty() else null
	var objective := "抵达撤离通道" if targets.is_empty() else str(stage_data.title)
	var detail := "靠近青绿色环门完成撤离。" if targets.is_empty() else str(stage_data.hint)
	var marker_pos := exit_marker.global_position if targets.is_empty() else active_target.global_position
	var camera: Camera3D = player.camera
	var marker := Vector2.ZERO
	var offscreen := true
	var distance := player.global_position.distance_to(marker_pos)
	if is_instance_valid(camera):
		var point := camera.unproject_position(marker_pos)
		var behind := camera.is_position_behind(marker_pos)
		offscreen = behind or not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(point)
		if offscreen:
			var center := get_viewport().get_visible_rect().size * 0.5
			var direction := (point - center).normalized()
			if behind:
				direction = -direction
			marker = center + direction * minf(center.x, center.y) * 0.78
		else:
			marker = point
	var data := {
		"index": current_level,
		"objective": objective,
		"detail": detail,
		"progress_label": "任务阶段",
		"current": stage_index + 1,
		"total": stages.size(),
		"elapsed": elapsed,
		"speed": player.velocity.length(),
		"altitude": player.global_position.y,
		"health": roundi(player.health),
		"max_health": roundi(player.max_health),
		"shield": player.shield_time,
		"shield_cooldown": player.shield_cooldown,
		"boost": 1.0 if player.boost_active else 0.4,
		"warning": str(active_target.warning_text) if active_target != null else "",
		"boss_health": clampf(float(active_target.health) / float(active_target.max_health), 0.0, 1.0) if active_target != null and active_target.kind == "boss" else -1.0,
		"boss_phase": int(active_target.phase) if active_target != null and active_target.kind == "boss" else 0,
		"boss_name": str(active_target.target_name) if active_target != null and active_target.kind == "boss" else "",
		"marker": marker,
		"marker_offscreen": offscreen,
		"distance": distance,
		"next_label": "撤离通道" if targets.is_empty() else ("指挥飞行器" if active_target.kind == "boss" else "目标"),
		"prompt": prompt if prompt_time > 0.0 else "",
	}
	ui.update_hud(data)

func _set_prompt(text: String) -> void:
	prompt = text
	prompt_time = 2.6

func _load_save() -> void:
	if _save.load(SAVE_PATH) != OK:
		return
	unlocked = clampi(int(_save.get_value("campaign", "unlocked", 0)), 0, 2)
	resume_index = clampi(int(_save.get_value("campaign", "resume_index", -1)), -1, 2)
	completed = bool(_save.get_value("campaign", "completed", false))
	sensitivity = clampf(float(_save.get_value("settings", "sensitivity", 1.0)), 0.35, 2.5)
	volume = clampf(float(_save.get_value("settings", "volume", 0.8)), 0.0, 1.0)
	low_quality = bool(_save.get_value("settings", "low_quality", true))

func _save_campaign() -> void:
	_save.set_value("campaign", "unlocked", unlocked)
	_save.set_value("campaign", "resume_index", resume_index)
	_save.set_value("campaign", "completed", completed)
	_save.set_value("settings", "sensitivity", sensitivity)
	_save.set_value("settings", "volume", volume)
	_save.set_value("settings", "low_quality", low_quality)
	var error := _save.save(SAVE_PATH)
	if error != OK:
		push_warning("存档写入失败，本次游戏仍可继续。错误码：%s" % error)
