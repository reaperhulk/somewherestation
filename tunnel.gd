extends MeshInstance3D

# Sweep two open profiles along the bend. The fixed inner arch clears the
# carriage ends while the outer one narrows into a broken sandstone shelf.
const STEPS = 16
const RIM = [
	# lateral distance, elevation, occlusion
	Vector3(3.47,-0.83,0.54),Vector3(3.36,0.61,0.73),
	Vector3(2.99,1.34,0.94),Vector3(2.77,1.57,0.68),
	Vector3(2.69,1.72,0.61),Vector3(2.86,1.81,0.96),
	Vector3(2.83,1.99,1),Vector3(2.57,2.11,0.89),
	Vector3(2.45,3.13,0.85),Vector3(2.32,3.44,0.63),
	Vector3(2.48,3.55,0.84),Vector3(2.45,3.81,1),
	Vector3(2.18,3.94,1),Vector3(1.41,4.06,0.95),
	Vector3(0,4.12,0.93)
]
const HALF = 14
static var passes := {}

func _init():
	cut(false)

# The railroad cuts back the northern face for the east turnout.
func cut(east: bool):
	if not passes.has(east):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var outer := []
		var bore := []
		for i in STEPS+1:
			var angle := (.44 if east else .70)*i/STEPS
			var origin := Vector3(12*cos(angle),0,-7.8*sin(angle))
			var turn := Basis(Vector3.UP,atan2(12*sin(angle),7.8*cos(angle)))
			var frame := Transform3D(turn,origin)
			var rim := PackedVector3Array()
			var arch := PackedVector3Array()
			for k in HALF*2+1:
				var side := -1.0 if k<HALF else 1.0
				var j := HALF-absi(k-HALF)
				var r: Vector3 = RIM[j]
				var flute := sin(i*2.39+side*1.21)*0.19+cos(i*0.98+side)*0.14
				var peak := smoothstep(0,5,i)*smoothstep(0,4,STEPS-i)
				var x := side*(r.x+(flute-peak*0.18)*minf(1,r.x))
				var y := r.y+0.08*sin(i*0.85+side+r.y)+peak*smoothstep(2.2,4,r.y)*(0.94+0.28*cos(i*0.94+x))
				# An off-center cap of harder rock, worn down at the mouths.
				var cap := smoothstep(0.18,0.95,peak)*smoothstep(-1.72,0.38,x)*(1.0-smoothstep(1.6,2.58,x))
				y += cap*smoothstep(3.6,4.1,r.y)*(0.63+0.24*sin(i*2.13+x))
				var z := 0.095*sin(i*1.8+j*1.35+side)
				rim.append(frame*Vector3(x,y,z))
				var phi := maxf(j-4,0)*PI/20
				var h := lerpf(-0.83,1.84,j/4.0) if j<=4 else 1.84+1.47*sin(phi)
				arch.append(frame*Vector3(side*1.47*cos(phi),h,0))
			outer.append(rim)
			bore.append(arch)
			if i==0 or i==STEPS:
				portal(tool,frame,1 if i==0 else -1)
		shell(tool,outer,bore)
		tool.index()
		tool.generate_normals()
		# Reorder only after smoothing so the normals keep their exact sums.
		tool.optimize_indices_for_cache()
		# Pack positions, normals and colors in the new draw order.
		tool.deindex()
		tool.index()
		var rock := ShaderMaterial.new()
		rock.shader = preload("res://mesas.gdshader")
		rock.set_shader_parameter("grit",preload("res://art/grit.png"))
		tool.set_material(rock)
		passes[east] = tool.commit()
	mesh = passes[east]

func shell(tool: SurfaceTool, outer: Array, bore: Array):
	for i in STEPS:
		for j in HALF*2:
			var shade: float = RIM[HALF-absi(j-HALF)].z
			tool.set_smooth_group(1)
			tool.set_color(Color(shade,shade,shade))
			quad(tool,outer[i][j],outer[i+1][j],outer[i+1][j+1],outer[i][j+1])
			tool.set_smooth_group(2)
			var light := 0.38 if i in [0,STEPS-1] else 0.16
			tool.set_color(Color(light,light,light))
			quad(tool,bore[i][j],bore[i][j+1],bore[i+1][j+1],bore[i+1][j])
	for j in HALF*2:
		tool.set_smooth_group(3)
		tool.set_color(Color(0.84,0.84,0.84))
		quad(tool,outer[0][j],outer[0][j+1],bore[0][j+1],bore[0][j])
		quad(tool,outer[-1][j],bore[-1][j],bore[-1][j+1],outer[-1][j+1])

func quad(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3):
	for v in [a,b,c,a,c,d]:
		tool.add_vertex(v)

func portal(tool: SurfaceTool, frame: Transform3D, direction: int):
	# Rotate the far portal to keep the same winding and relief on both ends.
	if direction<0:
		frame.basis = frame.basis.rotated(Vector3.UP,PI)
	tool.set_smooth_group(-1)
	for side in [-1,1]:
		for i in 7:
			var x: float = side*1.54
			var y := 1.84-(i+1)*0.31
			stone(tool,frame,[Vector2(x-0.25,y),Vector2(x-0.25,y+0.307),Vector2(x+0.25,y+0.307),Vector2(x+0.25,y)],i)
	for i in 19:
		var a := i*PI/19+0.001
		var b := (i+1)*PI/19-0.001
		var u := Vector2.from_angle(a)
		var v := Vector2.from_angle(b)
		var radius := 1.93 if i==9 else 1.79
		stone(tool,frame.translated(Vector3.UP*1.84),[u*1.29,v*1.29,v*radius,u*radius],i)

func stone(tool: SurfaceTool,frame: Transform3D,corners: Array,i: int):
	# Inset the exposed face to catch a thin highlight along the mortar joints.
	var center: Vector2 = (corners[0]+corners[1]+corners[2]+corners[3])*0.25
	var ring := PackedVector3Array()
	var depth := 0.34 if i==9 else 0.25+0.023*sin(i*14.7)
	var tint := 0.67+0.11*cos(i*2.3)
	for k in 3:
		for c in corners:
			var p: Vector2 = c.lerp(center,0.074 if k==2 else 0.0)
			ring.append(frame*Vector3(p.x,p.y,[-0.18,depth-0.018,depth][k]))
	tool.set_color(Color(tint*0.78,0,0,0))
	for k in [0,4]:
		for j in 4:
			var a: int = k+j
			var b: int = k+(j+1)%4
			quad(tool,ring[a],ring[b],ring[b+4],ring[a+4])
	tool.set_color(Color(tint,0,0,0))
	quad(tool,ring[8],ring[9],ring[10],ring[11])
	quad(tool,ring[3],ring[2],ring[1],ring[0])
