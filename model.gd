extends Node3D

# Batch repeated parts per moving assembly, keeping paint as per-instance data.
const FINISH = preload("res://finishes.gdshader")
const HEAD := 6
# The profiles share the station batches. Keep the slots fixed for boarding,
# the stationmaster’s flag, the balcony guests and the waving arms.
const TURNED := 90
const SLEEVE := 91
const CARVED_COAT := 92
const SKIRT := 93
const YOKE := 94
const BRIM := 95
const CROWN := 96
const BOOT := 97
var groups := [[], [], [], [], [], [], []]
var pump: MeshInstance3D
var large_wheels := false
var metalwork: MeshInstance3D
var bunker: MeshInstance3D
var crew
# The small fruit and figure details under the awnings only receive shadows.
var street_details := false
var fair_offsets := []
var fair_batches := {}
# Shadowless crate labels, Gazette, yard train, returned loans and
# pottery share the depot occlusion test. Include all five displays.
const PRINT_LAYER := 2
const PRINT_BOUNDS := AABB(Vector3(-6.8,0,-1.0),Vector3(5.3,1.91,3.3))
const SHOP_GLASS := 3
const CIDER_WINDOW := 6
const SHOP_X := [-5.15,-1.07,3.01]
const STORE_WINDOW := Vector3(SHOP_X[1]+3.46*0.31,1.16,-0.96)
var glass: ShaderMaterial
var track: MeshInstance3D
var sleepers: MultiMesh
var tie_indices := PackedInt32Array()
var clearance_samples := []
var sliders := []
var outer_panel := {}
var outer_amount := 0.
var slide_start := -1
var truck_start := -1
var truck_detail := false
var landing_start := -1
var slide_width := 0.0
var slide_amount := -1.0
var boxes: MultiMesh
var actors := []
var batches := {}
const Stones = preload("res://stones.gd")
var scatter: Stones
var flora
var mesas: MeshInstance3D
var depot_offsets := []
var before_boardwalk := 0
var platform
var crane
const Keepsakes = preload("res://keepsakes.gd")
var keepsakes: MeshInstance3D
const Labels = preload("res://shipping_labels.gd")
var brands: MeshInstance3D
var pottery: MeshInstance3D
var toy: MeshInstance3D
var posters: MeshInstance3D
var loans: MeshInstance3D
var pins: MeshInstance3D
var tiles: MeshInstance3D
var porter_line
var supper_table: MeshInstance3D
var pips: MeshInstance3D
var counter
var penny_whistle: MeshInstance3D
var depot_copy: MultiMeshInstance3D
var parcel_tray
var note_bundle
var evening_book: MultiMeshInstance3D
var replies
var theatre
var pots: MeshInstance3D
var cut_open := false
var depot_batches := {}
var depot_only := []
var mail_batch: MultiMesh
var mail_sizes := []
var mail_level := 0
var lamps := 0
var lamp_mask := 0
var lamp_batches := {}
var tasting_rack := false
var tile_glaze: ShaderMaterial
var cider_steam: CPUParticles3D
var quilts := []
var musicians: MeshInstance3D
var press: MeshInstance3D
const OFFICE = 1 # Interior projection in the glass batch.
const COACH_GLASS = 14
const CLAPBOARD = 26
const Ramp = preload("res://loading_ramp.gd")
const DECKING = 5
const CANVAS := 37
const EDGE_BEAM := 38
const GAUGE := 39
const COACH_WALL := 40
const BOXCAR := 42
const VAN_FLOOR := 63
const PILOT_SLAT := 64
const CLERESTORY := 44
const BAY_PANEL := 56
const PORCH_TRIM := 59
const TICKETS = 23
const SIGN = 10 # Depot followed by the three Main Street signs.
static var grain: ImageTexture
static var linear_paints := {}

# Finishes and stone use the same 2.2 curve. Convert each tint once and
# pass it through the floating-point instance buffer. Round props, faces
# and glass retain their own material conventions.
static func linear_paint(paint: String) -> Color:
	if not linear_paints.has(paint):
		var c := Color(paint)
		linear_paints[paint] = Color(pow(c.r,2.2),pow(c.g,2.2),pow(c.b,2.2))
	return linear_paints[paint]

static func noise_texture() -> Texture2D:
	if not grain:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.042
		noise.fractal_octaves = 5
		var img := noise.get_seamless_image(512,512)
		img.generate_mipmaps()
		grain = ImageTexture.create_from_image(img)
	return grain

var rng := RandomNumberGenerator.new()

func part(p: Vector3, size: Vector3, paint: String, angles := Vector3.ZERO, shape := 0, finish_id := -1, boards := 1):
	var transform_part := Transform3D(Basis.from_euler(angles).scaled_local(size), p)
	if finish_id<0:
		if paint==ROOF:
			finish_id = 4
		elif paint in [IRON,BRASS,"ab301e","554c43","c1b5a2","795335","474144","522820"]:
			finish_id = 2
		elif shape==3:
			finish_id = 3
		elif shape==1 and paint=="b0703c":
			finish_id = 1
		else:
			finish_id = 0
	var color := Color(paint) if shape==2 or shape==4 or shape==HEAD else linear_paint(paint)
	groups[shape].append([transform_part,color,Color(finish_id,p.x,p.z,boards)])

func town_badge(p: Vector3,city: int, magnification := 1.):
	match city:
		0: # Anvil
			part(p+magnification*Vector3(0,.007,0),magnification*Vector3(.032,.007,.004),BRASS)
			part(p,magnification*Vector3(.012,.013,.004),BRASS)
			part(p-magnification*Vector3(0,.008,0),magnification*Vector3(.023,.005,.004),BRASS)
		1: # Apple
			for side in [-1,1]:
				part(p+magnification*Vector3(side*.005,-.003,0),magnification*Vector3(.014,.017,.004),BRASS,Vector3.ZERO,2)
			part(p+magnification*Vector3(.004,.009,0),magnification*Vector3(.012,.005,.004),BRASS,Vector3(0,0,.49))
		2: # Theatre star
			for i in 5:
				var ray := i*TAU/5.
				part(p+magnification*Vector3(0,.005,0).rotated(Vector3.BACK,ray),magnification*Vector3(.007,.015,.004),BRASS,Vector3(0,0,ray))

func post(x, z, h, color, width = 0.1):
	part(Vector3(x,h/2,z),Vector3(width,h,width),color)

# A latitude grid collapses half its end triangles at the poles. Keep the
# original normals at the seam and both poles.
static func round_mesh(source: SphereMesh) -> ArrayMesh:
	var arrays := source.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedInt32Array()
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		if (b-a).cross(c-a).length_squared()>1e-10:
			faces.append(indices[i])
			faces.append(indices[i+1])
			faces.append(indices[i+2])
	# Solid paint permits joining both poles and the seam.
	arrays[Mesh.ARRAY_TEX_UV] = null
	var joined := {}
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for j in faces.size():
		var k := faces[j]
		var key: Variant = vertices[k].snapped(Vector3.ONE*0.00001)
		if not joined.has(key):
			joined[key] = points.size()
			points.append(vertices[k])
			normals.append(arrays[Mesh.ARRAY_NORMAL][k])
		faces[j] = joined[key]
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	arrays[Mesh.ARRAY_INDEX] = faces
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,source.material)
	return result

# Props and stones share immutable materials. Their color lives on each
# instance, so rebuilding Main Street can reuse both meshes.
static var round_parts := {}
static var drums := {}

# Distant cylinders keep alternate rim vertices. Retain the duplicate
# seam endpoints so the timber UVs still wrap at exactly the same place.
static func distant_ring(n: int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for i in range(0,n,2):
		var j := i+n+1
		indices.append_array([i,i+2,j,i+2,j+2,j])
	for cap in 2:
		var rim := 2*(n+1)+cap*(n+2)+1
		for i in range(2,n-2,2):
			indices.append_array([rim,rim+i+2-2*cap,rim+i+2*cap])
	return indices

# The side strip stays intact. On each flat end fan from a rim vertex
# instead of the center. Cap UVs and normals are affine across the face.
static func capped_mesh(source: CylinderMesh) -> ArrayMesh:
	var n := source.radial_segments
	var arrays := source.get_mesh_arrays()
	var sides: PackedInt32Array = arrays[Mesh.ARRAY_INDEX].slice(0,n*6)
	for cap in 2:
		var rim := 2*(n+1)+cap*(n+2)+1
		for i in range(1,n-1):
			sides.append(rim)
			sides.append(rim+i+1-cap)
			sides.append(rim+i+cap)
	arrays[Mesh.ARRAY_INDEX] = sides
	var result := ArrayMesh.new()
	var lod := {0.058 if n==12 else 0.046:distant_ring(n)}
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)
	result.surface_set_material(0,source.material)
	return result

func part_mesh(shape: int) -> Mesh:
	if shape==1 and drums.has(large_wheels):
		return drums[large_wheels]
	if round_parts.has(shape):
		return round_parts[shape]
	if shape==HEAD:
		round_parts[HEAD] = preload("res://face.gd").cast()
		return round_parts[HEAD]
	var mesh: Mesh
	match shape:
		0, 4, 5: mesh = BoxMesh.new()
		1:
			var drum := CylinderMesh.new()
			drum.top_radius = 0.5
			drum.bottom_radius = 0.5
			drum.height = 1.0
			drum.radial_segments = 16 if large_wheels else 12
			drum.rings = 0
			mesh = drum
		2:
			var sphere := SphereMesh.new()
			sphere.radial_segments = 7
			sphere.rings = 2
			mesh = sphere
		3:
			round_parts[shape] = Stones.cobble()
			return round_parts[shape]
	if shape in [0,1,5]:
		var mat := ShaderMaterial.new()
		mat.shader = FINISH
		if shape==0:
			# Box batches have no clock faces. Use their dial slot for the cab.
			if large_wheels:
				mat.set_shader_parameter("dial",preload("res://art/seven.svg"))
				# Rolled steel is sampled by the round batch only. Use
				# this sampler for the chest lining on the engine boxes.
				mat.set_shader_parameter("rolled",preload("res://art/foundry.svg"))
			if slide_start>=0:
				mat.set_shader_parameter("travelers",preload("res://art/travelers.svg"))
			mat.set_shader_parameter("signs",preload("res://art/signs.png"))
		elif shape==1:
			if not large_wheels: mat.set_shader_parameter("dial",preload("res://art/dial.png"))
			mat.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
			mat.set_shader_parameter("signs",preload("res://art/cask_marks.svg"))
		mat.set_shader_parameter("wood",preload("res://art/timber.png"))
		mat.set_shader_parameter("rock",preload("res://art/grit.png"))
		mesh.material = mat
	elif shape==4:
		glass = ShaderMaterial.new()
		glass.shader = preload("res://panes.gdshader")
		glass.set_shader_parameter("horizon",preload("res://art/horizon.png"))
		glass.set_shader_parameter("sorting_room",preload("res://art/office.png"))
		if street_details:
			glass.set_shader_parameter("mercantile",preload("res://art/mercantile.png"))
		mesh.material = glass
	else:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mesh.material = mat
	if mesh is CylinderMesh:
		mesh = capped_mesh(mesh)
		drums[large_wheels] = mesh
	if mesh is SphereMesh:
		mesh = round_mesh(mesh)
		round_parts[shape] = mesh
	return mesh

func finish(keep_batches := false):
	for shape in groups.size():
		var items: Array = groups[shape]
		if items.is_empty():
			continue
		var mesh := part_mesh(shape)
		if shape==5 and tasting_rack:
			tile_glaze = mesh.material
			tile_glaze.set_shader_parameter("signs",preload("res://art/blends.svg"))
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		# Solid-colored props and the stationary rocks only need paint.
		batch.use_custom_data = shape!=2 and shape!=3
		batch.mesh = mesh
		batch.instance_count = items.size()
		var node: MultiMeshInstance3D
		if shape==3:
			scatter = Stones.new()
			scatter.multimesh = batch
			scatter.prepare(items)
			node = scatter
		else:
			for i in items.size():
				batch.set_instance_transform(i,items[i][0])
				batch.set_instance_color(i,items[i][1])
				if batch.use_custom_data: batch.set_instance_custom_data(i,items[i][2])
			node = MultiMeshInstance3D.new()
			node.multimesh = batch
		if not fair_offsets.is_empty() and fair_offsets[shape]<items.size():
			fair_batches[batch] = fair_offsets[shape]
		if crew:
			crew.parts[shape] = batch
		if keep_batches or not actors.is_empty():
			batches[shape] = batch
		if shape==0 and slide_start>=0:
			boxes = batch
			for j in range(slide_start,items.size()):
				if j>=truck_start and j<landing_start: continue
				sliders.append(items[j][0])
		if not depot_offsets.is_empty() and depot_offsets[shape]<items.size():
			depot_batches[batch] = depot_offsets[shape]
			if depot_offsets[shape]==0:
				depot_only.append(node)
			if shape<3 or shape==HEAD:
				platform.parts[shape] = batch
			if shape==5: sleepers = batch
			if shape in [4,5]:
				var per_lamp := 1 if shape==4 else 9
				lamp_batches[batch] = per_lamp
				batch.visible_instance_count = batch.instance_count-3*per_lamp
			if shape==0:
				mail_batch = batch
				batch.visible_instance_count = mail_sizes[0]
		if shape==HEAD:
			node.visibility_range_end = 8 if crew else 14
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shape in [3,4,5] or (shape==2 and street_details):
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		items.clear()

func repack():
	# Reuse allocated buffers. Only a previously unseen shape needs a node.
	for shape in batches:
		var batch: MultiMesh = batches[shape]
		var items: Array = groups[shape]
		if items.size()>batch.instance_count:
			batch.instance_count = items.size()
		for j in items.size():
			batch.set_instance_transform(j,items[j][0])
			batch.set_instance_color(j,items[j][1])
			if batch.use_custom_data: batch.set_instance_custom_data(j,items[j][2])
		batch.visible_instance_count = items.size()
		items.clear()
	finish()
	# A zero instance count alone still submitted empty shadow passes on Mesa.
	for batch_node in get_children():
		batch_node.visible = batch_node.multimesh.visible_instance_count!=0

const WOOD = "73422b"
const IRON = "26252a"
const BRASS = "e6a343"
const GREEN = "244539"
const ROOF = "873e30"

func trestle_brace(a: Vector3, b: Vector3):
	var span := b-a
	var rot := Basis(Quaternion(Vector3.UP,span.normalized())).get_euler()
	part((a+b)*0.5,Vector3(0.075,span.length(),0.075),"a8683c",rot)

func trestle_bent(terrain, frame: Transform3D, previous: Transform3D, rot: Vector3):
	part(frame*Vector3(0,-0.22,0),Vector3(1.36,0.14,0.18),"75442d",rot)
	part(frame*Vector3(0,-1.17,0),Vector3(1.26,0.12,0.17),"543328",rot)
	for side in [-1,1]:
		var x: float = side*0.47
		part(frame*Vector3(x,-0.99,0),Vector3(0.15,1.52,0.15),"693828",rot)
		part(frame*Vector3(x,-1.46,0),Vector3(0.29,0.52,0.29),"786252",rot,0,3)
		# Iron washers on the outer faces of the cap and sill. Reuse the
		# shadowless rail batch for the small projecting bolt heads.
		for height in [-0.22,-1.17]:
			var edge: float = 0.68 if height>-1 else 0.63
			var outer := frame*Vector3(edge*side,height,0)
			if terrain.elevation(outer.x,outer.z)>height+0.15:
				continue
			part(outer,Vector3(0.023,0.096,0.118),IRON,rot,5)
			part(frame*Vector3((edge+0.019)*side,height,0),Vector3(0.032,0.047,0.047),"987359",rot,5,2)
		trestle_brace(frame*Vector3(x,-0.29,0.09*side),frame*Vector3(-x,-1.15,0.09*side))
		if previous!=Transform3D.IDENTITY:
			# Connect real pile positions so the outside braces follow the longer arc.
			for end in [-1,1]:
				var offset: float = side*(0.47+end*0.09)
				trestle_brace(previous*Vector3(offset,-0.72+end*0.45,0),frame*Vector3(offset,-0.72-end*0.45,0))

const MainValley = preload("res://valley.gd")
var valley: MainValley

func landscape(path: Curve3D):
	rng.seed = 1887
	valley = MainValley.new()
	add_child(valley)
	valley.build(noise_texture())
	part(Vector3(0,-2.11,0),Vector3(32.6,0.35,22.6),"452620")
	part(Vector3(0,-2.225,0),Vector3(32.8,0.10,22.8),"71381e")
	part(Vector3(0,-1.99,0),Vector3(32.63,0.048,22.63),"ca864a")
	part(Vector3(0,-1.92,0),Vector3(32.23,0.09,22.23),"a66532")
	for i in 301:
		var angle := TAU*i/300.0
		path.add_point(Vector3(-12*sin(angle),0,7.8*cos(angle)))
	var step := path.get_baked_length()/240
	var bridge_start: int = groups[0].size()
	var last_bent := Transform3D.IDENTITY
	var bridges := PackedByteArray()
	for i in 240:
		var frame := path.sample_baked_with_rotation(i*step)
		var yaw := frame.basis.get_euler().y
		var rot := Vector3(0,yaw,0)
		bridges.append(int(valley.river(frame.origin.x,frame.origin.z) < 1.95))
		if bridges[i]:
			for side in [-1,1]:
				part(frame*Vector3(0.48*side,-0.07,0),Vector3(0.15,0.19,step*1.15),WOOD,rot)
			if i%4==0:
				trestle_bent(valley,frame,last_bent,rot)
				last_bent = frame
		else:
			last_bent = Transform3D.IDENTITY
		tie_indices.append(groups[5].size())
		part(frame.origin+Vector3.UP*0.075,Vector3(1.15,0.08,0.13),WOOD,rot,5,8)
	track = preload("res://track.gd").new()
	add_child(track)
	track.build(path,bridges)
	if "--integration" in OS.get_cmdline_user_args():
		for i in range(bridge_start,groups[0].size()):
			clearance_samples.append(groups[0][i][0])
	mesas = preload("res://mesas.gd").new()
	add_child(mesas)
	flora = preload("res://flora.gd").new()
	add_child(flora)
	flora.build(valley)
	creek_stones(valley)
	for i in 980:
		var x := rng.randf_range(-15.86,15.86)
		var z := rng.randf_range(-10.9,10.9)
		var bank := valley.river(x,z)
		if valley.grade(x,z)<0.75 or (absf(x)<7.1 and z>-3.7 and z<6.38):
			continue
		var y := valley.elevation(x,z)
		var r := rng.randf_range(0.04,0.19)
		# Place the loose talus at the foot of the cut. On the sheer
		# bank even a buried centre leaves most of the stone hanging.
		if bank<1.95 and y<-.1:
			var channel := valley.channel(z)
			x = channel+signf(x-channel)*(.69+.031*(i%8))
			y = valley.WATER-.022
			r *= 2.13
		elif y>.52:
			r *= 2.55
		var paint = ["80604e","805c47","ba7651","946952","ceb28d"][i%5]
		part(Vector3(x,y-0.01,z),Vector3(r*1.4,r*0.89,r),paint,Vector3(0,i,0.2),3)
	ranch()
	before_boardwalk = groups[0].size()
	part(Vector3(0,0.17,4.65),Vector3(10,0.34,3.4),"ad7247",Vector3.ZERO,0,DECKING,80)
	# Keep the removable depot at the end of each batch, with no extra draws.
	for group in groups:
		depot_offsets.append(group.size())
	depot()
	# Water and spray must end the cylinder and sphere batches.
	crane = preload("res://water_crane.gd").new()
	crane.build(self)
	mail_desk()
	# One glass pane and nine trim pieces per completed night chart.
	for i in 3:
		var center := Vector3([0.82,0.36,1.28][i],1.645+(i-1)*0.025,6.059)
		var hook := 1.93-center.y-0.11
		part(center+Vector3.UP*(0.11+hook/2),Vector3(0.014,hook,0.014),IRON,Vector3.ZERO,5)
		part(center,Vector3(0.146,0.18,0.146),"ffc545",Vector3.ZERO,4,2,i)
		for side in [-1,1]:
			part(center+Vector3.UP*0.094*side,Vector3(0.186,0.022,0.186),BRASS,Vector3.ZERO,5)
			part(center+Vector3.UP*0.115*side,Vector3(0.132,0.022,0.132),GREEN,Vector3.ZERO,5)
			for z in [-1,1]:
				part(center+Vector3(0.072*side,0,0.072*z),Vector3(0.014,0.18,0.014),IRON,Vector3.ZERO,5)
	finish()

func ride(enabled: bool):
	mesas.visible = not enabled

func show_lamps(club):
	# Pack earned plates in chart order even when Orion was solved first.
	var plates := Vector3.ZERO
	var count := 0
	var mask := 0
	for i in 3:
		if club.marks[i]==club.full(i):
			plates[count] = i
			mask |= 1<<i
			count += 1
	if mask==lamp_mask: return
	lamp_mask = mask
	lamps = count
	glass.set_shader_parameter("charts",plates)
	glass.set_shader_parameter("lanterns",preload("res://art/lanterns.png") if count else null)
	if not cut_open:
		for batch in lamp_batches:
			batch.visible_instance_count = batch.instance_count-(3-lamps)*lamp_batches[batch]

func cutaway(enabled: bool, keep_platform := true):
	cut_open = enabled
	if goods_light: goods_light.visible = not enabled and goods_light.light_energy>0.
	platform.flag.visible = not enabled
	mail_batch.mesh.material.set_shader_parameter("platform_cutaway",enabled)
	for node in depot_only:
		node.visible = not enabled
	if smoke: smoke.visible = not enabled
	if theatre: theatre.visible = not enabled
	if replies: replies.visible = not enabled
	if porter_line: porter_line.visible = not enabled
	if supper_table: supper_table.visible = not enabled
	if pips: pips.visible = not enabled
	if counter: counter.visible = not enabled
	if penny_whistle: penny_whistle.visible = not enabled
	if depot_copy: depot_copy.visible = not enabled
	if parcel_tray: parcel_tray.visible = not enabled
	if note_bundle: note_bundle.visible = not enabled
	if evening_book: evening_book.visible = not enabled
	if tiles:
		tiles.visible = not enabled
	if pins:
		pins.visible = not enabled
	if pots:
		pots.visible = not enabled
	for batch in depot_batches:
		var full: int = mail_sizes[mail_level] if batch==mail_batch else -1
		if batch in lamp_batches:
			full = batch.instance_count-(3-lamps)*lamp_batches[batch]
		var offset: int = before_boardwalk if batch==mail_batch and not keep_platform else depot_batches[batch]
		batch.visible_instance_count = offset if enabled else full
	crane.cut_open = enabled
	if not enabled:
		crane.show_flow(platform.parts)
	flora.cutaway(enabled)

# The cabinet and each stack of letters occupy successive ranges at the
# end of the depot box batch. Reveal them without rebuilding the railway.
func show_mail(count: int, marks := 0, stars := 0):
	glass.set_shader_parameter("round_letters",stars)
	glass.set_shader_parameter("postmarks",marks)
	mail_level = 1+count
	if not cut_open:
		mail_batch.visible_instance_count = mail_sizes[mail_level]

func mail_desk():
	mail_sizes.append(groups[0].size())
	var p := Vector3(0.85,0.34,5.73)
	var blue := "23425a"
	var oak := "98512d"
	part(p+Vector3(0,0.32,0),Vector3(1.15,0.64,0.42),blue)
	for h in [0.036,0.634,1.105]:
		part(p+Vector3(0,h,0),Vector3(1.23,0.067,0.5),oak)
		part(p+Vector3(0,h,0.253),Vector3(1.21,0.012,0.012),BRASS)
	for side in [-1,1]:
		part(p+Vector3(side*0.55,0.34,0.22),Vector3(0.056,0.55,0.04),oak)
		for h in [0.145,0.333,0.521]:
			part(p+Vector3(side*0.397,h,0.218),Vector3(0.21,0.135,0.028),oak)
			part(p+Vector3(side*0.397,h,0.24),Vector3(0.072,0.026,0.03),BRASS)
	# Enamel envelope above the letter slot.
	part(p+Vector3(0,0.39,0.216),Vector3(0.36,0.219,0.017),"ffedb7")
	for side in [-1,1]:
		part(p+Vector3(side*0.088,0.436,0.229),Vector3(0.214,0.014,0.009),blue,Vector3(0,0,side*0.58))
	part(p+Vector3(0,0.186,0.224),Vector3(0.452,0.084,0.027),BRASS)
	part(p+Vector3(0,0.186,0.242),Vector3(0.392,0.037,0.011),"1e161a")
	part(p+Vector3(0,0.87,-0.18),Vector3(1.14,0.43,0.04),"331c19")
	for i in 4:
		part(p+Vector3(-0.56+i*1.12/3,0.87,0),Vector3(0.026,0.43,0.39),oak)
	part(p+Vector3(0,0.873,0),Vector3(1.14,0.026,0.39),oak)
	mail_sizes.append(groups[0].size())
	for i in 3:
		for j in 2:
			var slot := p+Vector3((i-1)*1.12/3,0.677+0.221*j,0.04)
			for k in range(3+i+j):
				part(slot+Vector3(0,k*0.018,0.014*cos(k)),Vector3(0.283,0.016,0.31),"f7dda8" if k%2 else "d8b572",Vector3(0,k*0.031,0))
			part(slot+Vector3(0,0.009*(3+i+j),0.171),Vector3(0.024,0.018*(3+i+j),0.107),"ac3020")
		mail_sizes.append(groups[0].size())

# Two opposed tapers reuse the drum batch. The shader continues the staves
# across the waist and fits the hoops, lid and bung to the same surfaces.
const CASK := 32

func cask(center: Vector3, diameter: float, height: float, oak: String, turn: float, mark := 0):
	for half in 2:
		var y := (half-0.5)*height*0.5
		part(center+Vector3.UP*y,Vector3(diameter,height*0.5,diameter),oak,Vector3(0,turn,0),1,CASK+half,mark)

func depot():
	# Leave the turning truck clear at the east end. Keep the two
	# footprints in sync with the boardwalk shade in finishes.gdshader.
	for x in [-4.3,4.68]:
		for z in [5.68,5.12]:
			cask(Vector3(x,0.57,z if x<0 else z-0.66),0.48,0.49,"b57742" if z>5.5 else "986138",x+z)
	platform = preload("res://platform.gd").new()
	platform.build(self)
	house(-1,4.1,5.6,1.95,"b0875c",true)
	ticket_window()
	goods_entrance()
	for x in [-3.78,1.78]:
		part(Vector3(x,1.12,5.155),Vector3(0.109,1.58,0.122),GREEN)
	for x in [-2.736,0.736]:
		for side in [-1,1]:
			part(Vector3(x+side*0.36,1.153,5.292),Vector3(0.066,0.958,0.058),"41634d",Vector3.ZERO,5)
		part(Vector3(x,1.234,5.295),Vector3(0.7,0.031,0.035),"946035",Vector3.ZERO,5)
		part(Vector3(x,1.724,5.246),Vector3(0.983,0.043,0.23),"48654b",Vector3.ZERO,5)
		part(Vector3(x,0.596,5.219),Vector3(0.778,0.063,0.119),"365842",Vector3.ZERO,5)
		part(Vector3(x,0.655,5.259),Vector3(0.91,0.056,0.205),GREEN)
		part(Vector3(x,1.668,5.239),Vector3(0.91,0.082,0.179),GREEN)
	for side in [-1,1]:
		part(Vector3(-1+side*0.143,1.256,5.297),Vector3(0.25,0.518,0.028),"ffbe56",Vector3.ZERO,4,OFFICE)
		part(Vector3(-1+side*0.143,0.636,5.296),Vector3(0.219,0.424,0.039),"37604a")
	part(Vector3(-0.78,0.916,5.335),Vector3(0.069,0.094,0.067),BRASS)
	for x in [-3.7,-2,0,1.7]:
		part(Vector3(x,0.98,5.95),Vector3(0.1,1.96,0.1),GREEN,Vector3.ZERO,0,PORCH_TRIM)
		for y in [0.765,1.57]:
			part(Vector3(x,y,5.95),Vector3(0.147,0.048,0.147),"466953",Vector3.ZERO,5)
		part(Vector3(x,0.35,5.95),Vector3(0.2,0.063,0.2),"294137",Vector3.ZERO,5)
		part(Vector3(x,1.776,6.078),Vector3(0.13,0.22,0.13),"ffbd43",Vector3.ZERO,4)
		for y in [1.654,1.895]:
			part(Vector3(x,y,6.078),Vector3(0.19,0.047,0.19),IRON)
	for i in 16:
		part(Vector3(-4.7+i*0.625,0.146,6.365),Vector3(0.093,0.29,0.086),WOOD)
	part(Vector3(0,0.298,6.369),Vector3(10,0.081,0.069),"916039",Vector3.ZERO,0,EDGE_BEAM)
	water_tower()
	flora.trunks(self)

func water_tower():
	for side in [-1,1]:
		var x: float = 3.3+side*0.55
		for z in [3.8,4.9]:
			post(x,z,2.35,WOOD,0.18)
		for tilt in [-0.55,0.55]:
			part(Vector3(3.3,1.3,4.35+side*0.55),Vector3(0.1,2.1,0.1),WOOD,Vector3(0,0,tilt))
			part(Vector3(x,1.3,4.35),Vector3(0.1,2.1,0.1),WOOD,Vector3(tilt,0,0))
	# The tank rests on paired timber stringers and a plank deck.
	for x in [2.75,3.85]:
		part(Vector3(x,2.105,4.35),Vector3(0.19,0.195,1.98),"74402a")
	part(Vector3(3.3,2.21,4.35),Vector3(2.065,0.118,2.08),"975d36",Vector3(0,PI/2,0),5,DECKING,9)
	# The upper and lower bands stand proud of the three inner hoops.
	part(Vector3(3.3,3.085,4.35),Vector3(1.92,1.69,1.92),"be804a",Vector3.ZERO,1,1,48)
	for i in [0,4]:
		part(Vector3(3.3,2.37+i*0.36,4.35),Vector3(1.96,0.055,1.96),IRON,Vector3.ZERO,1)
	# Sheet-metal cap, inspection ladder, hoops and supply pipe.
	part(Vector3(3.3,4.20,4.35),Vector3(2.22,0.54,2.22),ROOF,Vector3.ZERO,1,9)
	part(Vector3(3.3,3.95,4.35),Vector3(2.23,0.054,2.23),IRON,Vector3.ZERO,1)
	part(Vector3(3.3,4.52,4.35),Vector3(0.14,0.16,0.14),IRON,Vector3.ZERO,1)
	for j in 12:
		var angle := TAU*j/12.0
		var radius := Vector3(sin(angle),0,cos(angle))
		var center := Vector3(3.3,4.21,4.35)+radius*0.616
		part(center,Vector3(0.026,0.03,1.113),"653625",Vector3(0.493,angle,0),5)
	# Clear both the deck and the drip edge. The outer stile needs
	# longer stand-offs to reach the hoops around the curved tank.
	for side in [-1,1]:
		var z: float = 4.91+side*0.145
		part(Vector3(2.16,2.23,z),Vector3(0.043,3.78,0.041),WOOD)
		var reach := 0.52 if side>0 else 0.33
		for y in [2.37,3.81]:
			part(Vector3(2.127+reach*0.5,y,z),Vector3(reach,0.049,0.062),IRON,Vector3.ZERO,5)
	for j in 17:
		part(Vector3(2.16,0.47+j*0.21,4.91),Vector3(0.05,0.033,0.37),"b07b41",Vector3.ZERO,5)
	for y in [2.37,3.09]:
		part(Vector3(4.29,y,4.35),Vector3(0.197,0.051,0.157),"ac5834",Vector3.ZERO,5,2)
	part(Vector3(4.31,1.65,4.35),Vector3(0.125,3.34,0.125),IRON,Vector3.ZERO,1)
	part(Vector3(4.2,3.23,4.35),Vector3(0.16,0.43,0.16),IRON,Vector3(0,0,PI/2),1)

# Back slope of the standing-seam roof. Set the shaft through the roof
# and lap the flashing over the raised seams on both sides.
const BRICK := 36
var flues: Array[Vector3] = []
var smoke: MultiMeshInstance3D

func light_stoves(ribbon: QuadMesh):
	if flues.is_empty(): return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = ribbon
	batch.instance_count = flues.size()
	for i in flues.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,flues[i]))
	smoke = MultiMeshInstance3D.new()
	smoke.multimesh = batch
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.extra_cull_margin = 2.5
	smoke.visibility_range_end = 45. if street_details else 40.
	add_child(smoke)

func chimney(base: Vector3):
	flues.append(base+Vector3.UP*1.51)
	part(base+Vector3.UP*0.88,Vector3(0.38,1.12,0.41),"a35134",Vector3.ZERO,0,BRICK)
	var flashing := 0.34+0.48*tan(0.34)+0.115
	part(base+Vector3.UP*flashing,Vector3(0.555,0.041,0.55),"56453d",Vector3(-0.34,0,0),0,2)
	# Projecting brick course below a soot-darkened, hollow coping.
	part(base+Vector3.UP*1.32,Vector3(0.444,0.077,0.46),"88412b",Vector3.ZERO,5,3)
	part(base+Vector3.UP*1.442,Vector3(0.32,0.01,0.32),"271f1e",Vector3.ZERO,5,3)
	for side in [-1,1]:
		part(base+Vector3(0,1.492,0.183*side),Vector3(0.48,0.11,0.124),"995037",Vector3.ZERO,5,3)
		part(base+Vector3(0.18*side,1.492,0),Vector3(0.12,0.11,0.242),"81422e",Vector3.ZERO,5,3)

# Town side of the depot. The wall backs the thin trim and door hardware,
# so only the projecting hood needs to cast an additional shadow.
const DEPOT_SIDING := 45
const GOODS_LEAF := 61
const GOODS_STRAP := 62
const GOODS_LAMP := Vector3(.108,1.53,2.702)
var goods_light: SpotLight3D

func light_goods(dusk: float, progress := 4.):
	# Match the flame delay in panes.gdshader on the dedication ride.
	var delay := (GOODS_LAMP.x+3.7)*.5
	goods_light.light_energy = 1.58*smoothstep(.1,.9,dusk)*smoothstep(delay,delay+.48,progress)
	goods_light.visible = not cut_open and goods_light.light_energy>0.

func goods_entrance():
	# Hang the lantern clear of the hood, sash and posted envelopes.
	var wick := GOODS_LAMP
	var bronze := "66422b"
	part(wick+Vector3(0,.039,.327),Vector3(.096,.286,.046),bronze,Vector3.ZERO,5)
	part(wick+Vector3(0,.185,.136),Vector3(.029,.032,.37),bronze,Vector3.ZERO,5)
	part(wick+Vector3(0,.115,.243),Vector3(.021,.021,.194),bronze,Vector3(.79,0,0),5)
	part(wick+Vector3(0,.153,0),Vector3(.059,.054,.059),bronze,Vector3.ZERO,5)
	for side in [-1,1]:
		part(wick+Vector3(0,.125*side,0),Vector3(.174,.033,.174),bronze,Vector3.ZERO,5)
	part(wick,Vector3(.13,.22,.13),"ffbd43",Vector3.ZERO,4,0,-1)
	goods_light = SpotLight3D.new()
	add_child(goods_light)
	goods_light.position = wick
	goods_light.basis = Basis.looking_at(Vector3(-1,-.61,.22))
	goods_light.light_color = Color("ffae55")
	goods_light.spot_angle = 69.
	goods_light.spot_range = 2.08
	goods_light.spot_attenuation = .66
	goods_light.spot_angle_attenuation = .58
	goods_light.distance_fade_enabled = true
	goods_light.distance_fade_begin = 13.
	goods_light.distance_fade_length = 6.
	light_goods(0.)
	# Recess a dark stop in the ten millimetre gap between the two leaves.
	part(Vector3(-1,1.036,3.019),Vector3(.0098,1.388,.074),"171412",Vector3.ZERO,5)

	for side in [-1,1]:
		var x: float = -1+side*1.81
		part(Vector3(x,1.157,3.016),Vector3(0.774,0.983,0.088),GREEN,Vector3.ZERO,5)
		part(Vector3(x,1.157,2.962),Vector3(0.645,0.84,0.033),"ffbe56",Vector3.ZERO,4,OFFICE)
		part(Vector3(x,1.157,2.927),Vector3(0.041,0.90,0.043),"41634d",Vector3.ZERO,5)
		part(Vector3(x,0.673,2.982),Vector3(0.912,0.058,0.205),GREEN,Vector3.ZERO,5)
		part(Vector3(x,1.675,2.985),Vector3(0.896,0.089,0.154),"406450",Vector3.ZERO,5)
		part(Vector3(-1+side*2.775,1.136,3.05),Vector3(0.107,1.618,0.124),GREEN,Vector3.ZERO,5)
		# Paired ledged doors with rising braces, hinge straps and pulls.
		var leaf: float = -1+side*0.381
		part(Vector3(-1+side*0.801,1.05,2.99),Vector3(0.09,1.45,0.137),GREEN,Vector3.ZERO,5)
		part(Vector3(leaf,1.036,3.008),Vector3(0.752,1.39,0.105),"527d61",Vector3.ZERO,5,GOODS_LEAF,side)
		part(Vector3(leaf,1.036,2.936),Vector3(0.078,1.45,0.044),GREEN,Vector3(0,0,side*0.478),5)
		for y in [0.451,1.623]:
			part(Vector3(leaf,y,2.93),Vector3(0.75,0.119,0.059),GREEN,Vector3.ZERO,5)
			part(Vector3(leaf+side*0.251,y,2.891),Vector3(0.342,0.054,0.023),IRON,Vector3.ZERO,5,GOODS_STRAP,side)
		# Keep the grip below the second row of envelopes. Both feet
		# meet the escutcheon, leaving a hand's breadth under the bar.
		var pull := Vector3(-1+side*.081,1.054,2.898)
		for offset in [-.059,.059]:
			part(pull+Vector3(0,offset,.032),Vector3(.032,.024,.054),BRASS,Vector3.ZERO,5)
		part(pull,Vector3(.022,.14,.022),BRASS,Vector3.ZERO,5)
	part(Vector3(-1,1.802,2.921),Vector3(1.946,0.083,0.398),ROOF,Vector3(-0.23,0,0))
	part(Vector3(-1,0.272,2.82),Vector3(1.829,0.136,0.305),"a57149",Vector3.ZERO,5,DECKING,12)
	part(Vector3(-1,0.104,2.684),Vector3(1.829,0.208,0.576),"835134",Vector3.ZERO,5,DECKING,12)

# The signed sheet count gives the shader both seam spacing and the
# downhill direction. Seat each folded rib in the pitched surface.
const TIN_SHEETS := 24
func tin_pitch(center: Vector3, width: float, thickness: float, depth: float, angle: float):
	var rot := Vector3(angle,0,0)
	part(center,Vector3(width,thickness,depth),ROOF,rot,0,4,int(signf(angle))*TIN_SHEETS)
	for j in range(1,TIN_SHEETS):
		var local := Vector3(width*(float(j)/TIN_SHEETS-0.5),thickness*0.5+0.009,0)
		part(center+local.rotated(Vector3.RIGHT,angle),Vector3(0.023,0.029,depth),"a15439",rot,5,2)

func house(x,z,w,h,paint,station := false,shop := 0):
	if station:
		part(Vector3(x,h/2,z),Vector3(w,h,2.1),"d2a56f",Vector3.ZERO,0,DEPOT_SIDING)
		# One attic spans both gables and closes the gaps under the eaves.
		part(Vector3(x,h+0.287,z),Vector3(w+0.11,0.58,3.32),"d2a56f",Vector3.ZERO,0,DEPOT_SIDING,0)
		for i in int(h/0.13):
			# The wall casts the shadow for the thin courses of siding.
			part(Vector3(x,i*0.13+0.063,z+1.064),Vector3(w,0.123,0.029),
				["dfbd88","d1aa74","e2bf8c","dab883"][i%4],Vector3(-0.105,0,0),5)
	else:
		# Keep the course spacing in world units on all three false fronts.
		# The roof plane is h+0.644 at the ridge and h+0.273
		# at the wall. Tuck the attic into the tin on both slopes.
		part(Vector3(x,(h+0.26)/2,z),Vector3(w,h+0.26,2.1),paint,Vector3.ZERO,0,DEPOT_SIDING,-1)
		part(Vector3(x,h+0.445,z),Vector3(w+0.012,0.38,2.14),paint,Vector3.ZERO,0,DEPOT_SIDING,0)
	for side in [-1,1]:
		var center := Vector3(x,h+0.34,z+side*0.86)
		var angle: float = 0.34*side
		if station:
			tin_pitch(center,w+0.5,0.14,1.88,angle)
		else:
			# End the front sheets inside the false front. Cutting only
			# the downhill end leaves the overlap at the ridge unchanged.
			var cut := 0.71 if side==1 else 0.
			center -= Vector3.BACK.rotated(Vector3.RIGHT,angle)*cut*0.5
			part(center,Vector3(w+0.09,0.14,1.88-cut),ROOF,Vector3(angle,0,0),0,4,side*12)
		var wx = x+side*w*0.31
		part(Vector3(wx,1.16,z+1.1),Vector3(0.78,1,0.09),GREEN)
		if station:
			part(Vector3(wx,1.16,z+1.16),Vector3(0.651,0.846,0.042),"ffbe56",Vector3.ZERO,4,OFFICE)
		else:
			part(Vector3(wx,1.16,z+1.16),Vector3(0.655,0.858,0.04),"ffbe56",Vector3.ZERO,4,CIDER_WINDOW if shop==2 and side==1 else SHOP_GLASS+shop-1)
			part(Vector3(wx,0.655,z+1.18),Vector3(0.876,0.072,0.19),"dbad6d")
			part(Vector3(wx,1.68,z+1.16),Vector3(0.864,0.064,0.14),"dbad6d")
	part(Vector3(x,0.86,z+1.12),Vector3(0.68,1.72,0.13),GREEN)
	chimney(Vector3(x-0.14,h,z-0.38))

const Motion = preload("res://motion.gd")
const AXLES := [-1.28,-0.74,0.1,0.99]
const CAR_AXLES := [-1.32,-0.68,0.68,1.32]
const TENDER_AXLES := [-0.74,-0.32,0.32,0.74]

func dome_cores():
	# Stop below the narrowing brass crown. The square corners are
	# 151 mm from the axis, outside the 147 mm ring at y=1.992.
	for x in [-0.45,0.145]:
		part(Vector3(x,1.773,0),Vector3(0.213,0.392,0.213),IRON)

func rolling_stock(engine: bool, freight := false):
	large_wheels = engine
	part(Vector3(0,0.72,0),Vector3(3.38,0.22,0.75 if engine else 1.06),IRON,Vector3.ZERO,0,VAN_FLOOR if freight else 2)
	for x in (AXLES if engine else CAR_AXLES):
		if engine and x>0:
			# The open driving wheels spin around a continuous axle.
			part(Vector3(x,0.60,0),Vector3(0.146,1.146,0.146),BRASS,Vector3(PI/2,0,0),1)
			continue
		for side in [-1,1]:
			part(Vector3(x,0.42,side*0.465),Vector3(0.48,0.16,0.48),IRON,Vector3(PI/2,0,0),1,7)
	if engine:
		boiler()
		metalwork = preload("res://metalwork.gd").new()
		add_child(metalwork)
		# Solid cores inside the turned shells cast shadows in the frame's
		# existing batch. The decorative profiles only draw in the main view.
		metalwork.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part(Vector3(-1.18,1.816,0),Vector3(0.173,0.487,0.173),IRON)
		part(Vector3(-1.18,2.053,0),Vector3(0.303,0.151,0.303),IRON)
		dome_cores()
		fittings()
		pilot()
		crew = preload("res://crew.gd").new()
		cab()
		part(Vector3(1,1.875,0),Vector3(1.33,0.046,1.25),IRON)
	else:
		coach(freight)
		if not freight:
			# Record the shell, both sliding doors and trim before the
			# builder discards its arrays. No GPU readback on a change.
			var original := []
			for paint in COACH_PAINTS[-1]: original.append(linear_paint(paint))
			for i in truck_start:
				var slot := original.find(groups[0][i][1])
				if slot>=0: coach_paint[i] = slot
	finish()
	if freight:
		boxes.mesh.material.set_shader_parameter("signs",preload("res://art/boxcar.svg"))

const COACH_PAINTS := [
	["941f23","55201b","8b231e","7b2121"],
	["136047","13372d","26643d","154633"],
	["234c80","1c263f","334d73","25385f"],
	["bc6826",WOOD,"853c1c","9c481e"]
]
var coach_paint := {}
var lender := -1

func lend(town: int):
	if lender==town: return
	lender = town
	var colors: Array = COACH_PAINTS[town]
	for i in coach_paint: boxes.set_instance_color(i,linear_paint(colors[coach_paint[i]]))

# The fascia under the clerestory carries the earned story plates.
# Keep the crown and both sloping ends inside the tunnel clearance.
func clerestory():
	part(Vector3(0,2.065,0),Vector3(2.84,0.15,0.668),"853c1c",Vector3.ZERO,0,CLERESTORY)
	for side in [-1,1]:
		part(Vector3(0,2.018,side*0.341),Vector3(2.91,0.027,0.042),BRASS)
		part(Vector3(side*1.52,2.019,0),Vector3(0.27,0.138,0.665),WOOD,Vector3(0,0,-side*0.57))
		part(Vector3(side*1.571,2.085,0),Vector3(0.265,0.043,0.786),"493932",Vector3(0,0,-side*0.57),0,4)
	# Five overlapping strips follow a shallow circular barrel vault.
	for i in range(-2,3):
		var angle := i*0.115
		var center := Vector3(0,2.17-1.4*(1.-cos(angle)),1.4*sin(angle))
		part(center,Vector3(2.946,0.052,0.169),"493932",Vector3(angle,0,0),0,4)

var roof_start := -1
var roof_parts := []

func lift_roof(open: bool):
	for j in roof_parts.size():
		var pose: Transform3D = roof_parts[j]
		if open:
			pose.origin = Vector3(0,.71,0)
			pose.basis = Basis.IDENTITY.scaled(Vector3.ONE*.001)
		boxes.set_instance_transform(roof_start+j,pose)

func freight_roof():
	roof_start = groups[0].size()
	# Shallow tin slopes lap over the fascia and meet beneath the walk.
	part(Vector3(0,1.915,0),Vector3(3.32,0.12,1.16),"552e22")
	for side in [-1,1]:
		part(Vector3(0,1.978,side*0.314),Vector3(3.4,0.115,0.658),"684940",Vector3(side*0.15,0,0),0,4)
	# Raised cleats keep the running boards clear of the ridge.
	for i in range(-2,3):
		part(Vector3(i*0.78,2.099,0),Vector3(0.065,0.052,0.36),WOOD)
	for i in 3:
		part(Vector3(0,2.142,(i-1)*0.112),Vector3(3.46,0.036,0.102),["996640","a77650","905937"][i])
	for j in range(roof_start,groups[0].size()): roof_parts.append(groups[0][j][0])
	# Strap ladder on the trailing end, clear of the sliding side door.
	for side in [-1,1]:
		part(Vector3(1.618,1.344,side*0.159),Vector3(0.097,1.036,0.033),"474144")
	for i in 5:
		part(Vector3(1.675,0.926+i*0.209,0),Vector3(0.033,0.033,0.374),"795335")

const GRAB_RAIL := Vector3(-1.526,1.30,-0.664)

# Two arch-bar trucks per car. Each journal sits just beyond the tire.
# The fixed bars, door and retractable landing share the body batch.
func trucks():
	for pair in [0,2]:
		var center: float = (CAR_AXLES[pair]+CAR_AXLES[pair+1])*0.5
		for side in [-1,1]:
			var z: float = side*0.57
			part(Vector3(center,0.602,z),Vector3(0.81,0.064,0.106),"474144")
			part(Vector3(center,0.333,z),Vector3(0.28,0.038,0.067),"554c43")
			for j in 2:
				var x: float = CAR_AXLES[pair+j]
				var sign_x := 2*j-1
				part(Vector3(x,0.495,z),Vector3(0.155,0.222,0.083),IRON)
				part(Vector3(x,0.42,z+side*0.05),Vector3(0.124,0.115,0.033),"554c43")
				part(Vector3(x,0.467,z+side*0.072),Vector3(0.138,0.022,0.02),BRASS)
				part(Vector3(center+sign_x*0.2,0.37,z),Vector3(0.197,0.038,0.065),"554c43",Vector3(0,0,sign_x*0.41))
				part(Vector3(center+sign_x*0.112,0.465,z),Vector3(0.036,0.24,0.071),"474144")
			for y in [0.387,0.437,0.487,0.537]:
				part(Vector3(center,y,z),Vector3(0.187,0.028,0.061),"795335")

func fit_trucks(depth: float, pixels: float):
	var detailed := pixels*0.48 > depth*(20. if truck_detail else 24.)
	if detailed==truck_detail: return
	truck_detail = detailed
	if slide_amount==0.: boxes.visible_instance_count = landing_start if detailed else truck_start

func coach(freight: bool):
	var body := "91452b" if freight else "bc6826"
	var door := -0.93 if freight else -1.14
	slide_width = 1.04 if freight else 0.68
	var edge := door + slide_width/2
	# Recess the entrance, leaving the outer sill and rear wall intact.
	if freight:
		freight_roof()
	else:
		part(Vector3(0,1.93,0),Vector3(3.4,0.15,1.25),IRON)
		clerestory()
	var wall := BOXCAR if freight else COACH_WALL
	# The north platform is on the other side of the car. Its sliding
	# panel and trim stay in the existing box batch with the fixed wall.
	var rear: int = groups[0].size()
	part(Vector3((edge+1.57)/2,1.34,.46),Vector3(1.57-edge,1.03,.13),body,Vector3.ZERO,0,wall,1)
	part(Vector3(door,1.34,.474),Vector3(slide_width,1.03,.13),body,Vector3.ZERO,0,BOXCAR if freight else 0,1)
	part(Vector3(-1.52,1.34,.46),Vector3(.1,1.03,.13),WOOD)
	if freight:
		# Carts turn along the floor once the back wheels clear the sill.
		# Leave a clear passage between both skins, capped at the far end.
		part(Vector3((edge+1.57)/2,1.34,-.47),Vector3(1.57-edge,1.03,.06),body,Vector3.ZERO,0,wall,-1)
		part(Vector3(1.52,1.34,-.0225),Vector3(.1,1.03,.835),body)
		# Lap the jamb behind the closed door while leaving its slide free.
		part(Vector3(-1.5,1.34,-.051),Vector3(.14,1.03,.998),body)
	else:
		part(Vector3((edge+1.57)/2,1.34,-0.03),Vector3(1.57-edge,1.03,0.94),body,Vector3.ZERO,0,wall,-1)
		part(Vector3(-1.52,1.34,-0.03),Vector3(0.1,1.03,0.94),body)
		part(Vector3(door,1.34,0.38),Vector3(slide_width,1.03,0.04),IRON)
		# Keep the first outer passenger portrait in the door glass.
		part(Vector3(door,1.51,.56),Vector3(.31,.42,.018),"382729",Vector3.ZERO,0,COACH_GLASS+2,1)
	for side in [-1,1]:
		var start := edge
		for y in [0.9,1.17,1.78]:
			part(Vector3((start+1.57)/2,y,side*0.528),Vector3(1.57-start,0.048,0.046),WOOD)
			if side>0:
				part(Vector3(door,y,.557),Vector3(slide_width,.048,.046),WOOD)
		for j in 8:
			var x := j*0.38-1.33
			if x-0.139<start:
				continue
			if freight and x<0.5:
				part(Vector3(x,1.34,side*0.535),Vector3(0.055,1.02,0.059),"542b20")
			else:
				part(Vector3(x,1.48,side*0.53),Vector3(0.27,0.45,0.028),"392b2a",Vector3.ZERO,0,COACH_GLASS+(0 if freight else 1+j%4),j)
	part(Vector3(door+.23,1.31,.587),Vector3(.045,.164,.035),BRASS)
	for i in range(rear,groups[0].size()):
		var item: Transform3D = groups[0][i][0]
		if item.origin.z>0. and absf(item.origin.x-door)<.26:
			outer_panel[i] = item
	if freight:
		# Fixed runner above the door. Keep the sill flush with the ramp.
		part(Vector3(edge,1.833,-0.629),Vector3(2.16,0.044,0.044),IRON)
		for x in [-1.52,1.535]:
			part(Vector3(x,1.34,-0.531),Vector3(0.063,1.03,0.056),WOOD)
	else:
		# Fixed jamb and grab rail on the side opposite the sliding panel.
		part(Vector3(-1.526,1.34,-0.531),Vector3(0.083,1.03,0.069),WOOD)
		for y in [1.02,1.58]:
			part(Vector3(-1.526,y,-0.607),Vector3(0.041,0.046,0.114),IRON)
		part(GRAB_RAIL,Vector3(0.026,0.594,0.026),BRASS)
		part(Vector3(door+slide_width/2,1.83,-0.59),Vector3(2*slide_width+0.1,0.049,0.086),WOOD)
		part(Vector3(door,0.814,-0.51),Vector3(slide_width,0.032,0.084),BRASS)
	# Keep the sliding panel and all its fittings together.
	slide_start = groups[0].size()
	part(Vector3(door,1.34,-0.584),Vector3(slide_width,1.03,0.055),body,Vector3.ZERO,0,BOXCAR if freight else 0,0)
	part(Vector3(door-0.23,1.31,-0.626),Vector3(0.045,0.164,0.035),BRASS)
	if freight:
		for side in [-1,1]:
			part(Vector3(door,1.34,-0.621),Vector3(0.06,1.33,0.025),WOOD,Vector3(0,0,side*0.79))
			part(Vector3(door+side*0.49,1.34,-0.623),Vector3(0.06,1.03,0.029),WOOD)
			part(Vector3(door,1.34+side*0.485,-0.623),Vector3(0.93,0.06,0.029),WOOD)
			var hanger: float = door+side*0.372
			part(Vector3(hanger,1.765,-0.658),Vector3(0.055,0.194,0.018),IRON)
			part(Vector3(hanger,1.829,-0.676),Vector3(0.107,0.077,0.023),IRON)
			part(Vector3(hanger,1.828,-0.691),Vector3(0.034,0.034,0.011),BRASS)
	else:
		part(Vector3(door,1.51,-0.618),Vector3(0.31,0.42,0.018),"382729",Vector3.ZERO,0,COACH_GLASS+1)
		part(Vector3(door,1.05,-0.618),Vector3(0.53,0.269,0.022),WOOD)
		part(Vector3(door,1.05,-0.633),Vector3(0.49,0.229,0.013),"9c481e")
	truck_start = groups[0].size()
	trucks()
	# The landing can extend at any zoom. Include the trucks while deployed.
	landing_start = groups[0].size()
	if freight:
		# A loading ramp and two brass runners reach the lower platform.
		var slope := Vector3(-Ramp.ANGLE,0,0)
		var normal := Basis.from_euler(slope).y
		var top := Vector3(door,Ramp.PLATFORM+Ramp.RISE/2,-0.525-Ramp.RUN/2)
		part(top-normal*0.058,Vector3(0.88,0.06,Ramp.LENGTH),WOOD,slope)
		for side in [-1,1]:
			part(top+Vector3.RIGHT*side*Ramp.WIDTH-normal*0.014,Vector3(0.051,0.028,Ramp.LENGTH),BRASS,slope)
	else:
		# Iron stringers rise from the lowest tread to the coach frame.
		for side in [-1,1]:
			part(Vector3(door+side*0.307,0.557,-0.798),Vector3(0.041,0.065,0.756),IRON,Vector3(-atan2(0.147,0.247),0,0))
		for j in 3:
			part(Vector3(door,0.742-j*0.147,-0.7765-j*0.247),Vector3(slide_width,0.034,0.012),BRASS)
		for j in 3:
			part(Vector3(door,0.73-j*0.147,-0.65-j*0.247),Vector3(slide_width,0.06,0.263),WOOD)

func slide_outer(amount: float):
	if outer_amount==amount: return
	outer_amount = amount
	for i in outer_panel:
		var panel: Transform3D = outer_panel[i]
		panel.origin.x += amount*slide_width
		panel.origin.z += smoothstep(0.,.12,amount)*.2
		boxes.set_instance_transform(i,panel)

func slide(amount: float):
	if slide_amount==amount:
		return
	# Omit the stowed assembly from both camera and shadow passes.
	if amount==0.0 or slide_amount<=0.0:
		boxes.visible_instance_count = (landing_start if truck_detail else truck_start) if amount==0.0 else boxes.instance_count
	slide_amount = amount
	for i in sliders.size():
		var pose: Transform3D = sliders[i]
		var index := slide_start+i
		if index>=truck_start:
			index += landing_start-truck_start
			pose.origin.z += (1.0-amount)*0.95
		else:
			pose.origin.x += amount*slide_width
		boxes.set_instance_transform(index,pose)

func pump_frame():
	pump = preload("res://windpump.gd").new()
	add_child(pump)
	pump.build()
	for side in [-1,1]:
		for depth in [-1,1]:
			var foot := Vector3(7.7+0.59*side,0,0.52*depth)
			var top := Vector3(7.7+0.15*side,3.62,0.13*depth)
			var span := top-foot
			part(foot,Vector3(0.22,0.28,0.22),"716050",Vector3.ZERO,0,3)
			part((foot+top)*0.5,Vector3(0.105,span.length(),0.105),WOOD,Basis(Quaternion(Vector3.UP,span.normalized())).get_euler())
			for i in 3:
				var a := foot.lerp(top,0.1+0.26*i)
				var b := foot.lerp(top,0.36+0.26*i)
				if side==depth:
					b.x = 15.4-b.x
				else:
					b.z = -b.z
				var brace := b-a
				part((a+b)*0.5,Vector3(0.052,brace.length(),0.052),"905337",Basis(Quaternion(Vector3.UP,brace.normalized())).get_euler(),5)
		# Horizontal ties share the shadowless detail batch with the braces.
		for i in 4:
			var t := 0.1+0.26*i
			part(Vector3(7.7,t*3.62,(0.58-0.39*t)*side),Vector3(1.31-0.88*t,0.075,0.06),WOOD,Vector3.ZERO,5)
	for side in [-1,1]:
		part(Vector3(7.7+side*0.306,3.23,0),Vector3(0.36,0.095,0.75),WOOD)
	part(Vector3(7.7,3.66,-0.15),Vector3(0.27,0.52,0.18),IRON)
	# A dark core casts the barrel shadow and closes the bore below the rod.
	part(Vector3(7.7,0.36,0.135),Vector3(0.15,0.85,0.15),IRON)

func ranch():
	pump_frame()
	for i in 8:
		var x := 4.2+i*0.72
		post(x,2.08,0.88,WOOD)
		if i<7:
			for y in [0.32,0.68]:
				part(Vector3(x+0.36,y,2.08),Vector3(0.73,0.1,0.06),"b67842")

func tender():
	bunker = preload("res://tender.gd").new()
	add_child(bunker)
	for z in [-0.52,0.52]:
		for x in TENDER_AXLES:
			part(Vector3(x,0.38,z*0.84),Vector3(0.39,0.115,0.39),IRON,Vector3(PI/2,0,0),1,7)
	# Leave the rear deck clear for the filler neck.
	var neck := preload("res://water_crane.gd").HATCH
	for ring in [[-0.054,0.127,0.41,IRON],[0.003,0.035,0.43,BRASS],[0.022,0.007,0.34,"12191c"]]:
		part(neck+Vector3.UP*ring[0],Vector3(ring[2],ring[1],ring[2]),ring[3],Vector3.ZERO,1)
	finish()

const CAB_JOINERY := 65
const CAB_POSTS := [.642,1.205,1.358]
const SILL := 1.23
const LINTEL := 1.79
const RAIL_HEIGHT := .048

func cab():
	# Open side windows leave a sight line through to the opposite platform.
	var red := "8c3022"
	part(Vector3(1,1.008,0),Vector3(1,0.434,1.05),red,Vector3.ZERO,0,48)
	part(Vector3(1,1.814,0),Vector3(1,0.087,1.05),red)
	for x in [0.566,1.434]:
		part(Vector3(x,1.5,0),Vector3(.132,.56,1.05),red,Vector3.ZERO,0,CAB_JOINERY,3)
	for side in [-1,1]:
		crew.build(self,side)

func strut(a: Vector3, b: Vector3, width: float, paint: String, finish_id := 2):
	var span := b-a
	var angles := Basis(Quaternion(Vector3.UP,span.normalized())).get_euler()
	part((a+b)/2,Vector3(width,span.length(),width),paint,angles,0,finish_id)

func pilot():
	# Fan the slats out to two converging runners, clear of the lead truck.
	var tip := Vector3(-2.18,0.281,0)
	part(Vector3(-1.692,0.75,0),Vector3(0.143,0.172,1.346),"8f251a",Vector3.ZERO,0,55)
	part(Vector3(-1.703,0.841,0),Vector3(0.158,0.025,1.367),IRON)
	strut(tip,Vector3(-1.738,0.71,0),0.057,"af3022",PILOT_SLAT)
	for side in [-1,1]:
		var corner := Vector3(-1.803,0.281,side*0.657)
		strut(tip,corner,0.067,IRON)
		for j in range(1,7):
			var top := Vector3(-1.738,0.71,side*j*0.1)
			strut(tip.lerp(corner,j/6.0),top,0.046,"af3022",PILOT_SLAT)
		strut(Vector3(-1.733,0.845,side*0.615),Vector3(-1.397,1.25,side*0.385),0.028,"554c43")
	part(Vector3(-1.828,0.795,0),Vector3(0.186,0.116,0.166),IRON,Vector3.ZERO,0,55)

func boiler():
	var axle := Vector3(0,0,PI/2)
	part(Vector3(-0.42,1.21,0),Vector3(0.86,2.21,0.86),IRON,axle,1,47)
	for i in 4:
		part(Vector3(-1.4+0.52*i,1.21,0),Vector3(0.86,0.031,0.86)*1.04,BRASS,axle,1)

func fittings():
	# Boiler door and brass trim.
	var axle := Vector3(0,0,PI/2)
	# Shadow core behind the spun door. Keep straps between the bolt heads.
	part(Vector3(-1.54,1.19,0),Vector3(0.74,0.05,0.74),IRON,axle,1)
	for y in [1.12,1.26]:
		part(Vector3(-1.608,y,0.252),Vector3(0.054,0.043,0.223),"715743",Vector3.ZERO,0,2)
		part(Vector3(-1.63,y,0.347),Vector3(0.047,0.091,0.043),BRASS)
	# Kerosene headlamp with brass edging and a vented cap.
	part(Vector3(-1.537,1.549,0),Vector3(0.172,0.087,0.212),"554c43")
	part(Vector3(-1.590,1.758,0),Vector3(0.306,0.354,0.371),IRON,Vector3.ZERO,0,46)
	for y in [1.574,1.938]:
		part(Vector3(-1.590,y,0),Vector3(0.334,0.029,0.398),"99652f",Vector3.ZERO,0,2)
	# The reflector and glass occupy the front cap of the brass barrel.
	part(Vector3(-1.767,1.758,0),Vector3(0.314,0.076,0.314),BRASS,axle,1,6)
	for side in [-1,1]:
		part(Vector3(-0.93,0.94,side*0.49),Vector3(1.34,0.056,0.23),"514443")
		# The valve chest seats the outboard barrel under the running board.
		part(Vector3(Motion.BORE.x,0.809,side*0.548),Vector3(0.414,0.222,0.38),IRON,Vector3.ZERO,0,49)
		part(Motion.BORE*Vector3(1,1,side),Motion.BARREL,"795335",axle,1,34)
		# Keep the guide behind the moving rod, with the hanger seated
		# against the underside of the running board.
		part(Motion.GUIDE*Vector3(1,1,side),Motion.GUIDE_SIZE,"554c43")
		part(Vector3(-.29,.804,.594*side),Vector3(.055,.224,.074),"403936")
		for y in [1.05,1.54]:
			part(Vector3(-0.44,y,side*(0.27 if y>1.4 else 0.39)),Vector3(1.89,0.027,0.036),BRASS)
		# The middle sash clears the sleeve when the crew lean on the sill.
		# The ends meet the rails without crossing through the brass.
		for x in CAB_POSTS:
			part(Vector3(x,(SILL+LINTEL)*.5,side*.55),Vector3(.052,LINTEL-SILL-RAIL_HEIGHT,.05),"9f4827",Vector3.ZERO,0,CAB_JOINERY)
		for y in [SILL,LINTEL]:
			part(Vector3(1,y,side*.55),Vector3(.98,RAIL_HEIGHT,.055),BRASS,Vector3.ZERO,0,CAB_JOINERY,2)
		# Seat the back in the .525 cab wall, just below the sill.
		part(Vector3(1.03,1.112,side*.55),Vector3(.38,.176,.056),"ce9238",Vector3.ZERO,0,48,2)
		part(Vector3(1,1.85,side*0.614),Vector3(1.32,0.026,0.041),BRASS)

func display_pottery(bits: int):
	if not bits: return
	if not pottery:
		pottery = preload("res://market_pottery.gd").new()
		pottery.layers = 1<<(PRINT_LAYER-1)
		add_child(pottery)
	pottery.mount(bits)

func display_loans(shelf):
	if shelf.returned.is_empty(): return
	if not loans:
		loans = preload("res://loan_display.gd").new()
		loans.layers = 1<<(PRINT_LAYER-1)
		add_child(loans)
	var bits := 0
	for town in shelf.returned: bits |= 1<<town
	loans.mount(bits)

func display_train(yard):
	if yard.openings.pennants():
		if not posters:
			posters = preload("res://opening_wall.gd").new()
			add_child(posters)
		posters.mount(yard.openings)
	if not yard.best[0]: return
	if not toy:
		toy = preload("res://yard_train.gd").new()
		toy.layers = 1<<(PRINT_LAYER-1)
		add_child(toy)
	var signals := 0
	for i in 6:
		if yard.repairs.dates[i]: signals |= 1<<i
	toy.mount(9-yard.best.count(0),yard.cleared,yard.perfect,yard.relays,signals,yard.loads,yard.openings.pennants())

func mark_crates(s):
	if not s.scales.count():
		return
	if not brands:
		brands = Labels.new()
		brands.layers = 1<<(PRINT_LAYER-1)
		add_child(brands)
	brands.mount(s)

func dress_clerk(level: int, clerk: Vector3):
	var coat: String = ["4a5570","722d38","a87944"][level-1]
	var hair: String = ["482923","312021","a19a89"][level-1]
	var felt: String = ["704833","c28446","373338"][level-1]
	var skin: String = ["b66e42","ca8657","d19a76"][level-1]
	figure(clerk,coat,felt,skin,1.0,level==2,hair,null,true)
	tailor(clerk,1.0,hair,1 if level==3 else -1)
	if level==2:
		# A bun at the nape and a turquoise pin set in brass.
		part(clerk+Vector3(0,0.755,-0.122),Vector3(0.136,0.129,0.106),hair,Vector3.ZERO,2)
		part(clerk+Vector3(0,0.652,0.128),Vector3(0.055,0.066,0.022),BRASS,Vector3.ZERO,2)
		part(clerk+Vector3(0,0.652,0.14),Vector3(0.039,0.05,0.016),"409e99",Vector3.ZERO,2)
	elif level==1:
		part(clerk+Vector3(0,0.607,0.123),Vector3(0.041,0.126,0.017),"96352c",Vector3.ZERO,5)

func storefront(level: int):
	street_details = true
	var x: float = SHOP_X[level-1]
	var wall := ["985b36","588271","aa4f2c"][level-1] as String
	var h := [1.85,2.17,3.47][level-1] as float
	house(x,-2.18,3.46,h,wall,false,level)
	# Boardwalk with false fronts, cornices and painted shop signs.
	part(Vector3(x,0.14,-0.59),Vector3(3.443,0.28,1.1),"ba8552",Vector3.ZERO,0,DECKING,23)
	var trim := "f0ce8b" if level!=1 else "aa663c"
	# Paneled door, lintel, brass latch and a short step down to the lane.
	part(Vector3(x,0.149,0.074),Vector3(1.074,0.17,0.232),"a36b40")
	part(Vector3(x,0.23,0.082),Vector3(1.12,0.042,0.25),"d19b61")
	part(Vector3(x,0.611,-0.984),Vector3(0.51,0.427,0.053),"416353")
	part(Vector3(x,1.273,-0.984),Vector3(0.499,0.617,0.046),"ffbe56",Vector3.ZERO,4,SHOP_GLASS+level-1)
	part(Vector3(x,0.923,-0.967),Vector3(0.579,0.045,0.07),trim)
	# Glazing beads, brass lock plate and round porcelain knob.
	for side in [-1,1]:
		part(Vector3(x+0.261*side,1.273,-0.965),Vector3(0.023,0.622,0.038),trim,Vector3.ZERO,5)
		part(Vector3(x,1.273+0.321*side,-0.965),Vector3(0.545,0.025,0.038),trim,Vector3.ZERO,5)
		part(Vector3(x+0.261*side,0.611,-0.956),Vector3(0.021,0.437,0.025),"789074",Vector3.ZERO,5)
	var lock := Vector3(x+0.249,0.835,-0.94)
	part(lock,Vector3(0.068,0.146,0.016),BRASS,Vector3.ZERO,5)
	part(lock+Vector3(0,-0.039,0.009),Vector3(0.012,0.025,0.005),IRON,Vector3.ZERO,5)
	part(lock+Vector3(0,0.025,0.022),Vector3(0.042,0.042,0.045),BRASS,Vector3.ZERO,5)
	part(lock+Vector3(0,0.025,0.054),Vector3(0.076,0.076,0.066),"ffefc9",Vector3.ZERO,2)
	part(Vector3(x,1.747,-0.985),Vector3(0.862,0.113,0.163),trim)
	# Leave the cider display visible from the boardwalk.
	dress_clerk(level,Vector3(x+(0.51 if level==2 else 1.16),0.29,-0.4))
	var top := h+0.94
	part(Vector3(x,top-0.47,-1.05),Vector3(3.57,1.21,0.19),wall,Vector3.ZERO,0,CLAPBOARD)
	part(Vector3(x,top,-1.04),Vector3(3.79,0.14,0.35),trim)
	part(Vector3(x,top+0.092,-1.04),Vector3(3.89,0.06,0.429),WOOD)
	part(Vector3(x,top-0.798,-0.935),Vector3(3.43,0.057,0.155),trim)
	for j in 7:
		part(Vector3(x+0.54*(j-3),top-0.104,-0.894),Vector3(0.139,0.082,0.105),trim)
	part(Vector3(x,top-0.45,-0.91),Vector3(3.21,0.62,0.1),GREEN,Vector3.ZERO,0,SIGN+level)
	for side in [-1,1]:
		post(x+1.64*side,-0.14,2.04,trim)
		post(x+1.72*side,-1.04,top,trim)
		var pier: float = x+side*1.64
		for y in [0.402,1.831]:
			part(Vector3(pier,y,-0.14),Vector3(0.168,0.146,0.168),trim)
		part(Vector3(pier-0.174*side,1.763,-0.14),Vector3(0.074,0.568,0.085),trim,Vector3(0,0,side*0.78))
		part(Vector3(pier,1.753,-0.328),Vector3(0.072,0.612,0.076),trim,Vector3(-0.78,0,0))
	match level:
		1:
			part(Vector3(x,2.04,-0.57),Vector3(3.79,0.12,1.44),WOOD,Vector3(0.14,0,0))
			for i in 9:
				var pos := Labels.crate(i)
				part(pos,Vector3(0.382,0.389,0.42),["bb7743","cf8a4e","af6936"][(i+i/3)%3])
				for y in [-0.166,0.166]:
					part(pos+Vector3(0,y,0.21),Vector3(0.38,0.042,0.04),"efb973",Vector3.ZERO,5)
		2:
			part(Vector3(x,2.21,-0.52),Vector3(3.74,0.1,1.48),"bf4326",Vector3(0.31,0,0),0,CANVAS,17)
			part(Vector3(x,1.92,0.16),Vector3(3.74,0.23,0.07),"bf4326",Vector3.ZERO,0,CANVAS,17)
		3:
			part(Vector3(x,2.07,-0.59),Vector3(3.63,0.17,1.15),WOOD)
			part(Vector3(x,2.7,-0.06),Vector3(3.63,0.085,0.09),trim)
			for j in 19:
				part(Vector3(x-1.71+0.19*j,2.41,-0.06),Vector3(0.05,0.59,0.05),trim)
			for j in 4:
				var wx := x-1.23+j*0.82
				part(Vector3(wx,2.82,-1.05),Vector3(0.63,0.98,0.15),GREEN)
				for side in [-1,1]:
					part(Vector3(wx+0.14*side,2.82,-0.96),Vector3(0.22,0.84,0.04),"f2bb72",Vector3.ZERO,4)

func hotel_balcony(hotel):
	if hotel.rooms.count(hotel.CLOSED)==3: return
	var flowers := preload("res://planters.gd").new()
	flowers.balcony(hotel)
	add_child(flowers)
	if hotel.homes.count(-1)<9:
		keepsakes = Keepsakes.new()
		keepsakes.mount(hotel.homes)
		add_child(keepsakes)
	for i in 3:
		if hotel.rooms[i]==hotel.CLOSED:
			continue
		var box := Keepsakes.box(i)
		var x := box.x
		part(box,Vector3(0.88,0.222,0.255),GREEN)
		for y in [-0.085,0.085]:
			part(box+Vector3(0,y,0.134),Vector3(0.914,0.024,0.025),BRASS)
		if hotel.rooms[i] in [hotel.VISITING,hotel.PACKED]:
			var feet := Vector3(x,2.16,-0.49)
			figure(feet,hotel.COAT[i],hotel.HAT[i],hotel.SKIN[i],1.09,i!=1,hotel.HAIR[i],null,true)
			tailor(feet,1.09,hotel.HAIR[i],i)
			if hotel.rooms[i]==hotel.PACKED:
				part(Vector3(x+0.34,2.51,-0.365),Vector3(0.31,0.708,0.38),WOOD)
				part(Vector3(x+0.34,2.9,-0.365),Vector3(0.115,0.073,0.048),IRON)
				for side in [-1,1]:
					part(Vector3(x+0.34+side*0.097,2.51,-0.365),Vector3(0.03,0.718,0.394),BRASS)

func street_lamps(mask := 15):
	for index in 4:
		if not (mask & (1<<index)): continue
		var x: float = [-6.8,-3.1,1.03,4.9][index]
		post(x,0.47,1.94,IRON,0.078)
		part(Vector3(x,0.24,0.47),Vector3(0.19,0.48,0.19),IRON)
		part(Vector3(x,2.05,0.47),Vector3(0.23,0.36,0.23),"ffd290",Vector3.ZERO,4)
		part(Vector3(x,2.296,0.47),Vector3(0.39,0.144,0.39),IRON,Vector3.ZERO,0,9)
		part(Vector3(x,2.403,0.47),Vector3(0.073,0.105,0.073),BRASS)
		part(Vector3(x,1.86,0.47),Vector3(0.285,0.052,0.285),IRON)
		for dx in [-0.114,0.114]:
			part(Vector3(x+dx,2.05,0.586),Vector3(0.023,0.37,0.023),IRON)

func wave_hand(arm: Array, weight: float, phase: float):
	var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
	var turn := Basis(Vector3.BACK,weight*(1.99+.21*sin(9.*phase)))*Basis(Vector3.RIGHT,-.43*weight)
	var pose := Transform3D(turn,shoulder-turn*shoulder)
	batches[1].set_instance_transform(arm[0],pose*arm[1])
	batches[2].set_instance_transform(arm[2],pose*arm[3])

func rancher(feet: Vector3, sleeves: Variant = null):
	figure(feet,"456449","f0c673","b5794b",1.06,false,"291914",sleeves,true)
	tailor(feet,1.06,"291914",1)
	part(feet+Vector3(0,.439,0),Vector3(.315,.05,.255),"5f3221",Vector3.ZERO,1)
	part(feet+Vector3(0,.439,.133),Vector3(.068,.04,.015),BRASS)
	for side in [-1,1]:
		part(feet+Vector3(side*.079,.55,.113),Vector3(.03,.284,.014),"6e3f26",Vector3(.03,side*.32,-side*.09))
		part(feet+Vector3(side*.07,.483,.125),Vector3(.036,.041,.012),BRASS)

func figure(feet: Vector3, coat: String, hat: String, complexion: String, size: float, skirt: bool, hair: String, sleeves: Variant = null, tailored := false):
	# Scaled platform figures share the same batches as the station furniture.
	for side in [-1,1]:
		part(feet+Vector3(side*0.076,0.22,0)*size,Vector3(0.12,0.43,0.132)*size,"36313b",Vector3.ZERO,1,TURNED)
		part(feet+Vector3(side*0.08,0.037,0.034)*size,Vector3(0.115,0.076,0.18)*size,"37231e",Vector3.ZERO,0,BOOT)
		part(feet+Vector3(side*0.167,0.523,0.02)*size,Vector3(0.105,0.33,0.109)*size,coat,Vector3(-0.24,0,side*0.16),1,SLEEVE)
		part(feet+Vector3(side*0.19,0.345,0.074)*size,Vector3.ONE*0.105*size,complexion,Vector3.ZERO,2)
		if sleeves!=null:
			sleeves.append([groups[1].size()-1,groups[1].back()[0],groups[2].size()-1,groups[2].back()[0]])
	if skirt:
		part(feet+Vector3.UP*0.266*size,Vector3(0.39,0.44,0.34)*size,coat,Vector3.ZERO,1,SKIRT)
	# Tailored figures already have a separate collar, tie or buttons.
	part(feet+Vector3.UP*0.503*size,Vector3(0.287,0.328,0.23)*size,coat,Vector3.ZERO,1,TURNED if tailored else CARVED_COAT)
	part(feet+Vector3.UP*0.689*size,Vector3(0.241,0.048,0.193)*size,coat,Vector3.ZERO,1,YOKE)
	# Keep the silhouette when the detailed faces drop out at distance.
	part(feet+Vector3.UP*0.779*size,Vector3(0.184,0.215,0.204)*size,complexion,Vector3.ZERO,2)
	groups[HEAD].append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),feet),Color(complexion),Color(hair)])
	for side in [-1,1]:
		part(feet+Vector3(side*0.095,0.775,-0.002)*size,Vector3(0.04,0.066,0.048)*size,complexion,Vector3.ZERO,2)
	part(feet+Vector3.UP*0.874*size,Vector3(0.394,0.039,0.394)*size,hat,Vector3.ZERO,1,BRIM)
	part(feet+Vector3.UP*0.925*size,Vector3(0.224,0.108,0.224)*size,hat,Vector3.ZERO,1,CROWN)

# The same collar, hat band and personal details travel from the train
# to the balcony. The hem is hidden behind the balcony floor and rail.
func tailor(start: Vector3, size: float, hair: String, room: int):
	var cloth := 5 if street_details else 0
	for side in [-1,1]:
		part(start+Vector3(side*0.056,0.654,0.109)*size,Vector3(0.079,0.086,0.015)*size,"ffeec9",Vector3(0,side*0.29,-0.56*side),cloth)
	if room==1:
		for side in [-1,1]:
			part(start+Vector3(side*0.026,0.756,0.112)*size,Vector3(0.071,0.024,0.027)*size,hair,Vector3(0,0,-side*0.21),2)
			part(start+Vector3(0.026*side,0.648,0.132)*size,Vector3(0.048,0.041,0.022)*size,"982c1f",Vector3(0,0,0.23*side),cloth)
	elif room>=0:
		var trim := "fac760" if room==0 else "f4cfb1"
		if not street_details:
			part(start+Vector3.UP*0.112*size,Vector3(0.477,0.022,0.41)*size,trim,Vector3.ZERO,1)
		part(start+Vector3(0,0.65,0.124)*size,Vector3(0.044,0.059,0.028)*size,trim,Vector3.ZERO,2)
		for i in 5:
			var petal := Vector3(0.025,0,0).rotated(Vector3.BACK,i*TAU/5)
			part(start+(Vector3(-0.075,0.921,0.094)+petal)*size,Vector3.ONE*0.044*size,"ae293a" if room==0 else "eee0c7",Vector3.ZERO,2)
		part(start+Vector3(-0.075,0.921,0.112)*size,Vector3.ONE*0.036*size,BRASS,Vector3.ZERO,2)
	part(start+Vector3.UP*0.902*size,Vector3(0.23,0.026,0.23)*size,"482822",Vector3.ZERO,1)

func west_gable():
	# Rake boards cover the cut edges of the tin. Seat both bevels
	# under the ridge, then carry the gold line down to the smaller bay.
	for side in [-1,1]:
		var angle := Vector3(.34*side,0,0)
		part(Vector3(-4.047,2.267,4.1+.86*side),Vector3(.073,.176,1.89),GREEN,angle)
		part(Vector3(-4.086,2.271,4.1+.86*side),Vector3(.012,.027,1.86),"dbad65",angle,5)
		var slope := Vector3(.33*side,0,0)
		part(Vector3(-4.559,1.894,4.1+.41*side),Vector3(.039,.108,.91),"385640",slope,5)
		part(Vector3(-4.581,1.901,4.1+.41*side),Vector3(.009,.019,.91),"d3a462",slope,5)
		# Pendant blocks and collars at the two ends of the ticket hood.
		part(Vector3(-4.52,1.746,4.1+.789*side),Vector3(.074,.172,.075),GREEN,Vector3.ZERO,5)
		part(Vector3(-4.52,1.701,4.1+.789*side),Vector3(.089,.029,.089),"d3a462",Vector3.ZERO,5)
	part(Vector3(-4.083,2.528,4.1),Vector3(.089,.321,.142),GREEN,Vector3.ZERO,5)
	part(Vector3(-4.131,2.546,4.1),Vector3(.016,.085,.085),"efc37a",Vector3(PI/4,0,0),5)
	part(Vector3(-4.083,2.389,4.1),Vector3(.104,.039,.167),"d3a462",Vector3.ZERO,5)

func ticket_window():
	var bay := Vector3(-3.91,0.34,4.1)
	part(bay+Vector3.UP*0.72,Vector3(0.95,1.44,1.27),"c6915a")
	for side in [-1,1]:
		part(bay+Vector3(0,0.78,side*0.65),Vector3(1.05,1.55,0.064),GREEN)
		for i in 3:
			part(bay+Vector3(-0.32+0.32*i,0.98,side*0.69),Vector3(0.26,0.72,0.027),"e49b42",Vector3.ZERO,4,OFFICE)
		part(bay+Vector3(0,1.56,side*0.41),Vector3(1.28,0.09,0.91),ROOF,Vector3(0.33*side,0,0))
		part(bay+Vector3(0,1.45,side*0.82),Vector3(1.31,0.09,0.084),GREEN)
	part(bay+Vector3(-0.49,0.8,0),Vector3(0.077,1.53,1.34),GREEN)
	for j in 4:
		var z := -0.45+0.3*j
		part(bay+Vector3(-0.54,0.97,z),Vector3(0.035,0.72,0.244),"e49b42",Vector3.ZERO,4,OFFICE,10+j)
		part(bay+Vector3(-0.54,0.28,z),Vector3(0.04,0.39,0.24),"f2d29a",Vector3.ZERO,0,BAY_PANEL)
	for y in [0.52,1.13,1.38]:
		part(bay+Vector3(-0.58,y,0),Vector3(0.09,0.047,1.4),GREEN)
	# Panel mouldings, an oak counter and an attic vent over the bay.
	for side in [-1,1]:
		part(bay+Vector3(-0.55,0.933,0.646*side),Vector3(0.085,1.22,0.085),"365842")
		part(bay+Vector3(0,0.53,0.71*side),Vector3(1.15,0.061,0.13),"3f6046",Vector3.ZERO,5)
		part(bay+Vector3(0,0.27,0.69*side),Vector3(0.79,0.32,0.034),"dfb780",Vector3.ZERO,5,BAY_PANEL,side)
	part(bay+Vector3(-.683,.558,0),Vector3(.29,.041,1.48),"966134")
	part(bay+Vector3(-.809,.53,0),Vector3(.031,.024,1.45),"674122",Vector3.ZERO,5)
	part(bay+Vector3(-.828,.557,0),Vector3(.004,.009,1.43),BRASS,Vector3.ZERO,5)
	part(bay+Vector3(-0.56,0.062,0),Vector3(0.092,0.09,1.41),"365842")
	part(Vector3(-3.882,2.242,4.1),Vector3(0.074,0.397,0.356),GREEN)
	for i in 5:
		part(Vector3(-3.932,2.107+i*0.065,4.1),Vector3(0.063,0.027,0.272),"59705a",Vector3(0,0,0.49),5)
	# Jambs clear the tilted blades and the sill sits above the bay roof.
	for side in [-1,1]:
		part(Vector3(-3.923,2.242,4.1+.168*side),Vector3(.122,.368,.054),GREEN,Vector3.ZERO,5)
		part(Vector3(-3.989,2.242,4.1+.168*side),Vector3(.01,.334,.014),"cd974e",Vector3.ZERO,5)
	for y in [2.038,2.446]:
		part(Vector3(-3.926,y,4.1),Vector3(.142,.04,.435),GREEN,Vector3.ZERO,5)
		part(Vector3(-4.002,y,4.1),Vector3(.01,.016,.403),"dbad65",Vector3.ZERO,5)
	west_gable()
	for x in [-3.7,-2,0,1.7]:
		for side in [-1,1]:
			part(Vector3(x+side*0.17,1.71,5.95),Vector3(0.063,0.53,0.07),GREEN,Vector3(0,0,-0.7*side),0,PORCH_TRIM)
		part(Vector3(x,0.55,5.95),Vector3(0.17,0.41,0.17),GREEN,Vector3.ZERO,0,PORCH_TRIM)
	# Porch fascia, station sign and roof ridge.
	tin_pitch(Vector3(-1,2.04,5.72),6.09,0.08,0.83,0.15)
	part(Vector3(-1,1.96,6.12),Vector3(6.15,0.1,0.062),GREEN,Vector3.ZERO,0,PORCH_TRIM)
	part(Vector3(-1,1.684,5.86),Vector3(6.12,0.127,0.115),GREEN)
	part(Vector3(-1,2.636,4.1),Vector3(6.14,0.075,0.11),"5e2a20")
	part(Vector3(-1,1.63,5.97),Vector3(1.81,0.26,0.094),GREEN,Vector3.ZERO,0,SIGN)

	# Painted ticket board, framed route list and a Red Bluff broadside.
	var west := Vector3(0,-PI/2,0)
	part(Vector3(-4.565,1.834,4.1),Vector3(1.19,0.209,0.14),GREEN,west,0,TICKETS)
	for h in [1.717,1.951]:
		part(Vector3(-4.606,h,4.1),Vector3(0.097,0.032,1.243),"89522d",Vector3.ZERO,5)
	part(Vector3(-0.12,1.21,5.213),Vector3(0.612,0.7,0.054),"6a3b24")
	part(Vector3(-0.12,1.21,5.245),Vector3(0.546,0.614,0.019),"213630",Vector3.ZERO,0,TICKETS+1)
	part(Vector3(-3.811,1.283,4.936),Vector3(0.296,0.333,0.027),"892c19",west,0,TICKETS+2)
	# Cast brackets and painted trim under the bay counter.
	for side in [-1,1]:
		part(bay+Vector3(-0.603,0.444,0.492*side),Vector3(0.049,0.205,0.062),GREEN,Vector3(0,0,0.615),5)
		part(bay+Vector3(-0.556,1.223,side*0.641),Vector3(0.118,0.051,0.118),"ba9959",Vector3.ZERO,5)
		part(bay+Vector3(-0.556,0.68,side*0.641),Vector3(0.118,0.051,0.118),"ba9959",Vector3.ZERO,5)

func hang_quilt(i: int):
	var cloth := preload("res://cloth.gd").new()
	add_child(cloth)
	cloth.hang(self,i)
	quilts.append(cloth)

# Fair geometry is appended last in each shape batch. Lift it out of the
# way for a porch visit without rebuilding the town or duplicating meshes.
func show_fair(enabled: bool):
	if quilts.size()==3:
		quilts[2].visible = enabled
	for batch in fair_batches:
		batch.visible_instance_count = -1 if enabled else fair_batches[batch]
	for detail in [press,musicians]:
		if detail:
			detail.visible = enabled

const CIDER_FOCUS := Vector3(-1.07,0.955,1.61)
const LABEL_STEP := 0.321

const TILE_STEP := 0.20
const BLEND_FOCUS := Vector3(-1.07,0.42,2.125)

static func blend_tile(index: int) -> Vector3:
	return BLEND_FOCUS+Vector3.RIGHT*((index-4)*TILE_STEP)

func display_blends(mask: int):
	if tile_glaze: tile_glaze.set_shader_parameter("blends",mask)
	if glass:
		if mask: glass.set_shader_parameter("cider_window",preload("res://art/cider_window.png"))
		glass.set_shader_parameter("bottles",mask)

static func cider_label(index: int) -> Vector3:
	return Vector3(CIDER_FOCUS.x+(index-2.5)*LABEL_STEP,1.438,2.246)

func venue(i: int, editions: Array, recipes: int, orders: int, gifts):
	if fair_offsets.is_empty():
		for group in groups:
			fair_offsets.append(group.size())
	# Fit within the lane between the storefronts and the depot.
	var x := -5.15+4.08*i
	var tint := ["345e73","538145","a23e30"][i] as String
	part(Vector3(x,0.09,1.49),Vector3(2.236,0.18,1.25),WOOD,Vector3.ZERO,0,DECKING,16)
	for side in [-1,1]:
		post(x+side*1.03,1.12,1.8,tint,0.095)
		post(x+side*1.03,1.97,1.62,tint,0.095)
	part(Vector3(x,1.77,1.51),Vector3(2.34,0.056,1.45),tint,Vector3(0.2,0,0),0,CANVAS,13)
	part(Vector3(x,1.55,2.21),Vector3(2.34,0.18,0.05),tint,Vector3.ZERO,0,CANVAS,13)
	if i==2:
		musicians = preload("res://players.gd").new()
		musicians.position = Vector3(x,0.19,1.49)
		add_child(musicians)
		return
	if i==0:
		# A raised duckboard keeps the news seller in sight over the paper rack.
		part(Vector3(x,0.266,1.32),Vector3(0.79,0.172,0.58),WOOD)
		figure(Vector3(x,0.352,1.32),tint,"e1a767","b87243",1.12,true,"41271c")
		part(Vector3(x,1.375,1.32),Vector3(0.261,0.042,0.261),"83352b",Vector3.ZERO,1)
		for side in [-1,1]:
			part(Vector3(x+side*0.093,1.258,1.363),Vector3(0.054,0.128,0.083),"41271c",Vector3.ZERO,2)
	else:
		# Inés stands on a riser behind the counter.
		part(Vector3(x,0.265,1.32),Vector3(0.82,0.17,0.57),WOOD)
		figure(Vector3(x,0.35,1.32),"97512f","daa153","bf8056",1.13,true,"381f1b")
		part(Vector3(x,1.374,1.32),Vector3(0.261,0.042,0.261),GREEN,Vector3.ZERO,1)
		part(Vector3(x,0.928,1.455),Vector3(0.225,0.271,0.022),"ffe8bd")
		for side in [-1,1]:
			part(Vector3(x+side*0.11,1.17,1.36),Vector3(0.071,0.32,0.113),"381f1b",Vector3.ZERO,2)
			part(Vector3(x+side*0.11,1.11,1.41),Vector3.ONE*0.039,BRASS,Vector3.ZERO,2)
	part(Vector3(x,0.42,1.89),Vector3(1.99,0.51,0.38),tint)
	part(Vector3(x,0.69,1.89),Vector3(2.12,0.062,0.48),"b97b4a")
	if i==0:
		press = preload("res://press.gd").new()
		press.layers = 1<<(PRINT_LAYER-1)
		add_child(press)
		press.position.x = x
		press.update_issues(editions,gifts)
		part(Vector3(x,1.69,2.236),Vector3(2.22,0.41,0.074),"643725")
		part(Vector3(x,0.425,2.083),Vector3(1.94,0.472,0.012),"28383c")
		for j in 4:
			part(Vector3(x-0.956+j*0.638,0.425,2.10),Vector3(0.032,0.50,0.044),"b77a43")
			part(Vector3(x,0.208+j*0.144,2.10),Vector3(1.94,0.014,0.044),"c08750")
			var at := x-0.72+j*0.48
			part(Vector3(at,0.842,1.792),Vector3(0.26,0.24,0.052),WOOD)
			part(Vector3(at,0.885,1.9),Vector3(0.318,0.425,0.052),"dec294",Vector3(-0.67,0,0))
			part(Vector3(at,0.752,2.061),Vector3(0.35,0.063,0.039),"874422")
		return
	# Shipping tags hang in batches of three from the awning. Their
	# colors record the destination of each cask, in recipe order.
	for j in orders:
		var center := cider_label(j)
		for k in 3:
			var town: int = preload("res://cider_orders.gd").ROUTES[j][k]
			var at := center+Vector3.RIGHT*(0.089*(k-1))
			var tilt := Vector3(0,0,0.06*sin(j*3+k))
			part(at,Vector3(0.079,0.15,0.012),"ffe2aa",tilt,5)
			part(at+Vector3(0,-0.035,0.009),Vector3(0.064,0.061,0.009),["b53521","197a70","32558d"][town],tilt,5)
			part(at+Vector3(0,0.042,0.009),Vector3(0.024,0.019,0.009),BRASS,tilt,5)
	tasting_rack = orders==6
	cider_counter(x,recipes)

func cider_counter(x: float, recipes: int):
	# Varnished rails, a painted apple and a leaf on the stall front.
	for y in [0.21,0.62]:
		part(Vector3(x,y,2.09),Vector3(1.97,0.04,0.038),"e2b471")
	for side in [-1,1]:
		part(Vector3(x+side*0.937,0.416,2.09),Vector3(0.036,0.4,0.038),"e2b471")
	if tasting_rack:
		part(Vector3(x,0.42,2.085),Vector3(1.815,0.232,0.03),"452b21",Vector3.ZERO,5)
		for i in 9:
			part(blend_tile(i)-Vector3.BACK*0.014,Vector3(0.189,0.189,0.028),"be854d",Vector3.ZERO,5,43,i)
	else:
		for side in [-1,1]:
			part(Vector3(x+side*0.547,0.416,2.09),Vector3(0.60,0.018,0.02),"f4ca87")
			part(Vector3(x+side*0.055,0.379,2.098),Vector3(0.196,0.231,0.034),"bc3622",Vector3(0,0,-side*0.25),2)
		part(Vector3(x+0.047,0.53,2.098),Vector3(0.13,0.048,0.028),"f6c66c",Vector3(0,0,0.47),2)
	for side in [-1,1]:
		var at: float = x+side*0.745
		if side==1 and recipes==7:
			# Copper hot cider urn, domed lid and a brass tap.
			part(Vector3(at,0.98,1.88),Vector3(0.32,0.44,0.32),"ca663a",Vector3.ZERO,1,2)
			part(Vector3(at,1.195,1.88),Vector3(0.341,0.154,0.341),"ba6034",Vector3.ZERO,2)
			part(Vector3(at,1.278,1.88),Vector3.ONE*0.073,BRASS,Vector3.ZERO,2)
			for y in [0.757,1.195]:
				part(Vector3(at,y,1.88),Vector3(0.36,0.061,0.36),BRASS,Vector3.ZERO,1)
			part(Vector3(at,0.912,2.063),Vector3(0.046,0.16,0.046),BRASS,Vector3(PI/2,0,0),1)
			part(Vector3(at,0.902,2.139),Vector3(0.047,0.115,0.047),BRASS,Vector3.ZERO,1)
			part(Vector3(at,0.97,2.139),Vector3(0.093,0.031,0.034),IRON)
			continue
		part(Vector3(at,0.838,1.89),Vector3(0.39,0.24,0.39),"b0703c",Vector3.ZERO,1)
		for y in [0.75,0.924]:
			part(Vector3(at,y,1.89),Vector3(0.398,0.023,0.398),"4c3e31",Vector3.ZERO,1)
		for k in 10:
			var radius := 0.12 if k<7 else 0.054
			var fruit := Vector3(at+radius*cos(k*TAU/7),0.978 if k<7 else 1.055,1.89+radius*sin(k*TAU/7))
			part(fruit,Vector3(0.114,0.117,0.114),["b32f16","e3a334","bc4720","902113"][k%4],Vector3(0,k,0.19),2)
	if recipes==7:
		hot_cider(x)
	for town in 3:
		var at := x+(town-1)*0.296
		part(Vector3(at,0.732,1.94),Vector3(0.239,0.019,0.239),"7c4429",Vector3.ZERO,1)
		if recipes & (1<<town):
			var glaze: String = ["b53521","197a70","32558d"][town]
			part(Vector3(at,0.819,1.94),Vector3(0.158,0.154,0.158),glaze,Vector3.ZERO,1)
			part(Vector3(at,0.893,1.94),Vector3(0.165,0.017,0.165),"ffe5b5",Vector3.ZERO,1)
			part(Vector3(at,0.902,1.94),Vector3(0.135,0.006,0.135),"983914",Vector3.ZERO,1)
			for y in [0.786,0.859]:
				part(Vector3(at+0.101,y,1.94),Vector3(0.066,0.02,0.02),glaze)
			part(Vector3(at+0.13,0.822,1.94),Vector3(0.019,0.086,0.02),glaze)

func hot_cider(x: float):
	var steam := CPUParticles3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://steam.gdshader")
	mat.set_shader_parameter("turbulence",preload("res://art/grit.png"))
	var sprite := QuadMesh.new()
	sprite.material = mat
	steam.mesh = sprite
	steam.position = Vector3(x,0.925,1.94)
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.amount = 21
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	steam.emission_points = PackedVector3Array([Vector3.LEFT*0.296,Vector3.ZERO,Vector3.RIGHT*0.296])
	steam.direction = Vector3.UP
	steam.gravity = Vector3(0.044,0.06,0)
	steam.spread = 8
	steam.lifetime = 1.4
	steam.initial_velocity_min = 0.18
	steam.initial_velocity_max = 0.27
	steam.scale_amount_min = 0.18
	steam.scale_amount_max = 0.29
	steam.color_ramp = Gradient.new()
	steam.color_ramp.colors = PackedColorArray([Color(1,0.93,0.8,0.19),Color(1,1,1,0)])
	steam.emitting = false
	steam.visible = false
	cider_steam = steam
	add_child(steam)

# The three north-facing lots sit between the hotel and the back curve.
func north_lot(site: int, stage: int):
	var x := (1-site)*3.13
	var z := -4.68
	var paint := ["9c4029","356856","d2af7a"][site] as String
	var ivory := "ffe1a4"
	for side in [-1,1]:
		post(x+side*1.28,z-0.57,0.61,WOOD)
		for y in [0.24,0.46]:
			part(Vector3(x+side*1.28,y,z),Vector3(0.052,0.062,1.19),WOOD)
	if stage==1:
		for j in 7:
			part(Vector3(x-0.63,0.075+j*0.11,z),Vector3(0.64,0.096,1.29),"bf8644")
		for j in 3:
			part(Vector3(x+0.22+j*0.26,0.15,z),Vector3(0.25,0.31,1.48),"cd9861")
		return
	part(Vector3(x,0.1,z),Vector3(2.26,0.24,1.64),"9e7456",Vector3.ZERO,0,3)
	for side in [-1,1]:
		for depth in [-1,1]:
			post(x+0.98*side,z+0.67*depth,1.84,ivory)
		part(Vector3(x+0.98*side,1.0,z),Vector3(0.075,1.86,0.075),WOOD,Vector3(0.79,0,0))
	if stage==2:
		return
	part(Vector3(x,1.0,z),Vector3(1.94,1.53,1.32),paint)
	if site!=2:
		for side in [-1,1]:
			part(Vector3(x+0.54*side,2.03,z),Vector3(1.27,0.105,1.7),ROOF if site==0 else "5a9394",Vector3(0,0,-side*0.47))
			for j in 6:
				part(Vector3(x+0.54*side,2.1,z-0.81+0.324*j),Vector3(1.28,0.039,0.045),ivory if site==1 else WOOD,Vector3(0,0,-side*0.47))
		for j in 5:
			part(Vector3(x,1.8+j*0.11,z),Vector3(1.94-0.39*j,0.112,1.32),paint)
	for side in [-1,1]:
		for j in 2:
			part(Vector3(x+(0.48+j*0.28)*side,1.07,z-0.67),Vector3(0.23,1.08 if site==1 else 0.67,0.05),"ffbd60",Vector3.ZERO,4)
		for j in 4:
			part(Vector3(x+side*0.98,1.07,z-0.45+0.3*j),Vector3(0.04,0.92,0.21),"f7bf76",Vector3.ZERO,4)
		part(Vector3(x+side*0.28,0.86,z-0.74),Vector3(0.065,1.31,0.09),ivory)
	part(Vector3(x,0.85,z-0.68),Vector3(0.53,1.25,0.09),WOOD)
	part(Vector3(x,1.52,z-0.73),Vector3(0.71,0.086,0.13),ivory)
	for j in 2:
		part(Vector3(x,0.15-j*0.094,z-0.81-j*0.2),Vector3(0.9,0.12,0.24),WOOD)
	part(Vector3(x-0.17,0.79,z-0.76),Vector3.ONE*0.068,BRASS,Vector3.ZERO,1)
	part(Vector3(x,1.22,z-0.74),Vector3(0.32,0.31,0.032),"f6b253",Vector3.ZERO,4)
	for side in [-1,1]:
		part(Vector3(x+side*0.62,1.07,z-0.705),Vector3(0.62,0.054,0.042),paint)
		part(Vector3(x+side*0.62,0.68,z-0.705),Vector3(0.63,0.071,0.1),ivory)
	if site==0:
		for side in [-1,1]:
			post(x+side*0.29,z-0.4,3.0,ivory)
		part(Vector3(x,2.72,z-0.4),Vector3(0.34,0.34,0.34),BRASS,Vector3.ZERO,1)
		part(Vector3(x,2.57,z-0.4),Vector3(0.43,0.075,0.43),BRASS,Vector3.ZERO,1)
		for j in 5:
			part(Vector3(x,3.0+j*0.078,z-0.4),Vector3(0.83-j*0.155,0.09,0.83-j*0.155),IRON)
	elif site==1:
		for side in [-1,1]:
			part(Vector3(x+side*0.68,0.48,z-0.81),Vector3(0.64,0.18,0.24),WOOD)
			for j in 5:
				part(Vector3(x+side*(0.4+j*0.13),0.63,z-0.81),Vector3.ONE*0.19,["769047","cb4926","f6bd3a"][j%3],Vector3.ZERO,2)
	else:
		part(Vector3(x,1.83,z),Vector3(2.27,0.21,1.67),WOOD)
		for j in 9:
			var diameter := 1.74*sqrt(1.0-pow(j/9.0,2))
			part(Vector3(x,1.97+j*0.098,z),Vector3(diameter,0.11,diameter),"46766a",Vector3.ZERO,1)
		var axis := Vector3(-0.43,0.61,-0.67).normalized()
		var rot := Basis(Quaternion(Vector3.UP,axis)).get_euler()
		for j in 4:
			var size := 0.19+j*0.039
			part(Vector3(x,2.09,z)+axis*(0.81+j*0.25),Vector3(size,0.32,size),BRASS if j%2 else IRON,rot,1)
		part(Vector3(x,2.09,z)+axis*1.73,Vector3(0.234,0.019,0.234),IRON,rot,1)

func creek_stones(terrain):
	# Keep this scatter independent of depot timbers and the existing brush.
	var local := RandomNumberGenerator.new()
	local.seed = 189
	for z in [-6.8,-4.9,-1.3,-0.42,0.28,0.83,1.33,3.94,5.23,7.1,9.62]:
		var side := -1 if local.randf()<0.5 else 1
		for j in 5:
			var along: float = z+local.randf_range(-0.32,0.32)
			var x: float = terrain.channel(along)+side*local.randf_range(0.56,0.99)
			var width := local.randf_range(0.14,0.37)
			var size := Vector3(width*1.32,width*0.86,width)
			var paint: String = ["685449","8c6951","9f8467","ad8760","665954"][j]
			part(Vector3(x,terrain.WATER-0.036,along),size,paint,Vector3(0.24,j,0.12),3)
