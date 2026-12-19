extends Node3D

const Model = preload("res://model.gd")
const Track = preload("res://track.gd")
const START := 28
const END := 122
var route := Curve3D.new()
var section := Curve3D.new()
var track := Track.new()
var brush := preload("res://flora.gd").new()
var ridge := preload("res://mesas.gd").new(true)
var rail := preload("res://rail_sound.gd").new()
var duration := 0.
var departure := 0.
var extra := 0.
var active := false
const DWELL := 3.
var car := 3
var stop := 0.
var arrival := 0.

func start(game):
	active = true
	car = 3 if game.service.manifest[1]==0 else 2
	stop = route.get_closest_offset(Vector3(-23.7,0,5.45))+game.CAR_OFFSETS[car]-game.PARKED
	arrival = stop/route.get_baked_length()*(duration-DWELL)

func mileage(t: float) -> float:
	var seconds := t*duration
	if seconds<=arrival: return stop*smoothstep(0.,arrival,seconds)
	return lerpf(stop,route.get_baked_length(),smoothstep(arrival+DWELL,duration,seconds))

func stop_weight(t: float) -> float:
	var at := t*duration-arrival
	return smoothstep(-2.8,0.,at)*(1.-smoothstep(DWELL,DWELL+2.8,at))

static func survey() -> Node3D:
	var crew := Model.new()
	for i in 4:
		var p := Vector3(-12.8-.88*i,0,5.09)
		crew.part(p+Vector3.UP*.39,Vector3(.065,.86,.065),"ffdb94")
		crew.part(p+Vector3.UP*.74,Vector3(.073,.16,.073),"bf331b")
		crew.part(p+Vector3(.17,.7,0),Vector3(.34,.127,.022),"d62e12",Vector3(.2,.1,-.22))
	crew.finish()
	return crew

static func eligible(s) -> bool:
	return s.done==7 and s.album.selected<0 and s.level>=2 and (s.manifest[1]==0 or (s.level>=3 and s.manifest[0]==0))

func alignment(oval: Curve3D):
	# Retain the depot and tunnel samples exactly. Match both turnout
	# tangents with a pair of mirrored cubic easements.
	for i in START: route.add_point(oval.get_point_position(i))
	var p := oval.get_point_position(START)
	var tangent := oval.get_point_position(START+1)-oval.get_point_position(START-1)
	var q := p+tangent.normalized()*6.
	var out := PackedVector3Array()
	for i in 91:
		out.append(p.bezier_interpolate(q,Vector3(-15,0,5.5),Vector3(-28,0,5.5),i/90.))
	for point in out: section.add_point(point)
	for i in range(1,81):
		var a := PI*i/80.
		section.add_point(Vector3(-28.-5.5*sin(a),0,5.5*cos(a)))
	for i in range(89,-1,-1): section.add_point(out[i]*Vector3(1,1,-1))
	for i in section.point_count: route.add_point(section.get_point_position(i))
	for i in range(END+1,oval.point_count): route.add_point(oval.get_point_position(i))
	departure = oval.get_closest_offset(p)
	extra = route.get_baked_length()-oval.get_baked_length()
	duration = DWELL+14.*route.get_baked_length()/oval.get_baked_length()

# Signals on the shared line keep their original mileage.
func local_offset(progress: float, parked: float) -> float:
	var start := departure-parked
	var run := section.get_baked_length()
	return progress-extra*clampf((progress-start)/run,0.,1.)

func build(game):
	alignment(game.path)
	var terrain := preload("res://valley.gd").new()
	var model := Model.new()
	add_child(model)
	add_child(rail)
	add_child(ridge)
	add_child(brush)
	ground(terrain,model)
	add_child(track)
	track.open_ends = true
	var span := section.get_baked_length()
	var count := roundi(span/.262)
	var step := span/count
	var bridges := PackedByteArray()
	var previous := Transform3D.IDENTITY
	for i in count:
		var frame := section.sample_baked_with_rotation(i*step)
		var rot := Vector3(0,frame.basis.get_euler().y,0)
		var bank := terrain.river(frame.origin.x,frame.origin.z)
		bridges.append(int(bank<1.95))
		if bank<1.95:
			for side in [-1,1]:
				model.part(frame*Vector3(.48*side,-.07,0),Vector3(.15,.19,step*1.15),model.WOOD,rot)
			if i%4==0:
				model.trestle_bent(terrain,frame,previous,rot)
				previous = frame
		else:
			previous = Transform3D.IDENTITY
		if i>4 and i<count-4:
			model.part(frame.origin+Vector3.UP*.074,Vector3(1.15,.08,.13),model.WOOD,rot,5,8)
	track.build(section,bridges)
	rail.build(game.path,game.scenery.track,game.PARKED,game.CAR_OFFSETS,self)
	depot(model)
	model.finish()
	brush.configure(game.quality)
	terrain.free()

func height(terrain, x: float, z: float) -> float:
	var margin := absf(Vector2(minf(x+28.,0.),z).length()-5.5)
	var ridge_height := smoothstep(6.,10.,absf(z))*1.2
	var hill: float = .32+.61*terrain.noise.get_noise_2d(x,z)+ridge_height
	var yard := smoothstep(3.6,6.5,absf(x+24.))
	var y: float = hill*yard*smoothstep(1.1,2.8,margin)-.012
	return lerpf(y,terrain.elevation(-16.,z),smoothstep(-17.5,-16.,x))

func ground(terrain, model):
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fold the outermost rows down to meet the walnut base.
	for row in 43:
		for col in 42:
			var x := maxf(-36.,-36.5+col*.5)
			var z := clampf(-10.5+row*.5,-10.,10.)
			var y := -1.89 if row==0 or row==42 or col==0 else height(terrain,x,z)
			var pos := Vector3(x,y,z)
			var tint := Color("eeb273").lerp(Color("ac522a"),smoothstep(.14,1.25,y))
			if y< -1.: tint = Color("9c4e2e")
			tool.set_color(tint.srgb_to_linear())
			tool.add_vertex(pos)
			if row and col:
				var i := row*42+col
				if col==1 and row in [1,42]: continue
				for k in [-43,-42,0]: tool.add_index(i+k)
				for k in [-43,0,-1]: tool.add_index(i+k)
	tool.generate_normals()
	tool.optimize_indices_for_cache()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sand.gdshader")
	paint.set_shader_parameter("grain",model.noise_texture())
	paint.set_shader_parameter("grit_tex",preload("res://art/grit.png"))
	land.material_override = paint
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	for trim in [[-2.11,.35,20.6,"452620"],[-2.225,.10,20.8,"71381e"],[-1.99,.048,20.63,"ca864a"],[-1.92,.09,20.23,"a66532"]]:
		model.part(Vector3(-26.16,trim[0],0),Vector3(20.,trim[1],trim[2]),trim[3])
	brush.rng.seed = 1891
	for i in 770:
		var x := brush.rng.randf_range(-35.75,-16.3)
		var z := brush.rng.randf_range(-9.7,9.7)
		if absf(Vector2(minf(x+28.,0.),z).length()-5.5)<1. or (absf(x+24.)<4. and z>0.): continue
		var size := brush.rng.randf_range(.24,.73)
		brush.plant(Vector3(x,height(terrain,x,z)-.05,z),size,size,[2,4,5,2,3][i%5])
	brush.upload()

func depot(m):
	# Timber freight shelter with a pitched tin roof and loading dock.
	var base := Vector3(-24,0,2.73)
	m.part(base+Vector3.UP*.19,Vector3(7.6,.38,3.21),"a56438",Vector3.ZERO,0,m.DECKING,62)
	for i in 33:
		m.part(base+Vector3((i-16)*.14,1.53,-.45),Vector3(.139,2.35,1.93),"b95331" if i%3 else "ab492d")
	for side in [-1,1]:
		m.part(base+Vector3(0,2.88,.95*side),Vector3(5.98,.13,2.11),m.ROOF,Vector3(.29*side,0,0))
		for i in 16:
			m.part(base+Vector3((i-7.5)*.38,2.96,.95*side),Vector3(.032,.035,2.11),"65544a",Vector3(.29*side,0,0),5)
		m.part(base+Vector3(2.62*side,1.48,1.32),Vector3(.15,2.29,.15),"f5d39c")
		m.part(base+Vector3(1.57*side,1.66,.55),Vector3(.92,1.21,.09),"edce94")
		m.part(base+Vector3(1.57*side,1.66,.61),Vector3(.78,1.06,.05),"234049")
		for k in 3:
			m.part(base+Vector3(1.57*side,1.32+k*.35,.65),Vector3(.8,.04,.04),"f4d69d")
		m.part(base+Vector3(1.57*side,1.66,.65),Vector3(.04,1.12,.04),"f4d69d")
	for side in [-1,1]:
		m.part(base+Vector3(side*.81,2.55,1.99),Vector3(.072,.32,.071),m.IRON)
		m.part(base+Vector3(side*1.59,1.66,-1.44),Vector3(.95,1.23,.11),"f0d5a4")
		m.part(base+Vector3(side*1.59,1.66,-1.52),Vector3(.8,1.08,.07),"233340")
		m.part(base+Vector3(side*1.59,1.66,-1.57),Vector3(.04,1.11,.04),"f0d5a4")
		m.part(base+Vector3(side*1.59,1.66,-1.57),Vector3(.82,.05,.04),"f0d5a4")
	m.part(base+Vector3(0,2.52,1.41),Vector3(5.86,.19,.18),"f2d196")
	m.part(base+Vector3(0,1.26,.56),Vector3(1.7,1.8,.09),m.GREEN)
	for i in 10:
		m.part(base+Vector3((i-4.5)*.16,1.25,.619),Vector3(.152,1.72,.04),"285150")
	m.part(base+Vector3(0,2.36,2.01),Vector3(2.13,.46,.09),"223b36")
	var sign := Label3D.new()
	sign.text = "RED BLUFF"
	sign.position = base+Vector3(0,2.36,2.066)
	sign.modulate = Color("ffe1aa")
	sign.font_size = 64
	sign.pixel_size = .0046
	sign.outline_size = 0
	sign.double_sided = false
	add_child(sign)
	for i in 3:
		var crate := base+Vector3(3.14,.71 if i<2 else 1.37,.74*(i%2))
		m.part(crate,Vector3(.72,.65,.71),"c58b52")
		for k in [-1,1]:
			m.part(crate+Vector3(k*.23,0,0),Vector3(.046,.67,.73),"5c4733")
