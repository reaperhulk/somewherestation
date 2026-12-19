extends SceneTree

# Record travel at normal game speed. Only the rolling sounds are enabled
# after the cut to the first frame. Integration mode keeps saves untouched.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	var departure := "--departure" in OS.get_cmdline_user_args()
	var postcard := "--postcard" in OS.get_cmdline_user_args()
	var crossing := "--crossing" in OS.get_cmdline_user_args()
	if crossing:
		game.bridge_view()
		game.cycle_bridge()
		game.journey = 1.6/14.
		game.ambience.mix_at(0,true)
	elif postcard:
		game.service.fair.built = [true,true,true]
		game.build_shop(4)
		game.postcard_view()
		game.sunset = true
	elif departure:
		game.number_seven()
		game.cycle_engine()
	else:
		game.tunnel_view()
		game.journey = 7.2/14.0
	game.update_view()
	game.moving = true
	game.sync_platform()
	var frames := 168 if crossing else 120
	for frame in frames:
		if crossing:
			var t := smoothstep(0.,1.,frame/167.)
			game.distance = lerpf(9.3,12.6,t)
			game.pitch = lerpf(0.24,0.41,t)
			game.yaw = lerpf(2.39,2.93,t)
			game.focus = game.CREEK.lerp(Vector3(-11.8,0.58,0.55),t)
		# Let the lamps warm up before the last train leaves.
		if postcard:
			game.moving = frame>=42
			game.distance = lerpf(13.0,16.3,smoothstep(0.,1.,frame/90.0))
		if departure and frame>=48:
			# Cut from the crank pins to the whole engine on the bend.
			if frame==48:
				game.engine_view()
			var t := smoothstep(48.,119.,float(frame))
			game.distance = lerpf(6.0,10.5,t)
			game.pitch = lerpf(0.15,0.29,t)
			game.yaw = lerpf(-0.17,-0.65,t)
		if (departure and frame==0) or (postcard and frame==42):
			game.engine_bell.pull(true)
		game.record_train = frame<frames-9
		game._process(1.0/24.0)
		if frame==frames-3:
			if crossing: game.ambience.mix_at(0,false)
			game.silence_train()
		await RenderingServer.frame_post_draw
	quit()
