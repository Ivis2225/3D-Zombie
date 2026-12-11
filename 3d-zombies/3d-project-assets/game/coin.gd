extends Area3D

const MULTIPLIER = 4
const DURATION = 251.0
const ROUNDS_TO_COME_BACK = 3

var collected = false
var rounds_until_back = 0
var player = null
var visual: Node3D
var time = 0.0


func _ready():
	collision_layer = 0
	collision_mask = 1
	var shape = CollisionShape3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 0.9
	shape.shape = sphere
	add_child(shape)
	visual = Node3D.new()
	add_child(visual)
	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.78, 0.2)
	gold.metallic = 0.8
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.15)
	gold.emission_energy_multiplier = 1.2
	var coin = CSGCylinder3D.new()
	coin.radius = 0.35
	coin.height = 0.07
	coin.sides = 24
	coin.rotation_degrees.x = 90.0
	coin.material = gold
	visual.add_child(coin)
	var label = Label3D.new()
	label.text = "x4"
	label.font_size = 64
	label.outline_size = 10
	label.modulate = Color(1, 0.9, 0.5)
	label.position = Vector3(0, 0.6, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	visual.add_child(label)
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.3)
	light.light_energy = 1.5
	light.omni_range = 3.5
	visual.add_child(light)
	body_entered.connect(_on_body_entered)
	var rounds = owner.get_node_or_null("RoundManager") if owner else null
	if rounds:
		rounds.round_started.connect(_on_round_started)


func _process(delta):
	time += delta
	visual.rotation.y += 2.5 * delta
	visual.position.y = sin(time * 2.0) * 0.12


func _on_body_entered(body):
	if collected or not body.is_in_group("player"):
		return
	player = body
	collected = true
	visual.visible = false
	rounds_until_back = ROUNDS_TO_COME_BACK
	body.start_points_boost(MULTIPLIER, DURATION)


func _on_round_started(_round_number):
	if not collected:
		return
	rounds_until_back -= 1
	if rounds_until_back <= 0 and player and player.boost_time_left <= 0.0:
		collected = false
		visual.visible = true
