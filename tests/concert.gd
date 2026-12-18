extends SceneTree

# Offline take. Drive the score from frame numbers so a slow Linux
# renderer cannot drift against the original recording muxed by FFmpeg.
const FPS := 24.0

func _init():
	call_deferred("record")

func record():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.desk.controls.hide()
	game.service.fair.built = [true,true,true]
	game.build_shop(4)
	game.muted = true
	game.concert()
	var frames := ceili(game.band.stream.get_length()*FPS)
	var trio = game.street.musicians
	for frame in frames:
		trio.conduct(frame/FPS)
		await RenderingServer.frame_post_draw
	print("Concert frames=",frames)
	quit()
