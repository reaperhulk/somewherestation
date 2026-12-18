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
	for pole in preload("res://wire_office.gd").POSTS:
		assert(terrain.rail(pole.x,pole.z)>0.9)
	var ridge := preload("res://mesas.gd").new()
	var cliffs := ridge.mesh
	assert(cliffs.get_surface_count()==1)
	var arrays := cliffs.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(points.size()>1000 and triangles.size()/3<=5000)
	for point in points:
		assert(point.is_finite() and absf(point.x)<16 and absf(point.z)<11)
		assert(terrain.rail(point.x,point.z)>1.0 and terrain.river(point.x,point.z)>1.1)
		if point.y<0:
			assert(point.y<terrain.elevation(point.x,point.z))
	# Each rim must close, with only the buried bottom edge left open.
	var edges := {}
	for i in triangles.size():
		var a := triangles[i]
		var b := triangles[i-2] if i%3==2 else triangles[i+1]
		var edge := Vector2i(mini(a,b),maxi(a,b))
		edges[edge] = edges.get(edge,0)+1
	for edge in edges:
		assert(edges[edge]==2 or (edges[edge]==1 and points[edge.x].y<0 and points[edge.y].y<0))
	ridge.free()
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
