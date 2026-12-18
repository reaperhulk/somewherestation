extends SceneTree

func _init():
	var terrain := preload("res://valley.gd").new()
	var bridges := 0
	var previous := false
	for i in 720:
		var angle := i*TAU/720
		var x := -12*sin(angle)
		var z := 7.8*cos(angle)
		var y := terrain.elevation(x,z)
		assert(y<=0)
		var over_water := y<terrain.WATER
		if over_water and not previous:
			bridges += 1
		previous = over_water
	assert(bridges==2)
	var grove := preload("res://flora.gd").new()
	# Read generated positions before upload. Headless MultiMesh reads
	# can return identity transforms for every instance.
	grove.scatter(terrain)
	for i in range(grove.canopy_count,grove.poses.size()):
		var position := grove.poses[i].origin
		assert(terrain.rail(position.x,position.z)>0.90)
		assert(position.y>terrain.WATER)
	grove.free()
	grove = preload("res://flora.gd").new()
	grove.build(terrain)
	var previous_count := 0
	for quality in 3:
		grove.configure(quality)
		var amount := grove.multimesh.visible_instance_count
		assert(amount>previous_count and amount>grove.canopy_count)
		previous_count = amount
	assert(previous_count==grove.multimesh.instance_count)
	grove.free()
	terrain.free()
	print("Valley tests passed")
	quit()
