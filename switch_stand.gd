extends MultiMeshInstance3D

# A quarter-turn target on the outside of the creek turnout. All parts
# share one batch. Only the moving groups are rewritten during a throw.
const BASE := Vector3(-1.09,0,0)
const AXLE := BASE+Vector3.UP*.47
const CREAM := "ffe2a4"
const IRON := "28201c"
const BRASS := "ce8b36"
var parts := []
var west := false
var amount := 0.
var lever := 0
var target := 0
var rod := 0
var local_track: MeshInstance3D
var west_track: MeshInstance3D
const STROKE := .062

func link(main: MeshInstance3D, branch: MeshInstance3D):
	local_track = main
	west_track = branch
	pose()

func part(p: Vector3, size: Vector3, paint: String, tilt := 0., glow := 0.):
	parts.append([Transform3D(Basis(Vector3.FORWARD,tilt).scaled_local(size),p),Color(paint).srgb_to_linear(),glow])

func build(section: Curve3D, creek := false):
	transform = section.sample_baked_with_rotation(1.1)
	visibility_range_end = 22.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		part(Vector3(-.84,.031,.19*side),Vector3(1.2,.15,.14),"753e24")
		part(BASE+Vector3(0,.127,.19*side),Vector3(.52,.05,.15),"ad6733")
		part(BASE+Vector3(.14*side,.303,0),Vector3(.083,.368,.14),IRON,-side*.42)
		for z in [-.19,.19]:
			part(BASE+Vector3(.204*side,.172,z),Vector3(.043,.043,.043),BRASS)
	part(BASE+Vector3(0,.165,0),Vector3(.48,.046,.45),IRON)
	part(BASE+Vector3(0,.34,0),Vector3(.07,.35,.07),"614332")
	part(AXLE,Vector3(.25,.13,.18),IRON)
	part(AXLE+Vector3(0,0,.1),Vector3(.081,.081,.039),BRASS,PI*.25)
	part(BASE+Vector3(0,.852,0),Vector3(.048,.79,.048),IRON)
	for y in [.593,1.16]:
		part(BASE+Vector3(0,y,0),Vector3(.091,.055,.091),BRASS)
	lever = parts.size()
	part(Vector3(-.238,0,-.11),Vector3(.51,.045,.05),IRON)
	part(Vector3(-.403,0,-.11),Vector3(.141,.114,.104),"c03a1b")
	part(Vector3(-.499,0,-.11),Vector3(.074,.053,.063),CREAM)
	target = parts.size()
	# Green oblong for the local curve, vermilion diamond for Red Bluff.
	part(Vector3(0,.922,0),Vector3(.54,.233,.04),"124439")
	part(Vector3(0,.922,0),Vector3(.406,.058,.047),CREAM)
	part(Vector3(0,.922,0),Vector3(.032,.335,.335),"c63014")
	parts.back()[0].basis = parts.back()[0].basis.rotated(Vector3.RIGHT,PI*.25)
	part(Vector3(0,.922,0),Vector3(.039,.24,.055),CREAM)
	for y in [1.245,1.421]:
		part(Vector3(0,y,0),Vector3(.23,.045,.23),IRON)
	part(Vector3(0,1.333,0),Vector3(.173,.17,.173),"563622")
	part(Vector3(0,1.333,0),Vector3(.12,.12,.19),"3ac788",0.,.77)
	part(Vector3(0,1.333,0),Vector3(.19,.12,.12),"ff541a",0.,.77)
	part(Vector3(0,1.473,0),Vector3(.109,.066,.109),BRASS)
	rod = parts.size()
	if creek:
		# Run between the ties below both rail feet. Brass clips rise
		# only at the moving ends of the two switch blades.
		part(Vector3(-.34,.08,-.076),Vector3(1.53,.021,.048),"403735")
		for x in [-.299,.359]:
			part(Vector3(x,.104,-.076),Vector3(.038,.043,.042),BRASS)
	else:
		part(Vector3(-.29,.125,0),Vector3(1.54,.02,.056),"403735")
		for side in [-1,1]:
			part(Vector3(.28*side,.14,0),Vector3(.097,.03,.09),BRASS)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = BoxMesh.new()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("res://signal_lamp.gdshader")
	batch.mesh.material = enamel
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_color(i,parts[i][1])
		batch.set_instance_custom_data(i,Color(parts[i][2],0,0,0))
		if i<lever: batch.set_instance_transform(i,parts[i][0])
	multimesh = batch
	pose()

func pose():
	var t := smoothstep(0.,1.,amount)
	var handle := Transform3D(Basis(Vector3.UP,PI*.5)*Basis(Vector3.FORWARD,lerpf(.19,2.95,t)),AXLE)
	var mast := Transform3D(Basis(Vector3.UP,PI*.5*t),BASE)
	var stroke := STROKE if local_track else .112
	var slide := Transform3D(Basis.IDENTITY,Vector3.RIGHT*stroke*(t-.5))
	if local_track:
		var step := Vector2(basis.x.x,basis.x.z)*(STROKE/3.)
		local_track.set_instance_shader_parameter("throw_step",step*t)
		west_track.set_instance_shader_parameter("throw_step",step*(t-1.))
	for i in range(lever,parts.size()):
		var pivot := handle if i<target else (mast if i<rod else slide)
		multimesh.set_instance_transform(i,pivot*parts[i][0])

func advance(delta: float):
	if amount==float(west): return
	amount = move_toward(amount,float(west),delta/.48)
	pose()
