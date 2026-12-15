extends Node3D

const Art := preload("res://flight/flight_art.gd")
const STATIC_LAYER := 1
const PLAYER_LAYER := 2
const TARGET_LAYER := 4

var direction := Vector3.FORWARD
var speed := 60.0
var damage := 20.0
var lifetime := 2.0
var tint := Color("65f6ff")
var hostile := false
var source: Node3D

var _pulse: Node3D


func _ready() -> void:
	_pulse = Node3D.new()
	add_child(_pulse)
	Art.orb(_pulse, Vector3(0.27, 0.27, 0.56), Art.material(tint, 2.3))
	Art.orb(_pulse, Vector3(0.095, 0.095, 1.62), Art.material(tint.lightened(0.38), 3.0), Vector3(0.0, 0.0, 0.57))
	if hostile:
		var halo := Art.ring(_pulse, 0.31, 0.065, Art.material(tint, 2.0))
		halo.rotation.x = PI / 2.0
		_pulse.scale *= 1.45


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or not is_instance_valid(source) or (hostile and source.is_defeated):
		queue_free()
		return
	var start := global_position
	var finish := start + direction * speed * delta
	var mask := STATIC_LAYER | (PLAYER_LAYER if hostile else TARGET_LAYER)
	var query := PhysicsRayQueryParameters3D.create(start, finish, mask)
	# Combat areas (targets) are raycastable, but their large trigger shells
	# must not become physical obstacles for the player or other projectiles.
	query.collide_with_areas = true
	query.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_body: Object = hit.collider
		if hit_body.has_method("take_damage"):
			hit_body.call("take_damage", damage)
		Art.burst(get_parent(), hit.position, tint, 0.55 if hostile else 0.39, 5)
		queue_free()
		return
	global_position = finish
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.99 else Vector3.UP
	look_at(finish + direction, up)
	_pulse.rotate_z(delta * 12.0)
