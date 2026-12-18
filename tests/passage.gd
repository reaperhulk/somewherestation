extends SceneTree

# Capture the last bend at normal game speed. Integration mode suppresses
# gameplay sounds and saves, so record the exhaust pulses from wheel travel.
func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	game.tunnel_view()
	game.journey = 7.2/14.0
	game.update_view()
	game.moving = true
	for frame in 120:
		var beat: int = game.mechanism.last_beat
		game._process(1.0/24.0)
		if frame<111 and game.mechanism.last_beat!=beat:
			game.mechanism.puff(game.mechanism.last_beat)
		if frame==117:
			game.mechanism.exhaust.stop()
		await RenderingServer.frame_post_draw
	quit()
