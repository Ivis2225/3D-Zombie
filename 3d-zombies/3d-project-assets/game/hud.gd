extends CanvasLayer

const PERK_NAMES = {"tough_tonic": "Tough Tonic", "quick_sip": "Quick Sip", "rapid_fizz": "Rapid Fizz"}
const HEALTH_BAR_SIZE = Vector2(420, 30)
const PANEL_COLOR = Color(0.0, 0.0, 0.0, 0.55)
const GOLD = Color(1.0, 0.85, 0.3)
const DANGER = Color(1.0, 0.2, 0.15)
const LOW_AMMO = 0.25
const LOW_HEALTH = 0.35

var player
var time = 0.0
var last_points = -1

var damage_overlay: ColorRect
var left_panel: ColorRect
var right_panel: ColorRect
var points_label: Label
var ammo_label: Label
var reserve_label: Label
var weapon_label: Label
var gear_label: Label
var key_label: Label
var perks_label: Label
var warning_label: Label
var boost_label: Label
var prompt_back: ColorRect
var prompt_label: Label
var scoreboard: ColorRect
var scoreboard_label: Label
var game_over: ColorRect
var game_over_label: Label
var restart_button: Button
var health_back: ColorRect
var health_fill: ColorRect
var health_label: Label
var pause_menu: ColorRect
var resume_button: Button


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	damage_overlay = ColorRect.new()
	damage_overlay.color = Color(0.6, 0.0, 0.0, 0.0)
	damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(damage_overlay)

	left_panel = make_panel()
	right_panel = make_panel()
	points_label = make_label(56, GOLD)
	perks_label = make_label(26, Color(0.75, 0.9, 1.0))
	weapon_label = make_label(30, Color.WHITE)
	ammo_label = make_label(68, Color.WHITE)
	reserve_label = make_label(34, Color(0.8, 0.8, 0.8))
	gear_label = make_label(26, Color(0.95, 0.85, 0.6))
	gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_label = make_label(28, GOLD)
	key_label.text = "CAR KEY"
	warning_label = make_label(44, DANGER)
	warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boost_label = make_label(38, GOLD)
	prompt_back = make_panel()
	prompt_label = make_label(32, Color.WHITE)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	scoreboard = ColorRect.new()
	scoreboard.color = Color(0, 0, 0, 0.7)
	scoreboard.visible = false
	add_child(scoreboard)
	scoreboard_label = make_label(30, Color.WHITE, scoreboard)
	scoreboard_label.position = Vector2(30, 20)

	health_back = ColorRect.new()
	health_back.color = Color(0, 0, 0, 0.75)
	health_back.size = HEALTH_BAR_SIZE + Vector2(6, 6)
	add_child(health_back)
	health_fill = ColorRect.new()
	health_fill.position = Vector2(3, 3)
	health_back.add_child(health_fill)
	health_label = make_label(20, Color.WHITE, health_back)
	health_label.size = health_back.size
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	make_pause_menu()
	make_game_over()


func make_panel():
	var panel = ColorRect.new()
	panel.color = PANEL_COLOR
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	return panel


func make_label(font_size, color, parent = null):
	if parent == null:
		parent = self
	var label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	parent.add_child(label)
	return label


func pop_points(amount, screen):
	var pop = make_label(34, GOLD if amount > 0 else DANGER)
	pop.text = ("+%d" if amount > 0 else "%d") % amount
	pop.position = Vector2(60 + points_label.size.x + randf_range(0, 30), screen.y - 165)
	var tween = pop.create_tween().set_parallel(true)
	tween.tween_property(pop, "position:y", pop.position.y - 60, 0.9)
	tween.tween_property(pop, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tween.chain().tween_callback(pop.queue_free)


func _process(delta):
	if player == null:
		return
	time += delta
	var screen = get_viewport().get_visible_rect().size
	var pulse = 0.55 + 0.45 * sin(time * 8.0)
	var health_ratio = clamp(player.health / player.max_health, 0.0, 1.0)

	damage_overlay.color.a = (1.0 - health_ratio) * 0.55

	if last_points >= 0 and player.points != last_points:
		pop_points(player.points - last_points, screen)
	last_points = player.points

	left_panel.position = Vector2(24, screen.y - 178)
	left_panel.size = Vector2(472, 154)
	points_label.text = str(player.points)
	points_label.position = Vector2(42, screen.y - 176)
	health_back.position = Vector2(40, screen.y - 86)
	health_fill.size = Vector2(HEALTH_BAR_SIZE.x * health_ratio, HEALTH_BAR_SIZE.y)
	health_fill.color = DANGER.lerp(Color(0.2, 0.85, 0.3), health_ratio)
	health_label.text = "HEALTH  %d / %d" % [ceil(player.health), player.max_health]
	var perk_text = ""
	for id in player.perks:
		perk_text += PERK_NAMES.get(id, id) + "\n"
	perks_label.text = perk_text
	perks_label.position = Vector2(30, screen.y - 186 - 34 * player.perks.size())

	boost_label.visible = player.boost_time_left > 0.0
	if boost_label.visible:
		var left = int(ceil(player.boost_time_left))
		boost_label.text = "x%d POINTS  %d:%02d" % [player.points_multiplier, left / 60, left % 60]
		boost_label.position = Vector2((screen.x - boost_label.size.x) / 2.0, 24)

	var slot = player.weapons[player.current]
	var mag_size = player.slot_mag_size(slot)
	var low_ammo = slot["mag"] <= ceil(mag_size * LOW_AMMO)
	right_panel.size = Vector2(400, 178)
	right_panel.position = Vector2(screen.x - 424, screen.y - 178)
	weapon_label.text = player.weapon_name(slot)
	weapon_label.position = Vector2(screen.x - weapon_label.size.x - 40, screen.y - 172)
	if player.reload_time_left > 0.0:
		ammo_label.text = "RELOADING"
		ammo_label.add_theme_font_size_override("font_size", 40)
		reserve_label.text = ""
	else:
		ammo_label.text = str(slot["mag"])
		ammo_label.add_theme_font_size_override("font_size", 68)
		reserve_label.text = " / %d" % slot["reserve"]
	ammo_label.add_theme_color_override("font_color", DANGER if low_ammo and player.reload_time_left <= 0.0 else Color.WHITE)
	reserve_label.position = Vector2(screen.x - reserve_label.size.x - 40, screen.y - 104)
	ammo_label.position = Vector2(reserve_label.position.x - ammo_label.size.x, screen.y - 136)
	gear_label.text = "%s     FRAG x%d     FLASH x%d" % [player.melee_data()["name"].to_upper(), player.lethals, player.tacticals]
	gear_label.position = Vector2(screen.x - gear_label.size.x - 40, screen.y - 58)
	key_label.visible = player.has_trunk_key
	key_label.position = Vector2(screen.x - key_label.size.x - 40, screen.y - 218)

	var warning = ""
	if slot["mag"] == 0 and slot["reserve"] == 0:
		warning = "NO AMMO"
	elif slot["mag"] == 0 and player.reload_time_left <= 0.0:
		warning = "RELOAD"
	elif health_ratio < LOW_HEALTH:
		warning = "LOW HEALTH"
	warning_label.text = warning
	warning_label.modulate.a = pulse
	warning_label.position = Vector2((screen.x - warning_label.size.x) / 2.0, screen.y * 0.6)

	var thing = player.interactable
	prompt_label.text = thing.get_prompt(player) if thing and is_instance_valid(thing) else ""
	prompt_label.position = Vector2((screen.x - prompt_label.size.x) / 2.0, screen.y * 0.72)
	prompt_back.visible = prompt_label.text != ""
	prompt_back.position = prompt_label.position - Vector2(18, 8)
	prompt_back.size = prompt_label.size + Vector2(36, 16)

	scoreboard.visible = Input.is_action_pressed("scoreboard") and not game_over.visible and not pause_menu.visible
	if scoreboard.visible:
		scoreboard.size = Vector2(460, 240)
		scoreboard.position = (screen - scoreboard.size) / 2.0
		scoreboard_label.text = "ROUND %d\n\nPoints: %d\nKills: %d\nHeadshots: %d" % [
			current_round(), player.points, player.kills, player.headshots]


func current_round():
	var rounds = get_tree().current_scene.get_node_or_null("RoundManager")
	return rounds.round_number if rounds else 0


func make_game_over():
	game_over = ColorRect.new()
	game_over.color = Color(0.05, 0.0, 0.0, 0.85)
	game_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over.visible = false
	add_child(game_over)
	var box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	game_over.add_child(box)
	var title = make_label(96, Color(0.8, 0.05, 0.05), box)
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label = make_label(32, Color.WHITE, box)
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	restart_button = Button.new()
	restart_button.text = "Restart"
	restart_button.add_theme_font_size_override("font_size", 32)
	restart_button.pressed.connect(_on_restart)
	box.add_child(restart_button)
	var quit_button = Button.new()
	quit_button.text = "Quit"
	quit_button.add_theme_font_size_override("font_size", 32)
	quit_button.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_button)


func show_game_over():
	var r = current_round()
	game_over_label.text = "You survived %d round%s\nPoints: %d    Kills: %d    Headshots: %d" % [
		r, "" if r == 1 else "s", player.points, player.kills, player.headshots]
	game_over.visible = true
	await get_tree().process_frame
	var box = game_over.get_child(0)
	box.position = (get_viewport().get_visible_rect().size - box.size) / 2.0
	restart_button.grab_focus()


func _on_restart():
	get_tree().paused = false
	get_tree().reload_current_scene()


func _unhandled_input(event):
	if event.is_action_pressed("pause") and not game_over.visible:
		set_paused(not pause_menu.visible)
		get_viewport().set_input_as_handled()


func set_paused(paused):
	pause_menu.visible = paused
	get_tree().paused = paused
	if paused:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		await get_tree().process_frame
		var box = pause_menu.get_child(0)
		box.position = (get_viewport().get_visible_rect().size - box.size) / 2.0
		resume_button.grab_focus()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func make_pause_menu():
	pause_menu = ColorRect.new()
	pause_menu.color = Color(0, 0, 0, 0.65)
	pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_menu.visible = false
	add_child(pause_menu)
	var box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	pause_menu.add_child(box)
	var title = make_label(80, Color.WHITE, box)
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resume_button = make_button("Resume", box)
	resume_button.pressed.connect(func(): set_paused(false))
	make_button("Restart", box).pressed.connect(_on_restart)
	make_button("Quit", box).pressed.connect(func(): get_tree().quit())
	var controls = make_label(20, Color(0.8, 0.8, 0.8), box)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.text = """Move WASD / left stick    Look mouse / right stick
Shoot left click / R2    Aim right click / L2    Reload R / Square
Buy F / Square    Switch gun 1 2 wheel / Triangle    Knife V / R3
Frag grenade G / R1    Flash T / L1    Drop gun X / D-pad down
Sprint hold Shift / L3    Lean Q E / aim + L3 R3    Scoreboard Tab / Select"""


func make_button(text, parent):
	var button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 32)
	parent.add_child(button)
	return button
