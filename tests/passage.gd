extends SceneTree

# Capture the departure or last bend at normal game speed. Integration mode suppresses
# gameplay sounds and saves, so record the exhaust pulses from wheel travel.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	var departure := "--departure" in OS.get_cmdline_user_args()
	if departure:
		game.engine_view()
		game.pitch = 0.15
	else:
		game.tunnel_view()
		game.journey = 7.2/14.0
	game.update_view()
	game.moving = true
	for frame in 120:
		if departure:
			# Pull out from the driving wheels to include the tender on the curve.
			var t := smoothstep(0.14,1.0,frame/119.0)
			game.distance = lerpf(6.0,10.5,t)
			game.pitch = lerpf(0.15,0.29,t)
			game.yaw = lerpf(-0.17,-0.65,t)
		var beat: int = game.mechanism.last_beat
		game._process(1.0/24.0)
		if frame<111 and game.mechanism.last_beat!=beat:
			game.mechanism.puff(game.mechanism.last_beat)
		if frame==117:
			game.mechanism.exhaust.stop()
		await RenderingServer.frame_post_draw
	quit()
