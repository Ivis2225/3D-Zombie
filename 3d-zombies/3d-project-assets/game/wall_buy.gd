extends "res://3d-project-assets/game/interactable.gd"

@export var weapon_id = "smg"


func build():
	make_box(Vector3(1.4, 0.7, 0.05), Color(0.12, 0.1, 0.08), Vector3.ZERO)
	var model = WEAPONS.make_display_model(weapon_id)
	model.rotation_degrees.y = 90.0
	model.position = Vector3(0.0, -0.05, 0.08)
	add_child(model)
	make_text("%s  %d" % [WEAPONS.tier_name(weapon_id, 0), cost], Vector3(0, -0.5, 0.05), 40, Color(1, 0.85, 0.4))


func ammo_cost():
	return int(cost / 2.0)


func get_prompt(player):
	var gun_name = WEAPONS.tier_name(weapon_id, 0)
	if player.owns_weapon(weapon_id):
		return "Press %s for %s ammo %s" % [BUTTON, gun_name, price_text(player, ammo_cost())]
	return "Press %s to buy %s %s" % [BUTTON, gun_name, price_text(player, cost)]


func interact(player):
	var price = ammo_cost() if player.owns_weapon(weapon_id) else cost
	if player.try_spend(price):
		player.give_weapon(weapon_id)
