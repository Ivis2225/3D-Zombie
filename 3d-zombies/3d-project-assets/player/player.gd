extends CharacterBody3D

const WEAPONS = preload("res://3d-project-assets/player/weapons.gd")
const HUD = preload("res://3d-project-assets/game/hud.gd")
const BULLET_3D = preload("res://3d-project-assets/bullet_3d.tscn")
const GUN_SOUND = preload("res://3d-project-assets/player/gun_shoot.wav")
const SFX = preload("res://3d-project-assets/game/sfx.gd")
const GRENADE = preload("res://3d-project-assets/game/grenade.gd")
const GUN_PICKUP = preload("res://3d-project-assets/game/gun_pickup.gd")
const DEV_CHEATS = preload("res://3d-project-assets/game/dev_cheats.gd")
const NOCLIP_SPEED = 8.0
const VOICE_LINES = {
	"help": preload("res://3d-project-assets/audio/sean_help.wav"),
	"grenade_out": preload("res://3d-project-assets/audio/sean_grenade_out.wav"),
	"first_upgrade": preload("res://3d-project-assets/audio/sean_first_upgrade.wav"),
	"up_stairs": preload("res://3d-project-assets/audio/sean_up_stairs.wav"),
	"blue_gun": preload("res://3d-project-assets/audio/sean_blue_gun.wav"),
	"full_heal": preload("res://3d-project-assets/audio/sean_full_heal.wav"),
}
const PANT_SOUND = preload("res://3d-project-assets/audio/sean_hurt.wav")
const PANT_LOOP_START = 57330
const PANT_HITS_LEFT = 2.0
const HELP_DISTANCE = 12.0
const BROKEN_GUN = "blue_blaster"
const BROKEN_GUN_CHAOS = false
const RECOIL_RETURN = 0.65
const RECOIL_RECOVER_SPEED = 9.0
const AIM_RECOIL_MULTIPLIER = 0.6
const BROKEN_MOODS = [
	["normal", 66],
	["jam", 6],
	["backwards", 6],
	["ring", 4],
	["giant", 6],
	["wild", 6],
	["rocket", 3],
	["squeak", 3],
]

const MAX_LETHALS = 4
const MAX_TACTICALS = 3
const START_LETHALS = 2
const START_TACTICALS = 1
const LETHALS_PER_ROUND = 2
const TACTICALS_PER_ROUND = 1
const THROW_COOLDOWN = 0.6
const THROW_SPEED = 14.0

const SPRINT_MULTIPLIER = 1.6

const HIP_FOV = 75.0
const AIM_FOV = 50.0
const AIM_SPEED = 12.0
const AIM_LOOK_MULTIPLIER = 0.5
const AIM_MOVE_MULTIPLIER = 0.6
const GUN_AIM_POSITION = Vector3(0.0, -0.2, -0.55)

const LEAN_ANGLE = 15.0
const LEAN_DISTANCE = 0.45
const LEAN_SPEED = 4.0


const BASE_MAX_HEALTH = 100.0
const REGEN_DELAY = 4.0
const REGEN_RATE = 50.0
const FALL_LIMIT = -20.0

const START_MELEE = "knife"

const MAX_WEAPONS = 2
const START_WEAPON = "pistol"

const START_POINTS = 500
const POINTS_KILL = 60
const POINTS_HEADSHOT_KILL = 100
const POINTS_KNIFE_KILL = 130

var aiming = false
var sprint_toggled = false
var gun_hip_position = Vector3.ZERO
var marker_hip_position = Vector3.ZERO
var lean_amount = 0.0
var lean_toggle = 0.0
var camera_rest_position = Vector3.ZERO

var health = BASE_MAX_HEALTH
var max_health = BASE_MAX_HEALTH
var time_since_hit = 99.0
var dead = false
var spawn_transform: Transform3D

var points = START_POINTS
var kills = 0
var headshots = 0

var weapons = []
var current = 0
var reload_time_left = 0.0
var reload_total_time = 1.0
var knife_time_left = 0.0
var knife_hit_done = false
var knife_total_time = 0.45
var melee_id = START_MELEE

var perks = []
var points_multiplier = 1
var boost_time_left = 0.0
var reload_multiplier = 1.0
var fire_rate_multiplier = 1.0

var interactable = null
var lethals = START_LETHALS
var tacticals = START_TACTICALS
var throw_cooldown_left = 0.0
var has_trunk_key = false
var god_mode = false
var infinite_ammo = false
var noclip = false
var voice: AudioStreamPlayer
var pant_player: AudioStreamPlayer
var panting = false
var said = {}
var help_check_timer = 0.0
var recoil_recover = Vector2.ZERO
var hud
var gun_sound: AudioStreamPlayer
var knife_model: Node3D


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	gun_hip_position = $Camera3D/gun_model.position
	marker_hip_position = %Marker3D.position
	camera_rest_position = %Camera3D.position
	spawn_transform = global_transform
	voice = AudioStreamPlayer.new()
	add_child(voice)
	pant_player = AudioStreamPlayer.new()
	var pant = PANT_SOUND.duplicate()
	pant.loop_mode = AudioStreamWAV.LOOP_FORWARD
	pant.loop_begin = PANT_LOOP_START
	pant.loop_end = int(pant.get_length() * pant.mix_rate)
	pant_player.stream = pant
	pant_player.volume_db = -3.0
	add_child(pant_player)
	gun_sound = AudioStreamPlayer.new()
	gun_sound.stream = GUN_SOUND
	add_child(gun_sound)
	give_melee(START_MELEE)
	hud = HUD.new()
	hud.player = self
	add_child(hud)
	give_weapon(START_WEAPON)
	var cheats = DEV_CHEATS.new()
	cheats.player = self
	add_child(cheats)
	hook_rounds.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion:
		var look_multiplier = AIM_LOOK_MULTIPLIER if aiming else 1.0
		rotation_degrees.y -= event.relative.x * 0.5 * look_multiplier
		%Camera3D.rotation_degrees.x -= event.relative.y * 0.2 * look_multiplier
		%Camera3D.rotation_degrees.x = clamp(
			%Camera3D.rotation_degrees.x, -80.0, 70.0
		)
	elif event.is_action_pressed("weapon_1"):
		switch_to(0)
	elif event.is_action_pressed("weapon_2"):
		switch_to(1)
	elif event.is_action_pressed("drop_weapon"):
		drop_current()
	elif event.is_action_pressed("weapon_swap"):
		switch_to((current + 1) % weapons.size())


func _physics_process(delta):
	if dead:
		return
	const SPEED = 5.5
	aiming = Input.is_action_pressed("aim")
	update_aim(delta)
	var look_multiplier = AIM_LOOK_MULTIPLIER if aiming else 1.0
	var move_multiplier = AIM_MOVE_MULTIPLIER if aiming else 1.0
	var look_input = Input.get_vector(
		"look_left", "look_right", "look_up", "look_down"
	)
	rotation_degrees.y -= look_input.x * 4.2 * look_multiplier
	%Camera3D.rotation_degrees.x -= look_input.y * 2.0 * look_multiplier
	%Camera3D.rotation_degrees.x = clamp(
		%Camera3D.rotation_degrees.x, -80.0, 70.0
	)
	var input_direction_2D = Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	var leaning = update_lean(delta)
	var moving_forward = input_direction_2D.y < -0.3
	if Input.is_action_just_pressed("Sprint") and not aiming:
		sprint_toggled = not sprint_toggled
	if not moving_forward or aiming or leaning:
		sprint_toggled = false
	var sprint_held = Input.is_action_pressed("sprint_hold")
	var sprinting = (sprint_held or sprint_toggled) and moving_forward and not aiming and not leaning
	if sprinting:
		move_multiplier = SPRINT_MULTIPLIER
	var input_direction_3D = Vector3(
		input_direction_2D.x, 0.0, input_direction_2D.y
	)
	var direction = transform.basis * input_direction_3D
	velocity.x = direction.x * SPEED * move_multiplier
	velocity.z = direction.z * SPEED * move_multiplier
	velocity.y -= 30.0 * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = 10.0
		SFX.play(self, "jump", -3.0)
	var was_on_floor = is_on_floor()
	var fall_speed = -velocity.y
	if noclip:
		velocity.y = 0.0
		if Input.is_action_pressed("jump"):
			velocity.y = NOCLIP_SPEED
		elif Input.is_action_pressed("sprint_hold"):
			velocity.y = -NOCLIP_SPEED
	
	move_and_slide()
	
	if is_on_floor() and not was_on_floor and fall_speed > 4.0:
		SFX.play(self, "land", -3.0)
	
	update_health(delta)
	update_weapon(delta)
	throw_cooldown_left -= delta
	recover_recoil(delta)
	check_first_zombie(delta)
	if Input.is_action_just_pressed("lethal"):
		throw_grenade("frag")
	elif Input.is_action_just_pressed("tactical"):
		throw_grenade("stun")
	if boost_time_left > 0.0:
		boost_time_left -= delta
		if boost_time_left <= 0.0:
			points_multiplier = 1


func hook_rounds():
	var rounds = get_tree().get_first_node_in_group("round_manager")
	if rounds:
		rounds.round_started.connect(_on_round_started)


func _on_round_started(round_number):
	if round_number > 1:
		lethals = min(lethals + LETHALS_PER_ROUND, MAX_LETHALS)
		tacticals = min(tacticals + TACTICALS_PER_ROUND, MAX_TACTICALS)


func throw_grenade(kind):
	if throw_cooldown_left > 0.0 or knife_time_left > 0.0:
		return
	if kind == "frag":
		if lethals <= 0:
			SFX.play(self, "empty", -6.0)
			return
		lethals -= 1
	else:
		if tacticals <= 0:
			SFX.play(self, "empty", -6.0)
			return
		tacticals -= 1
	throw_cooldown_left = THROW_COOLDOWN
	var aim_direction = -%Camera3D.global_transform.basis.z
	var start = %Camera3D.global_position
	var spawn = start + aim_direction * 0.6 + Vector3.DOWN * 0.15
	var query = PhysicsRayQueryParameters3D.create(start, spawn, 1, [get_rid()])
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		spawn = hit.position - aim_direction * 0.15
	var grenade = GRENADE.new()
	grenade.kind = kind
	grenade.damage = grenade_damage()
	get_tree().current_scene.add_child(grenade)
	grenade.global_position = spawn
	grenade.add_collision_exception_with(self)
	grenade.linear_velocity = aim_direction * THROW_SPEED + Vector3.UP * 3.0 + velocity * 0.5
	grenade.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	SFX.play(self, "throw", -4.0)
	say("grenade_out")


func say(line, once = false, interrupt = false):
	if once and said.has(line):
		return
	if voice.playing and not interrupt:
		return
	said[line] = true
	voice.stream = VOICE_LINES[line]
	voice.play()


func check_first_zombie(delta):
	if said.has("help"):
		return
	help_check_timer -= delta
	if help_check_timer > 0.0:
		return
	help_check_timer = 0.25
	var eyes = %Camera3D.global_position
	for zombie in get_tree().get_nodes_in_group("zombies"):
		if not zombie.is_alive() or zombie.state == zombie.State.RISING:
			continue
		var target = zombie.global_position + Vector3.UP * 1.0
		if eyes.distance_to(target) > HELP_DISTANCE:
			continue
		var query = PhysicsRayQueryParameters3D.create(eyes, target, 1, [get_rid()])
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.collider == zombie:
			say("help", true, true)
			return


func grenade_damage():
	var rounds = get_tree().get_first_node_in_group("round_manager")
	var round_number = rounds.round_number if rounds else 1
	return 300.0 + 120.0 * round_number


func current_data():
	return WEAPONS.DATA[weapons[current]["id"]]


func update_weapon(delta):
	if reload_time_left > 0.0:
		reload_time_left -= delta
		if reload_time_left <= 0.0:
			finish_reload()
	if knife_time_left > 0.0:
		update_knife(delta)
	elif Input.is_action_just_pressed("melee") and not (aiming and Input.is_action_just_pressed("lean_right_toggle")):
		start_knife()
	if Input.is_action_just_pressed("interact"):
		if interactable and is_instance_valid(interactable) and interactable.can_interact(self):
			interactable.interact(self)
		else:
			start_reload()
	if Input.is_action_just_pressed("reload"):
		start_reload()
	var data = current_data()
	var wants_to_shoot = Input.is_action_pressed("shoot") if data["automatic"] else Input.is_action_just_pressed("shoot")
	if wants_to_shoot and %Timer.is_stopped() and reload_time_left <= 0.0 and knife_time_left <= 0.0:
		if weapons[current]["mag"] > 0:
			shoot_bullet()
		elif weapons[current]["reserve"] > 0:
			start_reload()
		elif Input.is_action_just_pressed("shoot"):
			SFX.play(self, "empty")


func shoot_bullet():
	var data = current_data()
	var damage = slot_damage(weapons[current])
	var spread = data["aim_spread"] if aiming else data["hip_spread"]
	var muzzle = %Marker3D.global_transform
	var shots = []
	for i in data["pellets"]:
		shots.append(muzzle)
	var bullet_size = 1.0
	var pitch = randf_range(0.95, 1.05)
	var wait_multiplier = 1.0
	if weapons[current]["id"] == BROKEN_GUN and BROKEN_GUN_CHAOS:
		var mood = roll_broken_mood()
		pitch = randf_range(0.5, 2.0)
		$Camera3D/gun_model.rotation_degrees += Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-60, 60))
		match mood:
			"jam":
				SFX.play(self, "empty")
				$Camera3D/gun_model.rotation_degrees.z += 180.0
				%Timer.wait_time = 0.6
				%Timer.start()
				return
			"backwards":
				var turned = Transform3D(muzzle.basis.rotated(Vector3.UP, PI), muzzle.origin + muzzle.basis.z * 1.2)
				shots = [turned, turned, turned]
			"ring":
				shots = []
				var flat = Basis(Vector3.UP, rotation.y)
				for k in 16:
					shots.append(Transform3D(flat.rotated(Vector3.UP, k * TAU / 16.0), muzzle.origin))
				spread = 0.0
			"giant":
				shots = [muzzle]
				bullet_size = 5.0
				damage *= 5.0
				pitch = 0.4
				wait_multiplier = 6.0
			"wild":
				shots = []
				for k in 6:
					var random_basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-0.6, 0.9))
					shots.append(Transform3D(random_basis, muzzle.origin))
			"rocket":
				velocity.y = 16.0
				pitch = 0.6
			"squeak":
				damage = 1.0
				bullet_size = 0.3
				pitch = 3.0
	for shot in shots:
		var new_bullet = BULLET_3D.instantiate()
		new_bullet.damage = damage
		%Marker3D.add_child(new_bullet)
		new_bullet.global_transform = shot
		new_bullet.scale = Vector3.ONE * bullet_size
		if spread > 0.0:
			new_bullet.rotate_object_local(Vector3.UP, deg_to_rad(randf_range(-spread, spread)))
			new_bullet.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(-spread, spread)))
	
	if not infinite_ammo:
		weapons[current]["mag"] -= 1
	gun_sound.pitch_scale = pitch
	gun_sound.play()
	apply_recoil(data)
	var upgrade_rate = WEAPONS.TIER_FIRE_RATE[weapons[current]["tier"]]
	%Timer.wait_time = data["fire_rate"] * fire_rate_multiplier * upgrade_rate * wait_multiplier
	%Timer.start()


func apply_recoil(data):
	var strength = AIM_RECOIL_MULTIPLIER if aiming else 1.0
	var up = data["recoil"].x * randf_range(0.8, 1.2) * strength
	var side = (randf_range(-1.0, 1.0) * data["recoil"].y + data["drift"]) * strength
	%Camera3D.rotation_degrees.x = clamp(%Camera3D.rotation_degrees.x + up, -80.0, 70.0)
	rotation_degrees.y -= side
	recoil_recover += Vector2(up, side) * RECOIL_RETURN
	$Camera3D/gun_model.position.z += data["kick"]
	$Camera3D/gun_model.rotation_degrees.x += up * 2.5


func recover_recoil(delta):
	if recoil_recover.length() < 0.001:
		return
	var step = recoil_recover * min(1.0, delta * RECOIL_RECOVER_SPEED)
	%Camera3D.rotation_degrees.x -= step.x
	rotation_degrees.y += step.y
	recoil_recover -= step


func roll_broken_mood():
	var total = 0
	for mood in BROKEN_MOODS:
		total += mood[1]
	var roll = randi() % total
	for mood in BROKEN_MOODS:
		roll -= mood[1]
		if roll < 0:
			return mood[0]
	return "normal"


func start_reload():
	var slot = weapons[current]
	var data = current_data()
	if reload_time_left > 0.0 or knife_time_left > 0.0:
		return
	if slot["mag"] >= slot_mag_size(slot) or slot["reserve"] <= 0:
		return
	reload_time_left = data["reload_time"] * reload_multiplier
	reload_total_time = reload_time_left
	SFX.play(self, "reload", -4.0)


func finish_reload():
	var slot = weapons[current]
	var needed = slot_mag_size(slot) - slot["mag"]
	var taken = min(needed, slot["reserve"])
	slot["mag"] += taken
	slot["reserve"] -= taken


func owns_weapon(id):
	for slot in weapons:
		if slot["id"] == id:
			return true
	return false


func give_weapon(id):
	if id == BROKEN_GUN:
		say("blue_gun", false, true)
	for i in weapons.size():
		if weapons[i]["id"] == id:
			weapons[i]["mag"] = slot_mag_size(weapons[i])
			weapons[i]["reserve"] = slot_max_reserve(weapons[i])
			switch_to(i, true)
			return
	var data = WEAPONS.DATA[id]
	add_slot({"id": id, "mag": data["mag_size"], "reserve": data["max_reserve"], "tier": 0})


func add_slot(new_slot):
	if weapons.size() < MAX_WEAPONS:
		weapons.append(new_slot)
		switch_to(weapons.size() - 1, true)
	else:
		weapons[current] = new_slot
		switch_to(current, true)


func switch_to(slot, force = false):
	if slot >= weapons.size() or (slot == current and not force):
		return
	current = slot
	reload_time_left = 0.0
	var holder = $Camera3D/gun_model
	for child in holder.get_children():
		child.queue_free()
	var model = WEAPONS.make_model(weapons[current]["id"], weapons[current]["tier"])
	holder.add_child(model)
	marker_hip_position = gun_hip_position + model.get_meta("muzzle")


func slot_mag_size(slot):
	var size = WEAPONS.DATA[slot["id"]]["mag_size"]
	return int(size * WEAPONS.TIER_AMMO[slot["tier"]])


func slot_max_reserve(slot):
	var size = WEAPONS.DATA[slot["id"]]["max_reserve"]
	return int(size * WEAPONS.TIER_AMMO[slot["tier"]])


func slot_damage(slot):
	var damage = WEAPONS.DATA[slot["id"]]["damage"]
	return damage * WEAPONS.TIER_DAMAGE[slot["tier"]]


func weapon_name(slot):
	return WEAPONS.tier_name(slot["id"], slot["tier"])


func upgrade_current():
	var slot = weapons[current]
	if slot["tier"] >= WEAPONS.MAX_TIER:
		return
	slot["tier"] += 1
	slot["mag"] = slot_mag_size(slot)
	slot["reserve"] = slot_max_reserve(slot)
	switch_to(current, true)
	SFX.play(self, "upgrade")
	say("first_upgrade", true, true)


func drop_current(where = null, forced = false):
	if weapons.is_empty() or (weapons.size() < 2 and not forced):
		return
	if reload_time_left > 0.0 or knife_time_left > 0.0:
		if not forced:
			return
	var spot = where
	if spot == null:
		var ahead = global_position - global_transform.basis.z * 1.2 + Vector3.UP * 1.0
		var query = PhysicsRayQueryParameters3D.create(ahead, ahead + Vector3.DOWN * 4.0, 1, [get_rid()])
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		spot = hit.position if hit else global_position
	var pickup = GUN_PICKUP.new()
	pickup.slot = take_out_current()
	pickup.zone_size = Vector3(1.6, 2.2, 1.6)
	pickup.zone_offset = Vector3(0, 1.0, 0)
	get_tree().current_scene.add_child(pickup)
	pickup.global_position = spot
	SFX.play(self, "empty", -8.0)


func take_out_current():
	var slot = weapons[current]
	weapons.remove_at(current)
	current = 0
	switch_to(0, true)
	return slot


func melee_data():
	return WEAPONS.MELEE[melee_id]


func give_melee(id):
	melee_id = id
	if knife_model:
		knife_model.queue_free()
	knife_model = WEAPONS.make_melee_model(id)
	knife_model.visible = false
	%Camera3D.add_child(knife_model)


func start_knife():
	var data = melee_data()
	knife_total_time = data["time"]
	knife_time_left = knife_total_time
	knife_hit_done = false
	SFX.play(self, data["sound"], -3.0)
	reload_time_left = 0.0
	$Camera3D/gun_model.visible = false
	knife_model.visible = true


func update_knife(delta):
	knife_time_left -= delta
	var t = 1.0 - knife_time_left / knife_total_time
	match melee_data()["style"]:
		"stab":
			knife_model.position = Vector3(0.25, -0.3, lerp(-0.3, -1.1, sin(t * PI)))
			knife_model.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
		"chop":
			knife_model.position = Vector3(0.3, lerp(0.1, -0.45, t), -0.6)
			knife_model.rotation_degrees = Vector3(lerp(20.0, -100.0, t), 180.0, 0.0)
		"swing":
			knife_model.position = Vector3(lerp(0.7, -0.4, t), -0.25, -0.65)
			knife_model.rotation_degrees = Vector3(-70.0, lerp(130.0, 230.0, t), lerp(20.0, -20.0, t))
		_:
			knife_model.position = Vector3(lerp(0.5, -0.1, t), -0.25, -0.5)
			knife_model.rotation_degrees = Vector3(-60.0, lerp(150.0, 210.0, t), 0.0)
	if not knife_hit_done and t > 0.4:
		knife_hit_done = true
		knife_hit()
	if knife_time_left <= 0.0:
		knife_model.visible = false
		$Camera3D/gun_model.visible = true


func knife_hit():
	var data = melee_data()
	var forward = -%Camera3D.global_transform.basis.z
	var targets = []
	for zombie in get_tree().get_nodes_in_group("zombies"):
		if not zombie.is_alive():
			continue
		var to_zombie = zombie.global_position + Vector3.UP - %Camera3D.global_position
		var distance = to_zombie.length()
		if distance < data["range"] and forward.dot(to_zombie.normalized()) > data["arc"]:
			targets.append([distance, zombie])
	targets.sort_custom(func(a, b): return a[0] < b[0])
	for k in min(data["hits"], targets.size()):
		var zombie = targets[k][1]
		zombie.take_damage(data["damage"], false, true)
		if zombie.is_alive() and not zombie.carries_key:
			zombie.stun_time_left = max(zombie.stun_time_left, data["stagger"])


func take_damage(amount):
	if dead or god_mode:
		return
	health -= amount
	time_since_hit = 0.0
	SFX.play(self, "hurt")
	if health <= 0.0:
		health = 0.0
		die()
		return
	if not panting and health <= amount * PANT_HITS_LEFT:
		panting = true
		pant_player.play()


func update_health(delta):
	time_since_hit += delta
	if time_since_hit >= REGEN_DELAY:
		health = min(health + REGEN_RATE * delta, max_health)
		if panting and health >= max_health:
			panting = false
			pant_player.stop()
			say("full_heal", false, true)
	if global_position.y < FALL_LIMIT:
		global_transform = spawn_transform
		velocity = Vector3.ZERO


func die():
	dead = true
	panting = false
	pant_player.stop()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	hud.show_game_over()
	get_tree().paused = true


func add_points(amount):
	points += amount * points_multiplier


func start_points_boost(multiplier, seconds):
	points_multiplier = multiplier
	boost_time_left = seconds
	SFX.play(self, "coin")


func try_spend(cost):
	if points < cost:
		SFX.play(self, "denied", -6.0)
		return false
	points -= cost
	SFX.play(self, "buy", -4.0)
	return true


func on_zombie_killed(headshot, by_knife):
	kills += 1
	say("help", true, true)
	if headshot:
		headshots += 1
	if by_knife:
		add_points(POINTS_KNIFE_KILL)
	elif headshot:
		add_points(POINTS_HEADSHOT_KILL)
	else:
		add_points(POINTS_KILL)


func has_perk(id):
	return id in perks


func add_perk(id):
	perks.append(id)
	match id:
		"tough_tonic":
			max_health = 250.0
			health = max_health
		"quick_sip":
			reload_multiplier = 0.5
		"rapid_fizz":
			fire_rate_multiplier = 0.75


func set_interactable(thing):
	interactable = thing


func clear_interactable(thing):
	if interactable == thing:
		interactable = null


func update_aim(delta):
	var weight = 1.0 - exp(-AIM_SPEED * delta)
	var target_fov = current_data().get("aim_fov", AIM_FOV) if aiming else HIP_FOV
	var gun_target = GUN_AIM_POSITION if aiming else gun_hip_position
	var reload_offset = Vector3.ZERO
	var reload_rotation = Vector3.ZERO
	if reload_time_left > 0.0:
		var pose = reload_pose(1.0 - reload_time_left / reload_total_time)
		reload_offset = pose[0]
		reload_rotation = pose[1]
	gun_target += reload_offset
	var marker_target = marker_hip_position + (gun_target - gun_hip_position)
	%Camera3D.fov = lerp(%Camera3D.fov, target_fov, weight)
	$Camera3D/gun_model.position = $Camera3D/gun_model.position.lerp(gun_target, weight)
	$Camera3D/gun_model.rotation_degrees = $Camera3D/gun_model.rotation_degrees.lerp(reload_rotation, weight)
	%Marker3D.position = %Marker3D.position.lerp(marker_target, weight)


func update_lean(delta):
	if aiming:
		if Input.is_action_just_pressed("lean_left_toggle"):
			lean_toggle = 0.0 if lean_toggle == -1.0 else -1.0
		elif Input.is_action_just_pressed("lean_right_toggle"):
			lean_toggle = 0.0 if lean_toggle == 1.0 else 1.0
	else:
		lean_toggle = 0.0

	var target = lean_toggle
	if Input.is_action_pressed("lean_left"):
		target = -1.0
	elif Input.is_action_pressed("lean_right"):
		target = 1.0

	if target != 0.0 and not has_lean_room(target):
		target = 0.0

	var weight = 1.0 - exp(-LEAN_SPEED * delta)
	lean_amount = lerp(lean_amount, target, weight)
	%Camera3D.position.x = camera_rest_position.x + lean_amount * LEAN_DISTANCE
	%Camera3D.rotation_degrees.z = -lean_amount * LEAN_ANGLE
	return target != 0.0


func has_lean_room(side):
	var space = get_world_3d().direct_space_state
	var start = global_transform * camera_rest_position
	var sideways = global_transform.basis.x * side * (LEAN_DISTANCE + 0.2)
	var query = PhysicsRayQueryParameters3D.create(start, start + sideways)
	query.exclude = [get_rid()]
	return space.intersect_ray(query).is_empty()


func reload_pose(t):
	var tilt = Vector3(-15.0, 10.0, -35.0)
	var down = Vector3(0.05, -0.18, 0.05)
	if t < 0.2:
		var k = t / 0.2
		return [down * k, tilt * k]
	elif t < 0.45:
		var k = (t - 0.2) / 0.25
		return [down + Vector3(0, -0.08, 0) * k, tilt]
	elif t < 0.6:
		var k = (t - 0.45) / 0.15
		return [down + Vector3(0, -0.08 + 0.14 * k, 0), tilt + Vector3(-8.0, 0, 0) * k]
	elif t < 0.8:
		return [down + Vector3(0, 0.06, 0), tilt + Vector3(-8.0, 0, 0)]
	else:
		var k = (t - 0.8) / 0.2
		return [(down + Vector3(0, 0.06, 0)) * (1.0 - k), (tilt + Vector3(-8.0, 0, 0)) * (1.0 - k)]
