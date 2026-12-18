extends SceneTree

func check_sphere(segments: int, rings: int):
	var source := SphereMesh.new()
	source.radial_segments = segments
	source.rings = rings
	source.material = StandardMaterial3D.new()
	var reduced := preload("res://model.gd").round_mesh(source)
	assert(reduced.surface_get_material(0)==source.material)
	var actual := reduced.get_faces()
	assert(actual.size()==segments*rings*6)
	var original := source.get_faces()
	var cursor := 0
	for i in range(0,original.size(),3):
		var a := original[i]
		var b := original[i+1]
		var c := original[i+2]
		# Ignore collapsed pole edges, then compare every surviving triangle
		# in order to catch missing faces or reversed winding.
		if minf(a.distance_to(b),minf(a.distance_to(c),b.distance_to(c)))<0.00001:
			continue
		for j in 3:
			assert(actual[cursor].is_equal_approx(original[i+j]))
			cursor += 1
	assert(cursor==actual.size())

func _init():
	check_sphere(5,1)
	check_sphere(7,2)
	var first := preload("res://model.gd").new()
	var second := preload("res://model.gd").new()
	for shape in [2,3]:
		assert(first.part_mesh(shape)==second.part_mesh(shape))
	# Coach occupancy and dusk values must stay independent.
	for shape in [0,4]:
		assert(first.part_mesh(shape).material!=second.part_mesh(shape).material)
	first.free()
	second.free()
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
