extends RefCounted

const SOUNDS = {
	"buy": preload("res://3d-project-assets/audio/buy.wav"),
	"denied": preload("res://3d-project-assets/audio/denied.wav"),
	"reload": preload("res://3d-project-assets/audio/reload.wav"),
	"empty": preload("res://3d-project-assets/audio/empty.wav"),
	"knife": preload("res://3d-project-assets/audio/knife.wav"),
	"round_start": preload("res://3d-project-assets/audio/round_start.wav"),
	"hurt": preload("res://3d-project-assets/audio/hurt.wav"),
	"coin": preload("res://3d-project-assets/audio/coin.wav"),
	"upgrade": preload("res://3d-project-assets/audio/upgrade.wav"),
	"jump": preload("res://3d-project-assets/audio/jump.wav"),
	"land": preload("res://3d-project-assets/audio/land.wav"),
	"explosion": preload("res://3d-project-assets/audio/explosion.wav"),
	"flashbang": preload("res://3d-project-assets/audio/flashbang.wav"),
	"throw": preload("res://3d-project-assets/audio/throw.wav"),
	"arm_hit": preload("res://3d-project-assets/audio/arm_hit.wav"),
	"arm_death": preload("res://3d-project-assets/audio/arm_death.wav"),
	"arm_roam": preload("res://3d-project-assets/audio/arm_roam.wav"),
	"basic_hit": preload("res://3d-project-assets/audio/basic_hit.wav"),
	"basic_death": preload("res://3d-project-assets/audio/basic_death.wav"),
	"basic_roam": preload("res://3d-project-assets/audio/basic_roam.wav"),
	"guitar_smash": preload("res://3d-project-assets/audio/guitar_smash.wav"),
	"zombie_hurt": preload("res://3d-project-assets/audio/zombie_hurt.wav"),
	"zombie_die": preload("res://3d-project-assets/audio/zombie_die.wav"),
}


static func play(from: Node, sound, volume_db = 0.0):
	var player = AudioStreamPlayer.new()
	player.stream = SOUNDS[sound]
	player.volume_db = volume_db
	from.get_tree().current_scene.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func play_at(from: Node, sound, position: Vector3, volume_db = 0.0):
	var player = AudioStreamPlayer3D.new()
	player.stream = SOUNDS[sound]
	player.volume_db = volume_db
	player.max_distance = 40.0
	from.get_tree().current_scene.add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()
