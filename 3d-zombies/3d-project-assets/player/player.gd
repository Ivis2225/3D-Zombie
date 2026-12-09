extends CharacterBody3D

#sprint: hold Shift on keyboard, click L3 to toggle on controller
const SPRINT_MULTIPLIER = 1.6   # sprint speed (1.6 = 60% faster)

#aim down sights (right mouse / L2)
const HIP_FOV = 75.0
const AIM_FOV = 50.0             # smaller = more zoom when aiming
const AIM_SPEED = 12.0           # how fast you go in and out of aim
const AIM_LOOK_MULTIPLIER = 0.5  # look sensitivity while aiming
const AIM_MOVE_MULTIPLIER = 0.6  # walk speed while aiming
const GUN_AIM_POSITION = Vector3(0.0, -0.2, -0.55)  # gun in the middle of the screen

#bullet spray: how far (in degrees) shots can stray from the crosshair
const HIP_SPREAD = 4.0   # not aiming
const AIM_SPREAD = 0.0   # aiming in (0 = perfectly accurate)

var aiming = false
var sprint_toggled = false      # controller toggle: turns off when you let go of the stick
var gun_hip_position = Vector3.ZERO
var marker_hip_position = Vector3.ZERO


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	#remember where the gun and bullet spawn point sit when not aiming
	gun_hip_position = $Camera3D/gun_model.position
	marker_hip_position = %Marker3D.position
	
	

#mouse look
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var look_multiplier = AIM_LOOK_MULTIPLIER if aiming else 1.0
		rotation_degrees.y -= event.relative.x * 0.5 * look_multiplier
		%Camera3D.rotation_degrees.x -= event.relative.y * 0.2 * look_multiplier
		%Camera3D.rotation_degrees.x = clamp(
			%Camera3D.rotation_degrees.x, -80.0, 70.0
		)
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _physics_process(delta):
	const SPEED = 5.5
	#aiming
	aiming = Input.is_action_pressed("aim")
	update_aim(delta)
	var look_multiplier = AIM_LOOK_MULTIPLIER if aiming else 1.0
	var move_multiplier = AIM_MOVE_MULTIPLIER if aiming else 1.0
	#controller inputs
	var look_input = Input.get_vector(
		"look_left", "look_right", "look_up", "look_down"
	)
	rotation_degrees.y -= look_input.x * 4.2 * look_multiplier
	%Camera3D.rotation_degrees.x -= look_input.y * 2.0 * look_multiplier
	%Camera3D.rotation_degrees.x = clamp(
		%Camera3D.rotation_degrees.x, -80.0, 70.0
	)
	#mouse inputs
	var input_direction_2D = Input.get_vector(
		"move_left", "move_right", "move_forward", "move_back"
	)
	#sprint
	var moving_forward = input_direction_2D.y < -0.3
	if Input.is_action_just_pressed("Sprint"):   #controller L3: flip the toggle
		sprint_toggled = not sprint_toggled
	if not moving_forward or aiming:             #letting go of the stick or aiming turns it off
		sprint_toggled = false
	var sprint_held = Input.is_action_pressed("sprint_hold")   #keyboard Shift: only while held
	var sprinting = (sprint_held or sprint_toggled) and moving_forward and not aiming
	if sprinting:
		move_multiplier = SPRINT_MULTIPLIER
	var input_direction_3D = Vector3(
		input_direction_2D.x, 0.0, input_direction_2D.y
	)
	var direction = transform.basis * input_direction_3D
	velocity.x = direction.x * SPEED * move_multiplier
	velocity.z = direction.z * SPEED * move_multiplier
	#jump
	velocity.y -= 30.0 * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = 10.0
	
	move_and_slide()
	
	if Input.is_action_pressed("shoot") and %Timer.is_stopped():
		shoot_bullet()
	
func shoot_bullet():
	const BULLET_3D = preload("res://3d-project-assets/bullet_3d.tscn")
	var new_bullet = BULLET_3D.instantiate()
	%Marker3D.add_child(new_bullet)
	
	new_bullet.global_transform = %Marker3D.global_transform
	#spray: tilt the bullet a random amount left/right and up/down
	var spread = AIM_SPREAD if aiming else HIP_SPREAD
	if spread > 0.0:
		new_bullet.rotate_object_local(Vector3.UP, deg_to_rad(randf_range(-spread, spread)))
		new_bullet.rotate_object_local(Vector3.RIGHT, deg_to_rad(randf_range(-spread, spread)))
	
	%Timer.start()


#smoothly zooms the camera and moves the gun to the middle while aiming
func update_aim(delta):
	var weight = 1.0 - exp(-AIM_SPEED * delta)
	var target_fov = AIM_FOV if aiming else HIP_FOV
	var gun_target = GUN_AIM_POSITION if aiming else gun_hip_position
	#the bullet spawn point moves together with the gun
	var marker_target = marker_hip_position + (gun_target - gun_hip_position)
	%Camera3D.fov = lerp(%Camera3D.fov, target_fov, weight)
	$Camera3D/gun_model.position = $Camera3D/gun_model.position.lerp(gun_target, weight)
	%Marker3D.position = %Marker3D.position.lerp(marker_target, weight)
