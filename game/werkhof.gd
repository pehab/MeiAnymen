extends Node2D

const Art = preload("res://game/art.gd")
const Updates = preload("res://game/updates.gd")
const GROUND := 550.0
const FRAME := Vector2(1280, 720)
const SPEED := 280.0
const SAVE_PATH := "user://werkhof.cfg"
const PLATFORMS := [Vector2(0, 1260), Vector2(1540, 2390), Vector2(2680, 3680), Vector2(4020, 4670)]
const TARGETS := [
	{"position": Vector2(935, 402), "start": 685.0, "end": 991.0, "kind": "lever", "gate": -1},
	{"position": Vector2(1380, 327), "start": 1050.0, "end": 1260.0, "kind": "hook", "landing": 1615.0, "gate": 0},
	{"position": Vector2(2100, 386), "start": 1830.0, "end": 2131.0, "kind": "lever", "gate": -1},
	{"position": Vector2(2530, 288), "start": 2160.0, "end": 2390.0, "kind": "hook", "landing": 2750.0, "gate": 1},
	{"position": Vector2(3850, 300), "start": 3450.0, "end": 3680.0, "kind": "hook", "landing": 4085.0, "gate": 2},
]
const CHECKPOINTS := [150.0, 640.0, 1630.0, 2760.0, 4110.0]
const HINTS := [
	"→  Laufe zu Seilfunke.",
	"◆  Berühre die Kraftkugel.",
	"◎  Zieh den leuchtenden Ring mit dem Haftfaden.",
	"→  Laufe bis zur Kante. Schwing am Haken hinüber.",
	"◎  Zieh den zweiten Ring. Er öffnet den Steg.",
	"→  Nimm den nächsten Haken.",
	"★  Sammle die drei Sicherungen für das letzte Tor.",
	"→  Schwing zur Werkstatt.",
	"→  Bring die Sicherungen zur Werkstatt.",
]
const FUSES := [Vector2(2910, 490), Vector2(3200, 485), Vector2(3450, 490)]

var player := Vector2(150, GROUND)
var camera_x := 0.0
var facing := 1.0
var clock := 0.0
var moving := false
var falling := false
var met_hero := false
var has_thread := false
var gates := [false, false, false]
var gate_progress := [0.0, 0.0, 0.0]
var fuses := [false, false, false]
var checkpoint := 0
var done := false
var swing_progress := -1.0
var swing_start := Vector2.ZERO
var swing_end := Vector2.ZERO
var thread_anchor := Vector2.ZERO
var thread_flash := 0.0
var effect_time := 0.0
var effect_position := Vector2.ZERO
var marked := -1
var touches: Dictionary = {}
var mouse_direction := 0
var paused := false
var ui: CanvasLayer
var caption: Label
var action: Label
var orb_label: Label
var panel: PanelContainer
var panel_body: VBoxContainer
var updates: Node


func _ready() -> void:
	_load_game()
	_build_ui()
	updates = Updates.new()
	add_child(updates)
	camera_x = clampf(player.x - 420.0, 0.0, 3400.0)
	if done:
		_show_menu(true)
	queue_redraw()


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var title := _label("FUNKELSTADT  /  WERKHOF", Vector2(38, 28), 21, Color("#f9e3b1"))
	title.add_theme_constant_override("outline_size", 8)
	caption = _label("", Vector2(38, 63), 28, Color("#ffffff"))
	caption.add_theme_constant_override("outline_size", 10)
	orb_label = _label("", Vector2(38, 111), 20, Color("#8dfade"))
	action = _label("◎", Vector2(1148, 586), 52, Color("#18364d"))
	action.size = Vector2(95, 95)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var menu := Button.new()
	menu.text = "Ⅱ"
	menu.position = Vector2(1164, 25)
	menu.size = Vector2(78, 60)
	menu.focus_mode = Control.FOCUS_NONE
	menu.add_theme_font_size_override("font_size", 25)
	menu.add_theme_stylebox_override("normal", _style(Color("#24385a"), Color("#758bae"), 22))
	menu.pressed.connect(_show_menu)
	ui.add_child(menu)


func _label(value: String, origin: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.position = origin
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#19243b"))
	ui.add_child(label)
	return label


func _style(fill: Color, outline: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	return style


func _input(event: InputEvent) -> void:
	if paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_E]:
			_use_thread()
		elif event.keycode == KEY_ESCAPE:
			_show_menu()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_handle_press(event.position, event.index)
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = _direction_at(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_handle_press(event.position, -1)
		else:
			mouse_direction = 0


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		touches.clear()
		mouse_direction = 0


func _handle_press(point: Vector2, index: int) -> void:
	if point.distance_to(Vector2(1195, 632)) <= 67:
		_use_thread()
	elif point.y >= 572 and point.x < 260:
		if index == -1:
			mouse_direction = _direction_at(point)
		else:
			touches[index] = _direction_at(point)


func _direction_at(point: Vector2) -> int:
	if point.y < 555 or point.x > 270:
		return 0
	return -1 if point.x < 126 else 1


func _physics_process(delta: float) -> void:
	if paused:
		return
	clock += delta
	thread_flash = maxf(0.0, thread_flash - delta)
	effect_time = maxf(0.0, effect_time - delta)
	var direction := mouse_direction
	for finger in touches:
		direction += int(touches[finger])
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		direction -= 1
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		direction += 1
	_step(delta, signf(direction))


func _step(delta: float, direction: float) -> void:
	moving = false
	if swing_progress >= 0.0:
		_move_swing(delta)
	elif falling:
		player.y += 690.0 * delta
		if player.y > 770.0:
			_respawn()
	elif not done:
		_walk(delta, direction)
		_check_progress()
	marked = _find_target()
	for index in gates.size():
		gate_progress[index] = move_toward(gate_progress[index], float(gates[index]), delta * 2.8)
	camera_x = lerpf(camera_x, clampf(player.x - 420.0, 0.0, 3400.0), minf(delta * 6.0, 1.0))
	_refresh_hud()
	queue_redraw()


func _walk(delta: float, direction: float) -> void:
	if direction == 0.0:
		return
	facing = direction
	var next_x := clampf(player.x + direction * SPEED * delta, 48.0, 4620.0)
	for index in 3:
		if gates[index]:
			continue
		var barrier: float = [1015.0, 2155.0, 3558.0][index]
		if player.x <= barrier - 24.0 and next_x > barrier - 24.0:
			next_x = barrier - 24.0
		if player.x >= barrier + 24.0 and next_x < barrier + 24.0:
			next_x = barrier + 24.0
	moving = next_x != player.x
	player.x = next_x
	falling = not _on_platform(player.x)


func _on_platform(x: float) -> bool:
	for span: Vector2 in PLATFORMS:
		if x >= span.x and x <= span.y:
			return true
	return false


func _check_progress() -> void:
	if falling:
		return
	if not met_hero and player.x > 385.0:
		met_hero = true
		_pulse(Vector2(540, 476))
	if met_hero and not has_thread and absf(player.x - 552.0) < 32.0:
		has_thread = true
		checkpoint = maxi(checkpoint, 1)
		_pulse(Vector2(552, 470))
		_save_game()
	for index in FUSES.size():
		if not fuses[index] and absf(player.x - FUSES[index].x) < 29.0:
			fuses[index] = true
			_pulse(FUSES[index])
	if not gates[2] and not fuses.has(false):
		gates[2] = true
	if player.x > 4460.0 and not done:
		done = true
		_save_game()
		_show_menu(true)


func _find_target() -> int:
	if not has_thread or swing_progress >= 0.0 or falling or done or facing < 0:
		return -1
	for index in TARGETS.size():
		var target: Dictionary = TARGETS[index]
		if player.x < target.start or player.x > target.end:
			continue
		if target.kind == "lever":
			if not gates[0 if index == 0 else 1]:
				return index
		elif gates[target.gate]:
			return index
	return -1


func _use_thread() -> void:
	var target_index := _find_target()
	if target_index < 0:
		return
	var target: Dictionary = TARGETS[target_index]
	thread_anchor = target.position
	if target.kind == "lever":
		gates[0 if target_index == 0 else 1] = true
		thread_flash = 0.35
		_pulse(thread_anchor)
	else:
		swing_start = player
		swing_end = Vector2(target.landing, GROUND)
		swing_progress = 0.0


func _move_swing(delta: float) -> void:
	swing_progress = minf(1.0, swing_progress + delta / 0.92)
	var t := smoothstep(0.0, 1.0, swing_progress)
	player = swing_start.lerp(swing_end, t)
	player.y -= sin(t * PI) * 112.0
	if swing_progress >= 1.0:
		swing_progress = -1.0
		var landing_checkpoint := 2 if player.x < 2000.0 else (3 if player.x < 3500.0 else 4)
		checkpoint = maxi(checkpoint, landing_checkpoint)
		_pulse(player - Vector2(0, 9))
		_save_game()


func _pulse(at: Vector2) -> void:
	effect_position = at
	effect_time = 0.65


func _respawn() -> void:
	player = Vector2(CHECKPOINTS[checkpoint], GROUND)
	facing = 1.0
	swing_progress = -1.0
	falling = false


func _save_game() -> void:
	var config := ConfigFile.new()
	config.set_value("werkhof", "checkpoint", checkpoint)
	config.set_value("werkhof", "done", done)
	config.save(SAVE_PATH)


func _load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	checkpoint = clampi(int(config.get_value("werkhof", "checkpoint", 0)), 0, CHECKPOINTS.size() - 1)
	done = bool(config.get_value("werkhof", "done", false))
	_restore_checkpoint()


func _restore_checkpoint() -> void:
	has_thread = checkpoint >= 1
	met_hero = has_thread
	gates = [checkpoint >= 2, checkpoint >= 3, checkpoint >= 4]
	fuses = [checkpoint >= 4, checkpoint >= 4, checkpoint >= 4]
	for index in gates.size():
		gate_progress[index] = float(gates[index])
	_respawn()


func _refresh_hud() -> void:
	var step_index := 0
	if met_hero:
		step_index = 1
	if has_thread:
		step_index = 2 if not gates[0] else 3
	if checkpoint >= 2:
		step_index = 4 if not gates[1] else 5
	if checkpoint >= 3:
		step_index = 6 if not gates[2] else 7
	if checkpoint >= 4:
		step_index = 8
	caption.text = HINTS[step_index]
	orb_label.text = "◆  Haftfaden" if has_thread else ""
	if checkpoint >= 3:
		orb_label.text += "     ★  %d/3" % fuses.count(true)
	action.modulate = Color.WHITE if marked >= 0 else Color(1, 1, 1, 0.6)


func _show_menu(finished: bool = false) -> void:
	if is_instance_valid(panel):
		return
	paused = true
	touches.clear()
	mouse_direction = 0
	panel = PanelContainer.new()
	panel.position = Vector2(364, 176)
	panel.size = Vector2(552, 340)
	panel.add_theme_stylebox_override("panel", _style(Color("#17283f"), Color("#70e1c4"), 32))
	ui.add_child(panel)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 13)
	panel.add_child(panel_body)
	var title := Label.new()
	title.text = "✓  Werkhof gerettet!" if finished else "MeiAnymen"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	panel_body.add_child(title)
	var summary := Label.new()
	summary.text = "Die Werkstatt hat wieder Strom." if finished else "Anymen und die Kraftkugeln  ·  " + str(ProjectSettings.get_setting("application/config/version"))
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_color_override("font_color", Color("#aadbd8"))
	panel_body.add_child(summary)
	if not finished:
		_menu_button("Weiterspielen", _close_menu)
		_menu_button("Ab Kontrollpunkt", _retry)
	_menu_button("Werkhof neu spielen", _restart)
	if OS.get_name() == "Android":
		updates.attach_controls(panel_body, _menu_button)


func _menu_button(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(0, 50)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", _style(Color("#2b4862"), Color("#567d96"), 14))
	button.pressed.connect(callback)
	panel_body.add_child(button)
	return button


func _close_menu() -> void:
	if is_instance_valid(panel):
		panel.queue_free()
		panel = null
	paused = false


func _retry() -> void:
	_restore_checkpoint()
	_close_menu()


func _restart() -> void:
	checkpoint = 0
	done = false
	_restore_checkpoint()
	_save_game()
	_close_menu()


func _draw() -> void:
	Art.backdrop(self, camera_x)
	draw_set_transform(Vector2(-camera_x, 0))
	Art.world(self, camera_x, clock, PLATFORMS, gate_progress, gates, TARGETS, marked)
	if camera_x < 625.0:
		Art.hero(self, Vector2(442, GROUND), clock, true, false, 1.0, false)
		if met_hero and not has_thread:
			Art.orb(self, Vector2(552, 468 + sin(clock * 5.0) * 7), clock, Art.MINT)
	for index in FUSES.size():
		if not fuses[index]:
			Art.orb(self, FUSES[index] + Vector2(0, sin(clock * 4.0 + index) * 6), clock, Art.GOLD)
	if swing_progress >= 0.0 or thread_flash > 0.0:
		Art.thread(self, player - Vector2(-12, 72), thread_anchor)
	Art.hero(self, player, clock, false, moving, facing, has_thread, swing_progress >= 0)
	if effect_time > 0.0:
		Art.spark(self, effect_position, 1.0 - effect_time / 0.65)
	draw_set_transform(Vector2.ZERO)
	Art.controls(self, marked >= 0)


