extends "res://3d-project-assets/game/interactable.gd"

@export var blocker: NodePath
@export var action_text = "clear the debris"
@export var voice_line = ""


func get_prompt(player):
	return "Press %s to %s %s" % [BUTTON, action_text, price_text(player, cost)]


func interact(player):
	if not player.try_spend(cost):
		return
	var node = get_node_or_null(blocker)
	if node:
		node.queue_free()
	get_tree().call_group("zombie_nav", "rebake")
	if voice_line != "":
		player.say(voice_line, true, true)
	player.clear_interactable(self)
	queue_free()
