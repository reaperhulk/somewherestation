extends MeshInstance3D

# Looking west from the bay, local +X follows the sill toward the track.
const BASE := Vector3(-4.635,.9185,4.10)
const FOCUS := BASE+Vector3.UP*.032
const RING = preload("res://audio/counter.wav")
const HALF := Vector3(.144,.009,.072)
const CENTERS := [Vector3(-.276,.009,0),Vector3(0,.075,0),Vector3(.276,.009,0)]
const ANGLES := [.048,0.,-.055]
var paint := ShaderMaterial.new()
var pair := Vector2i(-2,-2)
var remaining := 0.

func _init():
	position = BASE
	rotation.y = -PI/2
	visibility_range_end = 8.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader = preload("res://counter.gdshader")
	paint.set_shader_parameter("forms",preload("res://art/counter.svg"))
	paint.set_shader_parameter("leather",preload("res://art/grit.png"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paint)
	# A fitted mat shares the bell and slips' single close-range draw.
	var mat := PlaneMesh.new()
	mat.size = Vector2(1.045,.196)
	var fabric := mat.get_mesh_arrays()
	for index in fabric[Mesh.ARRAY_INDEX]:
		st.set_color(Color(0,0,0,0))
		st.set_uv(fabric[Mesh.ARRAY_TEX_UV][index])
		st.set_normal(Vector3.UP)
		st.add_vertex(fabric[Mesh.ARRAY_VERTEX][index]+Vector3.UP*.001)
	# Two stacks of card. Use the same atlas for both printed faces.
	var card := BoxMesh.new()
	card.size = HALF*2
	var data := card.get_mesh_arrays()
	for i in [0,2]:
		for index in data[Mesh.ARRAY_INDEX]:
			var v: Vector3 = data[Mesh.ARRAY_VERTEX][index]
			var n: Vector3 = data[Mesh.ARRAY_NORMAL][index]
			st.set_color(Color(i*.5,float(n.y>.9),0))
			st.set_uv(Vector2(v.x/HALF.x,v.z/HALF.z)*.5+Vector2.ONE*.5)
			st.set_normal(n.rotated(Vector3.UP,ANGLES[i]))
			st.add_vertex(CENTERS[i]+v.rotated(Vector3.UP,ANGLES[i]))
	# Turned walnut foot, rolled brass skirt, dome and spring button.
	turn(st,[[89,0],[89,9],[84,13],[77,14],[77,17],[0,17]],0)
	turn(st,[[85,10],[85,13],[82,14]],1)
	turn(st,[[73,19],[74,24],[71,26],[67,27],[65,43],[60,55],[51,65],[39,73],[25,78],[13,79],[13,83],[6,83]],1)
	turn(st,[[6,65],[7,99],[20,99],[22,102],[21,106],[12,109],[0,110]],2)
	st.index()
	mesh = st.commit()

func turn(st: SurfaceTool, profile: Array, metal: int):
	for h in range(1,profile.size()):
		var lo = profile[h-1]
		var hi = profile[h]
		var normal := Vector3(hi[1]-lo[1],lo[0]-hi[0],0).normalized()
		for j in 32:
			var corners := [0,2,1] if hi[0]==0 else [0,2,1,2,3,1]
			for k in corners:
				var angle := TAU*float(j+k%2)/32.
				var p = lo if k<2 else hi
				var surface := normal
				if metal==1 and p[1]>=27 and p[1]<=78:
					surface = Vector3(p[0],p[1]-16,0).normalized()
				st.set_normal(surface.rotated(Vector3.UP,angle))
				st.set_color(Color(0,0,(metal+1)/3.))
				st.set_uv(Vector2(angle,p[1]*.001))
				st.add_vertex(Vector3(p[0],p[1],0).rotated(Vector3.UP,angle)*.001)

func sync(manifest: Array):
	var next := Vector2i(manifest[0],manifest[1])
	if pair!=next:
		pair = next
		paint.set_shader_parameter("towns",Vector2(pair)+Vector2.ONE)

func strike(game):
	if remaining>0.: return
	remaining = .28
	paint.set_shader_parameter("press",.013)
	game.desk_sound(RING)
	game.desk.choose(2)

func advance(delta: float):
	remaining = maxf(0.,remaining-delta)
	paint.set_shader_parameter("press",.013*smoothstep(.08,.22,remaining))

func pick(camera: Camera3D, point: Vector2) -> int:
	var ray := camera.project_ray_normal(point)
	if ray.y>=0.: return -1
	var eye := camera.project_ray_origin(point)
	for i in 3:
		var height := BASE.y+(.056 if i==1 else HALF.y*2.)
		var hit := to_local(eye+ray*((height-eye.y)/ray.y))
		if i==1:
			if Vector2(hit.x,hit.z).length()<.093: return i
		else:
			var d: Vector3 = (hit-CENTERS[i]).rotated(Vector3.UP,-ANGLES[i]).abs()
			if d.x<=HALF.x and d.z<=HALF.z: return i
	return -1
