extends Node3D

const LOOPING = ["Walk", "Run", "Crawl", "Idle", "Run_Arms", "Jump_Idle"]

@onready var animation_player: AnimationPlayer = find_child("AnimationPlayer")

var one_shot_playing = false  # true while a play-once animation (like HitReact) is running

const FLASH_TIME = 0.15
var hit_material = StandardMaterial3D.new()

func _ready():
	animation_player.animation_finished.connect(_on_animation_finished)
	play("Idle")
	
	hit_material.albedo_color = Color(1, 0, 0, 0.6)
	hit_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hit_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


#looping animations (Idle, Walk, Run...): ignored while a play-once animation is running
func play(anim_name: String) -> void:
	if one_shot_playing or not _has(anim_name):
		return
	# already playing this one: don't restart it every frame
	if animation_player.current_animation == anim_name:
		return
	# imported animations don't loop by default, so turn looping on for movement anims
	if anim_name in LOOPING:
		animation_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	animation_player.play(anim_name, 0.2)  # 0.2s blend so animations switch smoothly


#play an animation once from the start (HitReact, Punch, Death...)
func play_once(anim_name: String) -> void:
	if not _has(anim_name):
		return
	animation_player.get_animation(anim_name).loop_mode = Animation.LOOP_NONE
	one_shot_playing = true
	animation_player.play(anim_name, 0.1)
	animation_player.seek(0.0, true)


#part 8: same job as bat_model.hurt() in the tutorial
func hurt() -> void:
	play_once("HitReact")
	flash()                                               


#tints every part of the zombie red for a moment
func flash() -> void:                                                          
	var meshes = find_children("*", "MeshInstance3D", true, false)            
	for mesh in meshes:                                                        
		mesh.material_overlay = hit_material                                   
	await get_tree().create_timer(FLASH_TIME).timeout                          
	for mesh in meshes:                                                        
		mesh.material_overlay = null                                           


func _on_animation_finished(_anim_name):
	one_shot_playing = false


func _has(anim_name: String) -> bool:
	if animation_player == null or not animation_player.has_animation(anim_name):
		push_warning("Zombie animation not found: " + anim_name)
		return false
	return true
