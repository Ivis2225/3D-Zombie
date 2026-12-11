extends "res://3d-project-assets/game/interactable.gd"


func build():
	var purple = Color(0.55, 0.1, 0.95)
	make_box(Vector3(1.6, 2.2, 1.0), Color(0.12, 0.05, 0.18), Vector3(0, 1.1, 0))
	make_box(Vector3(1.2, 0.8, 0.04), purple, Vector3(0, 1.3, 0.51), 2.5)
	make_box(Vector3(1.7, 0.15, 1.1), Color(0.2, 0.2, 0.22), Vector3(0, 2.25, 0))
	make_text("UPGRADE", Vector3(0, 1.95, 0.52), 40, Color(0.85, 0.6, 1.0))
	make_text("5000+", Vector3(0, 0.65, 0.52), 40, Color(1, 0.85, 0.4))
	var light = OmniLight3D.new()
	light.light_color = purple
	light.light_energy = 1.6
	light.omni_range = 4.0
	light.position = Vector3(0, 1.5, 1.0)
	add_child(light)


func next_cost(slot):
	return WEAPONS.UPGRADE_COSTS[slot["tier"]]


func get_prompt(player):
	var slot = player.weapons[player.current]
	if slot["tier"] >= WEAPONS.MAX_TIER:
		return "Your %s is fully upgraded" % player.weapon_name(slot)
	var next_name = WEAPONS.tier_name(slot["id"], slot["tier"] + 1)
	return "Press %s to upgrade to the %s (level %d) %s" % [BUTTON, next_name, slot["tier"] + 1, price_text(player, next_cost(slot))]


func can_interact(player):
	return player.weapons[player.current]["tier"] < WEAPONS.MAX_TIER


func interact(player):
	var slot = player.weapons[player.current]
	if slot["tier"] >= WEAPONS.MAX_TIER:
		return
	if player.try_spend(next_cost(slot)):
		player.upgrade_current()
