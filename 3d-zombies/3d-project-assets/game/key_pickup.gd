extends Area3D

const SFX = preload("res://3d-project-assets/game/sfx.gd")

var visual: Node3D
var time = 0.0


static func make_key_mesh():
	var root = Node3D.new()
	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.78, 0.2)
	gold.metallic = 0.8
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.65, 0.1)
	gold.emission_energy_multiplier = 1.5
	var ring = CSGTorus3D.new()
	ring.inner_radius = 0.06
	ring.outer_radius = 0.12
	ring.sides = 16
	ring.rotation_degrees.x = 90.0
	ring.position = Vector3(0.0, 0.2, 0.0)
	ring.material = gold
	root.add_child(ring)
	var parts = [
		[Vector3(0.04, 0.34, 0.04), Vector3(0.0, -0.05, 0.0)],
		[Vector3(0.1, 0.04, 0.04), Vector3(0.05, -0.2, 0.0)],
		[Vector3(0.07, 0.04, 0.04), Vector3(0.035, -0.11, 0.0)],
	]
	for part in parts:
		var box = CSGBox3D.new()
		box.size = part[0]
		box.position = part[1]
		box.material = gold
		root.add_child(box)
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.3)
	light.light_energy = 1.2
	light.omni_range = 2.5
	root.add_child(light)
	return root


func _ready():
	add_to_group("trunk_key")
	collision_layer = 0
	collision_mask = 1
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	add_child(shape)
	visual = make_key_mesh()
	visual.scale = Vector3.ONE * 1.6
	add_child(visual)
	var label = Label3D.new()
	label.text = "CAR KEY"
	label.font_size = 48
	label.outline_size = 10
	label.modulate = Color(1, 0.9, 0.5)
	label.position = Vector3(0, 0.7, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	body_entered.connect(_on_body_entered)


func _process(delta):
	time += delta
	visual.rotation.y += 2.0 * delta
	visual.position.y = sin(time * 2.0) * 0.1


func _on_body_entered(body):
	if not body.is_in_group("player"):
		return
	body.has_trunk_key = true
	SFX.play(body, "coin")
	queue_free()
