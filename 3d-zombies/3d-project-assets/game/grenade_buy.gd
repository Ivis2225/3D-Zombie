extends "res://3d-project-assets/game/interactable.gd"

const NAMES = {"frag": "Frags", "stun": "Flashes"}
const COLORS = {"frag": Color(0.2, 0.28, 0.15), "stun": Color(0.55, 0.58, 0.6)}

@export var kind = "frag"


func build():
	var crate = make_box(Vector3(0.45, 0.25, 0.5), Color(0.3, 0.24, 0.15), Vector3(0, 0.12, 0))
	for k in 3:
		var nade = CSGSphere3D.new()
		nade.radius = 0.08
		nade.position = Vector3(0.0, 0.3, -0.15 + 0.15 * k)
		nade.material = make_material(COLORS[kind])
		add_child(nade)
	var label = make_text("%s  %d" % [NAMES[kind].to_upper(), cost], Vector3(0, 0.75, 0), 32, Color(1, 0.85, 0.4))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func count(player):
	return player.lethals if kind == "frag" else player.tacticals


func most(player):
	return player.MAX_LETHALS if kind == "frag" else player.MAX_TACTICALS


func get_prompt(player):
	if count(player) >= most(player):
		return "%s full" % NAMES[kind]
	return "Press %s to refill %s %s" % [BUTTON, NAMES[kind], price_text(player, cost)]


func can_interact(player):
	return count(player) < most(player)


func interact(player):
	if not player.try_spend(cost):
		return
	if kind == "frag":
		player.lethals = player.MAX_LETHALS
	else:
		player.tacticals = player.MAX_TACTICALS
