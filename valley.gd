extends Node3D

# One contiguous height field with a cutaway edge. All scenery uses the
# same world coordinates, including the clearance around the oval.
const WIDTH := 128
const DEPTH := 88
const WATER := -1.31
const BED := -1.68
var noise := FastNoiseLite.new()

func _init():
	noise.seed = 1887
	noise.frequency = 0.65
	noise.fractal_octaves = 4

func channel(z: float) -> float:
	return -9.8-1.45*sin(z*0.52)+0.6*cos(z*0.85)

func river(x: float,z: float) -> float:
	return absf(x-channel(z))

func rail(x: float,z: float) -> float:
	return absf(Vector2(x/12,z/7.8).length()-1)*7.8

# Reserve the two graded approaches to the Red Bluff turnouts.
func grade(x: float,z: float) -> float:
	if x>4.7 and z< -5.: return minf(rail(x,z),maxf(0.,absf(z+7.25)-.48))
	if x>7. and z>4.: return minf(rail(x,z),maxf(0.,absf(z-5.56)-.36))
	if x> -6.5: return rail(x,z)
	var west := 5.14+0.054*pow(maxf(0.,x+12.),2)
	return minf(rail(x,z),absf(absf(z)-west))

func elevation(x: float,z: float) -> float:
	var n := noise.get_noise_2d(x,z)
	# The narrow seed bed along the depot approach has been raked level.
	if z>8.45 and absf(x+1.)<4.55:
		n *= 1.-.78*smoothstep(8.45,9.5,z)*(1.-smoothstep(3.35,4.55,absf(x+1.)))
	var rough := smoothstep(0.72,2.4,grade(x,z))*smoothstep(0.0,2.0,maxf(absf(x)-6.9,absf(z)-6.3))
	var bank := river(x,z)+0.26*n
	var cut := -BED*(1-smoothstep(0.68,1.82,bank))
	var ridge := maxf(0,maxf(-z-6.4,absf(x)-12.2)-maxf(z+3,0)*0.58)
	var hill := clampf(ridge*0.66+n*0.45,0,1.2)
	var height := rough*(0.28+0.5*n+hill*1.22)*smoothstep(1,2.5,bank)-cut-0.012
	# Level the small turnout for the refreshment cart above the trestle.
	if x< -3.8 and x> -7.95 and z>7.9:
		var pad := (1.-smoothstep(1.2,2.07,absf(x+5.87)))*smoothstep(7.9,8.65,z)
		return lerpf(height,.252,pad)
	return height

func vertex_at(col: int,row: int) -> Vector3:
	var x := clampf(col*0.25-16,-16,16)
	var z := clampf(row*0.25-11,-11,11)
	var edge := col<0 or row<0 or col>WIDTH or row>DEPTH
	return Vector3(x,-1.89 if edge else elevation(x,z),z)

func tint_at(v: Vector3) -> Color:
	var bank := river(v.x,v.z)
	var trail := minf(absf(v.z-0.7-0.35*sin(v.x*0.71)),absf(v.x+1.0))
	var tint := Color("eeb273").lerp(Color("b15d36"),smoothstep(0.18,1.6,v.y))
	var shade := smoothstep(0.22,1.55,Vector2(v.x+6.0,v.z-3.0).length())
	tint = tint.lerp(Color("ffdaa1"),(1-smoothstep(0.5,1.15,trail))*(1-smoothstep(4,7,v.z)))
	tint = tint.lerp(Color("685441"),1-smoothstep(0.58,1.05,rail(v.x,v.z)))
	tint = tint.lerp(Color("796f46"),1-smoothstep(0.8,2.4,bank))
	if v.y < BED-0.1:
		tint = Color("9c4e2e")
	return tint.srgb_to_linear()*lerpf(0.52,1.0,shade)

# Compare the two possible interpolations at an edge crossing. The
# midpoint weights are 1/2, so the limits here are twice the error.
func matches(points: PackedVector3Array, colors: PackedColorArray, a: int, b: int, c: int, d: int) -> bool:
	if absf(points[a].y+points[b].y-points[c].y-points[d].y)>0.015:
		return false
	var error := colors[a]+colors[b]-colors[c]-colors[d]
	return maxf(absf(error.r),maxf(absf(error.g),absf(error.b)))<=0.036

func redundant(points: PackedVector3Array, colors: PackedColorArray, i: int) -> bool:
	const STEP := WIDTH+3
	# The new horizontal edge spans the missing vertex. Above it the
	# strip can flip a diagonal. Below it a longer diagonal crosses the
	# old vertical edge. Check all three before removing the sample.
	return matches(points,colors,i-1,i+1,i,i) \
		and matches(points,colors,i-STEP,i-1,i-STEP-1,i) \
		and matches(points,colors,i-1,i+STEP+1,i,i+STEP)

# A straight stripe can change color from one row to the next.
# Test along the row so that paths and the creek bed stay narrow.
func constant_run(bands: Array[Vector4i], i: int) -> bool:
	const STEP := WIDTH+3
	for j in [i-STEP,i,i+STEP]:
		if bands[j-1]!=bands[j] or bands[j+1]!=bands[j]:
			return false
	return true

# Both boards keep every row. A -1 marks a column spanned by the next
# triangle. Cottonwood has an open join at the left edge of the board.
static func stitch(surface: SurfaceTool, above: PackedInt32Array, current: PackedInt32Array, skirt: bool, left_wall: bool):
	var a := above[0]
	var b := current[0]
	for col in range(1,current.size()):
		# Both skirts share the corner. The quad between them has no area.
		if skirt and (col==current.size()-1 or (left_wall and col==1)):
			a = above[col]
			b = current[col]
			continue
		if above[col]>=0:
			surface.add_index(a)
			surface.add_index(above[col])
			surface.add_index(current[col] if current[col]>=0 else b)
		if current[col]>=0:
			surface.add_index(a)
			surface.add_index(current[col])
			surface.add_index(b)
			b = current[col]
		if above[col]>=0:
			a = above[col]

func terrain_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STRIDE := WIDTH+3
	var positions := PackedVector3Array()
	var colors := PackedColorArray()
	for row in range(-1,DEPTH+2):
		for col in range(-1,WIDTH+2):
			var v := vertex_at(col,row)
			positions.append(v)
			colors.append(tint_at(v))
	# Points in a common band differ by at most one step. Use the
	# bands only for strip selection, keeping full precision in the mesh.
	var bands: Array[Vector4i] = []
	for i in positions.size():
		var c := colors[i]
		bands.append(Vector4i(roundi(positions[i].y/0.007),roundi(c.r/0.017),roundi(c.g/0.017),roundi(c.b/0.017)))
	var above := PackedInt32Array()
	var count := 0
	for row in DEPTH+3:
		var current := PackedInt32Array()
		for col in STRIDE:
			var i := row*STRIDE+col
			# Retain the entire outside rim. Long fans along the vertical
			# edges would stretch normals and dark streaks down the rock.
			var skip := false
			if col>1 and col<STRIDE-2 and col%16!=0 and row>1 and row<DEPTH+1:
				skip = constant_run(bands,i)
				if not skip and current[col-1]>=0 and redundant(positions,colors,i):
					# Keep both endpoints of longer uniform runs.
					skip = not constant_run(bands,i+1)
			if skip:
				current.append(-1)
			else:
				surface.set_color(colors[i])
				surface.add_vertex(positions[i])
				current.append(count)
				count += 1
		if row: stitch(surface,above,current,row==1 or row==DEPTH+2,true)
		above = current
	surface.generate_normals()
	# Keep the same smoothing, then draw neighboring triangles together.
	# In row order the shared edge of a strip can be 130 vertices away.
	surface.optimize_indices_for_cache()
	# Rebuild the vertex table in first-use order. Optimizing the
	# indices alone still fetches distant rows from the vertex buffer.
	surface.deindex()
	surface.index()
	var arrays := surface.commit_to_arrays()
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	split_ground(arrays)
	return result

# Keep the overview in one draw. For the close cameras, give the renderer
# tighter bounds around the creek, station and east curve on each bank.
# Partition AFTER smoothing. Use the same vertices on both sides of every
# boundary, including the cutaway walls, without clipping any triangles.
# Six individual tiles, the center column and the two adjacent pairs
# of columns. Bits run west to east on each bank.
const COVERAGE := [1,2,4,8,16,32,18,27,54]
static var plans := PackedInt32Array()
var active_plan := 0
static var patches: Array[ArrayMesh] = []
var sections: Node3D
var hillside: MeshInstance3D

static func split_ground(arrays: Array):
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tints: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var groups: Array[PackedInt32Array] = []
	for i in 6: groups.append(PackedInt32Array())
	for i in range(0,faces.size(),3):
		var center := (points[faces[i]]+points[faces[i+1]]+points[faces[i+2]])/3.
		var tile := (0 if center.x< -8.25 else (1 if center.x<7.75 else 2))
		if center.z>0.: tile += 3
		for j in 3: groups[tile].append(faces[i+j])
	for i in range(6,COVERAGE.size()):
		var combined := PackedInt32Array()
		for tile in 6:
			if COVERAGE[i] & (1<<tile): combined.append_array(groups[tile])
		groups.append(combined)
	plans.resize(64)
	plans.fill(0)
	for i in COVERAGE.size():
		for j in i:
			if COVERAGE[i] & COVERAGE[j]: continue
			plans[COVERAGE[i] | COVERAGE[j]] = (1<<i) | (1<<j)
	for i in COVERAGE.size(): plans[COVERAGE[i]] = 1<<i
	patches.clear()
	var lookup := PackedInt32Array()
	lookup.resize(points.size())
	for group in groups:
		lookup.fill(-1)
		var local := SurfaceTool.new()
		local.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := 0
		for index in group:
			if lookup[index]<0:
				local.set_color(tints[index])
				local.set_normal(normals[index])
				local.add_vertex(points[index])
				lookup[index] = count
				count += 1
			local.add_index(lookup[index])
		patches.append(local.commit())

# Zero keeps the full hillside for views without an exact one- or
# two-draw cover. Use the complete tile bounds, including seam triangles.
func section_plan(planes: Array[Plane]) -> int:
	var wanted := 0
	for i in 6:
		var box := patches[i].get_aabb()
		var outside := false
		for plane in planes:
			if plane.distance_to(box.get_support(-plane.normal))>.01:
				outside = true
				break
		if not outside: wanted |= 1<<i
	return plans[wanted]

func frame(camera: Camera3D, distance: float):
	var plan := section_plan(camera.get_frustum()) if distance<14. else 0
	if active_plan==plan: return
	active_plan = plan
	hillside.visible = plan==0
	if plan:
		for i in patches.size():
			sections.get_child(i).visible = bool(plan & (1<<i))
	sections.visible = plan!=0

# The fixed 1887 layout survives a return to the title and a new game.
# Keep only geometry shared. Each scene supplies its own materials.
static var landscape: ArrayMesh
static var creek: ArrayMesh

func build(texture: Texture2D):
	if not landscape:
		landscape = terrain_mesh()
		creek = stream_mesh()
	mount(texture,landscape,creek,0.)
	sections = Node3D.new()
	sections.hide()
	add_child(sections)
	for patch in patches:
		var piece := MeshInstance3D.new()
		piece.mesh = patch
		piece.material_override = hillside.material_override
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sections.add_child(piece)

func mount(texture: Texture2D, ground: ArrayMesh, stream: ArrayMesh, offset: float):
	var land := MeshInstance3D.new()
	land.mesh = ground
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sand.gdshader")
	paint.set_shader_parameter("grain",texture)
	paint.set_shader_parameter("grit_tex",preload("res://art/grit.png"))
	paint.set_shader_parameter("sediment",preload("res://art/silt.png"))
	land.material_override = paint
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	hillside = land
	var water := MeshInstance3D.new()
	water.mesh = stream
	water.position.x = offset
	var ripple := ShaderMaterial.new()
	ripple.shader = preload("res://stream.gdshader")
	ripple.set_shader_parameter("grain",texture)
	water.material_override = ripple
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# The two edges stay buried in the banks. Only the ends cut through the
# tabletop. Separate cap vertices keep the top normals pointing up.
func stream_mesh() -> ArrayMesh:
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 45:
		var z := clampf(row*0.5-11.0,-10.999,10.999)
		for side in [-1,1]:
			stream.set_normal(Vector3.UP)
			stream.add_vertex(Vector3(channel(z)+1.42*side,WATER,z))
		if row:
			var a := (row-1)*2
			for index in [a,a+1,a+3,a,a+3,a+2]:
				stream.add_index(index)
	for side in [-1,1]:
		var z: float = side*10.999
		stream.set_normal(Vector3.BACK*side)
		for y in [WATER,-1.89]:
			for dx in [-1.42,1.42]:
				stream.add_vertex(Vector3(channel(z)+dx*side,y,z))
		var a := 90 if side<0 else 94
		for index in [a,a+1,a+3,a,a+3,a+2]:
			stream.add_index(index)
	return stream.commit()
