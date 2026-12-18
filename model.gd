extends Node3D

# Batch repeated parts per moving assembly, keeping paint as per-instance data.
var groups := [[], [], [], []]
var scatter: MultiMeshInstance3D
static var grain: ImageTexture

static func surface() -> StandardMaterial3D:
	if not grain:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.042
		noise.fractal_octaves = 5
		var img := noise.get_seamless_image(512,512)
		img.generate_mipmaps()
		grain = ImageTexture.create_from_image(img)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = grain
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE*0.16
	return paint

var rng := RandomNumberGenerator.new()

func part(p: Vector3, size: Vector3, paint: String, angles := Vector3.ZERO, shape := 0):
	var transform_part := Transform3D(Basis.from_euler(angles).scaled_local(size), p)
	groups[shape].append([transform_part, Color(paint)])

func post(x, z, h, color, width = 0.1):
	part(Vector3(x,h/2,z),Vector3(width,h,width),color)

func finish():
	for shape in 4:
		var items: Array = groups[shape]
		if items.is_empty():
			continue
		var mesh: Mesh
		match shape:
			0: mesh = BoxMesh.new()
			1:
				var drum := CylinderMesh.new()
				drum.top_radius = 0.5
				drum.bottom_radius = 0.5
				drum.height = 1.0
				drum.radial_segments = 20
				drum.rings = 0
				mesh = drum
			2, 3:
				var rock := SphereMesh.new()
				rock.radial_segments = 5 if shape==3 else 7
				rock.rings = 1 if shape==3 else 3
				mesh = rock
		var mat := surface() if shape==0 else StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mesh.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i,items[i][0])
			batch.set_instance_color(i,items[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		if shape==3:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			scatter = node
		add_child(node)
		items.clear()

const WOOD = "73422b"
const IRON = "26252a"
const BRASS = "e6a343"
const GREEN = "244539"
const ROOF = "99402c"

func landscape(path: Curve3D):
	rng.seed = 1887
	for layer in 5:
		part(Vector3(0,-1.45+layer*0.32,0),Vector3(32.4 if layer==0 else 32,0.34,22.4 if layer==0 else 22),["40241c","a35234","cc7043","bb5c35","dca264"][layer])
	for i in 301:
		var angle := TAU*i/300.0
		path.add_point(Vector3(-12*sin(angle),0,7.8*cos(angle)))
	var step := path.get_baked_length()/300
	for i in 300:
		var frame := path.sample_baked_with_rotation(i*step)
		var yaw := frame.basis.get_euler().y
		var rot := Vector3(0,yaw,0)
		part(frame.origin,Vector3(1.42,0.09,step*1.13),"897566",rot)
		part(frame.origin+Vector3.UP*0.075,Vector3(1.15,0.08,0.13),WOOD,rot)
		for side in [-1,1]:
			part(frame*Vector3(side*0.38,0.14,0),Vector3(0.06,0.08,step*1.15),"554c43",rot)
	for center in [Vector3(-11,0,-8),Vector3(-6,0,-9.8),Vector3(10,0,-8),Vector3(14.25,0,-3)]:
		for i in 14:
			var p: Vector3 = center+Vector3(rng.randf_range(-0.8,0.8),0,rng.randf_range(-0.3,0.3))
			var height := rng.randi_range(4,11)
			for j in height:
				var width := (1.0-j*0.052)*rng.randf_range(2,2.4)
				part(p+Vector3.UP*(j*0.45+0.2),Vector3(width,0.5,width*0.77),["ab4525","c7562b","dd7947","c7663e"][j%4],Vector3(0,i*0.7,0),0)
	for i in 1750:
		var x := rng.randf_range(-15.8,15.8)
		var z := rng.randf_range(-10.8,10.8)
		var radius := Vector2(x/12,z/7.8).length()
		if abs(radius-1)<0.11 or (abs(x)<7 and abs(z)<6.4):
			continue
		var r := rng.randf_range(0.04,0.28)
		var paint = ["846038","6d713b","ac6743","d89151","6b783f"][i%5]
		for k in 3:
			part(Vector3(x+0.1*k,r*0.3,z),Vector3(r,r*rng.randf_range(0.5,2),r),paint,Vector3(0,0,k-1),3)
	depot()
	finish()

func depot():
	for i in 80:
		part(Vector3(-4.94+i*0.125,0.17,4.65),Vector3(0.121,0.34,3.4),["b37747","a8683c","b87c51"][i%3])
	house(-1,4.1,5.6,1.95,"f3ca82")
	for x in [-3.7,-2,0,1.7]:
		post(x,5.95,2.2,GREEN)
		part(Vector3(x,1.92,5.85),Vector3(0.16,0.27,0.16),"ffbd43")
	for x in [2.75,3.85]:
		for z in [3.8,4.9]:
			post(x,z,2.35,WOOD,0.18)
			for sign_x in [-1,1]:
				part(Vector3(3.3,1.3,z),Vector3(0.1,2.1,0.1),WOOD,Vector3(0,0,sign_x*0.55))
	for i in 8:
		part(Vector3(3.3,2.35+i*0.21,4.35),Vector3(1.92,0.22,1.92),"b0703c",Vector3.ZERO,1)
		if i%2 == 0:
			part(Vector3(3.3,2.36+i*0.21,4.35),Vector3(1.96,0.055,1.96),IRON,Vector3.ZERO,1)
	for i in 10:
		part(Vector3(3.3,4+i*0.05,4.35),Vector3(2.18-i*0.21,0.065,2.18-i*0.21),ROOF,Vector3.ZERO,1)
	for i in 3:
		var x := -5.5-i*0.9
		post(x,3,2.4,WOOD,0.22)
		for k in 42:
			part(Vector3(x+rng.randfn(0,0.52),2.6+rng.randfn(0,0.46),3+rng.randfn(0,0.47)),Vector3.ONE*rng.randf_range(0.48,1.1),["e9a31f","cb701a","ffc83d"][k%3],Vector3.ZERO,2)

func house(x,z,w,h,paint):
	part(Vector3(x,h/2,z),Vector3(w,h,2.1),paint)
	for i in int(h/0.13):
		part(Vector3(x,i*0.13,z+1.05),Vector3(w,0.024,0.04),WOOD)
	for side in [-1,1]:
		part(Vector3(x,h+0.34,z+side*0.86),Vector3(w+0.5,0.14,1.88),ROOF,Vector3(0.34*side,0,0))
		for j in int(w*4):
			part(Vector3(x-w/2+j*0.25,h+0.42,z+side*0.86),Vector3(0.028,0.034,1.88),"763725",Vector3(0.34*side,0,0))
		var wx = x+side*w*0.31
		part(Vector3(wx,1.16,z+1.1),Vector3(0.78,1,0.09),GREEN)
		for a in [-1,1]:
			for b in [-1,1]:
				part(Vector3(wx+a*0.16,1.16+b*0.2,z+1.16),Vector3(0.26,0.34,0.04),"ffbe56")
	part(Vector3(x,0.86,z+1.12),Vector3(0.68,1.72,0.13),GREEN)
	part(Vector3(x-0.12,h+0.62,z-0.38),Vector3(0.35,1.12,0.38),"894529")

func rolling_stock(engine: bool):
	part(Vector3(0,0.72,0),Vector3(3.38,0.22,1.06),IRON)
	for x in [-1.28,-0.74,0.1,0.99]:
		var d = 0.84 if engine and x>0 else 0.48
		for side in [-1,1]:
			for layer in 3:
				var diameter = d*[1.0,0.86,0.32][layer]
				part(Vector3(x,0.18+d/2,side*(0.44+layer*0.058)),Vector3(diameter,0.108,diameter),[IRON,"ab301e",BRASS][layer],Vector3(PI/2,0,0),1)
	if engine:
		for i in 5:
			part(Vector3(-0.42 if i==0 else -1.4+0.52*(i-1),1.21,0),Vector3(0.86,2.21 if i==0 else 0.046,0.86)*(1 if i==0 else 1.04),IRON if i==0 else BRASS,Vector3(0,0,PI/2),1)
		for x in [-1.18,-0.49,0.12]:
			part(Vector3(x,1.76,0),Vector3(0.32,0.57,0.32),BRASS,Vector3.ZERO,1)
		part(Vector3(-1.18,2.06,0),Vector3(0.55,0.38,0.55),IRON,Vector3.ZERO,1)
		part(Vector3(-1.57,1.54,0),Vector3(0.2,0.28,0.28),"ffe38a")
		part(Vector3(1,1.25,0),Vector3(1,1.12,1.05),"8c3022")
		part(Vector3(1,1.52,0),Vector3(0.63,0.49,1.08),IRON)
		for i in 10:
			part(Vector3(-1.72,0.55,i*0.12-0.54),Vector3(0.06,0.66,0.06),"b62d18",Vector3(0,0,-0.65))
	else:
		part(Vector3(0,1.31,0),Vector3(3.14,1.08,1.05),"bc6826")
		for i in 8:
			part(Vector3(i*0.38-1.33,1.48,0),Vector3(0.27,0.45,1.07),"493534")
	part(Vector3(1 if engine else 0,1.93,0),Vector3(1.33 if engine else 3.4,0.15,1.25),IRON)
	finish()
