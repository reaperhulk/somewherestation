extends SceneTree

# Record identical loops twice, once from the trestle and once across the
# valley. The final seconds exercise the dusk transition and master mute.
func _init():
	call_deferred("listen")

func listen():
	var ear := Camera3D.new()
	root.add_child(ear)
	var valley := preload("res://ambience.gd").new()
	root.add_child(valley)
	valley.level = 2
	for source in valley.get_children():
		assert(source.stream.loop)
	for frame in 240:
		if frame==0 or frame==72:
			valley.mix_at(0,false)
			ear.position = Vector3(-11.36,2.27,10.37) if frame==0 else Vector3(30,20,30)
			valley.mix_at(0,true)
		if frame>=144 and frame<=192:
			valley.mix_at((frame-144)/48.0,true)
		if frame==168:
			assert(valley.birds.playing and valley.crickets.playing)
		if frame==192:
			assert(not valley.birds.playing and valley.crickets.playing)
		if frame==216:
			valley.mix_at(1,false)
		await process_frame
	print("Valley recording finished")
	quit()
