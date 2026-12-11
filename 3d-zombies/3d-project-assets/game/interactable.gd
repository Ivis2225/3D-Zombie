extends Area3D

const WEAPONS = preload("res://3d-project-assets/player/weapons.gd")
const BUTTON = "F / Square"

@export var cost = 0
@export var zone_size = Vector3(2.2, 2.5, 2.0)
@export var zone_offset = Vector3(0.0, 1.0, 1.0)


func _ready():
	collision_layer = 0
	collision_mask = 1
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = zone_size
	shape.shape = box
	shape.position = zone_offset
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	build()


func build():
	pass

func get_prompt(_player):
	return ""

func can_interact(_player):
	return true

func interact(_player):
	pass


func price_text(player, price):
	if player.points < price:
		return "[%d] - not enough points" % price
	return "[%d]" % price


func _on_body_entered(body):
	if body.is_in_group("player"):
		body.set_interactable(self)


func _on_body_exited(body):
	if body.is_in_group("player"):
		body.clear_interactable(self)


func make_box(size, color, pos, emission = 0.0):
	var box = CSGBox3D.new()
	box.size = size
	box.position = pos
	box.material = make_material(color, emission)
	add_child(box)
	return box


func make_material(color, emission = 0.0):
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


func make_text(text, pos, font_size = 48, color = Color.WHITE):
	var label = Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = font_size
	label.modulate = color
	label.outline_size = 8
	add_child(label)
	return label
