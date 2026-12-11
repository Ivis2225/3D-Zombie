extends RigidBody3D

const SFX = preload("res://3d-project-assets/game/sfx.gd")
const MODEL_SCRIPT = preload("res://3d-project-assets/mob/zombie/zombie_model.gd")
const KEY_PICKUP = preload("res://3d-project-assets/game/key_pickup.gd")
const KEY_CARRIER_HEALTH = 6.0
const KEY_CARRIER_SIZE = 1.35
const KEY_CARRIER_SPEED = 0.9
const KEY_CARRIER_DAMAGE = 1.6
const KEY_CARRIER_STUN_RESIST = 0.5
const KIT = "res://3d-project-assets/zombie_kit/"
const VARIANTS = {
	"basic":   {"model": KIT + "zombies/Zombie_Basic.gltf",   "scale": 1.25, "health": 1.0, "speed": 1.0,  "damage": 1.0, "head": 1.35, "height": 1.7,  "radius": 0.4,  "min_speed": 0.0},
	"arm":     {"model": KIT + "zombies/Zombie_Arm.gltf",     "scale": 1.25, "health": 0.9, "speed": 1.15, "damage": 1.2, "head": 1.35, "height": 1.7,  "radius": 0.4,  "min_speed": 0.0},
	"chubby":  {"model": KIT + "zombies/Zombie_Chubby.gltf",  "scale": 1.1,  "health": 1.8, "speed": 0.7,  "damage": 1.6, "head": 1.45, "height": 1.8,  "radius": 0.55, "min_speed": 0.0},
	"ribcage": {"model": KIT + "zombies/Zombie_Ribcage.gltf", "scale": 1.4,  "health": 0.6, "speed": 1.35, "damage": 0.85, "head": 1.15, "height": 1.5,  "radius": 0.35, "min_speed": 0.0},
	"pug":     {"model": KIT + "dogs/Characters_Pug.gltf", "scale": 1.0, "health": 0.35, "speed": 2.2, "damage": 0.45, "head": 0.45, "height": 0.7, "radius": 0.35, "min_speed": 4.5},
	"dog":     {"model": KIT + "dogs/Characters_GermanShepherd.gltf", "scale": 1.1, "health": 0.5, "speed": 2.0, "damage": 0.6, "head": 0.7, "height": 1.1, "radius": 0.45, "min_speed": 4.0},
}

signal died

const VOICES = {
	"basic": {"hit": "basic_hit", "death": "basic_death", "roam": "basic_roam"},
	"arm": {"hit": "arm_hit", "death": "arm_death", "roam": "arm_roam"},
}
const ROAM_MIN = 0.2
const ROAM_MAX = 1.2
const ROAM_PITCH_MIN = 0.9
const ROAM_PITCH_MAX = 1.1
const VOICE_VOLUME = -2.0
const ROAM_HEAR_DISTANCE = 18.0

const WALK_THRESHOLD = 0.3
const RUN_THRESHOLD = 3.0
const STUN_TIME = 0.4
const RISE_TIME = 1.5
const RISE_DEPTH = 1.8
const CRAWL_TIME = 1.2
const CRAWL_SPEED = 0.8
const DESPAWN_TIME = 2.5
const FALL_LIMIT = -20.0
const HEAD_HEIGHT = 1.35
const ATTACK_RANGE = 1.5
const ATTACK_HIT_TIME = 0.45
const ATTACK_TIME = 0.9
const ATTACK_COOLDOWN = 0.4

enum State { RISING, CRAWLING, CHASING, ATTACKING, DEAD }

var speed = randf_range(2.0, 4.0)
var health = 150.0
var attack_damage = 17.0
var one_shot_headshots = false
var headshot_multiplier = 2.0
var variant = "basic"
var carries_key = false
var head_height = HEAD_HEIGHT
var state = State.CHASING
var state_time = 0.0
var ground_y = 0.0
var stun_time_left = 0.0
var attack_cooldown_left = 0.0
var hit_landed = false

var voice: AudioStreamPlayer3D
var roam_timer = 0.0
var nav_agent: NavigationAgent3D
var nav_region = null
var nav_timer = 0.0

@onready var zombie_model = %zombie_model
@onready var player = get_node("/root/Game/Player")


func _ready():
	add_to_group("zombies")
	nav_region = get_tree().get_first_node_in_group("zombie_nav")
	nav_agent = NavigationAgent3D.new()
	nav_agent.radius = 0.4
	nav_agent.height = 1.7
	nav_agent.path_desired_distance = 0.6
	nav_agent.target_desired_distance = 0.8
	add_child(nav_agent)
	apply_variant()



func apply_variant():
	var data = VARIANTS.get(variant, VARIANTS["basic"])
	health *= data["health"]
	speed = max(speed * data["speed"], data["min_speed"])
	attack_damage *= data["damage"]
	head_height = data["head"]
	if variant != "basic":
		var old_model = zombie_model
		old_model.name = "old_model"
		remove_child(old_model)
		old_model.queue_free()
		var new_model = load(data["model"]).instantiate()
		new_model.set_script(MODEL_SCRIPT)
		new_model.name = "zombie_model"
		add_child(new_model)
		zombie_model = new_model
	var size = KEY_CARRIER_SIZE if carries_key else 1.0
	if carries_key:
		health *= KEY_CARRIER_HEALTH
		speed *= KEY_CARRIER_SPEED
		attack_damage *= KEY_CARRIER_DAMAGE
		head_height *= size
		one_shot_headshots = false
		var key = KEY_PICKUP.make_key_mesh()
		key.name = "CarriedKey"
		key.position = Vector3(0.0, data["height"] * size + 0.5, 0.0)
		add_child(key)
	zombie_model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * data["scale"] * size), Vector3.ZERO)
	var shape_node = $CollisionShape3D
	var capsule = shape_node.shape.duplicate()
	capsule.radius = data["radius"] * size
	capsule.height = data["height"] * size
	shape_node.shape = capsule
	shape_node.position = Vector3(0.0, data["height"] * size / 2.0, 0.0)
	nav_agent.radius = data["radius"] * size
	nav_agent.height = data["height"] * size
	if VOICES.has(variant):
		voice = AudioStreamPlayer3D.new()
		voice.volume_db = VOICE_VOLUME
		voice.unit_size = 3.0
		voice.max_distance = 30.0
		voice.position = Vector3(0.0, data["height"] * size * 0.85, 0.0)
		add_child(voice)
		roam_timer = randf_range(0.0, 1.5)


func say(line, interrupt = true):
	if voice == null:
		return
	var stream = SFX.SOUNDS[VOICES[variant][line]]
	if voice.playing and (not interrupt or voice.stream == stream):
		return
	voice.stream = stream
	voice.pitch_scale = randf_range(ROAM_PITCH_MIN, ROAM_PITCH_MAX) if line == "roam" else 1.0
	voice.play()

func emerge():
	ground_y = global_position.y
	spawn_dirt(global_position)
	global_position.y -= RISE_DEPTH
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	set_state(State.RISING)
	face(global_position.direction_to(player.global_position))


func _physics_process(delta):
	state_time += delta
	attack_cooldown_left -= delta
	if state != State.DEAD and global_position.y < FALL_LIMIT:
		die()
		return

	match state:
		State.RISING:
			var t = min(state_time / RISE_TIME, 1.0)
			global_position.y = ground_y - RISE_DEPTH * (1.0 - t)
			zombie_model.play("Idle")
			if t >= 1.0:
				freeze = false
				set_state(State.CRAWLING)
		State.CRAWLING:
			chase(CRAWL_SPEED, delta)
			zombie_model.play("Crawl")
			if state_time >= CRAWL_TIME:
				set_state(State.CHASING)
		State.CHASING:
			if can_punch():
				start_attack()
				return
			chase(speed, delta)
			if voice and not voice.playing:
				roam_timer -= delta
				if roam_timer <= 0.0:
					if global_position.distance_to(player.global_position) < ROAM_HEAR_DISTANCE:
						say("roam", false)
					roam_timer = randf_range(ROAM_MIN, ROAM_MAX)
			var horizontal_speed = Vector2(linear_velocity.x, linear_velocity.z).length()
			if horizontal_speed > RUN_THRESHOLD:
				zombie_model.play("Run")
			elif horizontal_speed > WALK_THRESHOLD:
				zombie_model.play("Walk")
			else:
				zombie_model.play("Idle")
		State.ATTACKING:
			linear_velocity.x = 0.0
			linear_velocity.z = 0.0
			face(global_position.direction_to(player.global_position))
			if not hit_landed and state_time >= ATTACK_HIT_TIME:
				hit_landed = true
				if global_position.distance_to(player.global_position) < ATTACK_RANGE + 0.8:
					player.take_damage(attack_damage)
			if state_time >= ATTACK_TIME:
				attack_cooldown_left = ATTACK_COOLDOWN
				set_state(State.CHASING)


func chase(move_speed, delta):
	if stun_time_left > 0.0:
		stun_time_left -= delta
		linear_velocity.x = 0.0
		linear_velocity.z = 0.0
		return
	var direction = global_position.direction_to(player.global_position)
	if nav_region and nav_region.ready_for_zombies:
		nav_timer -= delta
		if nav_timer <= 0.0:
			nav_agent.target_position = player.global_position
			nav_timer = 0.25
		var to_next = nav_agent.get_next_path_position() - global_position
		to_next.y = 0.0
		if to_next.length() > 0.1:
			direction = to_next.normalized()
	direction.y = 0.0
	direction = direction.normalized()
	linear_velocity.x = direction.x * move_speed
	linear_velocity.z = direction.z * move_speed
	face(direction)


func face(direction):
	direction.y = 0.0
	if direction.length() > 0.01:
		zombie_model.rotation.y = Vector3.FORWARD.signed_angle_to(direction, Vector3.UP) + PI


func can_punch():
	if attack_cooldown_left > 0.0 or player.dead or stun_time_left > 0.0:
		return false
	var to_player = player.global_position - global_position
	var flat_distance = Vector2(to_player.x, to_player.z).length()
	return flat_distance < ATTACK_RANGE and abs(to_player.y) < 1.5


func start_attack():
	set_state(State.ATTACKING)
	hit_landed = false
	zombie_model.play_once("Punch")


func is_alive():
	return state != State.DEAD


func is_headshot(hit_position):
	return hit_position.y - global_position.y > head_height


func take_damage(amount = 50.0, headshot = false, by_knife = false):
	if state == State.DEAD:
		return
	if headshot and one_shot_headshots:
		amount = health
	elif headshot:
		amount *= headshot_multiplier
	health -= amount
	if health <= 0.0:
		player.on_zombie_killed(headshot, by_knife)
		die()
		return
	SFX.play_at(self, "zombie_hurt", global_position + Vector3.UP, -6.0)
	say("hit")
	zombie_model.hurt()
	if not carries_key:
		stun_time_left = STUN_TIME


func die():
	set_state(State.DEAD)
	died.emit()
	if carries_key:
		drop_key()
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	SFX.play_at(self, "zombie_die", global_position + Vector3.UP)
	say("death")
	zombie_model.play_once("Death")
	await get_tree().create_timer(DESPAWN_TIME).timeout
	if not is_inside_tree():
		return
	spawn_dirt(global_position + Vector3.UP * 0.5)
	queue_free()


func drop_key():
	carries_key = false
	var carried = get_node_or_null("CarriedKey")
	if carried:
		carried.queue_free()
	if global_position.y < FALL_LIMIT:
		return
	var key = KEY_PICKUP.new()
	get_tree().current_scene.add_child(key)
	key.global_position = global_position + Vector3.UP * 0.8


func set_state(new_state):
	state = new_state
	state_time = 0.0


func spawn_dirt(where):
	var puff = preload("res://3d-project-assets/mob/smoke_puff/smoke_puff.tscn").instantiate()
	get_tree().current_scene.add_child(puff)
	puff.global_position = where
	get_tree().create_timer(2.0).timeout.connect(puff.queue_free)
