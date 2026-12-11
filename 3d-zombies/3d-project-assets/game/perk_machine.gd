extends "res://3d-project-assets/game/interactable.gd"

const PERKS = {
	"tough_tonic": {"name": "Tough Tonic", "what": "more health (250)", "color": Color(0.85, 0.1, 0.1)},
	"quick_sip":   {"name": "Quick Sip",   "what": "reload twice as fast", "color": Color(0.1, 0.75, 0.25)},
	"rapid_fizz":  {"name": "Rapid Fizz",  "what": "shoot 33% faster", "color": Color(0.95, 0.6, 0.1)},
}

@export var perk_id = "tough_tonic"


func build():
	var info = PERKS[perk_id]
	make_box(Vector3(1.0, 2.2, 0.8), info["color"].darkened(0.4), Vector3(0, 1.1, 0))
	make_box(Vector3(0.8, 1.1, 0.04), info["color"], Vector3(0, 1.35, 0.41), 2.0)
	make_text(info["name"], Vector3(0, 2.0, 0.42), 36)
	make_text(str(cost), Vector3(0, 0.6, 0.42), 40, Color(1, 0.85, 0.4))
	var light = OmniLight3D.new()
	light.light_color = info["color"]
	light.light_energy = 1.2
	light.omni_range = 3.5
	light.position = Vector3(0, 1.4, 0.9)
	add_child(light)


func get_prompt(player):
	var info = PERKS[perk_id]
	if player.has_perk(perk_id):
		return "%s - you have it" % info["name"]
	return "Press %s to buy %s: %s %s" % [BUTTON, info["name"], info["what"], price_text(player, cost)]


func can_interact(player):
	return not player.has_perk(perk_id)


func interact(player):
	if player.try_spend(cost):
		player.add_perk(perk_id)
