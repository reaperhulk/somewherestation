extends SceneTree

# Runtime integration check. Use -- --integration to isolate the scene from player data.
func _init():
	call_deferred("check_trip")

func check_trip():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	assert(not game.persist)
	game.set_process(false)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F
	game._unhandled_input(key)
	assert(game.follow)
	key.keycode = KEY_M
	game._unhandled_input(key)
	assert(game.muted)
	key.keycode = KEY_L
	game._unhandled_input(key)
	game._process(3.0)
	assert(game.evening==1 and game.lamps[0].visible)
	var origin: Vector3 = game.cars[0].position
	var before: float = game.mechanism.phase
	for action in 4:
		game.act(action)
	for step in 140:
		game._process(0.1)
		assert(is_equal_approx(game.camera.position.distance_to(game.focus),10.0))
		assert(game.cars[0].position.distance_to(game.cars[1].position)<3.0)
	game._process(0.1)
	assert(not game.moving and game.cars[0].position.is_equal_approx(origin))
	var path_length: float = game.path.get_baked_length()
	var rolling_distance: float = (game.mechanism.phase-before)*game.mechanism.RADIUS
	assert(is_equal_approx(rolling_distance,path_length))
	print("Railway tests passed")
	quit()
