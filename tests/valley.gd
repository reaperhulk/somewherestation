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

func check_caps(n: int):
	var source := CylinderMesh.new()
	source.radial_segments = n
	source.rings = 0
	source.height = 1
	source.top_radius = 0.5
	source.bottom_radius = 0.5
	source.material = StandardMaterial3D.new()
	var drum := preload("res://model.gd").capped_mesh(source)
	assert(drum.surface_get_material(0)==source.material)
	var faces := drum.get_faces()
	assert(faces.size()==(4*n-4)*3)
	assert(faces.slice(0,n*6)==source.get_faces().slice(0,n*6))
	for cap in 2:
		var area := 0.0
		var start := n*6+cap*(n-2)*3
		for i in range(start,start+(n-2)*3,3):
			var a := faces[i]
			var b := faces[i+1]
			var c := faces[i+2]
			assert(a.y==0.5-cap and b.y==a.y and c.y==a.y)
			var signed_area := (c-a).cross(b-a).y*(1-2*cap)*0.5
			assert(signed_area>0)
			area += signed_area
		# Compare against the actual packed positions of the source rim.
		var original := source.get_faces()
		var expected := 0.0
		for k in range((2+cap)*n*3,(3+cap)*n*3,3):
			expected += (original[k+2]-original[k]).cross(original[k+1]-original[k]).length()*0.5
		assert(absf(area-expected)<0.000001)

func _init():
	check_caps(12)
	check_caps(16)
	check_sphere(5,1)
	check_sphere(7,2)
	var first := preload("res://model.gd").new()
	var second := preload("res://model.gd").new()
	for shape in [1,2,3]:
		assert(first.part_mesh(shape)==second.part_mesh(shape))
	# Coach occupancy and dusk values must stay independent.
	for shape in [0,4]:
		assert(first.part_mesh(shape).material!=second.part_mesh(shape).material)
	first.free()
	second.free()
	var terrain := preload("res://valley.gd").new()
	check_terrain(terrain)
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

func check_terrain(terrain):
	var mesh: ArrayMesh = terrain.terrain_mesh()
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()/3<=21000)
	var area := 0.0
	var edges := {}
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		var normal := (c-a).cross(b-a)
		assert(normal.y>=0 and normal.length_squared()>1e-10)
		area += normal.y*0.5
		for j in 3:
			var start := indices[i+j]
			var end := indices[i+(j+1)%3]
			var edge := Vector2i(mini(start,end),maxi(start,end))
			edges[edge] = edges.get(edge,0)+1
	assert(is_equal_approx(area,32*22))
	for edge in edges:
		if edges[edge]==2:
			continue
		# Only the skirt has an open edge. Its four vertical seams meet at
		# equal positions but have separate indices for the two wall normals.
		var a := vertices[edge.x]
		var b := vertices[edge.y]
		assert(edges[edge]==1)
		assert((a.y< -1.85 and b.y< -1.85) or (a.x==b.x and a.z==b.z and absf(a.x)==16 and absf(a.z)==11))
	var stream: ArrayMesh = terrain.stream_mesh()
	var points: PackedVector3Array = stream.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(stream.get_faces().size()/3==92)
	for i in 88:
		# Sample both buried edges, including the chords across the bends.
		for j in 9:
			var p := points[i].lerp(points[i+2],j/8.0)
			assert(is_equal_approx(p.y,terrain.WATER))
			assert(terrain.elevation(p.x,p.z)>terrain.WATER)
			assert(terrain.elevation(terrain.channel(p.z),p.z)<terrain.WATER)
