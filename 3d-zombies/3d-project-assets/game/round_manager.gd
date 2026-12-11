extends Node

const SFX = preload("res://3d-project-assets/game/sfx.gd")

signal round_started(round_number)
signal round_ended(round_number)

const MOB_SCENE = preload("res://3d-project-assets/mob/mob.tscn")
const MAX_ALIVE = 24
const FIRST_BREAK = 3.0
const BREAK_TIME = 8.0
const MIN_SPAWN_DISTANCE = 6.0
const ONE_SHOT_HEADSHOT_LAST_ROUND = 5
const LATE_HEADSHOT_MULTIPLIER = 3.0
const VARIANT_WEIGHTS = [
	["basic", 1, 60],
	["arm", 1, 30],
	["chubby", 3, 15],
	["ribcage", 4, 15],
	["dog", 5, 10],
	["pug", 7, 8],
]
const DOG_LIMIT = 1
const DOGS = ["dog", "pug"]
const KEY_CARRIER_ROUND = 3
const KEY_CARRIER_SPAWN = 3
const BLOOD_MOON_EVERY = 10
const BLOOD_MOON_FADE = 4.0
const BLOOD_SKY = Color(0.16, 0.0, 0.0)
const BLOOD_AMBIENT = Color(0.85, 0.15, 0.1)
const BLOOD_FOG = Color(0.35, 0.02, 0.02)
const BLOOD_MOON_LIGHT = Color(1.0, 0.18, 0.12)
const BLOOD_MUSIC_CHOICES = [
	"res://3d-project-assets/audio/blood_moon_music.ogg",
	"res://3d-project-assets/audio/blood_moon_music.mp3",
	"res://3d-project-assets/audio/blood_moon_music.wav",
	"res://3d-project-assets/audio/blood_moon_placeholder.wav",
]
const BLOOD_MUSIC_VOLUME = -6.0
const BLOOD_MUSIC_LOOP_START = 28.2979
const MUSIC_FADE = 2.5

var round_number = 0
var zombies_left_to_spawn = 0
var zombies_alive = 0
var spawn_timer = 0.0
var break_timer = FIRST_BREAK
var in_break = true
var dogs_alive = 0
var key_carrier_out = false
var spawned_this_round = 0

var round_label: Label
var info_label: Label
var blood_label: Label
var env: Environment
var moon: DirectionalLight3D
var normal_look = {}
var blood_moon = false
var music: AudioStreamPlayer


func _ready():
	add_to_group("round_manager")
	make_ui()
	make_music()
	find_sky.call_deferred()


func _physics_process(delta):
	if in_break:
		break_timer -= delta
		info_label.text = "Next round in %d" % ceil(break_timer)
		if break_timer <= 0.0:
			start_round()
		return

	info_label.text = "Zombies left: %d" % (zombies_left_to_spawn + zombies_alive)
	spawn_timer -= delta
	if spawn_timer <= 0.0 and zombies_left_to_spawn > 0 and zombies_alive < MAX_ALIVE:
		spawn_zombie()
		spawn_timer = spawn_delay()


func start_round():
	round_number += 1
	in_break = false
	zombies_left_to_spawn = zombies_for_round(round_number)
	spawned_this_round = 0
	spawn_timer = 0.0
	round_label.text = str(round_number)
	SFX.play(self, "round_start")
	set_blood_moon(round_number % BLOOD_MOON_EVERY == 0)
	round_started.emit(round_number)


func end_round():
	round_ended.emit(round_number)
	in_break = true
	break_timer = BREAK_TIME


func zombies_for_round(r):
	return 6 + (r - 1) * 4

func zombie_health(r):
	if r < 10:
		return 150.0 + 100.0 * (r - 1)
	return 950.0 * pow(1.1, r - 9)

func zombie_speed(r):
	var base = min(1.2 + 0.3 * (r - 1), 5.0)
	return randf_range(base, base + 0.8)

func zombie_damage(r):
	if r <= 10:
		return 17.0 + 3.0 * (r - 1)
	return 44.0 * pow(1.06, r - 10)

func pick_variant(r):
	var options = []
	var total = 0
	for entry in VARIANT_WEIGHTS:
		if r >= entry[1] and not (entry[0] in DOGS and dogs_alive >= DOG_LIMIT):
			options.append(entry)
			total += entry[2]
	var roll = randi() % total
	for entry in options:
		roll -= entry[2]
		if roll < 0:
			return entry[0]
	return "basic"

func spawn_delay():
	return max(2.0 - 0.15 * (round_number - 1), 0.5)


func spawn_zombie(force_carrier = false):
	var point = pick_spawn_point()
	if point == null:
		push_warning("RoundManager: no Marker3D in the 'zombie_spawn' group")
		return
	var zombie = MOB_SCENE.instantiate()
	zombie.health = zombie_health(round_number)
	zombie.speed = zombie_speed(round_number)
	zombie.attack_damage = zombie_damage(round_number)
	zombie.one_shot_headshots = round_number <= ONE_SHOT_HEADSHOT_LAST_ROUND
	zombie.headshot_multiplier = 2.0 if zombie.one_shot_headshots else LATE_HEADSHOT_MULTIPLIER
	spawned_this_round += 1
	var variant = pick_variant(round_number)
	var carrier = force_carrier or (spawned_this_round == KEY_CARRIER_SPAWN and round_number >= KEY_CARRIER_ROUND and key_still_needed())
	if force_carrier:
		zombies_left_to_spawn += 1
		spawned_this_round -= 1
	if carrier:
		variant = "arm"
		zombie.carries_key = true
		key_carrier_out = true
	if variant in DOGS:
		dogs_alive += 1
	zombie.variant = variant
	get_tree().current_scene.add_child(zombie)
	zombie.global_position = point.global_position
	zombie.died.connect(_on_zombie_died.bind(variant, carrier))
	zombie.emerge()
	zombies_left_to_spawn -= 1
	zombies_alive += 1


func pick_spawn_point():
	var points = get_tree().get_nodes_in_group("zombie_spawn")
	if points.is_empty():
		return null
	var player = get_tree().current_scene.get_node_or_null("Player")
	var far_points = []
	if player:
		for p in points:
			if p.global_position.distance_to(player.global_position) > MIN_SPAWN_DISTANCE:
				far_points.append(p)
	if far_points.is_empty():
		far_points = points
	return far_points.pick_random()


func key_still_needed():
	if key_carrier_out or not get_tree().get_nodes_in_group("trunk_key").is_empty():
		return false
	var trunks = get_tree().get_nodes_in_group("car_trunk")
	if trunks.is_empty():
		return false
	for trunk in trunks:
		if trunk.opened:
			return false
	var player = get_tree().get_first_node_in_group("player")
	return player != null and not player.has_trunk_key


func _on_zombie_died(variant, carrier):
	if variant in DOGS:
		dogs_alive -= 1
	if carrier:
		key_carrier_out = false
	zombies_alive -= 1
	if zombies_alive <= 0 and zombies_left_to_spawn <= 0:
		end_round()


func make_ui():
	var layer = CanvasLayer.new()
	add_child(layer)
	round_label = Label.new()
	round_label.text = ""
	round_label.position = Vector2(40, 20)
	round_label.add_theme_font_size_override("font_size", 96)
	round_label.add_theme_color_override("font_color", Color(0.75, 0.05, 0.05))
	round_label.add_theme_color_override("font_outline_color", Color.BLACK)
	round_label.add_theme_constant_override("outline_size", 12)
	layer.add_child(round_label)
	info_label = Label.new()
	info_label.position = Vector2(44, 140)
	info_label.add_theme_font_size_override("font_size", 24)
	info_label.add_theme_color_override("font_outline_color", Color.BLACK)
	info_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(info_label)
	blood_label = Label.new()
	blood_label.text = "BLOOD MOON"
	blood_label.position = Vector2(44, 175)
	blood_label.visible = false
	blood_label.add_theme_font_size_override("font_size", 32)
	blood_label.add_theme_color_override("font_color", Color(1.0, 0.15, 0.1))
	blood_label.add_theme_color_override("font_outline_color", Color.BLACK)
	blood_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(blood_label)


func find_sky():
	var level = get_parent()
	var worlds = level.find_children("*", "WorldEnvironment", true, false)
	if not worlds.is_empty():
		env = worlds[0].environment
		normal_look["sky"] = env.background_color
		normal_look["ambient"] = env.ambient_light_color
		normal_look["fog"] = env.fog_light_color
	var lights = level.find_children("*", "DirectionalLight3D", true, false)
	if not lights.is_empty():
		moon = lights[0]
		normal_look["moon"] = moon.light_color
		normal_look["moon_energy"] = moon.light_energy


func make_music():
	music = AudioStreamPlayer.new()
	music.volume_db = -60.0
	add_child(music)
	for path in BLOOD_MUSIC_CHOICES:
		if ResourceLoader.exists(path):
			var stream = load(path).duplicate()
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = int(stream.get_length() * stream.mix_rate)
			elif "loop" in stream:
				stream.loop = true
				if "loop_offset" in stream and path.ends_with("blood_moon_music.ogg"):
					stream.loop_offset = BLOOD_MUSIC_LOOP_START
			music.stream = stream
			return


func set_music(on):
	if music.stream == null:
		return
	var tween = create_tween()
	if on:
		music.volume_db = -60.0
		music.play()
		tween.tween_property(music, "volume_db", BLOOD_MUSIC_VOLUME, MUSIC_FADE)
	else:
		tween.tween_property(music, "volume_db", -60.0, MUSIC_FADE)
		tween.tween_callback(music.stop)


func set_blood_moon(on):
	if on == blood_moon:
		return
	blood_moon = on
	blood_label.visible = on
	set_music(on)
	var tween = create_tween().set_parallel(true)
	if env:
		tween.tween_property(env, "background_color", BLOOD_SKY if on else normal_look["sky"], BLOOD_MOON_FADE)
		tween.tween_property(env, "ambient_light_color", BLOOD_AMBIENT if on else normal_look["ambient"], BLOOD_MOON_FADE)
		tween.tween_property(env, "fog_light_color", BLOOD_FOG if on else normal_look["fog"], BLOOD_MOON_FADE)
	if moon:
		tween.tween_property(moon, "light_color", BLOOD_MOON_LIGHT if on else normal_look["moon"], BLOOD_MOON_FADE)
		tween.tween_property(moon, "light_energy", max(normal_look["moon_energy"], 0.35) if on else normal_look["moon_energy"], BLOOD_MOON_FADE)
