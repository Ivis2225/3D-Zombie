extends RigidBody3D

const SFX = preload("res://3d-project-assets/game/sfx.gd")
const PUFF = preload("res://3d-project-assets/mob/smoke_puff/smoke_puff.tscn")
const FUSE = 2.2
const FRAG_RADIUS = 6.0
const STUN_RADIUS = 8.0
const STUN_TIME = 4.0
const SELF_DAMAGE = 140.0
const SELF_RADIUS = 5.0

var kind = "frag"
var damage = 400.0
var fuse_left = FUSE
var blink: OmniLight3D


func _ready():
	collision_layer = 0
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	var bounce = PhysicsMaterial.new()
	bounce.bounce = 0.3
	bounce.friction = 0.8
	physics_material_override = bounce
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 0.1
	shape.shape = sphere
	add_child(shape)
	var body = CSGSphere3D.new()
	body.radius = 0.1
	body.radial_segments = 10
	body.rings = 6
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.28, 0.15) if kind == "frag" else Color(0.55, 0.58, 0.6)
	material.roughness = 0.6
	body.material = material
	add_child(body)
	var band = CSGCylinder3D.new()
	band.radius = 0.103
	band.height = 0.04
	band.sides = 10
	var band_material = StandardMaterial3D.new()
	band_material.albedo_color = Color(0.8, 0.65, 0.1) if kind == "frag" else Color(0.2, 0.5, 1.0)
	band_material.emission_enabled = true
	band_material.emission = band_material.albedo_color
	band.material = band_material
	add_child(band)
	blink = OmniLight3D.new()
	blink.light_color = Color(1.0, 0.2, 0.1) if kind == "frag" else Color(0.3, 0.6, 1.0)
	blink.omni_range = 1.5
	blink.light_energy = 0.0
	add_child(blink)


func _physics_process(delta):
	fuse_left -= delta
	blink.light_energy = 1.5 if fmod(fuse_left, 0.4) < 0.1 else 0.0
	if fuse_left <= 0.0:
		explode()


func explode():
	set_physics_process(false)
	var center = global_position + Vector3.UP * 0.2
	var radius = FRAG_RADIUS if kind == "frag" else STUN_RADIUS
	for zombie in get_tree().get_nodes_in_group("zombies"):
		if not zombie.is_alive():
			continue
		var target = zombie.global_position + Vector3.UP * 0.8
		var distance = center.distance_to(target)
		if distance > radius or not can_reach(center, target, zombie):
			continue
		if kind == "frag":
			zombie.take_damage(damage * (1.0 - 0.6 * distance / radius))
		else:
			var stun = STUN_TIME * (zombie.KEY_CARRIER_STUN_RESIST if zombie.carries_key else 1.0)
			zombie.stun_time_left = max(zombie.stun_time_left, stun)
	if kind == "frag":
		for player in get_tree().get_nodes_in_group("player"):
			var target = player.global_position + Vector3.UP * 1.0
			var distance = center.distance_to(target)
			if distance < SELF_RADIUS and can_reach(center, target, player):
				player.take_damage(SELF_DAMAGE * (1.0 - 0.7 * distance / SELF_RADIUS))
	show_blast(center)
	queue_free()


func can_reach(from, to, zombie):
	var query = PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == zombie


func show_blast(center):
	var scene = get_tree().current_scene
	if kind == "frag":
		SFX.play_at(self, "explosion", center)
		var puff = PUFF.instantiate()
		scene.add_child(puff)
		puff.global_position = center
		puff.scale = Vector3.ONE * 2.0
		get_tree().create_timer(2.0).timeout.connect(puff.queue_free)
	else:
		SFX.play_at(self, "flashbang", center)
	var flash = OmniLight3D.new()
	flash.light_color = Color(1.0, 0.6, 0.25) if kind == "frag" else Color(0.85, 0.9, 1.0)
	flash.light_energy = 8.0
	flash.omni_range = 10.0
	scene.add_child(flash)
	flash.global_position = center + Vector3.UP * 0.5
	var tween = flash.create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.35)
	tween.tween_callback(flash.queue_free)
