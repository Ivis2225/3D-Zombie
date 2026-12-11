extends "res://3d-project-assets/game/interactable.gd"

var stored = null
var display: Node3D


func build():
	make_box(Vector3(1.2, 2.0, 0.6), Color(0.25, 0.3, 0.28), Vector3(0, 1.0, 0))
	make_box(Vector3(1.0, 1.6, 0.04), Color(0.12, 0.14, 0.13), Vector3(0, 1.05, 0.31))
	make_text("GUN LOCKER", Vector3(0, 2.15, 0.31), 32)
	display = Node3D.new()
	display.position = Vector3(0, 1.1, 0.4)
	add_child(display)


func get_prompt(player):
	if stored == null:
		if player.weapons.size() < 2:
			return "Gun locker: you need 2 guns to store one"
		return "Press %s to store your %s" % [BUTTON, player.weapon_name(player.weapons[player.current])]
	if player.weapons.size() >= player.MAX_WEAPONS:
		return "Press %s to swap for your %s" % [BUTTON, player.weapon_name(stored)]
	return "Press %s to take your %s" % [BUTTON, player.weapon_name(stored)]


func can_interact(player):
	return stored != null or player.weapons.size() >= 2


func interact(player):
	if stored == null:
		if player.weapons.size() < 2:
			return
		stored = player.take_out_current()
	else:
		var taking = stored
		stored = null
		if player.weapons.size() >= player.MAX_WEAPONS:
			stored = player.take_out_current()
		player.add_slot(taking)
	update_display()


func update_display():
	for child in display.get_children():
		child.queue_free()
	if stored:
		var model = WEAPONS.make_display_model(stored["id"], stored["tier"])
		model.rotation_degrees.y = 90.0
		display.add_child(model)
