extends MultiMeshInstance3D

const OFFSETS := [6.35,24.9,39.25]
const PIVOT := Vector3(0,2.36,0.14)
var posts := {}
var circuit := 0.
var arms := {}
var clear := {}
var pieces := []
var angles := {}

func part(p: Vector3, size: Vector3, paint: String):
	pieces.append([Transform3D(Basis.from_scale(size),p),Color(paint)])

func install(path: Curve3D, built: Array):
	if posts.size()==built.count(true): return
	pieces.clear()
	circuit = path.get_baked_length()
	posts.clear()
	arms.clear()
	angles.clear()
	clear.clear()
	for i in 3:
		if not built[i]: continue
		var frame := path.sample_baked_with_rotation(OFFSETS[i])
		frame.origin = frame*Vector3(-1.4,0,0)
		posts[i] = frame
		var start := pieces.size()
		part(Vector3(0,1.24,0),Vector3(0.134,2.85,0.134),"f1debd")
		part(Vector3(0,0.18,0),Vector3(0.235,0.7,0.235),"332a25")
		part(Vector3(0,2.68,0),Vector3(0.2,0.07,0.2),"272627")
		part(Vector3(0,2.76,0),Vector3(0.105,0.11,0.105),"d39845")
		for side in [-1,1]:
			part(Vector3(0.13*side,1.24,-0.14),Vector3(0.022,2.32,0.024),"41352b")
		for rung in 12:
			part(Vector3(0,0.23+0.187*rung,-0.14),Vector3(0.27,0.022,0.025),"514033")
		part(Vector3(0,2.36,0.07),Vector3(0.32,0.32,0.12),"2a2824")
		part(Vector3(0,2.36,0.21),Vector3(0.16,0.16,0.06),"e6a943")
		for j in range(start,pieces.size()):
			pieces[j][0] = frame*pieces[j][0]
		arms[i] = pieces.size()
		part(Vector3(-0.48,0,0),Vector3(1.32,0.19,0.05),"b92614")
		part(Vector3(-0.86,0,0),Vector3(0.165,0.196,0.054),"fff0cd")
		part(Vector3(0.21,0,0),Vector3(0.22,0.27,0.06),"222020")
	if pieces.is_empty(): return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = BoxMesh.new()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://signal_lamp.gdshader")
	batch.mesh.material = enamel
	batch.instance_count = pieces.size()
	for j in pieces.size():
		batch.set_instance_transform(j,pieces[j][0])
		batch.set_instance_color(j,pieces[j][1].srgb_to_linear())
		batch.set_instance_custom_data(j,Color.BLACK)
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	advance(0)

func advance(progress: float):
	for i in posts:
		# Lower quadrant arm clears ahead of the pilot, returning to
		# horizontal as the locomotive passes the post.
		var gap: float = OFFSETS[i]-3.55-progress
		if gap < -circuit*0.5: gap += circuit
		var angle := 0.92*smoothstep(-1.4,0.,gap)*(1.-smoothstep(5.,8.,gap))
		if angles.get(i,-1.)==angle: continue
		angles[i] = angle
		var lowered := angle>0.7
		if clear.get(i)!=lowered:
			clear[i] = lowered
			multimesh.set_instance_custom_data(arms[i]-1,Color.WHITE)
			multimesh.set_instance_color(arms[i]-1,Color("ffe7ad" if lowered else "f03217").srgb_to_linear())
		var pivot: Transform3D = posts[i]*Transform3D(Basis(Vector3.BACK,angle),PIVOT)
		for j in range(arms[i],arms[i]+3):
			multimesh.set_instance_transform(j,pivot*pieces[j][0])
