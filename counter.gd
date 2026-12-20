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

# A card at the right end of the oak sill. Coordinates on the engraved
# sheet run from (0,0) to (600,800), 0.25 mm per unit.
const PAPER := Vector3(.631,.0025,-.008)
const PASS_FOCUS := Vector3(-4.627,.921,4.731)
const SLOT := Vector2(160,150)
const FIRST := Vector2(140,292)
var stock: ArrayMesh
var punched := 0
var song
var reverse := false
var returned := 0

# Service indices stay in timetable order. The same mapping converts
# either a service to a paper cell or a paper cell back to a service.
func face_slot(i: int) -> int:
	return i+2-2*(i%3) if reverse else i

func turn_pass(over: bool):
	over = over and punched==511
	if reverse==over: return
	reverse = over
	paint.set_shader_parameter("pass_form",preload("res://art/return_pass.svg") if over else preload("res://art/conductor.svg"))
	paint.set_shader_parameter("reverse_face",over)

static func punch_center(i: int) -> Vector2:
	return FIRST+SLOT*Vector2(i%3,i/3)

static func paper_point(p: Vector2) -> Vector3:
	return PAPER+Vector3(p.x-300.,0,p.y-400.)*.00025

func paper_triangle(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2):
	for p in [a,b,c]:
		st.set_uv(p/Vector2(600,800))
		st.add_vertex(paper_point(p))

func paper_strip(st: SurfaceTool, start: Vector2, extent: Vector2):
	var end := start+extent
	paper_triangle(st,start,Vector2(end.x,start.y),end)
	paper_triangle(st,start,end,Vector2(start.x,end.y))

func punch(book):
	var mask := 0
	for i in 9:
		if book.punches.has(book.LINES[i]): mask |= 1<<i
	var stamps := 0
	if mask==511 and book.crossings:
		var rides: Array = book.first_rides()
		for j in book.crossings.size():
			stamps |= 1<<book.LINES.find(rides[-1-j])
	if stamps!=returned:
		returned = stamps
		paint.set_shader_parameter("stamps",stamps)
	if mask!=511: turn_pass(false)
	if mask==punched: return
	punched = mask
	if not mask:
		mesh = stock
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(paint)
	st.set_color(Color(0,0,.2))
	st.set_normal(Vector3.UP)
	paper_strip(st,Vector2.ZERO,Vector2(600,217))
	paper_strip(st,Vector2(0,667),Vector2(600,133))
	for x in [0,540]: paper_strip(st,Vector2(x,217),Vector2(60,450))
	for i in 9:
		var center := punch_center(i)
		st.set_color(Color(float((mask & (1<<i))!=0),(i+1)*.1,.2))
		if not mask & (1<<i):
			paper_strip(st,center-SLOT*.5,SLOT)
			continue
		# The twelve-sided cutout exposes the wood below. Divide each
		# outside edge in thirds so the four corners meet exactly.
		var corners := [Vector2(-80,-75),Vector2(80,-75),Vector2(80,75),Vector2(-80,75)]
		for j in 12:
			var a: Vector2 = corners[j/3]
			var b: Vector2 = corners[(j/3+1)%4]
			var v := a.lerp(b,(j%3)/3.)
			var w := a.lerp(b,(j%3+1)/3.)
			var inner := center+v.normalized()*30.
			var next := center+w.normalized()*30.
			paper_triangle(st,center+v,center+w,next)
			paper_triangle(st,center+v,next,inner)
	st.index()
	st.append_from(stock,0,Transform3D.IDENTITY)
	mesh = st.commit()

func _init():
	position = BASE
	rotation.y = -PI/2
	visibility_range_end = 8.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader = preload("res://counter.gdshader")
	paint.set_shader_parameter("pass_form",preload("res://art/conductor.svg"))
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
	stock = st.commit()
	mesh = stock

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

func pick_punch(camera: Camera3D, point: Vector2, whole := false) -> int:
	if not punched: return -1
	var ray := camera.project_ray_normal(point)
	if ray.y>=0.: return -1
	var eye := camera.project_ray_origin(point)
	var hit := to_local(eye+ray*((BASE.y+PAPER.y-eye.y)/ray.y))-PAPER
	var p := Vector2(hit.x,hit.z)*4000.+Vector2(300,400)
	if whole: return 3 if Rect2(0,0,600,800).has_point(p) else -1
	for i in 9:
		if Rect2(punch_center(i)-SLOT*.5,SLOT).has_point(p): return face_slot(i)
	return -1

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
	return pick_punch(camera,point,true)

func play_pass(game, returning := false):
	if song:
		end_song(game)
		return
	if not punched or game.moving or game.porch_music.unavailable(game): return
	if returning and not game.service.register.crossings: return
	song = preload("res://pass_song.gd").new(game.service.register,returning)
	game.porch_music.begin(game,song.tune)
	game.desk.guide.queue_redraw()

func end_song(game):
	if not song: return
	if game.porch_music.stream==song.tune: game.porch_music.silence()
	song = null
	paint.set_shader_parameter("music",Vector2.ZERO)
	game.desk.guide.queue_redraw()

func sync_song(game):
	var player = game.porch_music
	if not player.playing or player.stream!=song.tune or game.moving or game.desk.page!="" or not game.desk.guide.at_pass():
		end_song(game)
		return
	var last: int = song.active
	paint.set_shader_parameter("music",song.light(player.get_playback_position()))
	if last!=song.active: game.desk.guide.queue_redraw()
