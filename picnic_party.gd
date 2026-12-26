extends "res://shopkeepers.gd"

const SPOTS := [-2.03,-.99,.98,2.04]
const JACKETS := ["326555","97391e","3a4368","976630"]
const BRIMS := ["cc9157","453023","e9bd70","765039"]
var tail := -1
var rest_tail := Transform3D.IDENTITY

var places := [0,1,2,3]

func spot(i: int) -> float:
	return SPOTS[places[i]]

func gather_guests(dates: Array, ribbon := "b72113", badge := false):
	position.y = .575
	for i in 4:
		if dates[i]:
			var stance := Transform3D(Basis(Vector3.UP,-spot(i)*.155),Vector3(spot(i),0,.36))
			dress_at(i,stance,JACKETS[i],BRIMS[i],i in [0,2],[0,1,2,1][i])
			serve(i)
	if actors.size()==4: puppy(ribbon,badge)
	finish()
	for node in get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not node.visibility_range_end: node.visibility_range_end = 18.
	set_process(false)
	contact_shadows()

# One feathered patch per pair of boots, on the deck just above the
# boards. Keep the little figures out of the directional shadow maps.
func contact_shadows():
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for actor in actors:
		patch(shade,actor[1].origin,Vector2(.32,.219))
	if tail>=0: patch(shade,Vector3(0,0,.405),Vector2(.34,.196))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shadows := MeshInstance3D.new()
	shadows.mesh = shade.commit()
	shadows.material_override = paint
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadows.visibility_range_end = 18.
	add_child(shadows)

func patch(shade: SurfaceTool, center: Vector3, radius: Vector2):
	for j in 12:
		shade.set_color(Color(.035,.012,.006,.61))
		shade.add_vertex(center+Vector3.UP*.003)
		for k in [j,j+1]:
			var edge := Vector2.from_angle(k*TAU/12.)*radius
			shade.set_color(Color(.035,.012,.006,0.))
			shade.add_vertex(center+Vector3(edge.x,.003,edge.y))

func serve(i: int):
	var p := Vector3([-.46,-.115,.176,.48][i],.37,-.096)
	match i:
		0:
			part(p+Vector3.UP*.019,Vector3(.36,.038,.36),"e7d7b0",Vector3.ZERO,1)
			part(p+Vector3.UP*.059,Vector3(.328,.05,.328),"af5526",Vector3.ZERO,1)
			for j in 3:
				for side in [-1,1]:
					part(p+Vector3((j-1)*.063,.086,.0),Vector3(.027,.012,.21),"ffbb58",Vector3(0,.56*side,0))
		1:
			part(p+Vector3.UP*.122,Vector3(.183,.24,.183),"46748b",Vector3.ZERO,1,2)
			part(p+Vector3.UP*.25,Vector3(.2,.026,.2),"ebcf96",Vector3.ZERO,1)
			part(p+Vector3.UP*.28,Vector3.ONE*.06,IRON,Vector3.ZERO,2)
			part(p+Vector3(-.116,.152,0),Vector3(.05,.175,.055),"46748b",Vector3(0,0,.67),1)
			for y in [.06,.18]: part(p+Vector3(.112,y,0),Vector3(.084,.022,.023),IRON)
			part(p+Vector3(.147,.12,0),Vector3(.023,.136,.023),IRON)
		2:
			part(p+Vector3.UP*.014,Vector3(.283,.027,.283),"feebcd",Vector3.ZERO,1)
			for j in 6:
				part(p+Vector3((j%2-.5)*.118,.052+.057*(j/2),0),Vector3(.114,.053,.12),"d89b50",Vector3.ZERO,1)
		3:
			for j in 4:
				var cup := p+Vector3(.132*(j%2-.5),.065,.137*(j/2-.5))
				part(cup,Vector3(.115,.129,.115),"abb7bd",Vector3.ZERO,1,2)
				part(cup+Vector3.UP*.065,Vector3(.09,.004,.09),"493125",Vector3.ZERO,1)

# The small rounded parts share one batch. Only substitute the finer
# casting at portrait distance. Keep the normal mesh for the passing train.
static var portrait_mesh: ArrayMesh
var close := false

func fit_puppy(eye: Vector3):
	if tail<0: return
	var near := eye.distance_squared_to(to_global(Vector3(0,.22,.405)))<(5.29 if close else 4.)
	if near==close: return
	close = near
	if not portrait_mesh:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 16
		sphere.rings = 9
		sphere.material = round_parts[2].surface_get_material(0)
		portrait_mesh = round_mesh(sphere)
	batches[2].mesh = portrait_mesh if close else round_parts[2]

const CALL := 100
const NECK := Vector3(.117,.302,.437)
var skull := -1
var head_rest: Array[Transform3D] = []
var paw := -1
var paw_rest: Array[Transform3D] = []

func puppy(ribbon: String, badge: bool):
	var p := Vector3(0,0,.405)
	var fur := "a95929"
	var cream := "f4d5aa"
	part(p+Vector3(-.027,.161,0),Vector3(.367,.207,.19),fur,Vector3.ZERO,2)
	part(p+Vector3(.102,.205,.014),Vector3(.163,.21,.18),cream,Vector3.ZERO,2)
	part(p+Vector3(.111,.265,.018),Vector3(.17,.047,.176),ribbon,Vector3.ZERO,1)
	if badge:
		var front := Vector3(PI*.5,0,0)
		part(p+Vector3(.111,.249,.109),Vector3(.015,.042,.012),BRASS)
		part(p+Vector3(.111,.218,.113),Vector3(.063,.011,.063),BRASS,front,1)
		part(p+Vector3(.111,.218,.12),Vector3(.045,.004,.045),"97391e",front,1)
		part(p+Vector3(.111,.218,.123),Vector3(.021,.003,.021),BRASS,front,1)
	skull = groups[2].size()
	part(p+Vector3(.132,.35,.051),Vector3(.208,.197,.192),fur,Vector3.ZERO,2)
	part(p+Vector3(.142,.318,.139),Vector3(.124,.091,.121),cream,Vector3.ZERO,2)
	part(p+Vector3(.143,.342,.19),Vector3(.056,.04,.037),"211619",Vector3.ZERO,2)
	part(p+Vector3(.138,.39,.13),Vector3(.033,.081,.023),cream,Vector3(-.38,0,0),2)
	for side in [-1,1]:
		part(p+Vector3(.134+side*.043,.373,.148),Vector3.ONE*.008,"fff6d9",Vector3.ZERO,2)
		part(p+Vector3(.138+side*.043,.368,.134),Vector3.ONE*.031,"271913",Vector3.ZERO,2)
		part(p+Vector3(.132+side*.092,.36,.054),Vector3(.083,.14,.095),"52281b",Vector3(0,0,.35*side),2)
	for index in range(skull,groups[2].size()): head_rest.append(groups[2][index][0])
	for side in [-1,1]:
		for x in [-.126,.106]:
			if side==1 and x>0: paw = groups[2].size()
			part(p+Vector3(x,.097,.057*side),Vector3(.079,.185,.076),cream,Vector3.ZERO,2)
			part(p+Vector3(x+.016,.025,.057*side),Vector3(.092,.056,.067),cream,Vector3.ZERO,2)
	for index in range(paw,groups[2].size()): paw_rest.append(groups[2][index][0])
	tail = groups[2].size()
	part(p+Vector3(-.235,.246,0),Vector3(.063,.225,.063),fur,Vector3(0,0,.77),2)
	rest_tail = groups[2][tail][0]

func wag(angle: float):
	if tail>=0:
		var hinge := rest_tail.origin-rest_tail.basis.y*.44
		batches[2].set_instance_transform(tail,pivot(Vector3.RIGHT,angle,hinge)*rest_tail)

# Absolute poses let the excursion clock seek to any part of the stop.
# The shoulder and neck stay anchored. Each ear follows the head with
# a small independent swing about its root.
func greet(t: float, duration: float, train: bool):
	if tail<0: return
	var fade := smoothstep(.02,.32,t)*(1.-smoothstep(duration-.52,duration,t))
	var turn := lerpf(.48,-.51,smoothstep(.3,2.4,t)) if train else -.4
	var tilt := .27*sin(3.4*t-.6)
	var lift := smoothstep(.39,.74,t)*(1.-smoothstep(1.34,1.71,t))
	dog_pose(t,fade,turn,tilt,lift)

func dog_pose(t: float, fade: float, turn: float, tilt: float, lift: float):
	var head := pivot(Vector3.UP,turn*fade,NECK)*pivot(Vector3.BACK,tilt*fade,NECK)
	var leg := pivot(Vector3.BACK,lift*(1.03+.09*sin(14.*t)),Vector3(.106,.158,.462))
	for i in paw_rest.size():
		batches[2].set_instance_transform(paw+i,leg*paw_rest[i])
	for i in head_rest.size():
		var piece := head_rest[i]
		if i in [6,9]:
			var hinge := piece.origin+piece.basis.y*.34
			piece = pivot(Vector3.BACK,fade*(.14*sin(t*9.)-tilt*.48),hinge)*piece
		batches[2].set_instance_transform(skull+i,head*piece)
	wag(fade*sin(t*17.)*.72)

func stop_visit():
	super.stop_visit()
	greet(0.,2.4,false)

func _process(delta):
	if greeting==CONCERT:
		elapsed += delta
		concert(elapsed)
		return
	super._process(delta)
	if greeting>=0: greet(elapsed,2.4,false)

func arrival(seconds: float):
	if seconds<0. or seconds>=3.:
		if greeting>=0: stop_visit()
		return
	greeting = GROUP
	for actor in actors:
		var t: float = seconds-.12*actor[0]
		var lift := smoothstep(0.,.45,t)*(1.-smoothstep(2.15,2.62,t))
		pose(actor,lift,.21*lift,t*9.)
	greet(seconds,3.,true)

const CONCERT := 101
var parts := []

func perform(order: Array):
	visit(CONCERT)
	parts = order.duplicate()
	concert(0.)

# Rotate each sleeve about its seam. Bring the elbow forward before
# folding the forearm, keeping the fingers clear of the coat buttons.
func whistle_pose(actor: Array, amount: float, nod: float):
	if not amount:
		if actor[3]: pose(actor,0.,0.,0.)
		return
	var root: Transform3D = actor[1]
	var size: float = SIZES[actor[0]]
	var shoulder := Vector3(.143,.681,-.017)*size
	var elbow := Vector3(.167,.523,.02)*size
	var down := (elbow-shoulder).normalized()
	var reach := down.slerp(Vector3(.055,-.052,.145).normalized(),smoothstep(0.,.84,amount))
	var bend := smoothstep(.13,1.,amount)
	var up := Vector3(-.149,.123+.006*nod,.023).normalized()
	var front := Vector3(.07,.02,1.).normalized()
	var fore := down.slerp(front,bend*2.) if bend<.5 else front.slerp(up,bend*2.-1.)
	var upper := Basis(Quaternion(down,reach))
	var lower := Basis(Quaternion(down,fore))
	var joint := shoulder+upper*(elbow-shoulder)
	var arm := root*Transform3D(upper,shoulder-upper*shoulder)
	var hand := root*Transform3D(lower,joint-lower*elbow)
	var head := root*pivot(Vector3.RIGHT,amount*(.046+.045*nod),Vector3.UP*.699*size)
	var joints := [root,arm,hand,head]
	for piece in actor[2]:
		batches[piece[0]].set_instance_transform(piece[1],joints[piece[3]]*piece[2])
	actor[4].valid = false
	actor[3] = true

# Seekable choreography. Each guest gets a one-second bar, including
# the short breath in which the next guest raises a hand.
func concert(t: float):
	if t>=4.3:
		stop_visit()
		return
	var bar := clampi(floori(t),0,3)
	var phase := t-bar
	for actor in actors:
		var local := t-parts.find(actor[0])
		var lift := smoothstep(-.29,.03,local)*(1.-smoothstep(.79,1.1,local))
		whistle_pose(actor,lift,sin(TAU*local*4.))
	var prev: int = parts[maxi(0,bar-1)]
	var look := lerpf(spot(prev),spot(parts[bar]),smoothstep(0.,.28,phase))
	var fade := smoothstep(0.,.18,t)*(1.-smoothstep(4.,4.3,t))
	var paw_beat := smoothstep(.1,.38,phase)*(1.-smoothstep(.62,.96,phase))
	dog_pose(t,fade,.37*look,.16*sin(TAU*phase),paw_beat)
