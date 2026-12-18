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
	key.keycode = KEY_D
	game._unhandled_input(key)
	assert(game.distance==10.8 and not game.follow)
	var depot = game.scenery.depot_batches
	assert(not depot.is_empty())
	for batch in depot:
		assert(batch.visible_instance_count==(game.scenery.mail_sizes[0] if batch==game.scenery.mail_batch else -1))
	key.keycode = KEY_P
	game._unhandled_input(key)
	assert(game.platform_mode and not game.street_mode and game.party.visible)
	for batch in depot:
		assert(batch.visible_instance_count==depot[batch] and depot[batch]<batch.instance_count)
	game._unhandled_input(key)
	assert(not game.platform_mode)
	for batch in depot:
		assert(batch.visible_instance_count==(game.scenery.mail_sizes[0] if batch==game.scenery.mail_batch else -1))
	key.keycode = KEY_H
	game._unhandled_input(key)
	assert(not game.desk.controls.visible)
	key.keycode = KEY_ESCAPE
	game._unhandled_input(key)
	assert(game.desk.controls.visible and game.desk.page=="")
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 2.0
	var start: float = game.distance
	game._unhandled_input(pinch)
	assert(game.distance==start/2.0)
	var drag := InputEventPanGesture.new()
	drag.delta = Vector2(10000,0)
	game._unhandled_input(drag)
	assert(abs(game.focus.x)==16)
	game.reset_view()
	check_clearance(game)
	key.keycode = KEY_B
	game._unhandled_input(key)
	assert(game.focus.distance_to(Vector3(-11.36,0.27,2.37))<0.01)
	key.keycode = KEY_F
	game._unhandled_input(key)
	assert(game.follow)
	assert(not game.scenery.mesas.visible)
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
		assert(not game.tunnel.visible)
		assert(is_equal_approx(game.camera.position.distance_to(game.focus),10.0))
		assert(game.cars[0].position.distance_to(game.cars[1].position)<3.0)
	game._process(0.1)
	assert(not game.moving and game.cars[0].position.is_equal_approx(origin))
	var path_length: float = game.path.get_baked_length()
	var rolling_distance: float = (game.mechanism.phase-before)*game.mechanism.RADIUS
	assert(is_equal_approx(rolling_distance,path_length))
	game.reset_view()
	assert(game.scenery.mesas.visible)
	print("Railway tests passed")
	quit()

func check_clearance(game):
	# Project every oriented timber box onto Y. Even the high corner of
	# an angled brace must stay below the underside of the ties.
	assert(game.scenery.clearance_samples.size()>100)
	var spans := [false,false]
	for pose in game.scenery.clearance_samples:
		var b: Basis = pose.basis
		var top: float = pose.origin.y+0.5*(absf(b.x.y)+absf(b.y.y)+absf(b.z.y))
		assert(top<=0.035)
		if pose.origin.y < -1.3:
			spans[int(pose.origin.z>0)] = true
	assert(spans.all(func(built): return built))
	var shells := []
	assert(game.tunnel.clearance_samples.size()>100)
	for pose in game.tunnel.clearance_samples:
		shells.append(pose.affine_inverse())
	# Inspect the swept outline of the tender, coaches and smokestack.
	for i in 65:
		var theta := i*0.012
		var origin := Vector3(12*cos(theta),0,-7.8*sin(theta))
		var tangent := Vector3(12*sin(theta),0,7.8*cos(theta)).normalized()
		var normal := tangent.cross(Vector3.DOWN)
		for offset in [-1.7,0.0,1.7]:
			for side in [-0.68,0.0,0.68]:
				for height in [0.25,1.13,2.28]:
					var p: Vector3 = origin+tangent*offset+normal*side+Vector3.UP*height
					for shell in shells:
						var local: Vector3 = (shell*p).abs()
						assert(maxf(local.x,maxf(local.y,local.z))>0.5)
