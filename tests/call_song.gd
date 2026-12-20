extends SceneTree

# Record a four-bar preview with the same playlist used by the score.
func _init():
	call_deferred("run")

func run():
	var calls = preload("res://juniper_calls.gd").new()
	calls.order = [2,0,1,3]
	var player := AudioStreamPlayer.new()
	root.add_child(player)
	player.stream = calls.tune()
	player.play()
	for frame in 110: await process_frame
	assert(not player.playing)
	print("Last call finished")
	quit()
