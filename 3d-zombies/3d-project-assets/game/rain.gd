extends Node3D

const RAIN_SOUND = preload("res://3d-project-assets/audio/rain_loop.wav")

@export var area_center = Vector3(0.0, 0.0, 8.0)
@export var area_size = Vector2(34.0, 50.0)
@export var drops = 2200


func _ready():
	var particles = GPUParticles3D.new()
	particles.amount = drops
	particles.lifetime = 2.2
	particles.preprocess = 2.2
	particles.position = area_center + Vector3(0.0, 18.0, 0.0)
	particles.visibility_aabb = AABB(Vector3(-area_size.x / 2.0, -25.0, -area_size.y / 2.0), Vector3(area_size.x, 30.0, area_size.y))
	var rain_process = ParticleProcessMaterial.new()
	rain_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rain_process.emission_box_extents = Vector3(area_size.x / 2.0, 0.5, area_size.y / 2.0)
	rain_process.direction = Vector3(0.05, -1.0, 0.0)
	rain_process.spread = 2.0
	rain_process.initial_velocity_min = 9.0
	rain_process.initial_velocity_max = 11.0
	rain_process.gravity = Vector3(0.0, -9.8, 0.0)
	rain_process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	particles.process_material = rain_process
	var drop = QuadMesh.new()
	drop.size = Vector2(0.015, 0.3)
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.7, 0.78, 0.95, 0.2)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = material
	particles.draw_pass_1 = drop
	add_child(particles)

	var roof_check = GPUParticlesCollisionHeightField3D.new()
	roof_check.size = Vector3(area_size.x, 30.0, area_size.y)
	roof_check.position = area_center + Vector3(0.0, 8.0, 0.0)
	roof_check.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roof_check.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(roof_check)

	var sound = AudioStreamPlayer.new()
	var stream = RAIN_SOUND.duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	sound.stream = stream
	sound.volume_db = -20.0
	add_child(sound)
	sound.play()
