extends Area3D

const SPEED = 50.0
const RANGE = 40.0

var travelled_distance = 0.0


func _ready():
	body_entered.connect(_on_body_entered)


func _physics_process(delta):
	position += -transform.basis.z * SPEED * delta
	travelled_distance += SPEED * delta
	if travelled_distance > RANGE:
		queue_free()


#part 7/8: hurt anything that can take damage, then remove the bullet
func _on_body_entered(body):
	queue_free()
	if body.has_method("take_damage"):
		body.take_damage()
