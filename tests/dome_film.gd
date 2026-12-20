extends SceneTree

# Use --write-movie at 24 fps. Leave the train running after the five-second
# excerpt so the audio mixer can release the final wheel and whistle voices.
func _init():
	call_deferred("run")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var stack := "--stack" in OS.get_cmdline_user_args()
	var g = preload("res://station.tscn").instantiate()
	root.add_child(g)
	g.record_train = true
	g.desk.reserve(0,0)
	g.desk.reserve(1,0)
	g.act(2)
	g.dome_view(false,stack)
	g.desk.controls.hide()
	for i in 126:
		if i==13:
			g.act(3)
			assert(g.moving)
			g.dome_view(false,stack)
			g.desk.controls.hide()
		var t := smoothstep(8.,123.,i)
		if stack:
			g.distance = lerpf(1.11,2.54,t)
			g.pitch = lerpf(.96,.19,t)
			g.yaw = lerpf(-.35,-.87,t)
		else:
			g.distance = lerpf(2.65,1.39,t)
			g.pitch = lerpf(.43,.19,t)
			g.yaw = lerpf(-.52,.16,t)
		g.update_view()
		await RenderingServer.frame_post_draw
	g.record_train = false
	g.silence_train()
	g.porch_music.silence()
	g.ambience.mix_at(0,false)
	g.sounds.stop()
	for frame in 12: await RenderingServer.frame_post_draw
	print("Dome film finished")
	quit()
