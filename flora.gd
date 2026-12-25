extends MultiMeshInstance3D

# Atlas tiles in reading order. Each entry gives a symmetric horizontal
# inset and the first and last vertical coordinates in the original card.
# Leave a margin for the texture filter around the painted silhouettes.
const TRIM := [
	Vector3(0.035,0.04,0.99), Vector3(0,0.13,1), Vector3(0.015,0.19,1),
	Vector3(0,0.085,1), Vector3(0,0.19,1), Vector3(0.045,0.15,0.97)
]

var rng := RandomNumberGenerator.new()
var poses: Array[Transform3D] = []
var variants: Array[Color] = []
var canopy_count := 0
var canopy_start := 0
var cut_open := false
var displaced := {}
const DENSITY := [0.48,0.82,1.0]

func plant(p: Vector3, width: float, height: float, tile: int):
	var rotation_y := rng.randf_range(0,PI)
	var orientation := Basis.from_euler(Vector3(rng.randf_range(-0.19,0.19),rotation_y,0))
	poses.append(Transform3D(orientation.scaled_local(Vector3(width,height,width)),p))
	var brightness := rng.randf_range(0.61,1.28)
	var phase := p.x*0.74+p.z*0.6
	variants.append(Color(tile%3,tile/3,brightness,phase))

# Each fork supports two sprays. The same endpoints guide both the
# tapered timber in the depot batch and the windblown foliage cards.
const ROOTS := [Vector3(-5.76,0,3.1),Vector3(-7.04,0,3.4)]
const TRUNK := [Vector3(0,-0.08,0),Vector3(0.035,0.31,-0.025),Vector3(-0.08,0.94,0.045),Vector3(0.07,1.56,0.02)]
const FORKS := [Vector3(-0.46,2.04,0.25),Vector3(0.43,2.23,0.33),Vector3(0.025,2.57,-0.37)]
const TIPS := [
	Vector3(-0.99,2.49,0.31),Vector3(-0.57,3.21,0.68),
	Vector3(0.52,2.97,0.96),Vector3(1.03,2.77,0.03),
	Vector3(-0.51,3.36,-0.72),Vector3(0.29,3.94,-0.29)
]
const BARK := 54

static func shape(tree: int) -> Basis:
	return Basis.IDENTITY if tree==0 else Basis(Vector3.UP,2.27).scaled(Vector3(0.84,0.79,0.74))

static func limb(model, a: Vector3, b: Vector3, width: float):
	var span := b-a
	var angles := Basis(Quaternion(Vector3.UP,span.normalized())).get_euler()
	model.part((a+b)*0.5,Vector3(width,span.length()+width*0.43,width),"69452e",angles,0,BARK)

func trunks(model):
	for tree in ROOTS.size():
		var frame := Transform3D(shape(tree),ROOTS[tree])
		var scale := 1. if tree==0 else 0.78
		for j in 3:
			limb(model,frame*TRUNK[j],frame*TRUNK[j+1],scale*[0.284,0.196,0.159][j])
			limb(model,frame*TRUNK[-1],frame*FORKS[j],scale*0.113)
		for j in TIPS.size():
			limb(model,frame*FORKS[j/2],frame*TIPS[j],scale*0.069)

func canopy(tree: int):
	var frame := Transform3D(shape(tree),ROOTS[tree])
	for i in 48:
		var phi := rng.randf_range(0,TAU)
		var dy := rng.randf_range(-1,1)
		var horizontal := sqrt(1-dy*dy)
		var direction := Vector3(cos(phi)*horizontal,dy,sin(phi)*horizontal)
		var offset := direction*rng.randf_range(0.14,0.51)
		var pos: Vector3 = frame*(TIPS[i/8]+offset)
		var r := rng.randf_range(0.64,1.16)*(1. if tree==0 else 0.78)
		plant(pos-Vector3.UP*r*0.46,r,r,0)
		# Lower sprays sit in the shade of the two leaders.
		variants[-1].b *= lerpf(0.71,1.04,smoothstep(2.3,3.95,TIPS[i/8].y+offset.y))

func bank_grass(terrain):
	# The first clumps stay on every tier. Restore the seed sequence so the
	# rest of the brush keeps its original positions and colors.
	var state := rng.state
	for z in [-6.25,-3.2,-1.28,-0.42,0.15,0.77,1.24,3.95,5.3,7.5,9.7]:
		for i in 6:
			var along: float = z+rng.randf_range(-0.25,0.25)
			var x: float = terrain.channel(along)+(1 if i<3 else -1)*rng.randf_range(0.96,1.37)
			var y: float = terrain.elevation(x,along)
			if y<terrain.WATER+0.06 or terrain.grade(x,along)<=0.91:
				continue
			var size := rng.randf_range(0.26,0.53)
			plant(Vector3(x,y-0.045,along),size*0.76,size,1 if i%3==0 else 2)
	rng.state = state

func scatter(terrain):
	rng.seed = 31887
	for tree in ROOTS.size(): canopy(tree)
	canopy_count = poses.size()
	bank_grass(terrain)
	# Put all hero trees first, then scatter samples evenly in world space.
	for i in 4100:
		var x := rng.randf_range(-15.75,15.75)
		var z := rng.randf_range(-10.8,10.8)
		if terrain.grade(x,z)<0.91 or (absf(x)<7.1 and z>-3.7 and z<6.38):
			continue
		var y: float = terrain.elevation(x,z)
		if y < -0.57 or y > 1.1 or (x>8.8 and z< -0.2 and z> -5.3):
			continue
		var wet: bool = terrain.river(x,z)<2.3
		var tile: int = [1,2,2,2,3,1,2,5,2,4,2,1,2,3,5][i%15]
		if wet and tile>=4:
			tile = 1
		var size := rng.randf_range(0.25,0.72)
		if tile==2:
			size *= 0.66
		if wet:
			size *= 1.23
		# Leave the approaches to North Row clear.
		if absf(x)<4.53 and z>-6.12 and z<-3.69:
			continue
		# Keep brush off the gallery deck without changing the random sequence.
		if x>=7.1 and x<8.2 and z>-2.3 and z< -0.48:
			x += 1.15
			y = terrain.elevation(x,z)
		if x< -7.1 and x> -9.27 and z>0.24 and z<2.4:
			x += 0.94
			z = 2.46+0.49*z
			y = terrain.elevation(x,z)
		# Keep the garden beside the pump clear without reseeding the brush.
		if x>=7.1 and x<8.36 and z>2.21 and z<4.52:
			x += 1.27
			if terrain.rail(x,z)<=.91:
				x = 8.42
				z = 2.35+(z-2.21)*.38
			y = terrain.elevation(x,z)
		# Keep grass under the two temporary flag platforms. Preserve the
		# scatter sequence so installing a post never shifts nearby plants.
		if absf(z+6.25)<.7 and absf(x+1.28)<1.04: size *= .12
		if absf(x-10.36)<1.2 and absf(z-1.17)<1.5:
			var along := Vector2(x-10.36,z-1.17).rotated(-.355)
			if absf(along.x)<.74 and absf(along.y)<1.38: size *= .12
		if absf(x+5.87)<1.5 and z>8.47: size *= .13
		if z>8.98 and absf(x+1.)<3.55: size *= .48
		plant(Vector3(x,y-0.06,z),size*1.14,size,tile)

# Each pair of cards uses the same four corners in the same order.
# Store the atlas coordinates, width and hinge height once per tile corner.
const CORNERS := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]

static func card_table() -> PackedVector4Array:
	var table := PackedVector4Array()
	for i in TRIM.size():
		var bounds: Vector3 = TRIM[i]
		var width := 1.-2.*bounds.x
		for corner in CORNERS:
			var uv := Vector2(bounds.x+corner.x*width,lerpf(bounds.y,bounds.z,corner.y))
			var atlas := (Vector2.ONE*0.009+uv*0.982+Vector2(i%3,i/3))/Vector2(3,2)
			table.append(Vector4(atlas.x,atlas.y,width,1.-uv.y))
	return table

func build(terrain):
	scatter(terrain)
	upload()

func upload():
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	for axis in [Vector3.RIGHT,Vector3.FORWARD]:
		for corner in CORNERS:
			points.append(axis*(corner.x-0.5)+Vector3.UP*(1.-corner.y))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3,4,5,6,4,6,7])
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("res://brush.gdshader")
	leaves.set_shader_parameter("corners",card_table())
	leaves.set_shader_parameter("plants",preload("res://art/valley.png"))
	sheet.surface_set_material(0,leaves)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = sheet
	batch.instance_count = poses.size()
	# Upload brush in scatter order, followed by the two cottonwoods.
	# A lower tier temporarily covers one strip of unused brush with leaves.
	canopy_start = poses.size()-canopy_count
	for i in poses.size():
		var src := (i+canopy_count)%poses.size()
		batch.set_instance_transform(i,poses[src])
		batch.set_instance_custom_data(i,variants[src])
	for density in DENSITY:
		var offset := int(canopy_start*density)
		if offset==canopy_start: continue
		var begin := offset+canopy_count
		displaced[offset] = [poses.slice(begin,begin+canopy_count),variants.slice(begin,begin+canopy_count)]
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = batch
	poses.resize(canopy_count)
	variants.resize(canopy_count)

func write_strip(start: int, transforms: Array, colors: Array):
	for i in canopy_count:
		multimesh.set_instance_transform(start+i,transforms[i])
		multimesh.set_instance_custom_data(start+i,colors[i])

func configure(quality: int):
	var extra := multimesh.instance_count-canopy_count
	var offset := int(extra*DENSITY[quality])
	if offset!=canopy_start:
		if displaced.has(canopy_start):
			var strip: Array = displaced[canopy_start]
			write_strip(canopy_start,strip[0],strip[1])
		canopy_start = offset
		if offset!=extra: write_strip(offset,poses,variants)
	cutaway(cut_open)

func cutaway(enabled: bool):
	cut_open = enabled
	multimesh.visible_instance_count = canopy_start+(0 if enabled else canopy_count)
