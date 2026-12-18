extends SceneTree

# Begin beside the musicians, then pull back as the sheet music goes aboard.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	game.platform_view(0)
	game.loading[0].show_booking(game.service.request(0,2))
	game.ambience.mix_at(0,true)
	var start: Vector3 = game.focus
	var near_yaw: float = game.yaw
	for frame in 162:
		# Integration mode disables saves and the automatic ticket sounds.
		if frame==6 or frame==34:
			game.desk.reserve(0 if frame==6 else 1,2)
			game.sounds.stream = preload("res://audio/clack.wav")
			game.sounds.play()
		if frame==100:
			game.act(2)
			game.act(3)
			assert(game.moving and not game.party.visible and not game.cargo.visible)
			game.platform_view()
			game.sounds.stream = preload("res://audio/whistle.wav")
			game.sounds.play()
		var t := smoothstep(24.,75.,frame)
		game.focus = start.lerp(Vector3(2.63,1.12,6.48),t)
		game.distance = lerpf(3.7,6.8,t)
		game.pitch = lerpf(0.29,0.41,t)
		game.yaw = lerpf(near_yaw,PI+0.15,t)
		var beat: int = game.mechanism.last_beat
		game._process(1.0/24.0)
		if frame<146 and game.mechanism.last_beat!=beat:
			game.mechanism.puff(game.mechanism.last_beat)
		if frame==151:
			game.ambience.mix_at(0,false)
			game.sounds.stop()
			game.mechanism.exhaust.stop()
		await RenderingServer.frame_post_draw
	print("Boarding film finished")
	quit()
