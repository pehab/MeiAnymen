extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := preload("res://game/werkhof.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	_expect(game.checkpoint == 0, "Start at initial checkpoint")
	game._start_world(7)
	_expect(game._world()==0 and not game.city.aqua,"City starts locked")
	_walk_to(game, 560.0)
	_expect(game.has_thread, "A force orb is collected by contact")
	_walk_to(game, 990.0)
	game._use_power()
	game._handle_press(game.POWER_KEYS[1], 0)
	await process_frame
	_expect(not game.gates[0] and game.active_power == game.Power.NONE, "Pickup and locked button never auto-select")
	game._handle_press(game.POWER_KEYS[0], 0)
	_expect(game.marked == 0, "First lever is marked at the barrier")
	game._use_power()
	_walk_to(game, 1260.1)
	for frame in 44:
		game._step(1.0 / 60.0, 0)
	_expect(game.player.x == 640.0, "A fall returns to the orb checkpoint")
	_walk_to(game, 1140.0)
	_swing(game, 1)
	_expect(game.checkpoint == 2, "First landing is saved")
	_walk_to(game, 2130.0)
	_expect(game.marked == 2, "Second lever is marked at the barrier")
	game._use_power()
	_walk_to(game, 2260.0)
	_swing(game, 3)
	_walk_to(game, 3600.0)
	_expect(game.fuses.count(true) == 3, "All three fuses collected")
	_swing(game, 4)
	for i in 100:
		if game.in_hall:
			break
		game._step(1.0 / 60.0, 1)
	_expect(game.stars[0]==1 and not game.lost_heart,"Damage belongs to previous world")
	_expect(game.in_hall and game.lives == 2, "Hall keeps remaining lives")
	await process_frame
	await process_frame
	_walk_to(game, 500)
	_expect(game.hall.strong, "Titan grants strength")
	_back_to(game, 70)
	_expect(game.lives == 3, "Secret heart behind Titan")
	game._load_game()
	_walk_to(game, 500)
	_back_to(game, 70)
	_expect(game.lives == 3, "Secret cannot be farmed")
	_walk_to(game, 615)
	game._use_power()
	_expect(not game.hall.boxes[0] and game.active_power == game.Power.THREAD, "Thread cannot push")
	game._handle_press(game.POWER_KEYS[1], 0)
	await process_frame
	game._load_game()
	_expect(game.active_power == game.Power.TITAN and not game.hall.boxes[0], "Selection persists without solving the box")
	_walk_to(game, 615)
	game._use_power()
	await _pass_guard(game,game.hall_watch)
	_walk_to(game, 1280)
	game._use_power()
	_expect(game.hall.mistake == 0 and game.lives == 3 and game.marked == -1, "Titan cannot operate switches")
	game._select_power(game.Power.THREAD)
	game._use_power()
	_expect(game.hall.progress == 0 and game.lives == 3, "Wrong sequence is reversible")
	_walk_to(game, 1540)
	game._use_power()
	_back_to(game, 1280)
	game._use_power()
	_walk_to(game, 1800)
	game._use_power()
	_walk_to(game, 2390)
	_expect(game.checkpoint == 2, "Correct sequence opens the gate")
	for i in 300:
		if game.hall.ferry() < 2512:
			break
		game._step(1.0/60, 0)
	_walk_to(game, 2500)
	for i in 150:
		if game.hall.ferry() > 2928:
			break
		game._step(1.0/60, 0)
	_walk_to(game, 3370)
	game._select_power(game.Power.TITAN)
	game._use_power()
	_walk_to(game, 3780)
	_walk_to(game, 4010)
	_expect(game.player.x == 3990, "One plate is insufficient")
	_back_to(game, 3780)
	game._use_power()
	_walk_to(game, 4300)
	_expect(game.checkpoint == 4 and game.lives == 3, "Ferry and both plates solved")
	game.hall.time = 2.9
	for i in 25:
		game._step(1.0 / 60.0, 1)
	_expect(game.lives == 2 and game.player.x == 4140, "Press loses one life")
	for i in 200:
		game._step(1.0/60, 1)
		if game.in_plant:
			break
	_expect(game.in_plant and game.lives == 2, "Hall leads to plant")
	game._select_power(game.Power.VOLT)
	_expect(game.active_power == game.Power.TITAN, "Volt starts locked")
	_walk_to(game, 540)
	game._use_power()
	_expect(not game.plant.bridge and game.plant.frost, "Frost needs manual selection")
	_back_to(game,190)
	game._use_power()
	_expect(not (game.secrets & 8),"Wrong power cannot reveal a seal")
	_seal(game,190,game.Power.FROST)
	_walk_to(game,540)
	game._handle_press(game.POWER_KEYS[2], 0)
	game._use_power()
	_walk_to(game, 1550)
	game._use_power()
	_expect(game.plant.volt and not game.plant.powered, "Frost cannot power the gate")
	game._handle_press(game.POWER_KEYS[3], 0)
	game._use_power()
	_walk_to(game, 2020)
	await process_frame
	await process_frame
	game._use_power()
	_expect(game.plant.lights[0] == 3, "Switch also toggles its neighbour")
	game._use_power()
	_expect(game.plant.lights[0] == 0 and game.lives == 2, "Free undo")
	game._use_power()
	_walk_to(game, 2542)
	game._use_power()
	await _pass_guard(game,game.plant_watch)
	_walk_to(game, 3590)
	game._select_power(game.Power.FROST)
	game._use_power()
	_expect(game.checkpoint == 3 and not game.plant.frozen, "Live water cannot be frozen")
	_walk_to(game, 3690)
	for frame in 70:
		game._step(1.0/60,0)
	_expect(game.lives == 1 and game.player.x == 3120, "One heart lost at the live pool")
	game._load_game()
	_expect(game.plant.lights[0] == 15 and game.active_power == game.Power.FROST, "Checkpoint restores circuit and power")
	_walk_to(game, 3290)
	game._select_power(game.Power.THREAD)
	game._use_power()
	_walk_to(game, 3520)
	game._select_power(game.Power.TITAN)
	game._use_power()
	_expect(not game.plant.battery, "Battery needs ice")
	game._select_power(game.Power.FROST)
	game._use_power()
	game._select_power(game.Power.TITAN)
	game._use_power()
	_walk_to(game, 4340)
	await process_frame
	game._select_power(game.Power.VOLT)
	game._use_power()
	await _pass_guard(game,game.gate_watch)
	_walk_to(game, 4850)
	_expect(game.checkpoint == 4 and game.plant.gate, "All four powers required")
	for i in [1,2,3]:
		_walk_to(game, 4850 + 174*i)
		game._use_power()
	_expect(game.plant.lights[1] == 5, "Final pattern matched")
	for i in 150:
		game._step(1.0/60,1)
		if game.in_escape:
			break
	_expect(game.in_escape and not game.done and game.lives == 1, "Plant opens speed level")
	for i in 120:
		game._step(1.0/60,0)
	_expect(game.escape_run.elapsed == 0, "Clock waits until first movement")
	await process_frame
	await process_frame
	_race(game,false)
	_expect(game.done and game.paused and game.EscapeRun.medal(game.last_time) == "Silber", "Bridge finish")
	_expect(game.stars[3]==2,"Clean finish without secret")
	var safe_time: float = game.last_time
	game._enter_escape()
	_race(game,true)
	_expect(game.done and game.last_time < safe_time and game.EscapeRun.medal(game.last_time) == "Gold", "Shortcut earns gold")
	_expect(game.stars[3]==3,"Clean finish with seal")
	_expect(game.record_time == game.last_time, "Record improves")
	_expect(game.EscapeRun.medal(45) == "Bronze" and game.EscapeRun.medal(45.1) == "", "Deadline")
	await process_frame

	var saved := ConfigFile.new()
	_expect(saved.load(game.SAVE_PATH) == OK, "Progress is readable")
	_expect(saved.get_value("werkhof", "checkpoint", -1) == 4, "Final checkpoint is saved")
	_expect(saved.get_value("werkhof", "done", false), "Chapter completion is saved")

	var updates: Node = game.updates
	updates._accept_release({"tag_name": "v1.2.0"})
	_expect(updates.state == "idle", "Current release is not offered")
	updates._accept_release({"tag_name": "v1.3.0-nightly"})
	_expect(updates.state == "idle", "Non-release tags are rejected")
	updates._accept_release({"tag_name": "v1.2.1", "assets": [{"name": "MeiAnymen.apk", "size": 123}]})
	_expect(updates.state == "available", "A newer release with the APK is offered")
	game._enter_escape()
	game.lives = 5
	_walk_to(game, 800)
	game._show_menu()
	var before: float = game.escape_run.elapsed
	game._step(2,1)
	_expect(game.escape_run.elapsed == before, "Pause freezes timer")
	game._close_menu()
	game._select_power(game.Power.TITAN)
	game._use_power()
	for i in 240:
		game._step(1.0/60,1)
		if game.lives < 5: break
	_expect(game.lives == 4 and game.player.x == 150, "Falling load costs one heart")
	game.recovery = 0
	game.escape_run.elapsed = 45
	game._step(1.0/60,0)
	_expect(game.lives == 3 and game.escape_run.elapsed == 0, "Timeout resets race")
	game.recovery = 0
	game.player.x = 3170
	game.escape_run.elapsed = 3
	game.escape_run.broken = true
	game.escape_run.ice = true
	game._select_power(game.Power.THREAD)
	game._use_power()
	_expect(game.lives == 2, "Red hook costs one heart")
	game.recovery = 0
	game.player.x = 4710
	game.escape_run.elapsed = 16
	game.escape_run.broken = true
	game.escape_run.ice = true
	game.escape_run.safe = true
	for i in 80:
		game._step(1.0/60,0)
	_expect(game.lives == 1, "Bridge collapses under idle player")
	game.recovery = 0
	game.player.x = 6160
	game.escape_run.elapsed = 20
	game.escape_run.broken = true
	game.escape_run.ice = true
	game.escape_run.safe = true
	game._select_power(game.Power.VOLT)
	game._use_power()
	for frame in 240:
		game._step(1.0/60,0)
	_walk_to(game,6850)
	_expect(game.player.x == 6850 and game.escape_run.door == 0, "Door closes")
	_back_to(game,6160)
	game._use_power()
	_walk_to(game,7100)
	_expect(game.escape_run.passed and game.lives == 1, "Late player can return and reopen")
	game.escape_run.elapsed = 45
	game._step(1.0/60,0)
	_expect(game.lives == 0 and game.paused and not game.done, "Final heart ends the adventure")
	game._restart()
	game._load_game()
	_expect(game.record_time > 0 and not game.in_escape, "Best time survives restart")
	_walk_to(game, 560)
	_back_to(game, 65)
	_expect(game.lives == 4, "Hidden workshop heart")
	_walk_to(game, 990)
	game._select_power(game.Power.THREAD)
	game._use_power()
	for attempt in 4:
		_walk_to(game, 1261)
		for frame in 70:
			game._step(1.0/60, 0)
	_expect(game.lives == 0 and game.paused, "Last heart ends the run")
	game._load_game()
	_expect(game.lives == 0, "No free continue after relaunch")
	game._restart()
	_expect(game.best == 16 and game.lives == 3 and game.checkpoint == 0 and not game.in_hall and game.secrets == 0, "Only record survives")
	saved.erase_section_key("run", "escape")
	saved.erase_section("escape")
	saved.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.in_escape and not game.done and game.plant.volt, "0.3.0 completion starts escape")
	saved.erase_section_key("run", "plant")
	saved.erase_section_key("run", "volt")
	saved.erase_section_key("run", "frost")
	saved.set_value("run", "power", game.Power.TITAN)
	saved.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.in_plant and game.checkpoint == 0 and not game.done and not game.plant.volt, "0.2.1 completion starts plant")
	saved.erase_section("run")
	saved.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.in_hall and game.checkpoint == 0 and not game.done, "Old completion opens hall")
	saved.set_value("run","plant",true)
	saved.set_value("run","hall",true)
	saved.set_value("run","escape",true)
	saved.set_value("run","lives",1)
	saved.set_value("run","power",game.Power.VOLT)
	saved.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.in_escape and game.done and not game.in_factory,"0.4.0 completion still shows escape results")
	game._enter_factory()
	game._select_power(game.Power.AERO)
	_expect(game.active_power == game.Power.VOLT,"New powers start locked")
	_walk_to(game,450)
	_back_to(game,185)
	game._select_power(game.Power.THREAD)
	game._use_power()
	game._use_power()
	_expect(game.lives == 2 and game.secrets == 4,"Secret grants exactly one heart")
	_walk_to(game,750)
	game._use_power()
	_expect(not game.factory.phased,"Thread cannot cross a phase wall")
	game._handle_press(game.POWER_KEYS[4],0)
	game._use_power()
	_walk_to(game,1670)
	_expect(game.factory.aero and game.active_power == game.Power.SHADOW,"Aero pickup keeps selected power")
	game._handle_press(game.POWER_KEYS[5],0)
	game._use_power()
	_walk_to(game,1900)
	game._use_power()
	await process_frame
	await process_frame
	for i in 95:
		game._step(1.0/60,0)
	_expect(game.player.x == 2670 and not game.factory.ice,"Air route")
	game._load_game()
	_expect(game.checkpoint == 1 and game.active_power == game.Power.AERO,"Reload keeps Aero")
	_walk_to(game,1920)
	game._select_power(game.Power.TITAN)
	game._use_power()
	_walk_to(game,2090)
	for i in 70:
		game._step(1.0/60,0)
	_expect(game.lives == 1 and not game.factory.clear,"Unfrozen canal resets puzzle")
	_walk_to(game,1920)
	game._use_power()
	game._select_power(game.Power.FROST)
	game._use_power()
	_walk_to(game,3030)
	_expect(game.checkpoint == 2 and game.factory.ice,"Ice route")
	game._select_power(game.Power.AERO)
	game._use_power()
	game._use_power()
	_walk_to(game,3290)
	game._use_power()
	_expect(game.factory.dials == [2,3,1],"Linked dials")
	_walk_to(game,4510)
	game._select_power(game.Power.THREAD)
	for i in [2,1,0,2,1]:
		var station: int = 4510 + 220*i
		if game.player.x < station:
			_walk_to(game,station)
		else:
			_back_to(game,station)
		game._use_power()
	_expect(game.factory.samples == [1,2,3,4],"Sample sorting")
	_walk_to(game,6060)
	await process_frame
	await process_frame
	for power in [1,5,4,6]:
		game._select_power(power)
		game._use_power()
	_expect(game.factory.round_index == 1 and game.factory.matched == 0 and game.lives == 1,"Wrong order only resets current phase")
	for power in [1,3,2,6,4,2,5,3,6]:
		game._select_power(power)
		game._use_power()
	_walk_to(game,6840)
	_expect(game.done and game.paused and game.best == 21,"Guardian solved")
	game._load_game()
	_expect(game.in_factory and game.done and game.best == 21,"Factory completion persists")
	var old_record: float = game.record_time
	game._enter_sky()
	for i in 90:
		game._step(1.0/60,0)
	_expect(game.skyway.elapsed == 0,"Clock starts only on movement")
	await process_frame
	await process_frame
	_sky_route(game,false)
	_expect(game.done and game.paused and game.sky_best > 0, "Ice route reaches the airship")
	_expect(game.EscapeRun.medal(game.sky_last,game.Skyway.GOLD,game.Skyway.SILVER) == "Silber","Ice test earns silver")
	var ice_time: float = game.sky_last
	game._enter_sky()
	_sky_route(game,true)
	_expect(game.done and game.sky_last < ice_time and game.sky_best == game.sky_last,"Hook gives a faster finish")
	_expect(game.EscapeRun.medal(game.sky_last,game.Skyway.GOLD,game.Skyway.SILVER) == "Gold","Shortcut test earns gold")
	game._load_game()
	_expect(game.done and game.in_sky and game.sky_best > 0 and game.record_time == old_record,"Independent records survive reload")
	var previous := ConfigFile.new()
	previous.load(game.SAVE_PATH)
	previous.erase_section_key("run","gardens")
	previous.erase_section_key("run","bloom")
	previous.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.in_sky and game.done and not game.in_gardens, "0.6.0 save keeps medal screen")
	await _garden_test(game)
	previous.save(game.SAVE_PATH)
	game._load_game()
	game._enter_sky()
	game.lives = 3
	_walk_to(game,650)
	game._show_menu()
	var frozen_time: float = game.skyway.elapsed
	game._step(5,1)
	_expect(game.skyway.elapsed == frozen_time,"Sky clock pauses")
	game._close_menu()
	game.skyway.wall = true
	game.player.x = 1330
	game.skyway.elapsed = 3
	game._select_power(game.Power.AERO)
	game._use_power()
	_expect(game.player.x < 1330 and game.lives == 3,"Headwind pushes back without damage")
	game.skyway.smashed = true
	game.skyway.floor_x = 4550
	game.player.x = 5650
	game._select_power(game.Power.VOLT)
	game._use_power()
	_walk_to(game,6300)
	for frame in 180:
		game._step(1.0/60,0)
	game._select_power(game.Power.SHADOW)
	game._use_power()
	_expect(not game.skyway.field,"Expired generator locks barrier")
	_back_to(game,5650)
	game._select_power(game.Power.VOLT)
	game._use_power()
	_walk_to(game,6300)
	game._select_power(game.Power.SHADOW)
	game._use_power()
	_expect(game.skyway.field,"Recharge opens another chance")
	game.skyway.elapsed = 45
	game._step(1.0/60,1)
	_expect(game.lives == 2 and game.player.x == 150 and game.skyway.elapsed == 0,"Timeout loses one heart")
	game.recovery = 0
	game.player.x = 2910
	game.skyway.elapsed = 8
	game._select_power(game.Power.THREAD)
	_expect(not game.skyway.in_reach(),"Hook out of reach")
	game._use_power()
	_expect(game.lives == 1 and game.skyway.elapsed == 0,"Missed shortcut resets run")
	game._restart()
	_expect(not game.in_sky and game.sky_best > 0,"New adventure keeps sky record")
	_expect(not game.in_factory and not game.factory.aero and game.best == 22,"New runs reset abilities")
	await _guard_damage_test(game)
	await _editor_test(game)
	game.sound.stop()
	await create_timer(0.35).timeout
	print("Adventure test failures: ", failures)
	quit(0 if failures == 0 else 1)


func _back_to(game: Node, x: float) -> void:
	for frame in 300:
		if game.player.x <= x:
			return
		game._step(1.0/60, -1)


func _walk_to(game: Node, x: float) -> void:
	for frame in 600:
		if game.player.x >= x or game.done or game.falling:
			return
		game._step(1.0 / 60.0, 1)


func _swing(game: Node, target: int) -> void:
	_expect(game.marked == target, "The expected hook is marked")
	game._use_power()
	for frame in 60:
		game._step(1.0 / 60.0, 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _race(game: Node, shortcut: bool) -> void:
	_walk_to(game, 760)
	game._select_power(game.Power.TITAN)
	game._use_power()
	if shortcut: _seal(game,1540,game.Power.VOLT)
	_walk_to(game, 1630)
	for i in 140:
		if game.escape_run.drop >= 2.25: break
		game._step(1.0/60,0)
	_walk_to(game, 2200)
	game._select_power(game.Power.FROST)
	game._use_power()
	_walk_to(game, 3150)
	game._select_power(game.Power.THREAD if shortcut else game.Power.VOLT)
	for i in 100:
		if not shortcut or game.escape_run.green(): break
		game._step(1.0/60,0)
	game._use_power()
	_walk_to(game, 5000)
	_walk_to(game, 6160)
	game._select_power(game.Power.VOLT)
	game._use_power()
	_walk_to(game, 7800)
	print("Shortcut ", shortcut, " time ", game.last_time, " x ", game.player.x)

func _sky_route(game: Node, shortcut: bool) -> void:
	_walk_to(game,650)
	game._select_power(game.Power.SHADOW)
	game._use_power()
	if shortcut: _seal(game,945,game.Power.THREAD)
	_walk_to(game,1340)
	game._select_power(game.Power.AERO)
	for i in 100:
		if game.skyway.tailwind(): break
		game._step(1.0/60,0)
	game._use_power()
	_walk_to(game,2890)
	game._select_power(game.Power.THREAD if shortcut else game.Power.FROST)
	for i in 130:
		if not shortcut or game.skyway.in_reach(): break
		game._step(1.0/60,0)
	game._use_power()
	_walk_to(game,5000)
	game._select_power(game.Power.TITAN)
	game._use_power()
	_walk_to(game,5620)
	game._select_power(game.Power.VOLT)
	game._use_power()
	_walk_to(game,6370)
	game._select_power(game.Power.SHADOW)
	game._use_power()
	_walk_to(game,7240)
	game._select_power(game.Power.AERO)
	for i in 100:
		if game.skyway.tailwind(): break
		game._step(1.0/60,0)
	game._use_power()
	_walk_to(game,8660)
	print("Sky shortcut ",shortcut," time ",game.sky_last," x ",game.player.x)

func _garden_action(game: Node, x: int, power: int) -> void:
	if game.player.x < x:
		_walk_to(game,x)
	else:
		_back_to(game,x)
	game._select_power(power)
	game._use_power()


func _next_garden(game: Node, stage: int) -> void:
	_expect(game.gardens.solved, "Flower opened in garden %d" % stage)
	for i in 300:
		if game.checkpoint != stage or game.done: break
		game._step(1.0/60,1)


func _garden_test(game: Node) -> void:
	var hearts: int = game.lives
	var best: float = game.sky_best
	var k = game.Power
	game._enter_gardens()
	await process_frame
	await process_frame
	_garden_action(game,335,k.VOLT)
	_expect(game.gardens.source == -1, "Wrong power does not pour")
	for x in [335,605,605,875]:
		_garden_action(game,x,k.THREAD)
	_expect(game.gardens.water == [2,2,2],"Spring shared equally")
	await process_frame
	await process_frame
	_next_garden(game,0)
	_seal(game,160,k.SHADOW)
	await process_frame
	await process_frame
	_garden_action(game,335,k.AERO)
	_garden_action(game,335,k.FROST)
	_garden_action(game,605,k.AERO)
	_garden_action(game,875,k.FROST)
	_garden_action(game,605,k.AERO)
	game._load_game()
	_expect(game.checkpoint==1 and game.gardens.solved and game.factory.aero, "Wind garden and Aero saved")
	await process_frame
	_next_garden(game,1)
	await process_frame
	await process_frame
	_garden_action(game,170,k.VOLT)
	_garden_action(game,335,k.TITAN)
	_garden_action(game,335,k.THREAD)
	_garden_action(game,875,k.THREAD)
	_garden_action(game,875,k.TITAN)
	await process_frame
	_next_garden(game,2)
	await process_frame
	await process_frame
	for i in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]:
		_garden_action(game,335+270*i,k.THREAD)
		var water: Array = game.gardens.water
		_expect(water[0]+water[1]+water[2]==8,"Water conserved")
	_expect(game.gardens.water == [4,4,0],"Moon well balanced")
	_next_garden(game,3)
	await process_frame
	await process_frame
	_garden_action(game,170,k.VOLT)
	_garden_action(game,335,k.TITAN)
	_walk_to(game,800)
	_expect(game.player.x == 555,"Shadow barrier blocks access")
	_garden_action(game,530,k.SHADOW)
	_garden_action(game,875,k.FROST)
	_garden_action(game,875,k.TITAN)
	_expect(not game.gardens.solved,"One mirror still wrong")
	_garden_action(game,335,k.AERO)
	await process_frame
	_next_garden(game,4)
	_expect(game.done and game.paused and game.best==27 and game.lives==hearts, "All five gardens cleared")
	game._load_game()
	_expect(game.in_gardens and game.done and game.sky_best==best,"Garden finish and sky record persist")
	await _city_test(game)
	game._restart()
	_expect(not game.in_gardens and game.best==50,"Restart retains fortress record")


func _city_next(game: Node, stage: int) -> void:
	for i in 300:
		if game.checkpoint != stage or game.paused: break
		game._step(1.0/60,1)
	_expect(game.checkpoint==stage+1,"City stage %d complete" % stage)


func _city_test(game: Node) -> void:
	var k = game.Power
	var old := ConfigFile.new()
	old.load(game.SAVE_PATH)
	old.erase_section_key("run","city")
	old.erase_section_key("run","aqua")
	old.erase_section("flood")
	old.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.done and not game.in_city and game.best==27, "0.7 completion unlocks city")
	game._enter_city()
	_expect(game.in_city and game.checkpoint==0,"Continue to city")
	game._select_power(k.AQUA)
	_expect(game.active_power!=k.AQUA,"Aqua locked until pickup")
	_walk_to(game,510)
	_expect(game.city.aqua and game.active_power!=k.AQUA,"Aqua pickup is manual")
	game._handle_press(game.POWER_KEYS[6],4)
	game._use_power()
	_city_next(game,0)
	_garden_action(game,302,k.AQUA)
	await process_frame
	await process_frame
	_expect(game.city.full and not game.city.lifted,"Tether prevents floating")
	_garden_action(game,700,k.THREAD)
	_expect(game.city.lifted and not game.city.ready_gate(),"Pressure switch held, room still flooded")
	_garden_action(game,302,k.AQUA)
	_seal(game,925,k.FROST)
	game._select_power(k.AQUA)
	_city_next(game,1)
	game._load_game()
	_expect(game.city.aqua and game.active_power==k.AQUA and game.checkpoint==2,"Aqua reload")
	_walk_to(game,210)
	game._select_power(k.FROST)
	for i in 60:
		game._step(1.0/60,0)
	_expect(game.city.air < 12,"Other powers consume air")
	game._select_power(k.AQUA)
	game._use_power()
	_walk_to(game,520)
	game._select_power(k.FROST)
	game._use_power()
	game._select_power(k.AQUA)
	game._use_power()
	game.touches[1] = 1
	_city_next(game,2)
	_expect(game.touches.is_empty(),"Entering pump room clears held movement")
	game.lives = 2
	for i in 50:
		game._step(1.0/60,1)
	_expect(game.lives==1 and game.checkpoint==3,"Live water costs a heart")
	_garden_action(game,215,k.THREAD)
	_garden_action(game,480,k.AQUA)
	_garden_action(game,840,k.VOLT)
	_city_next(game,3)
	await process_frame
	await process_frame
	for x in [228,452,676]:
		_garden_action(game,x,k.VOLT)
	_expect(not game.city.ready_gate() and game.lives==1,"Three wrong loads exhaust energy, not hearts")
	_garden_action(game,228,k.TITAN)
	for x in [228,676,900]:
		_garden_action(game,x,k.VOLT)
	_city_next(game,4)
	game._load_game()
	_expect(game.checkpoint==5,"Flood checkpoint survives reload")
	await process_frame
	await process_frame
	_walk_to(game,790)
	game._show_menu()
	var previous: float = game.city.elapsed
	game._step(1,1)
	_expect(game.city.elapsed==previous,"Flood pauses")
	game._close_menu()
	for i in 700:
		if game.paused: break
		game._step(1.0/60,0)
	_expect(game.lives==0 and game.paused,"Wave caught hero")
	game._start_world(game._world())
	_expect(game.in_city and game.lives==3 and game.checkpoint==0 and not game.city.aqua,"World restart after last heart")
	game._show_menu()
	game._open_map()
	await process_frame
	await process_frame
	game._step(1.0/60,-1)
	_expect(game.atlas.selected==6,"Walk to gardens on map")
	game._handle_press(game.atlas.POINTS[7],0)
	game._step(0.5,0)
	game._use_power()
	_expect(game.atlas.visible and game.atlas.confirm,"Map guards active run")
	game._use_power()
	_expect(game.in_city and not game.atlas.visible,"Launch city from map")
	game.city.aqua = true
	game._advance(2)
	game._respawn()
	_walk_to(game,210)
	game._select_power(k.THREAD)
	for i in 1500: game._step(1.0/60,0)
	_expect(game.lives==2 and game.city.air>11,"Oxygen loss respawns once")
	game._advance(5)
	game._respawn()
	for pair in [[810,k.TITAN],[1700,k.AQUA],[2800,k.FROST],[4000,k.SHADOW],[5180,k.VOLT]]:
		_garden_action(game,pair[0],pair[1])
	_walk_to(game,5940)
	_expect(game.done and game.paused and game.flood_best>0 and game.best==33,"Wave escape and personal record")
	game._load_game()
	_expect(game.done and game.in_city and game.flood_last==game.flood_best,"Rescue saved")
	_expect(game.stars[7]==1,"Oxygen loss counts after respawn")
	game._replay_flood()
	game.done = true
	game._advance(5)
	_expect(game.stars[7]==1,"Flood replay cannot bypass the rest of the city")
	await _temple_test(game)
	_expect(game.stars[8]==3,"Room retry keeps the secret and clean run")
	var remaining: int = game.lives
	game._enter_keep()
	_expect(game.in_keep and game.lives==remaining and game.active_power==0,"Temple hands off hearts but no powers")
	game._load_game()
	_expect(game.in_keep and game.keep.mask==0 and game.best==38,"Keep entry reloads")
	game._start_world(8)
	game._lose_life()
	game._load_game()
	_expect(game.lost_heart and game.secrets==0,"Damage saved and fresh run clears secret")
	game._rate_world()
	_expect(game.stars[8]==3,"Personal best never decreases")
	var legacy_save := ConfigFile.new()
	legacy_save.load(game.SAVE_PATH)
	legacy_save.erase_section("ratings")
	legacy_save.save(game.SAVE_PATH)
	game._load_game()
	_expect(game.stars.count(1)==9 and game.best==38,"Legacy world finishes earn one star each")
	for i in 9:
		game._start_world(i)
		_expect(game._world()==i and game.lives==3 and game.best==38,"Map start %d" % i)
	await _keep_test(game)


func _next_temple(game: Node, stage: int) -> void:
	_expect(game.temple.solved,"Temple puzzle %d solved" % stage)
	for frame in 300:
		if game.checkpoint!=stage or game.done: break
		game._step(1.0/60,1)
	_expect(game.checkpoint==stage+1 or game.done,"Temple exit %d" % stage)


func _temple_test(game: Node) -> void:
	var k = game.Power
	var hearts: int = game.lives
	game._enter_temple()
	game._select_power(k.CHRONOS)
	_expect(game.active_power!=k.CHRONOS,"Chronos locked")
	_walk_to(game,420)
	_expect(game.temple.unlocked and game.active_power!=k.CHRONOS,"Manual unlock")
	game._handle_press(game.POWER_KEYS[7],0)
	_expect(game.active_power==k.CHRONOS,"Touch selects Chronos")
	game._use_power()
	_expect(game.temple.held[0] and not game.temple.solved,"Early stop")
	game._use_power()
	for frame in 300:
		if absf(game.temple.lift_y()-550)<25: break
		game._step(1.0/60,0)
	game._use_power()
	game._load_game()
	_expect(game.in_temple and game.active_power==k.CHRONOS and game.city.aqua,"Temple save")
	_next_temple(game,0)
	_garden_action(game,280,k.THREAD)
	_garden_action(game,400,k.CHRONOS)
	for frame in 110: game._step(1.0/60,0)
	_next_temple(game,1)
	_seal(game,140,k.AQUA)
	game._select_power(k.CHRONOS)
	for i in 3:
		_walk_to(game,game.temple.CENTERS[i])
		for frame in 300:
			if game.temple.aligned(i): break
			game._step(1.0/60,0)
		game._use_power()
		await process_frame
	_next_temple(game,2)
	_garden_action(game,280,k.THREAD)
	for frame in 340: game._step(1.0/60,0)
	_expect(game.temple.door==0 and not game.temple.solved,"Door closes without Chronos")
	_garden_action(game,280,k.THREAD)
	_garden_action(game,650,k.CHRONOS)
	_next_temple(game,3)
	_garden_action(game,287,k.CHRONOS)
	game._retry()
	_expect(game.temple.choice==-1 and game.checkpoint==4,"Reset only the current room")
	for x in [287,560]:
		_garden_action(game,x,k.CHRONOS)
		for j in 2:
			_garden_action(game,990,k.VOLT)
			for frame in 40: game._step(1.0/60,0)
			_expect(game.temple.solved==(j==1 and x==560),"Clock evaluation after two impulses")
		if x==287:
			_garden_action(game,990,k.CHRONOS)
			for frame in 65: game._step(1.0/60,0)
			_expect(game.temple.steps==0 and game.temple.choice==-1,"Rewind both impulses")
	_next_temple(game,4)
	game._load_game()
	_expect(game.done and game.paused and game.lives==hearts and game.best==38,"Temple completion saved")


func _seal(game: Node, x: int, power: int) -> void:
	var lives: int = game.lives
	_garden_action(game,x,power)
	_expect((game.secrets & game.SECRET_BITS[game._world()])!=0 and not game._seal_visible() and game.lives==lives,"Seal in world %d" % game._world())


func _pass_guard(game: Node, guard) -> void:
	var hearts: int = game.lives
	var damage: bool = game.lost_heart
	var checkpoint: int = game.checkpoint
	var power: int = game.active_power
	_walk_to(game,guard.left-65)
	guard.time = 0
	game._show_menu()
	game._step(1,1)
	_expect(guard.time==0,"Pause freezes patrol")
	game._close_menu()
	await process_frame
	await process_frame
	for frame in 240:
		game._step(1.0/60,0)
		if not guard.watching(): break
	_walk_to(game,guard.right+5)
	_expect(game.player.x>guard.right and game.checkpoint==checkpoint,"Cross safely when the patrol turns")
	_expect(game.lives==hearts and game.lost_heart==damage and game.active_power==power,"Safe crossing preserves lives, rating and power")


func _guard_damage_test(game: Node) -> void:
	for guard in [game.hall_watch,game.plant_watch,game.gate_watch]:
		var world := 1 if guard==game.hall_watch else 2
		game._start_world(world)
		if world==1:
			game.hall.boxes[0] = true
		elif guard==game.plant_watch:
			game._advance(2)
			game._respawn()
			game.plant.lights[0] = game.plant.GOALS[0]
		else:
			game._advance(3)
			game._respawn()
			game.plant.gate = true
		game.player.x = guard.left-65
		guard.time = 0
		game.touches[7] = 1
		for frame in 20: game._step(1.0/60,1)
		_expect(game.release_direction and game.touches.is_empty() and game.player.x<guard.left,"Spotted and returned to cover")
		await process_frame
		await process_frame
		for frame in 260: game._step(1.0/60,1)
		_expect(game.player.x<guard.left,"Holding right cannot bypass the guard")
		game._step(1.0/60,0)
		guard.time = guard.period-0.4
		for frame in 32: game._step(1.0/60,1)
		_expect(game.release_direction and game.player.x<guard.left,"Guard notices a late crossing")
		_expect(game.lives==1 and game.lost_heart and game._rating()==1,"Two sightings cost exactly two hearts")
		var saved := ConfigFile.new()
		saved.load(game.SAVE_PATH)
		_expect(saved.get_value("run","lives")==1 and saved.get_value("ratings","lost"),"Guard damage persists")
		game._step(1.0/60,0)
		for frame in 25: game._step(1.0/60,1)
		_expect(game.lives==0 and game.paused,"Third sighting ends the run")
		game._start_world(game._world())
		_expect(game._world()==world and game.checkpoint==0 and game.lives==3 and not game.lost_heart,"Restart the same world with three hearts")


func _go(game: Node,x: float) -> void:
	if game.player.x<x: _walk_to(game,x)
	else: _back_to(game,x)


func _keep_test(game: Node) -> void:
	game._start_world(9)
	var f = game.keep
	game._select_power(8)
	_expect(game.in_keep and game.active_power==0 and not f.available(3),"Thief locks the powers")
	await process_frame
	await process_frame
	for k in [2,1,4,3,5,6,8,7]:
		_go(game,185+(k-1)*130)
		game._use_power()
		_expect(f.room==k,"Enter trial %d" % k)
		await process_frame
		await process_frame
		if k>2: game._handle_press(game.POWER_KEYS[k-3],0)
		if k<=2:
			for pad in f.ORDER[k-1]:
				_go(game,f.PADS[pad])
				game._use_power()
		elif k<=4:
			for i in 4:
				_go(game,f.PADS[i])
				for frame in 260:
					if f.dial(i)==f.HANDS[k-3][i]: break
					game._step(1.0/60,0)
				game._use_power()
		elif k<=6:
			for pass_index in 5:
				for i in 4:
					if f.room==0: break
					if f.tiles[i]>f.tiles[i+1]:
						_go(game,f.PADS[i])
						game._use_power()
		else:
			for i in ([0,3] if k==7 else [1,2,3]):
				_go(game,f.PADS[i])
				game._use_power()
		_expect(f.room==0 and f.owns(k) and game.active_power!=k,"Manual recovery %d" % k)
		if k==5:
			_garden_action(game,50,5)
			await _passage(game)
			game._load_game()
			_expect(f.count()==5 and game.active_power==5 and game.lives==4,"Keep save and first passage")
			_garden_action(game,50,5)
			_expect(game.lives==4,"Hidden heart cannot be farmed")
	_garden_action(game,1230,7)
	await _passage(game)
	_expect(game.lives==5 and f.mask==255,"Two passages and all powers")
	_go(game,640)
	game._use_power()
	for stage in 3:
		_go(game,640)
		await process_frame
		await process_frame
		if stage==1:
			game._select_power(1)
			game._use_power()
			_expect(game.lives==4 and f.phase==1,"Wrong shield power costs a heart")
			game._load_game()
			_go(game,640)
		for power in [[1,2],[5,4,3],[6,7,8]][stage]:
			for frame in 100:
				if not f.shield(): break
				game._step(1.0/60,0)
			game._select_power(power)
			game._use_power()
		_expect(f.phase==stage+1,"Shield phase %d" % stage)
	game._step(1,0)
	_expect(f.elapsed==0,"Clock waits for first step")
	game._step(0.1,1)
	game._show_menu()
	game._step(46,1)
	_expect(f.elapsed<1,"Final clock pauses")
	game._close_menu()
	for frame in 2800: game._step(1.0/60,0)
	_expect(game.lives==3 and f.elapsed==0 and f.phase==3,"Timeout resets just the escape")
	for i in 8:
		_walk_to(game,f.gate(i)-200)
		await process_frame
		game._select_power(f.RUN[i])
		game._use_power()
		_expect(f.moves==i+1,"Escape gate %d" % i)
	_walk_to(game,f.END)
	_expect(game.done and game.paused and game.stars[9]==1 and game.best==50,"Complete entire adventure")
	game._load_game()
	_expect(game.done and game.in_keep and f.record>0 and f.record==f.last,"Final record survives reload")
	game._start_world(9)
	game.lives = 1
	f.mask = 255
	f.room = 9
	game.player.x = 640
	game._select_power(1)
	game._use_power()
	_expect(game.paused and game.lives==0,"Red shield takes the last heart")
	game._start_world(9)
	_expect(game.lives==3 and f.mask==0 and f.phase==0 and game.active_power==0 and f.record>0,"Restart clears powers but retains best time")


func _passage(game: Node) -> void:
	_expect(game.keep.room>=10,"Secret passage opened")
	_walk_to(game,450)
	await process_frame
	await process_frame
	for i in 200:
		if not game.keep.sentry.watching(): break
		game._step(1.0/60,0)
	for i in 170:
		if game.keep.room==0: break
		game._step(1.0/60,1)
	_expect(game.keep.room==0,"Leave secret passage with heart")


func _tap(game: Node,x: float,y: float) -> void:
	var event := InputEventScreenTouch.new()
	event.position = Vector2(x,y)
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)


func _cell(game: Node,index: int) -> void:
	_tap(game,145+90*(index%12),165+90*(index/12))


func _editor_test(game: Node) -> void:
	var ed = game.editor
	var story := FileAccess.get_file_as_string(game.SAVE_PATH)
	var pos: Vector2 = game.player
	var hearts: int = game.lives
	game._show_menu()
	game._open_editor()
	await process_frame
	await process_frame
	_expect(game.editing and game.paused and not game.ui.visible,"Builder freezes story")
	_expect(ed.problem()=="" and not ed.adjacent(11,12),"Example has a path and no row wrapping")
	var original: Array = ed.cells.duplicate()
	_tap(game,1170,40)
	for i in [25,13,25,26,27]: _cell(game,i)
	_expect(ed.testing and ed.hero==26 and ed.active==0 and ed.inventory==8,"Orb needs manual selection")
	_tap(game,415,650)
	for i in [27,28,29,30,31]: _cell(game,i)
	_expect(ed.hero==30 and ed.active==3,"Closed door blocks the hero")
	for i in [29,41,29,30,31,32]: _cell(game,i)
	_expect(ed.hero==32 and ed.circuits==2,"Matching switch opens the door")
	await process_frame
	await process_frame
	ed.ticks = 2.4
	for i in 3: _cell(game,33)
	_expect(ed.hearts==0 and ed.hero==32,"Three hot laser hits end the attempt")
	_cell(game,31)
	_expect(ed.hero==32,"No movement after game over")
	_tap(game,1170,40)
	_expect(ed.hero==24 and ed.inventory==0 and ed.hearts==3 and ed.circuits==0,"Restart resets attempt")
	for i in [25,13,25,26]: _cell(game,i)
	_tap(game,415,650)
	for i in [27,28,29,41,29,30,31,32]: _cell(game,i)
	ed.ticks = 0.1
	for i in [33,34,35]: _cell(game,i)
	_expect(ed.won and ed.cells==original,"Win the example without editing it")
	_tap(game,80,40)
	_tap(game,510,40)
	_expect(ed.slot==1 and ed.cells!=original,"Independent blank slot")
	_tap(game,100,650)
	_cell(game,0)
	_tap(game,240,650)
	_cell(game,3)
	_tap(game,375,650)
	for i in [12,13,14,15,4]: _cell(game,i)
	_tap(game,910,650)
	_tap(game,570,650)
	_cell(game,1)
	_tap(game,770,650)
	_tap(game,570,650)
	_cell(game,2)
	_tap(game,1170,40)
	_expect(not ed.testing and ed.problem()!="","Switch behind own door rejected")
	_tap(game,1160,650)
	_cell(game,12)
	_tap(game,770,650)
	_tap(game,570,650)
	_cell(game,12)
	_expect(ed.problem()=="","Reachable second circuit unlocks route")
	_tap(game,510,650)
	_tap(game,1165,650)
	_cell(game,12)
	_tap(game,625,650)
	_tap(game,1165,650)
	_cell(game,1)
	_expect(ed.cells[12]==48 and ed.cells[1]==58 and ed.problem()=="","Chronos orb and lock")
	_cell(game,12)
	_expect(ed.problem()!="","Inaccessible required power rejected")
	_tap(game,690,40)
	var built: Array = ed.cells.duplicate()
	_tap(game,915,40)
	_expect(ed.confirm and ed.cells==built,"Clear requires confirmation")
	_tap(game,720,380)
	_expect(ed.cells==ed.blank(),"Clear the current slot")
	_tap(game,690,40)
	_expect(ed.cells==built,"Undo restores the whole plan")
	_tap(game,80,40)
	_expect(not game.editing and game.ui.visible and game.paused,"Return to pause menu")
	game._open_editor()
	_expect(ed.slot==1 and ed.cells==built,"Persist last slot and tiles")
	_tap(game,205,40)
	_expect(ed.cells==original,"First slot unaffected")
	await _share_test(game)
	_tap(game,80,40)
	game._close_menu()
	_expect(game.lives==hearts and game.player==pos and story==FileAccess.get_file_as_string(game.SAVE_PATH),"Testing leaves campaign untouched")


func _share_test(game: Node) -> void:
	var ed = game.editor
	var other = preload("res://game/editor.gd").new()
	other.cells = other.blank()
	other.cells[25] = 43
	other.cells[26] = 53
	var original: Array = ed.cells.duplicate()
	var saved := FileAccess.get_file_as_string(ed.PATH)
	var tx = other.share
	var rx = ed.share
	var value: String = tx.encode(other.cells)
	_expect(rx.decode(value,ed)==other.cells,"Code round trip")
	_expect(rx.decode(value+"!",ed).is_empty() and rx.decode(value.replace("MA1","MA2"),ed).is_empty(),"Reject invalid length and version")
	var corrupt := value.left(92)+("0" if value[-1]!="0" else "1")
	_expect(rx.decode(corrupt,ed).is_empty(),"Reject corrupted code")
	for bad in [10,20,99,59,71]:
		var broken: Array = other.cells.duplicate()
		broken[25] = bad
		if bad==71:
			for i in [2,14,38,50]: broken[i] = 30
		_expect(rx.decode(tx.encode(broken),ed).is_empty(),"Reject invalid or impossible tiles %d" % bad)
	_tap(game,1000,45)
	_expect(rx.state==rx.MENU,"Touch opens sharing")
	await process_frame
	await process_frame
	_tap(game,858,320)
	tx.menu()
	tx.press(Vector2(400,300),other)
	_expect(tx.peer.is_bound() and rx.peer.is_bound(),"UDP peers bind")
	if not tx.peer.is_bound() or not rx.peer.is_bound():
		tx.stop()
		rx.stop()
		return
	for i in 45:
		rx.update(0.1,ed,"127.0.0.1")
		tx.update(0.1,other)
		if not tx.nearby.is_empty(): break
		await process_frame
	_expect(tx.nearby.has(rx.ticket) and rx.state==rx.LISTEN,"Discover receiver without sending tiles")
	tx.press(Vector2(600,235),other)
	for i in 45:
		tx.update(0.1,other)
		rx.update(0.1,ed,"127.0.0.1")
		if tx.state==tx.MENU: break
		await process_frame
	_expect(tx.state==tx.MENU and tx.message.begins_with("Angekommen") and rx.state==rx.PREVIEW,"UDP send and acknowledgement")
	_expect(ed.cells==other.cells and FileAccess.get_file_as_string(ed.PATH)==saved,"Preview does not write")
	await process_frame
	await process_frame
	_tap(game,1150,40)
	_cell(game,25)
	_expect(ed.testing and ed.inventory==8,"Test received level")
	_tap(game,70,42)
	_tap(game,350,630)
	_expect(rx.state==rx.CLOSED and ed.cells==original and not rx.peer.is_bound(),"Discard keeps draft and closes listener")
	rx.menu()
	_expect(rx.preview(value,ed),"Code import")
	_tap(game,880,640)
	_expect(rx.state==rx.REPLACE and FileAccess.get_file_as_string(ed.PATH)==saved,"Require overwrite confirmation")
	_tap(game,310,640)
	_expect(rx.state==rx.PREVIEW,"Cancel overwrite returns to preview")
	_tap(game,820,640)
	_tap(game,820,640)
	_expect(rx.state==rx.CLOSED and ed.cells==other.cells,"Accept received layout")
	_tap(game,650,40)
	_expect(ed.cells==original,"Undo restores previous level")
	rx.start(true)
	rx.update(91,ed,"127.0.0.1")
	_expect(rx.state==rx.MENU and not rx.peer.is_bound(),"Discovery timeout closes peer")
	_tap(game,90,45)
