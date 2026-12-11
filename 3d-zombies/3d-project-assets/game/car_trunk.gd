extends "res://3d-project-assets/game/interactable.gd"

const SFX = preload("res://3d-project-assets/game/sfx.gd")
const GRENADE_BUY = preload("res://3d-project-assets/game/grenade_buy.gd")
const FRAG_PRICE = 250
const FLASH_PRICE = 300

var opened = false
var lid: Node3D


func build():
	add_to_group("car_trunk")
	lid = Node3D.new()
	lid.position = Vector3(0.33, 0.0, 0.0)
	add_child(lid)
	var lid_box = CSGBox3D.new()
	lid_box.size = Vector3(0.66, 0.06, 1.75)
	lid_box.position = Vector3(-0.33, 0.03, 0.0)
	lid_box.material = make_material(Color(0.4, 0.1, 0.08))
	lid.add_child(lid_box)
	var lock = CSGBox3D.new()
	lock.size = Vector3(0.04, 0.12, 0.2)
	lock.position = Vector3(-0.66, -0.12, 0.0)
	lock.material = make_material(Color(1.0, 0.75, 0.2), 1.5)
	lid.add_child(lock)


func get_prompt(player):
	if opened:
		return ""
	if not player.has_trunk_key:
		return "The trunk is locked. Find the key"
	return "Press %s to unlock the trunk" % BUTTON


func can_interact(player):
	return not opened and player.has_trunk_key


func interact(player):
	opened = true
	player.has_trunk_key = false
	SFX.play(player, "buy")
	var tween = create_tween()
	tween.tween_property(lid, "rotation_degrees:z", -75.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	player.clear_interactable(self)
	set_deferred("monitoring", false)
	add_shop("frag", FRAG_PRICE, 0.45)
	add_shop("stun", FLASH_PRICE, -0.45)


func add_shop(kind, price, side):
	var shop = GRENADE_BUY.new()
	shop.kind = kind
	shop.cost = price
	shop.zone_size = Vector3(1.6, 2.5, 1.2)
	shop.zone_offset = Vector3(-1.0, -0.2, side * 0.8)
	shop.position = Vector3(-0.25, -0.05, side)
	add_child(shop)
