extends "res://3d-project-assets/game/interactable.gd"

const ROLL_TIME = 3.0
const OFFER_TIME = 8.0
const SWAP_TIME = 0.12

enum Mode { IDLE, ROLLING, OFFERING }

var mode = Mode.IDLE
var timer = 0.0
var swap_timer = 0.0
var offered_id = ""
var display: Node3D


func build():
	var wood = Color(0.35, 0.22, 0.1)
	make_box(Vector3(1.6, 0.8, 0.8), wood, Vector3(0, 0.4, 0))
	make_box(Vector3(1.66, 0.1, 0.86), Color(0.2, 0.12, 0.05), Vector3(0, 0.82, 0))
	var glow = Color(0.3, 0.7, 1.0)
	var front = make_text("?", Vector3(0, 0.45, 0.42), 160, glow)
	var back = make_text("?", Vector3(0, 0.45, -0.42), 160, glow)
	back.rotation_degrees.y = 180.0
	var light = OmniLight3D.new()
	light.light_color = glow
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.position = Vector3(0, 1.4, 0)
	add_child(light)
	display = Node3D.new()
	display.position = Vector3(0, 1.2, 0)
	add_child(display)


func _process(delta):
	match mode:
		Mode.ROLLING:
			timer -= delta
			swap_timer -= delta
			display.rotation_degrees.y += 360.0 * delta
			if swap_timer <= 0.0:
				swap_timer = SWAP_TIME
				show_gun(WEAPONS.BOX_POOL.keys().pick_random())
			if timer <= 0.0:
				offered_id = WEAPONS.roll_box()
				show_gun(offered_id)
				mode = Mode.OFFERING
				timer = OFFER_TIME
		Mode.OFFERING:
			timer -= delta
			display.rotation_degrees.y += 60.0 * delta
			if timer <= 0.0:
				close_box()


func show_gun(id):
	for child in display.get_children():
		child.queue_free()
	var model = WEAPONS.make_display_model(id)
	model.scale *= 1.6
	model.rotation_degrees.y = 90.0
	display.add_child(model)


func close_box():
	for child in display.get_children():
		child.queue_free()
	mode = Mode.IDLE


func get_prompt(player):
	match mode:
		Mode.IDLE:
			return "Press %s for a random weapon %s" % [BUTTON, price_text(player, cost)]
		Mode.OFFERING:
			return "Press %s to take the %s" % [BUTTON, WEAPONS.tier_name(offered_id, 0)]
	return ""


func can_interact(_player):
	return mode != Mode.ROLLING


func interact(player):
	if mode == Mode.IDLE and player.try_spend(cost):
		mode = Mode.ROLLING
		timer = ROLL_TIME
		swap_timer = 0.0
	elif mode == Mode.OFFERING:
		player.give_weapon(offered_id)
		close_box()
