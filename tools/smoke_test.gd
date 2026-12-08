extends SceneTree

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := preload("res://game/werkhof.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	_expect(game.checkpoint == 0, "Start at initial checkpoint")
	_walk_to(game, 560.0)
	_expect(game.has_thread, "A force orb is collected by contact")
	_walk_to(game, 990.0)
	_expect(game.marked == 0, "First lever is marked at the barrier")
	game._use_thread()
	_walk_to(game, 1260.1)
	for frame in 44:
		game._step(1.0 / 60.0, 0)
	_expect(game.player.x == 640.0, "A fall returns to the orb checkpoint")
	_walk_to(game, 1140.0)
	_swing(game, 1)
	_expect(game.checkpoint == 2, "First landing is saved")
	_walk_to(game, 2130.0)
	_expect(game.marked == 2, "Second lever is marked at the barrier")
	game._use_thread()
	_walk_to(game, 2260.0)
	_swing(game, 3)
	_walk_to(game, 3600.0)
	_expect(game.fuses.count(true) == 3, "All three fuses collected")
	_swing(game, 4)
	_walk_to(game, 4480.0)
	_expect(game.done and game.paused, "Workshop ends the chapter")

	var saved := ConfigFile.new()
	_expect(saved.load(game.SAVE_PATH) == OK, "Progress is readable")
	_expect(saved.get_value("werkhof", "checkpoint", -1) == 4, "Final checkpoint is saved")
	_expect(saved.get_value("werkhof", "done", false), "Chapter completion is saved")

	var updates: Node = game.updates
	updates._accept_release({"tag_name": "v0.1.0"})
	_expect(updates.state == "idle", "Current release is not offered")
	updates._accept_release({"tag_name": "v0.1.1-nightly"})
	_expect(updates.state == "idle", "Non-release tags are rejected")
	updates._accept_release({"tag_name": "v0.2.0", "assets": [{"name": "MeiAnymen.apk", "size": 123}]})
	_expect(updates.state == "available", "A newer release with the APK is offered")
	quit(0 if failures == 0 else 1)


func _walk_to(game: Node, x: float) -> void:
	for frame in 600:
		if game.player.x >= x or game.done:
			return
		game._step(1.0 / 60.0, 1)


func _swing(game: Node, target: int) -> void:
	_expect(game.marked == target, "The expected hook is marked")
	game._use_thread()
	for frame in 60:
		game._step(1.0 / 60.0, 0)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
