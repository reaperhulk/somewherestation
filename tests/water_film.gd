extends SceneTree

# Follow the water from the wind pump to the tower and the tender.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	game.ambience.mix_at(0,true)
	game.water_view()
	var near: Vector3 = game.focus
	var close_distance: float = game.distance
	var near_angle: float = game.yaw
	game.water_view()
	var far: Vector3 = game.focus
	var wide_distance: float = game.distance
	var wide_angle: float = game.yaw
	game.water_view()
	var mill: Vector3 = game.focus
	game.water_view()
	var wheel: Vector3 = game.focus
	var start: float = game.scenery.pump.phase
	for frame in 96:
		var back := smoothstep(12.,61.,frame)
		var pan := smoothstep(45.,95.,frame)
		game.focus = wheel.lerp(mill,back).lerp(far,pan)
		game.distance = lerpf(lerpf(5.75,11.6,back),wide_distance,pan)
		game.yaw = lerpf(lerpf(-0.36,0.52,back),wide_angle,pan)
		game.pitch = lerpf(lerpf(0.11,0.24,back),0.34,pan)
		game._process(1.0/24)
		await RenderingServer.frame_post_draw
	assert(game.scenery.pump.phase-start>2.5)
	game.record_train = true
	for frame in 132:
		if frame==49:
			game.act(2)
			game.sounds.stream = preload("res://audio/water.wav")
			game.sounds.play()
		var t := smoothstep(9.,59.,frame)
		var lift := smoothstep(91.,122.,frame)
		game.focus = far.lerp(near,t)+Vector3.UP*lift*0.72
		game.distance = lerpf(wide_distance,close_distance,t)+lift*1.7
		game.yaw = lerpf(wide_angle,near_angle,t)-lift*0.23
		game.pitch = lerpf(0.34,0.42,t)-lift*0.19
		game._process(1.0/24)
		if frame==74:
			assert(game.scenery.crane.flow==1)
			assert(game.rail_sound.next==3)
			assert(game.rail_sound.voices[2].stream==game.cars[0].metalwork.STROKES[0])
		if frame==120:
			assert(game.scenery.crane.elapsed<0)
			assert(game.rail_sound.next==6)
			assert(game.cars[0].metalwork.get_instance_shader_parameter("pump_lift")==0.)
			game.ambience.mix_at(0,false)
		await RenderingServer.frame_post_draw
	print("Water film finished")
	quit()
