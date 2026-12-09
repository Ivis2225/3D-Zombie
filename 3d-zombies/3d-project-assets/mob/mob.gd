extends RigidBody3D

var speed = randf_range(2.0, 4.0)

const WALK_THRESHOLD = 0.3
const STUN_TIME = 0.4

var stun_time_left = 0.0  
@onready var zombie_model = %zombie_model
@onready var player = get_node("/root/Game/Player")


func _physics_process(delta):
	if stun_time_left > 0.0:                     
		stun_time_left -= delta                 
		linear_velocity.x = 0.0         
		linear_velocity.z = 0.0 
		return                                   

	var direction = global_position.direction_to(player.global_position)   
	direction.y = 0.0
	linear_velocity.x = direction.x * speed      
	linear_velocity.z = direction.z * speed      
	zombie_model.rotation.y = Vector3.FORWARD.signed_angle_to(direction, Vector3.UP) 

	var horizontal_speed = Vector2(linear_velocity.x, linear_velocity.z).length()
	if horizontal_speed > WALK_THRESHOLD:
		zombie_model.play("Walk")
	else:
		zombie_model.play("Idle")


func take_damage():
	zombie_model.hurt()
	stun_time_left = STUN_TIME                  
