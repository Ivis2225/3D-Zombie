extends Area3D

const SPEED = 50.0
const RANGE = 40.0

var travelled_distance = 0.0
var damage = 50.0
var first_step = true
var done = false


func _ready():
	top_level = true
	body_entered.connect(_on_body_entered)


func _physics_process(delta):
	if done:
		return
	var step = -global_transform.basis.z * SPEED * delta
	var from = global_position
	if first_step:
		first_step = false
		var camera = get_viewport().get_camera_3d()
		if camera:
			from = camera.global_position
	var to = global_position + step
	var query = PhysicsRayQueryParameters3D.create(from, to, collision_mask)
	var exclude = []
	for player in get_tree().get_nodes_in_group("player"):
		if player is CollisionObject3D:
			exclude.append(player.get_rid())
	query.exclude = exclude
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		global_position = hit.position
		hit_body(hit.collider)
		return
	global_position = to
	travelled_distance += step.length()
	if travelled_distance > RANGE:
		queue_free()


func _on_body_entered(body):
	hit_body(body)


func hit_body(body):
	if done or body.is_in_group("player"):
		return
	done = true
	queue_free()
	if body.has_method("take_damage"):
		var headshot = body.has_method("is_headshot") and body.is_headshot(global_position)
		body.take_damage(damage, headshot)
