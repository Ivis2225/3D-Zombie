extends CanvasLayer

const WEAPONS = preload("res://3d-project-assets/player/weapons.gd")
const KEY_NAME = "dev_key.cfg"
const KEY_HASH = "6022373dfdeae671da9fa2afc1ffffcc2e78290490510771c6deaf6784ba570f"
const PERKS = ["tough_tonic", "quick_sip", "rapid_fizz"]
const TIER_LABELS = ["Normal", "Level 1", "Level 2", "Final"]

var player
var unlocked = false
var menu: ColorRect
var tag: Label
var toggles = {}
var gun_pick: OptionButton
var tier_pick: OptionButton
var round_pick: SpinBox
var used_cheats = false


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	Engine.time_scale = 1.0
	unlocked = has_valid_key()
	if not unlocked:
		queue_free()
		return
	tag = Label.new()
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	tag.add_theme_color_override("font_outline_color", Color.BLACK)
	tag.add_theme_constant_override("outline_size", 6)
	add_child(tag)
	make_menu()


func key_places():
	var places = ["res://" + KEY_NAME]
	var folder = OS.get_executable_path().get_base_dir()
	places.append(folder.path_join(KEY_NAME))
	if OS.get_name() == "macOS":
		places.append(folder.path_join("../../..").simplify_path().path_join(KEY_NAME))
	return places


func has_valid_key():
	for path in key_places():
		if not FileAccess.file_exists(path):
			continue
		var text = FileAccess.get_file_as_string(path).strip_edges()
		if text.begins_with("code="):
			text = text.substr(5).strip_edges()
		if text.sha256_text() == KEY_HASH:
			return true
	return false


func _process(_delta):
	if not unlocked or player == null:
		return
	tag.text = "DEV  CHEATS ON" if used_cheats else "DEV"
	tag.position = Vector2(get_viewport().get_visible_rect().size.x - tag.size.x - 16, 10)


func _input(event):
	if not unlocked:
		return
	var key_open = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1
	var pad_open = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_UP and Input.is_joy_button_pressed(event.device, JOY_BUTTON_BACK)
	if key_open or pad_open:
		set_open(not menu.visible)
		get_viewport().set_input_as_handled()


func set_open(open):
	menu.visible = open
	if open:
		get_tree().paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif not player.dead and not player.hud.pause_menu.visible:
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func make_menu():
	menu = ColorRect.new()
	menu.color = Color(0, 0, 0, 0.7)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	add_child(menu)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel = PanelContainer.new()
	center.add_child(panel)
	var columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	panel.add_child(columns)
	var left = VBoxContainer.new()
	var right = VBoxContainer.new()
	columns.add_child(left)
	columns.add_child(right)

	add_title(left, "DEV CHEATS  (F1 / Back + D-pad up)")
	add_toggle(left, "god", "God mode")
	add_toggle(left, "ammo", "Infinite ammo")
	add_toggle(left, "noclip", "Noclip (jump up, Shift down)")
	add_toggle(left, "slow", "Slow motion")
	add_button(left, "+10,000 points", func(): player.points += 10000)
	add_button(left, "Full heal", func(): player.health = player.max_health)
	add_button(left, "Max grenades", func():
		player.lethals = player.MAX_LETHALS
		player.tacticals = player.MAX_TACTICALS)
	add_button(left, "All perks", give_all_perks)
	add_button(left, "Give car key", func(): player.has_trunk_key = true)

	add_title(right, "GUNS")
	gun_pick = OptionButton.new()
	for id in WEAPONS.DATA:
		gun_pick.add_item(WEAPONS.tier_name(id, 0))
		gun_pick.set_item_metadata(gun_pick.item_count - 1, id)
	right.add_child(gun_pick)
	tier_pick = OptionButton.new()
	for label in TIER_LABELS:
		tier_pick.add_item(label)
	right.add_child(tier_pick)
	add_button(right, "Give gun", give_gun)
	add_title(right, "ROUNDS")
	add_button(right, "Kill all zombies", kill_all)
	add_button(right, "Skip round", func(): jump_to_round(rounds().round_number + 1))
	round_pick = SpinBox.new()
	round_pick.min_value = 1
	round_pick.max_value = 100
	round_pick.value = 10
	round_pick.prefix = "Round"
	right.add_child(round_pick)
	add_button(right, "Go to round", func(): jump_to_round(int(round_pick.value)))
	add_button(right, "Spawn key zombie", func():
		if rounds():
			rounds().spawn_zombie(true))
	add_button(right, "Close", func(): set_open(false))


func add_title(parent, text):
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5))
	parent.add_child(label)


func add_button(parent, text, action):
	var button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(func():
		used_cheats = true
		action.call())
	parent.add_child(button)


func add_toggle(parent, id, text):
	var box = CheckButton.new()
	box.text = text
	box.add_theme_font_size_override("font_size", 20)
	box.toggled.connect(func(on): set_toggle(id, on))
	toggles[id] = box
	parent.add_child(box)


func set_toggle(id, on):
	if on:
		used_cheats = true
	match id:
		"god":
			player.god_mode = on
		"ammo":
			player.infinite_ammo = on
		"noclip":
			player.noclip = on
			player.collision_mask = 0 if on else 1
		"slow":
			Engine.time_scale = 0.5 if on else 1.0


func rounds():
	return get_tree().get_first_node_in_group("round_manager")


func give_all_perks():
	for id in PERKS:
		if not player.has_perk(id):
			player.add_perk(id)


func give_gun():
	var id = gun_pick.get_item_metadata(gun_pick.selected)
	player.give_weapon(id)
	var slot = player.weapons[player.current]
	slot["tier"] = tier_pick.selected
	slot["mag"] = player.slot_mag_size(slot)
	slot["reserve"] = player.slot_max_reserve(slot)
	player.switch_to(player.current, true)


func kill_all():
	for zombie in get_tree().get_nodes_in_group("zombies"):
		if zombie.is_alive():
			zombie.take_damage(zombie.health + 1.0)


func jump_to_round(target):
	var manager = rounds()
	if manager == null:
		return
	manager.zombies_left_to_spawn = 0
	kill_all()
	manager.zombies_alive = 0
	manager.round_number = max(target - 1, 0)
	manager.in_break = true
	manager.break_timer = 1.0
