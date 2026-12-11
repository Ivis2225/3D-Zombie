extends "res://3d-project-assets/game/interactable.gd"

const LIFETIME = 60.0
const BLINK_TIME = 10.0

var slot = {}
var time_left = LIFETIME
var display: Node3D
var time = 0.0


func build():
	display = Node3D.new()
	display.position = Vector3(0, 0.5, 0)
	add_child(display)
	var model = WEAPONS.make_display_model(slot["id"], slot["tier"])
	model.rotation_degrees.y = 90.0
	display.add_child(model)
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.4)
	light.light_energy = 0.9
	light.omni_range = 2.0
	light.position = Vector3(0, 0.8, 0)
	add_child(light)
	var label = make_text(WEAPONS.tier_name(slot["id"], slot["tier"]), Vector3(0, 1.1, 0), 28, Color(1, 0.9, 0.6))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _process(delta):
	time += delta
	display.rotation.y += 1.5 * delta
	display.position.y = 0.5 + sin(time * 2.5) * 0.06
	time_left -= delta
	if time_left < BLINK_TIME:
		display.visible = fmod(time_left, 0.4) > 0.15
	if time_left <= 0.0:
		queue_free()


func get_prompt(player):
	var gun = WEAPONS.tier_name(slot["id"], slot["tier"])
	if player.weapons.size() >= player.MAX_WEAPONS:
		return "Press %s to swap for the %s" % [BUTTON, gun]
	return "Press %s to pick up the %s" % [BUTTON, gun]


func interact(player):
	player.clear_interactable(self)
	if player.weapons.size() >= player.MAX_WEAPONS:
		player.drop_current(global_position, true)
	player.add_slot(slot)
	queue_free()
