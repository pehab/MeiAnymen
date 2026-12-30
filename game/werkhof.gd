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
enum Power { NONE, THREAD, TITAN, FROST, VOLT, SHADOW, AERO, AQUA, CHRONOS }
const POWER_KEYS := [Vector2(942, 632), Vector2(1050, 632), Vector2(726, 632), Vector2(834, 632), Vector2(510, 632), Vector2(618, 632), Vector2(402, 632), Vector2(294, 632)]
var active_power := Power.NONE
var wrong_power := 0.0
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
var hall := preload("res://game/hall.gd").new()
var sound := preload("res://game/effects.gd").new()
var in_hall := false
var in_plant := false
const EscapeRun = preload("res://game/escape.gd")
var in_escape := false
const Factory = preload("res://game/factory.gd")
var in_factory := false
const Skyway = preload("res://game/skyway.gd")
var in_sky := false
const Gardens = preload("res://game/gardens.gd")
var gardens := Gardens.new()
var in_gardens := false
const Fortress = preload("res://game/fortress.gd")
var keep := Fortress.new()
var in_keep := false
const Temple = preload("res://game/temple.gd")
var temple := Temple.new()
var in_temple := false
const City = preload("res://game/city.gd")
const Patrol = preload("res://game/patrol.gd")
var release_direction := false
var hall_watch := Patrol.new(910,1110,4.0,Color("#5083ca"))
var plant_watch := Patrol.new(2710,2920,3.3,Color("#398f94"))
var gate_watch := Patrol.new(4530,4670,2.7,Color("#9a68ad"))
var editor := preload("res://game/editor.gd").new()
var editing := false
const Atlas = preload("res://game/atlas.gd")
var city := City.new()
var atlas := Atlas.new()
var in_city := false
var flood_best := 0.0
var flood_last := 0.0
var skyway := Skyway.new()
var sky_best := 0.0
var sky_last := 0.0
var factory := Factory.new()
var escape_run := EscapeRun.new()
var record_time := 0.0
var last_time := 0.0
var plant := preload("res://game/plant.gd").new()
var lives := 3
var best := 0
var secrets := 0
# Keep the three original heart bits compatible with existing saves.
const SECRET_BITS := [1,2,8,16,4,32,64,128,256,1536]
const SEALS := {
	2: [0,190,Power.FROST],
	3: [4,1540,Power.VOLT],
	5: [4,945,Power.THREAD],
	6: [1,160,Power.SHADOW],
	7: [1,925,Power.FROST],
	8: [2,140,Power.AQUA]
}
var stars := [0,0,0,0,0,0,0,0,0,0]
var lost_heart := false
var full_run := true
var location: Label
var recovery := 0.0


func _begin_rating() -> void:
	lost_heart = false
	full_run = true
	secrets &= ~SECRET_BITS[_world()]


func _rating() -> int:
	if lost_heart: return 1
	return 3 if secrets & SECRET_BITS[_world()] else 2


func _rate_world() -> void:
	if not full_run: return
	var index := _world()
	stars[index] = maxi(stars[index],_rating())


func _seal_visible() -> bool:
	var w := _world()
	if done or not SEALS.has(w) or secrets & SECRET_BITS[w]: return false
	if checkpoint != SEALS[w][0]: return false
	return w!=2 or plant.frost


func _near_seal() -> bool:
	return _seal_visible() and absf(player.x-SEALS[_world()][1])<=92


func _seal_ready() -> bool:
	return _near_seal() and active_power==SEALS[_world()][2]



func _ready() -> void:
	add_child(sound)
	_load_game()
	_build_ui()
	_refresh_hud()
	updates = Updates.new()
	add_child(updates)
	camera_x = _camera_target()
	if done or lives == 0:
		_show_menu(done)
	queue_redraw()


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	location = _label("FUNKELSTADT  /  WERKHOF", Vector2(38, 28), 21, Color("#f9e3b1"))
	location.add_theme_constant_override("outline_size", 8)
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


func _open_editor() -> void:
	if not editor.open():
		var warning := AcceptDialog.new()
		warning.dialog_text = "Die eigenen Level konnten nicht geladen werden."
		ui.add_child(warning)
		warning.close_requested.connect(warning.queue_free)
		warning.confirmed.connect(warning.queue_free)
		warning.popup_centered()
		return
	editing = true
	ui.visible = false
	queue_redraw()


func _input(event: InputEvent) -> void:
	if editing:
		editor.handle(event,self)
		if event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if paused or recovery > 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_E]:
			_use_power()
		elif event.keycode == KEY_1:
			_select_power(Power.THREAD)
		elif event.keycode == KEY_2:
			_select_power(Power.TITAN)
		elif event.keycode == KEY_3:
			_select_power(Power.FROST)
		elif event.keycode == KEY_4:
			_select_power(Power.VOLT)
		elif event.keycode == KEY_5:
			_select_power(Power.SHADOW)
		elif event.keycode == KEY_6:
			_select_power(Power.AERO)
		elif event.keycode == KEY_7:
			_select_power(Power.AQUA)
		elif event.keycode == KEY_8:
			_select_power(Power.CHRONOS)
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
		if editing and editor.share.peer.is_bound():
			if editor.share.state in [editor.share.PREVIEW,editor.share.REPLACE]:
				editor.share.stop()
			else:
				editor.share.menu("WLAN-Teilen angehalten. Starte es erneut.")
			queue_redraw()
		touches.clear()
		mouse_direction = 0
		if is_node_ready() and not paused and not falling:
			_show_menu()


func _handle_press(point: Vector2, index: int) -> void:
	if atlas.visible and point.y < 572:
		atlas.pick(point)
		return
	for i in POWER_KEYS.size():
		if point.distance_to(POWER_KEYS[i]) <= 53:
			_select_power([Power.THREAD, Power.TITAN, Power.FROST, Power.VOLT, Power.SHADOW, Power.AERO, Power.AQUA, Power.CHRONOS][i])
			return
	if point.distance_to(Vector2(1195, 632)) <= 67:
		_use_power()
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
	if editing:
		if editor.share.peer.is_bound():
			editor.share.update(delta,editor)
			queue_redraw()
		if editor.testing and not editor.won and editor.hearts>0:
			editor.ticks+=delta
			queue_redraw()
		return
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


func _world() -> int:
	if in_keep: return 9
	if in_temple: return 8
	if in_city: return 7
	if in_gardens: return 6
	if in_sky: return 5
	if in_factory: return 4
	if in_escape: return 3
	if in_plant: return 2
	if in_hall: return 1
	return 0


func _open_map() -> void:
	atlas.open(_world())
	recovery = 0
	_close_menu()
	_refresh_hud()
	queue_redraw()


func _start_world(index: int) -> void:
	if index < 0 or index >= Atlas.START.size() or Atlas.START[index] > best:
		return
	atlas.visible = false
	in_hall = index >= 1
	in_plant = index >= 2
	in_escape = index == 3
	in_factory = index >= 4
	in_sky = index == 5
	in_gardens = index == 6
	in_city = index == 7
	in_keep = index==9
	if in_keep:
		keep.mask = 0
		keep.phase = 0
	in_temple = index == 8
	temple = Temple.new()
	hall.strong = index >= 2
	plant = preload("res://game/plant.gd").new()
	plant.frost = index >= 3
	plant.volt = index >= 3
	factory = Factory.new()
	factory.shade = index >= 5
	factory.aero = index >= 5
	gardens = Gardens.new()
	escape_run = EscapeRun.new()
	skyway = Skyway.new()
	city = City.new()
	city.aqua = in_temple
	checkpoint = 4 if in_escape or in_sky else 0
	active_power = Power.NONE
	secrets = 0
	_begin_rating()
	lives = 3
	done = false
	falling = false
	recovery = 0
	effect_time = 0
	wrong_power = 0
	touches.clear()
	mouse_direction = 0
	_restore_checkpoint()
	_save_game()
	_close_menu()
	_refresh_hud()
	queue_redraw()


func _replay_flood() -> void:
	full_run = false
	done = false
	_respawn()
	_save_game()
	_close_menu()


func _enter_keep() -> void:
	in_temple = false
	in_keep = true
	keep.mask = 0
	keep.phase = 0
	active_power = Power.NONE
	checkpoint = 0
	done = false
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_temple() -> void:
	in_city = false
	in_temple = true
	temple = Temple.new()
	checkpoint = 0
	done = false
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_city() -> void:
	in_gardens = false
	in_city = true
	city = City.new()
	checkpoint = 0
	done = false
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_gardens() -> void:
	in_sky = false
	in_gardens = true
	done = false
	checkpoint = 0
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_sky() -> void:
	in_sky = true
	done = false
	touches.clear()
	mouse_direction = 0
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_factory() -> void:
	in_factory = true
	in_escape = false
	done = false
	checkpoint = 0
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _enter_escape() -> void:
	if not in_escape: _rate_world()
	in_escape = true
	done = false
	checkpoint = 4
	touches.clear()
	mouse_direction = 0
	_begin_rating()
	_respawn()
	_save_game()
	_close_menu()


func _camera_target() -> float:
	if in_keep: return clampf(player.x-380,0,7120) if keep.phase==3 else 0.0
	if in_temple: return 0.0
	if in_city:
		return clampf(player.x-395,0,5170) if checkpoint==5 else 0.0
	if in_gardens: return 0.0
	if in_sky: return clampf(player.x-355,0,7770)
	if in_factory:
		if checkpoint == 2 and factory.dials != factory.DIAL_GOAL:
			return clampf(player.x-530,2470,2850)
		if checkpoint == 3 and factory.samples != factory.SORTED:
			return clampf(player.x-530,3890,4240)
		return clampf(player.x-530,0,5840)
	if in_escape:
		return clampf(player.x - 380.0, 0.0, 6920.0)
	if in_plant:
		return clampf(player.x - 555.0, 0.0, 4770.0)
	return clampf(player.x - 420.0, 0.0, 3830.0 if in_hall else 3400.0)


func _enter_plant() -> void:
	_rate_world()
	in_plant = true
	checkpoint = 0
	_begin_rating()
	_respawn()
	_advance(0)


func _step(delta: float, direction: float) -> void:
	if paused:
		return
	if atlas.visible:
		atlas.step(delta,direction)
		_refresh_hud()
		queue_redraw()
		return
	if release_direction:
		release_direction = direction!=0
		direction = 0
	wrong_power = maxf(0, wrong_power - delta)
	moving = false
	if recovery > 0:
		recovery = maxf(0, recovery - delta)
	elif swing_progress >= 0.0:
		_move_swing(delta)
	elif falling:
		player.y += 690.0 * delta
		if player.y > 770.0:
			_respawn()
	elif in_keep:
		keep.step(self,delta,direction)
	elif in_temple:
		temple.step(self,delta,direction)
	elif in_city:
		city.step(self,delta,direction)
	elif in_gardens:
		gardens.step(self,delta,direction)
	elif in_sky:
		skyway.step(self,delta,direction)
	elif in_factory:
		factory.step(self,delta,direction)
	elif in_escape:
		escape_run.step(self, delta, direction)
	elif in_plant:
		plant.step(self, delta, direction)
	elif in_hall:
		hall.step(self, delta, direction)
	elif not done:
		_walk(delta, direction)
		_check_progress()
	var bit := 2 if in_hall else 1
	if not falling and player.x < 85 and _secret_visible():
		secrets |= bit
		lives += 1
		_pulse(player - Vector2(0, 100))
		_save_game()
	marked = _active_target()
	for index in gates.size():
		gate_progress[index] = move_toward(gate_progress[index], float(gates[index]), delta * 2.8)
	camera_x = lerpf(camera_x, _camera_target(), minf(delta * 6.0, 1.0))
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
	if not _on_platform(player.x):
		_fall()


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
		_rate_world()
		in_hall = true
		_begin_rating()
		_advance(0)
		_restore_checkpoint()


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


func _select_power(power: Power) -> void:
	if atlas.visible or paused or falling or recovery>0: return
	if in_keep:
		if not keep.owns(power): return
	else:
		if atlas.visible or (power == Power.AQUA and not city.aqua): return
		if power == Power.CHRONOS and not (in_temple and temple.unlocked): return
		if in_sky and skyway.flight >= 0: return
		if paused or falling or swing_progress >= 0 or recovery > 0 or not has_thread or (in_escape and escape_run.flight >= 0) or (in_factory and factory.glide >= 0):
			return
		if power == Power.TITAN and not (in_hall and hall.strong):
			return
		if power == Power.FROST and not (in_plant and plant.frost):
			return
		if power == Power.VOLT and not (in_plant and plant.volt):
			return
		if power == Power.SHADOW and not (in_factory and factory.shade):
			return
		if power == Power.AERO and not (in_factory and factory.aero):
			return
	active_power = power
	thread_flash = 0
	wrong_power = 0
	marked = _active_target()
	_save_game()
	_refresh_hud()
	queue_redraw()


func _active_target() -> int:
	if falling or done or recovery > 0:
		return -1
	if _seal_ready(): return 100
	if in_keep: return keep.target(self)
	if in_temple: return temple.target(self)
	if in_city: return city.target(self)
	if in_gardens: return gardens.target(self)
	if in_sky: return skyway.target(self)
	if in_factory:
		return factory.target(self)
	if in_escape:
		return escape_run.target(self)
	if in_plant:
		return plant.target(self)
	if in_hall:
		return hall.target(player.x, active_power == Power.TITAN) if active_power != Power.NONE else -1
	return _find_target() if active_power == Power.THREAD else -1


func _use_power() -> void:
	if atlas.visible:
		if atlas.position == atlas.selected and best >= Atlas.START[atlas.selected]:
			if atlas.confirm or done or lives == 0:
				_start_world(atlas.selected)
			else:
				atlas.confirm = true
				_refresh_hud()
		return
	if paused or falling or recovery > 0:
		return
	if _seal_ready():
		secrets |= SECRET_BITS[_world()]
		_pulse(player-Vector2(0,115))
		marked = _active_target()
		_save_game()
		_refresh_hud()
		queue_redraw()
		return
	if _active_target() < 0:
		if in_hall and not in_plant and hall.target(player.x, active_power != Power.TITAN) >= 0:
			wrong_power = 1.2
		return
	if in_keep:
		keep.use_power(self)
		return
	if in_temple:
		temple.use_power(self)
		return
	if in_city:
		city.use_power(self)
		return
	if in_gardens:
		gardens.use_power(self)
		return
	if in_sky:
		skyway.use_power(self)
		return
	if in_factory:
		factory.use_power(self)
		return
	if in_escape:
		escape_run.use_power(self)
		return
	if in_plant:
		plant.use_power(self)
		return
	if in_hall:
		hall.use_power(self)
		return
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
	sound.play_event("spark")
	effect_position = at
	effect_time = 0.65


func _secret_visible() -> bool:
	if in_plant:
		return false
	if in_hall:
		return checkpoint == 0 and hall.strong and (secrets & 2) == 0
	return checkpoint == 1 and (secrets & 1) == 0


func _advance(stage: int) -> void:
	checkpoint = stage
	if done: _rate_world()
	_save_game()
	_pulse(player - Vector2(0, 30))


func _fall() -> void:
	falling = true
	_lose_life()


func _lose_life(return_to_checkpoint: bool = true) -> void:
	lost_heart = true
	lives -= 1
	touches.clear()
	mouse_direction = 0
	sound.play_event("lost")
	_save_game()
	if lives == 0:
		_show_menu()
	elif return_to_checkpoint and not falling:
		_respawn()


func _respawn() -> void:
	release_direction = false
	if falling or (in_hall and not in_plant and player.x > 4350):
		recovery = 0.65
	if in_keep:
		keep.reset(self)
	elif in_temple:
		var learned := temple.unlocked
		temple = Temple.new()
		temple.restore(checkpoint,learned,done)
		player = Vector2(1150 if done else 130,GROUND)
	elif in_city:
		var unlocked := city.aqua or checkpoint > 0
		city = City.new()
		city.aqua = unlocked
		city.stage = checkpoint
		city.full = checkpoint == 3
		player = Vector2(City.FINISH if done else 130,GROUND)
		if done:
			city.elapsed = flood_last
			city.barrier = 5
	elif in_gardens:
		gardens.reset(checkpoint,done)
		player = Vector2(1150 if done else 130,GROUND)
	elif in_sky:
		skyway = Skyway.new()
		player = Vector2(Skyway.END if done else 150, GROUND)
		if done:
			skyway.elapsed = sky_last
			skyway.wall = true
			skyway.field = true
			skyway.floor_x = 8260
			skyway.smashed = true
		else:
			recovery = 0.45
	elif in_factory:
		factory.restore(checkpoint,done)
		player = Vector2(6830 if done else factory.STOPS[checkpoint],GROUND)
	elif in_escape:
		escape_run = EscapeRun.new()
		player = Vector2(escape_run.FINISH if done else 150, GROUND)
		if done:
			escape_run.elapsed = last_time
			escape_run.passed = true
		else:
			recovery = 0.45
	elif in_plant:
		plant.restore(checkpoint)
		player = Vector2(plant.STOPS[checkpoint], GROUND)
	else:
		if in_hall:
			hall.restore(checkpoint, hall.strong)
		player = Vector2(hall.STOPS[checkpoint] if in_hall else CHECKPOINTS[checkpoint], GROUND)
	camera_x = _camera_target()
	thread_flash = 0
	marked = -1
	facing = 1.0
	swing_progress = -1.0
	falling = false


func _save_game() -> void:
	var config := ConfigFile.new()
	best = maxi(best, _score())
	config.set_value("run","keep",in_keep)
	keep.save(config)
	config.set_value("run","temple",in_temple)
	config.set_value("run","chronos",in_temple and temple.unlocked)
	config.set_value("run","time_solved",in_temple and temple.solved)
	config.set_value("run","city",in_city)
	config.set_value("run","aqua",in_city and city.aqua)
	config.set_value("flood","best",flood_best)
	config.set_value("flood","last",flood_last)
	config.set_value("run","gardens",in_gardens)
	config.set_value("run","bloom",in_gardens and gardens.solved)
	config.set_value("run", "sky", in_sky)
	config.set_value("sky", "record", sky_best)
	config.set_value("sky", "last", sky_last)
	config.set_value("run", "factory", in_factory)
	config.set_value("run", "shade", factory.shade)
	config.set_value("run", "aero", factory.aero)
	config.set_value("run", "escape", in_escape)
	config.set_value("escape", "record", record_time)
	config.set_value("escape", "last", last_time)
	config.set_value("run", "plant", in_plant)
	config.set_value("run", "frost", plant.frost)
	config.set_value("run", "volt", plant.volt)
	config.set_value("run", "power", active_power)
	config.set_value("run", "titan", in_hall and hall.strong)
	config.set_value("run", "best", best)
	config.set_value("run", "hall", in_hall)
	config.set_value("run", "lives", lives)
	config.set_value("run", "secrets", secrets)
	config.set_value("ratings","stars",stars)
	config.set_value("ratings","lost",lost_heart)
	config.set_value("ratings","full",full_run)
	config.set_value("werkhof", "checkpoint", checkpoint)
	config.set_value("werkhof", "done", done)
	config.save(SAVE_PATH)


func _load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	checkpoint = clampi(int(config.get_value("werkhof", "checkpoint", 0)), 0, CHECKPOINTS.size() - 1)
	done = bool(config.get_value("werkhof", "done", false))
	in_hall = bool(config.get_value("run", "hall", false))
	in_plant = bool(config.get_value("run", "plant", false))
	record_time = float(config.get_value("escape", "record", 0.0))
	last_time = float(config.get_value("escape", "last", 0.0))
	in_escape = in_plant and bool(config.get_value("run", "escape", false))
	in_factory = in_plant and bool(config.get_value("run","factory",false))
	in_sky = in_factory and bool(config.get_value("run","sky",false))
	in_gardens = in_factory and bool(config.get_value("run","gardens",false))
	in_city = in_factory and bool(config.get_value("run","city",false))
	in_keep = in_factory and bool(config.get_value("run","keep",false))
	keep.load_state(config)
	in_temple = in_factory and bool(config.get_value("run","temple",false))
	temple = Temple.new()
	temple.unlocked = in_temple and (checkpoint>0 or bool(config.get_value("run","chronos",false)))
	city = City.new()
	city.aqua = in_temple
	if in_city:
		checkpoint = clampi(int(config.get_value("werkhof","checkpoint",0)),0,5)
		city.aqua = checkpoint > 0 or bool(config.get_value("run","aqua",false))
	flood_best = float(config.get_value("flood","best",0.0))
	flood_last = float(config.get_value("flood","last",0.0))
	sky_best = float(config.get_value("sky","record",0.0))
	sky_last = float(config.get_value("sky","last",0.0))
	factory = Factory.new()
	factory.shade = in_factory and (in_temple or in_city or in_gardens or checkpoint >= 1 or bool(config.get_value("run","shade",false)))
	factory.aero = in_factory and (in_temple or in_city or in_gardens or checkpoint >= 2 or bool(config.get_value("run","aero",false)))
	if done and in_plant and not in_escape and not in_factory:
		done = false
		in_escape = true
		checkpoint = 4
	if done and in_hall and not in_plant:
		in_plant = true
		done = false
		checkpoint = 0
	plant.frost = in_plant and (checkpoint >= 1 or bool(config.get_value("run", "frost", false)))
	plant.volt = in_plant and (checkpoint >= 2 or bool(config.get_value("run", "volt", false)))
	if done and not in_hall:
		in_hall = true
		done = false
		checkpoint = 0
	lives = clampi(int(config.get_value("run", "lives", 3)), 0, 6)
	secrets = int(config.get_value("run", "secrets", 0)) & 2047
	hall.strong = in_hall and (in_plant or checkpoint >= 1 or bool(config.get_value("run", "titan", false)))
	active_power = Power.NONE
	match config.get_value("run", "power", 0):
		Power.THREAD:
			if in_hall or checkpoint >= 1:
				active_power = Power.THREAD
		Power.TITAN:
			if hall.strong:
				active_power = Power.TITAN
		Power.FROST:
			if plant.frost:
				active_power = Power.FROST
		Power.VOLT:
			if plant.volt:
				active_power = Power.VOLT
		Power.SHADOW:
			if factory.shade:
				active_power = Power.SHADOW
		Power.AERO:
			if factory.aero:
				active_power = Power.AERO
		Power.CHRONOS:
			if temple.unlocked:
				active_power = Power.CHRONOS
		Power.AQUA:
			if city.aqua:
				active_power = Power.AQUA
	if in_keep:
		var selected := int(config.get_value("run","power",0))
		active_power = selected if keep.owns(selected) else Power.NONE
	best = maxi(_score(), int(config.get_value("run", "best", 0)))
	# Older runs have no reliable damage history.
	lost_heart = bool(config.get_value("ratings","lost",true))
	full_run = bool(config.get_value("ratings","full",true))
	var saved = config.get_value("ratings","stars",[])
	for i in stars.size():
		var finish: int = Atlas.START[i+1] if i+1<stars.size() else 50
		var minimum := 1 if best>=finish else 0
		stars[i] = clampi(int(saved[i]),minimum,3) if saved is Array and i<saved.size() else minimum
	_restore_checkpoint()
	if in_temple and config.get_value("run","time_solved",false):
		temple.restore(checkpoint,true,true)
	if in_gardens and config.get_value("run","bloom",false):
		gardens.reset(checkpoint,true)


func _restore_checkpoint() -> void:
	has_thread = in_hall or checkpoint >= 1
	met_hero = has_thread
	gates = [checkpoint >= 2, checkpoint >= 3, checkpoint >= 4]
	fuses = [checkpoint >= 4, checkpoint >= 4, checkpoint >= 4]
	for index in gates.size():
		gate_progress[index] = float(gates[index])
	_respawn()


func _score() -> int:
	if in_keep: return 50 if done else 38+keep.count()+keep.phase
	if in_temple: return 38 if done else 33+checkpoint
	if in_city: return 33 if done else 27+checkpoint
	if in_gardens: return 27 if done else 22+checkpoint
	if in_sky: return 22 if done else 21
	if in_factory:
		return 21 if done else 16+checkpoint
	if in_escape:
		return 16 if done else 15
	return (10 if in_plant else (5 if in_hall else 0)) + checkpoint


func _refresh_hud() -> void:
	if atlas.visible:
		var available: bool = best >= Atlas.START[atlas.selected]
		location.text = "WELTKARTE    ·    II   Zurück"
		caption.text = Atlas.NAMES[atlas.selected] + "    ·    %d / 3 Sterne" % stars[atlas.selected]
		orb_label.text = "Aktion startet diese Welt von vorn mit drei Herzen." if available else "Noch gesperrt. Schließe zuerst die vorige Welt ab."
		if atlas.confirm:
			orb_label.text = "Nochmal drücken ersetzt den aktuellen Lauf. II bricht ab."
		orb_label.modulate = Color.WHITE
		action.text = "✓" if atlas.confirm else ("→" if available else "×")
		action.modulate = Color.WHITE
		return
	location.text = "FUNKELSTADT  /  " + ("KRAFTWERK" if in_plant else ("MASCHINENHALLE" if in_hall else "WERKHOF"))
	action.modulate = Color.WHITE if marked >= 0 else Color(1, 1, 1, 0.6)
	action.text = "◎" if in_plant else "»" if in_hall and marked in [0,1] else ("«" if in_hall and marked == 2 else "◎")
	orb_label.text = ["", "Aktiv · Haftfaden", "Aktiv · Titankraft", "Aktiv · Frost", "Aktiv · Volt", "Aktiv · Schatten", "Aktiv · Aero","Aktiv · Aqua","Aktiv · Chronos"][active_power]
	orb_label.modulate = Art.GOLD if active_power == Power.TITAN else Color.WHITE
	if in_keep:
		location.text = "FESTUNG   ·   "+keep.title()
		caption.text = keep.hint(self)
		return
	if in_temple:
		location.text = "TEMPEL DER ZEIT   ·   %d / 5   ·   %s" % [checkpoint+1,Temple.NAMES[checkpoint]]
		caption.text = temple.hint()
		return
	if in_city:
		location.text = "VERSUNKENE STADT   ·   %d / 6   ·   %s" % [checkpoint+1,City.NAMES[checkpoint]]
		if checkpoint==5: location.text += "   %.1f s" % city.elapsed
		caption.text = city.hint(player.x)
		return
	if in_gardens:
		location.text = "SCHWEBENDE GÄRTEN   ·   %d / 5   ·   %s" % [checkpoint+1,Gardens.NAMES[checkpoint]]
		caption.text = gardens.hint()
		return
	if in_sky:
		location.text = "ÜBER DEN WOLKEN     ·     %.1f s" % maxf(0, EscapeRun.LIMIT-skyway.elapsed)
		if sky_best > 0:
			location.text += "     ·     Bestzeit %.2f s" % sky_best
		if marked == 3 and not skyway.in_reach():
			action.text = "!"
			action.modulate = Color("#c11c17")
		caption.text = skyway.hint(player.x)
		return
	if in_factory:
		location.text = "FUNKELSTADT  /  " + ("GEHEIMES LABOR" if checkpoint >= 3 else "FABRIK")
		caption.text = factory.hint(player.x)
		return
	if in_escape:
		location.text = "DIE FLUCHT     ·     %.1f s" % maxf(0, EscapeRun.LIMIT - escape_run.elapsed)
		if record_time > 0:
			location.text += "     ·     Bestzeit %.2f s" % record_time
		if marked == 2 and not escape_run.green():
			action.text = "!"
			action.modulate = Color("#c11c17")
		caption.text = escape_run.hint(player.x)
		return
	if release_direction:
		caption.text = "Entdeckt! Ein Herz weg. Lass die Taste los."
		return
	if has_thread and active_power == Power.NONE:
		caption.text = "Tippe unten auf eine Kraft, um sie zu aktivieren."
		return
	if in_plant:
		caption.text = plant.hint(player.x)
		if plant.lights[0]==plant.GOALS[0] and not plant_watch.hint(player.x).is_empty():
			caption.text = plant_watch.hint(player.x)
		if plant.gate and not gate_watch.hint(player.x).is_empty():
			caption.text = gate_watch.hint(player.x)
		return
	if in_hall:
		caption.text = "Hier klappt das nicht. Welche Kraft passt?" if wrong_power > 0 else hall.hint(player.x)
		if hall.boxes[0] and not hall_watch.hint(player.x).is_empty():
			caption.text = hall_watch.hint(player.x)
		return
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
	if checkpoint >= 3:
		orb_label.text += "     ★  %d/3" % fuses.count(true)
	action.modulate = Color.WHITE if marked >= 0 else Color(1, 1, 1, 0.6)


func _show_menu(finished: bool = false) -> void:
	if atlas.visible:
		atlas.visible = false
		finished = done
		_refresh_hud()
		queue_redraw()
	if is_instance_valid(panel) or (falling and lives > 0):
		return
	paused = true
	touches.clear()
	mouse_direction = 0
	panel = PanelContainer.new()
	panel.position = Vector2(364, 20 if finished else 46)
	panel.size = Vector2(552, 340)
	panel.add_theme_stylebox_override("panel", _style(Color("#17283f"), Color("#70e1c4"), 32))
	ui.add_child(panel)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 7)
	panel.add_child(panel_body)
	var title := Label.new()
	title.text = "Funkelstadt gerettet!" if finished else ("Abenteuer beendet" if lives == 0 else "MeiAnymen")
	if finished and in_keep:
		title.text = "Die Kräfte sind frei!"
	elif finished and in_temple:
		title.text = "Die Zeit läuft wieder!"
	elif finished and in_city:
		title.text = "Alle gerettet!"
	elif finished and in_gardens:
		title.text = "Die Gärten blühen!"
	elif finished and in_factory and not in_sky:
		title.text = "Wächter besiegt!"
	if finished and in_escape:
		title.text = "Flucht geschafft!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	panel_body.add_child(title)
	var summary := Label.new()
	var total := 0
	for rating in stars: total += rating
	summary.text = "Etappen  %d / 50     ·     Rekord  %d / 50     ·     Sterne  %d / 30" % [_score(),best,total]
	var found: bool = (secrets & SECRET_BITS[_world()]) != 0
	if full_run:
		summary.text += "\n%s   ·   %s   ·   Bestwert %d / 3" % ["Lauf %d / 3" % _rating() if finished else ("Max. 1 Stern" if lost_heart else "Ohne Verlust"), "Geheimnis gefunden" if found else "Geheimnis offen", stars[_world()]]
	else:
		summary.text += "\nFlutwelle im Training · keine neue Sternwertung"
	var gold := 24.0 if in_city else (Skyway.GOLD if in_sky else EscapeRun.GOLD)
	var silver := 30.0 if in_city else (Skyway.SILVER if in_sky else EscapeRun.SILVER)
	if finished and in_keep:
		summary.text += "\nFestungsflucht  %.2f s   ·   Bestzeit %.2f s" % [keep.last,keep.record]
	elif finished and (in_escape or in_sky or in_city):
		var seconds := flood_last if in_city else (sky_last if in_sky else last_time)
		var record := flood_best if in_city else (sky_best if in_sky else record_time)
		var badge := Control.new()
		badge.custom_minimum_size = Vector2(0,62)
		badge.draw.connect(EscapeRun.draw_medal.bind(badge,seconds,gold,silver))
		panel_body.add_child(badge)
		summary.text += "\n%s  ·  %.2f s     ·     Bestzeit %.2f s" % [EscapeRun.medal(seconds,gold,silver), seconds, record]
	elif (in_escape or in_sky) and lives > 0:
		summary.text += "\nGold bis %d s   ·   Silber bis %d s   ·   Bronze bis 45 s" % [gold,silver]
	if in_city and checkpoint==5 and not finished and lives>0:
		summary.text += "\nGold bis 24 s   ·   Silber bis 30 s   ·   Bronze für die Rettung"
	if lives == 0:
		if in_city and not city.reason.is_empty():
			summary.text += "\n" + city.reason
		if in_sky and not skyway.reason.is_empty():
			summary.text += "\n" + skyway.reason
		if in_escape and not escape_run.reason.is_empty():
			summary.text += "\n" + escape_run.reason
		summary.text += "\nAlle Herzen verbraucht. Die Welt beginnt von vorn."
	elif not finished:
		summary.text += "\nVersion " + str(ProjectSettings.get_setting("application/config/version"))
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_color_override("font_color", Color("#aadbd8"))
	panel_body.add_child(summary)
	if not finished and lives > 0:
		_menu_button("Weiterspielen", _close_menu)
		if not in_escape and not in_sky and not (in_city and checkpoint==5) and not (in_keep and keep.phase==3):
			_menu_button("Ab Kontrollpunkt", _retry)
	if finished and in_sky:
		_menu_button("Zu den schwebenden Gärten", _enter_gardens)
	if finished and in_city:
		_menu_button("Zum Tempel der Zeit", _enter_temple)
		_menu_button("Flutwelle wiederholen", _replay_flood)
	elif finished and in_temple:
		_menu_button("Zur Festung des Kraftdiebs", _enter_keep)
		_menu_button("Tempel erneut spielen", _start_world.bind(8))
	elif finished and in_keep:
		_menu_button("Festung erneut spielen", _start_world.bind(9))
	elif finished and in_gardens:
		_menu_button("Zur versunkenen Stadt", _enter_city)
	elif finished and in_factory:
		_menu_button("Wolkenlauf wiederholen" if in_sky else "Weiter über die Wolken", _enter_sky)
	if finished and in_escape:
		_menu_button("Weiter zur Fabrik", _enter_factory)
		_menu_button("Flucht noch einmal", _enter_escape)
	if lives == 0:
		_menu_button("Welt neu starten", _start_world.bind(_world()))
	_menu_button("Weltkarte", _open_map)
	_menu_button("Level-Editor", _open_editor)
	if _world()==0 and lives>0:
		_menu_button("Werkhof neu starten", _restart)
	if OS.get_name() == "Android":
		updates.attach_controls(panel_body, _menu_button)


func _menu_button(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(0, 50)
	button.add_theme_font_size_override("font_size", 20)
	var style := _style(Color("#2b4862"), Color("#567d96"), 14)
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	button.add_theme_stylebox_override("normal",style)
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
	if in_temple: _save_game()
	_close_menu()


func _restart() -> void:
	_start_world(0)


func _draw() -> void:
	if editing:
		editor.draw(self)
		return
	if atlas.visible:
		atlas.draw(self)
		return
	if in_keep:
		draw_set_transform(Vector2(-camera_x,0))
		keep.draw(self)
	elif in_temple:
		temple.draw(self)
	elif in_city:
		city.draw(self)
	elif in_gardens:
		gardens.draw(self)
	elif in_sky:
		skyway.draw(self)
	elif in_factory:
		draw_set_transform(Vector2(-camera_x,0))
		factory.draw(self)
	elif in_escape:
		escape_run.draw(self)
	elif in_plant:
		draw_set_transform(Vector2(-camera_x, 0))
		plant.draw(self)
		plant_watch.draw(self)
		gate_watch.draw(self)
	elif in_hall:
		draw_set_transform(Vector2(-camera_x, 0))
		hall.draw(self)
		hall_watch.draw(self)
	else:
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
	if _seal_visible():
		var seal: Array = SEALS[_world()]
		var spot := Vector2(seal[1],325+sin(clock*3)*6)
		draw_arc(spot,28,0,TAU,32,Art.GOLD if _near_seal() else Color(1,1,1,0.32),3)
		Atlas.star(self,spot,21,Art.GOLD if _seal_ready() else Color(1,1,1,0.55))
		if _near_seal():
			_draw_power(spot-Vector2(0,94),seal[2],Art.GOLD,true)
	if _secret_visible():
		_heart(Vector2(62, 450 + 6*sin(clock*4)), Art.GOLD)
	var swinging := swing_progress >= 0.0 or (in_escape and escape_run.flight >= 0) or (in_sky and skyway.flight >= 0 and skyway.route == 1)
	if swinging or thread_flash > 0.0:
		Art.thread(self, player - Vector2(-12, 72), thread_anchor)
	Art.hero(self, player, clock, false, moving, facing, active_power == Power.THREAD, swinging)
	if effect_time > 0.0:
		Art.spark(self, effect_position, 1.0 - effect_time / 0.65)
	draw_set_transform(Vector2.ZERO)
	if (in_factory and factory.glide >= 0) or (in_sky and skyway.flight >= 0 and not swinging):
		for i in 3:
			draw_line(player-Vector2(camera_x+28,20+i*15),player-Vector2(camera_x+75+i*12,20+i*15),Factory.AIR,4)
	Art.controls(self, marked >= 0)
	if in_keep:
		for k in range(1,9):
			if keep.owns(k): _draw_power(POWER_KEYS[k-1],k,Fortress.COLORS[k])
	else:
		if has_thread:
			_draw_power(POWER_KEYS[0], Power.THREAD, Art.MINT)
		if in_hall and hall.strong:
			_draw_power(POWER_KEYS[1], Power.TITAN, Art.GOLD)

		if in_plant and plant.frost:
			_draw_power(POWER_KEYS[2], Power.FROST, plant.ICE)
		if in_plant and plant.volt:
			_draw_power(POWER_KEYS[3], Power.VOLT, plant.VOLT)

		if in_factory and factory.shade:
			_draw_power(POWER_KEYS[4],Power.SHADOW,Factory.SHADE)
		if in_factory and factory.aero:
			_draw_power(POWER_KEYS[5],Power.AERO,Factory.AIR)
		if in_temple and temple.unlocked:
			_draw_power(POWER_KEYS[7],Power.CHRONOS,Temple.TIME)
		if city.aqua:
			_draw_power(POWER_KEYS[6],Power.AQUA,City.BLUE)
	for i in maxi(3, lives):
		_heart(Vector2(1115 - i*44, 53), Color("#ff667b") if i < lives else Art.SLATE)
	if recovery > 0:
		draw_rect(Rect2(Vector2.ZERO, FRAME), Color(1,0.2,0.1,recovery*0.25))


func _heart(p: Vector2, color: Color) -> void:
	for size in [1.2, 1.0]:
		var fill := Art.INK if size > 1 else color
		for side in [-1,1]:
			draw_circle(p + Vector2(7*side,-4)*size, 9.5*size, fill)
		Art._poly(self, [p + Vector2(-15,1)*size, p + Vector2(15,1)*size, p + Vector2(0,17)*size], fill)
	draw_circle(p + Vector2(-8,-7), 3, Color.WHITE)

func _draw_power(center: Vector2, power: Power, color: Color, clue: bool = false) -> void:
	var chosen := clue or active_power == power
	var ink := Art.INK if chosen else color
	draw_circle(center, 53, Art.INK)
	draw_circle(center, 49, Color.WHITE if chosen else color.darkened(0.35))
	draw_circle(center, 46, color if chosen else Art.SLATE)
	if chosen and not clue:
		Art._poly(self, [center + Vector2(-10,-68), center + Vector2(10,-68), center + Vector2(0,-55)], Color.WHITE)
	if power == Power.THREAD:
		draw_arc(center + Vector2(6,-14), 13, 0, TAU, 30, ink, 5, true)
		draw_line(center + Vector2(-4,-5), center + Vector2(-18,10), ink, 5, true)
	elif power == Power.FROST:
		var hub := center - Vector2(0,11)
		for i in 6:
			var ray := Vector2.from_angle(i*TAU/6)
			draw_line(hub, hub+ray*20, ink, 4)
			draw_circle(hub+ray*16, 3.5, ink)
	elif power == Power.CHRONOS:
		var dial := center-Vector2(0,11)
		draw_arc(dial,19,0,TAU,32,ink,4)
		draw_line(dial,dial+Vector2(0,-14),ink,4)
		draw_line(dial,dial+Vector2(10,4),ink,4)
	elif power == Power.AQUA:
		draw_circle(center-Vector2(0,6),13,ink)
		Art._poly(self,[center+Vector2(-12,-11),center+Vector2(0,-32),center+Vector2(12,-11)],ink)
	elif power == Power.SHADOW:
		for i in 3:
			draw_line(center+Vector2(-13+i*13,-30),center+Vector2(-13+i*13,5),ink,6)
	elif power == Power.AERO:
		for i in 3:
			var p := center + Vector2(13-8*abs(i-1),-26+i*14)
			draw_line(Vector2(center.x-21,p.y),p,ink,4)
			draw_arc(p-Vector2(0,5),5,-PI/2,PI/2,12,ink,4)
	elif power == Power.VOLT:
		plant._bolt(self,center-Vector2(0,12),ink)
	else:
		for side in [-1,1]:
			draw_line(center + Vector2(side*16,-21), center + Vector2(side*16,1), ink, 9)
		draw_line(center + Vector2(-25,-10), center + Vector2(25,-10), ink, 6)
	var label: String = ["", "Faden", "Titan", "Frost", "Volt", "Schatten", "Aero", "Aqua", "Chronos"][power]
	draw_string(ThemeDB.fallback_font, center + Vector2(-42,29), label, HORIZONTAL_ALIGNMENT_CENTER, 84, 18, ink)
