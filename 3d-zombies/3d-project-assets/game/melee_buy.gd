extends "res://3d-project-assets/game/interactable.gd"

@export var melee_id = "bat"

var display: Node3D


func build():
	var data = WEAPONS.MELEE[melee_id]
	make_box(Vector3(0.9, 0.9, 0.9), Color(0.25, 0.2, 0.14), Vector3(0, 0.45, 0))
	make_box(Vector3(1.0, 0.08, 1.0), Color(0.12, 0.1, 0.08), Vector3(0, 0.92, 0))
	display = Node3D.new()
	display.position = Vector3(0, 1.5, 0)
	add_child(display)
	var model = WEAPONS.make_melee_model(melee_id)
	model.scale *= 1.6
	model.rotation_degrees.z = 90.0
	display.add_child(model)
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.6)
	light.light_energy = 0.8
	light.omni_range = 3.0
	light.position = Vector3(0, 2.0, 0)
	add_child(light)
	var label = make_text("%s  %d" % [data["name"].to_upper(), cost], Vector3(0, 2.4, 0), 36, Color(1, 0.85, 0.4))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _process(delta):
	display.rotation.y += 1.2 * delta


func get_prompt(player):
	var name = WEAPONS.MELEE[melee_id]["name"]
	if player.melee_id == melee_id:
		return "You already have the %s" % name
	return "Press %s to buy the %s %s" % [BUTTON, name, price_text(player, cost)]


func can_interact(player):
	return player.melee_id != melee_id


func interact(player):
	if player.try_spend(cost):
		player.give_melee(melee_id)
