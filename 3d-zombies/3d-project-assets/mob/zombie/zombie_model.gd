extends Node3D

const LOOPING = ["Walk", "Run", "Crawl", "Idle", "Run_Arms", "Jump_Idle"]
const ALIASES = {
	"Crawl": ["Crawl", "Walk"],
	"Punch": ["Punch", "Attack", "Run_Attack", "Jump"],
	"HitReact": ["HitReact", "HitReact_Left"],
	"Run": ["Run", "Walk"],
}

@onready var animation_player: AnimationPlayer = find_child("AnimationPlayer")

var one_shot_playing = false

const FLASH_TIME = 0.15
var hit_material = StandardMaterial3D.new()

func _ready():
	animation_player.animation_finished.connect(_on_animation_finished)
	play("Idle")
	
	hit_material.albedo_color = Color(1, 0, 0, 0.6)
	hit_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hit_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func play(anim_name: String) -> void:
	var real_name = resolve(anim_name)
	if one_shot_playing or real_name == "":
		return
	if animation_player.current_animation == real_name:
		return
	if anim_name in LOOPING:
		animation_player.get_animation(real_name).loop_mode = Animation.LOOP_LINEAR
	animation_player.play(real_name, 0.2)


func play_once(anim_name: String) -> void:
	var real_name = resolve(anim_name)
	if real_name == "":
		return
	animation_player.get_animation(real_name).loop_mode = Animation.LOOP_NONE
	one_shot_playing = true
	animation_player.play(real_name, 0.1)
	animation_player.seek(0.0, true)


func hurt() -> void:
	play_once("HitReact")
	flash()                                               


func flash() -> void:                                                          
	var meshes = find_children("*", "MeshInstance3D", true, false)            
	for mesh in meshes:                                                        
		mesh.material_overlay = hit_material                                   
	await get_tree().create_timer(FLASH_TIME).timeout
	for mesh in meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null                                           


func _on_animation_finished(_anim_name):
	one_shot_playing = false


func resolve(anim_name: String) -> String:
	if animation_player == null:
		return ""
	for option in ALIASES.get(anim_name, [anim_name]):
		if animation_player.has_animation(option):
			return option
	return ""
