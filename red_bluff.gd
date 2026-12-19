extends Node3D

const Model = preload("res://model.gd")
const Track = preload("res://track.gd")
const START := 28
const END := 122
var stand := preload("res://switch_stand.gd").new()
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

var juniper := false
var halt_model: Node3D
var halt_count := -1
const Party = preload("res://picnic_party.gd")
var party: Party
var visitors := 0

func mount_halt(s, evening: float):
	if s.parcels.total()!=10: return
	if halt_count!=s.juniper.count():
		halt_count = s.juniper.count()
		if halt_model: halt_model.free()
		halt_model = preload("res://juniper_halt.gd").new()
		add_child(halt_model)
		halt_model.build(s.juniper.dates)
		halt_model.light_platform(evening)
		halt_model.set_minute(preload("res://platform.gd").minute_for(s.day,0.))
		visitors = 0
		party = null
	if visitors==s.juniper.party(): return
	visitors = s.juniper.party()
	if party: party.free()
	party = null
	if visitors:
		party = Party.new()
		halt_model.add_child(party)
		party.gather_guests(s.juniper.guests)

func start(game, halt := false):
	if party: party.stop_visit()
	juniper = halt
	active = true
	car = 3 if game.service.manifest[1]==0 else 2
	var target := Vector3(-33.5,0,0) if halt else Vector3(-23.7,0,5.45)
	stop = route.get_closest_offset(target)+game.CAR_OFFSETS[car]-game.PARKED
	arrival = stop/route.get_baked_length()*(duration-DWELL)

func mileage(t: float) -> float:
	var seconds := t*duration
	if seconds<=arrival: return stop*smoothstep(0.,arrival,seconds)
	return lerpf(stop,route.get_baked_length(),smoothstep(arrival+DWELL,duration,seconds))

func unloading(t: float) -> bool:
	var seconds := t*duration-arrival
	return active and seconds>=0 and seconds<DWELL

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

# Reuse the original sleeper slots where the tracks share a bed. Follow
# the bisector of the two curves so each timber reaches both outer rails.
func fan(game, reverse: bool) -> float:
	var oval: Curve3D = game.path
	var span := section.get_baked_length()
	var spacing: float = oval.get_baked_length()/game.scenery.tie_indices.size()
	var last := 0.
	for i in range(ceili(departure/spacing),ceili((departure+6.)/spacing)):
		var slot: int = game.scenery.tie_indices.size()/2-i if reverse else i
		var a := oval.sample_baked_with_rotation(slot*spacing)
		var at := section.get_closest_offset(a.origin)
		var b := section.sample_baked_with_rotation(at)
		for pass_index in 3:
			var tangent := (a.basis.z+b.basis.z).normalized()
			at = clampf(at+(b.origin-a.origin).dot(tangent),0.,span)
			b = section.sample_baked_with_rotation(at)
		var spread := a.origin.distance_to(b.origin)
		if spread>1.35: break
		var axes := a.basis.slerp(b.basis,.5).scaled_local(Vector3(1.15+spread,.08,.13))
		var center := (a.origin+b.origin)*.5+Vector3.UP*.075
		game.scenery.sleepers.set_instance_transform(game.scenery.tie_indices[slot],Transform3D(axes,center))
		last = span-at if reverse else at
	return last

# Lay one stringer per span instead of stacking short blocks under
# every tie. Keep the beam ends centered over the trestle caps.
func stringers(model, start: float, end: float):
	var a := section.sample_baked_with_rotation(start)
	var b := section.sample_baked_with_rotation(end)
	for x in [-.48,.48]:
		var p := a*Vector3(x,-.06,0)
		var q := b*Vector3(x,-.06,0)
		var yaw := Vector3.FORWARD.signed_angle_to(q-p,Vector3.UP)
		model.part((p+q)*.5,Vector3(.15,.19,p.distance_to(q)+.012),model.WOOD,Vector3(0,yaw,0))

func build(game):
	alignment(game.path)
	add_child(stand)
	stand.build(section)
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
	var start := fan(game,false)+.83*step
	var end := span-fan(game,true)-.83*step
	var bridges := PackedByteArray()
	var previous := Transform3D.IDENTITY
	var beam_start := 0.
	for i in count:
		var frame := section.sample_baked_with_rotation(i*step)
		var rot := Vector3(0,frame.basis.get_euler().y,0)
		var bank := terrain.river(frame.origin.x,frame.origin.z)
		bridges.append(int(bank<1.95))
		if bank<1.95:
			if i==0 or not bridges[i-1]: beam_start = maxf(0.,(i-.5)*step)
			if i%4==0:
				stringers(model,beam_start,i*step)
				beam_start = i*step
				model.trestle_bent(terrain,frame,previous,rot)
				previous = frame
			if i==count-1: stringers(model,beam_start,span)
		else:
			if i>0 and bridges[i-1]: stringers(model,beam_start,(i-.5)*step)
			previous = Transform3D.IDENTITY
		if i*step>=start and i*step<=end:
			model.part(frame.origin+Vector3.UP*.074,Vector3(1.15,.08,.13),model.WOOD,rot,5,8)
	track.build(section,bridges)
	rail.build(game.path,game.scenery.track,game.PARKED,game.CAR_OFFSETS,self)
	depot(model)
	model.finish(true)
	deck = model.batches[0].mesh.material
	for shape in [0,5]: shelter[model.batches[shape]] = deck_end[shape]
	brush.configure(game.quality)
	terrain.free()

func height(terrain, x: float, z: float) -> float:
	var margin := absf(Vector2(minf(x+28.,0.),z).length()-5.5)
	var ridge_height := smoothstep(6.,10.,absf(z))*1.2
	var hill: float = .32+.61*terrain.noise.get_noise_2d(x,z)+ridge_height
	var yard := maxf(smoothstep(6.5,7.5,absf(x+24.)),smoothstep(3.9,5.2,absf(z)))
	var y: float = hill*yard*smoothstep(1.1,2.8,margin)-.012
	if x< -34.2 and absf(z)<2.85: y = minf(y,.22)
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
		if absf(Vector2(minf(x+28.,0.),z).length()-5.5)<1. or (absf(x+24.)<4. and z>0.) or (absf(x+24.)<6.54 and z<0. and z> -4.): continue
		var size := brush.rng.randf_range(.24,.73)
		if x< -34.18 and absf(z)<2.85: z += 3.*signf(z)
		brush.plant(Vector3(x,height(terrain,x,z)-.05,z),size,size,[2,4,5,2,3][i%5])
	brush.upload()

var shelter := {}
var deck_end := {}
var deck: ShaderMaterial
var station_sign: Label3D
var porch_light := OmniLight3D.new()
var open := false

func cutaway(value: bool):
	if value==open: return
	open = value
	station_sign.visible = not value
	porch_light.visible = value
	for batch in shelter:
		batch.visible_instance_count = shelter[batch] if value else -1

func depot(m):
	# Timber freight shelter with a pitched tin roof and loading dock.
	var base := Vector3(-24,0,2.73)
	porch_light.position = Vector3(-24.45,2.52,2.22)
	porch_light.omni_range = 4.9
	porch_light.light_energy = 2.85
	porch_light.light_color = Color("ffdfac")
	porch_light.hide()
	add_child(porch_light)
	m.part(base+Vector3.UP*.17,Vector3(7.6,.34,3.21),"a56438",Vector3.ZERO,0,m.DECKING,62)
	for shape in [0,5]: deck_end[shape] = m.groups[shape].size()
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
	station_sign = sign
	sign.text = "RED BLUFF"
	sign.position = base+Vector3(0,2.36,2.066)
	sign.modulate = Color("ffe1aa")
	sign.font_size = 64
	sign.pixel_size = .0046
	sign.outline_size = 0
	sign.double_sided = false
	add_child(sign)
	for i in 3:
		var crate := base+Vector3(3.14,.665 if i<2 else 1.315,.74*(i%2))
		m.part(crate,Vector3(.72,.65,.71),"c58b52")
		for k in [-1,1]:
			m.part(crate+Vector3(k*.23,0,0),Vector3(.046,.67,.73),"5c4733")

var shops: Node3D
var opened := 0

static func lot(i: int) -> float:
	return -24.+(2-i)*2.64

const WINDOW_RANGE := 28.
var sash: ShaderMaterial
const Neighbors = preload("res://shopkeepers.gd")
var neighbors: Neighbors

func light_windows(evening: float):
	if halt_model: halt_model.light_platform(evening)
	if sash: sash.set_shader_parameter("dusk",evening)

func populate(street, evening: float):
	if opened==street.count(): return
	if shops: shops.queue_free()
	opened = street.count()
	var walk := Model.new()
	shops = walk
	add_child(walk)
	for i in 5:
		if street.dates[i]: storefront(walk,i)
	walk.finish()
	sash = null
	for node in walk.get_children():
		if not node is MultiMeshInstance3D: continue
		var mesh: Mesh = node.multimesh.mesh
		# The only round batches on this street are the rolls, tinware
		# and bread. Keep them out of distant views and shadow cascades.
		if mesh is ArrayMesh:
			node.visibility_range_end = WINDOW_RANGE
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			sash = mesh.material
	light_windows(evening)
	neighbors = Neighbors.new()
	walk.add_child(neighbors)
	neighbors.gather(self,street)

# Each facade faces the homebound rails. Group all five buildings into
# common batches, with a shadowless batch for the fine joinery.
func storefront(m, i: int):
	var p := Vector3(lot(i),0,-1.95)
	var height: float = [2.49,2.44,2.83,2.59,2.68][i]
	var wall: String = ["cd8758","974733","396260","c2a068","dfab76"][i]
	var trim: String = ["254956","f0bd76","efdbaf","38614e","aa462e"][i]
	var ink: String = ["203944","5b241c","1c4142","284632","80331e"][i]
	var adobe := i==0 or i==4
	m.part(p+Vector3(0,.09,-.28),Vector3(2.63,.23,2.52),"9e663b",Vector3.ZERO,0,m.DECKING,22)
	m.part(p+Vector3(0,height*.5,0),Vector3(2.38,height,1.83),wall,Vector3.ZERO,0,3 if adobe else 0)
	m.part(p+Vector3(0,height+.03,0),Vector3(2.48,.14,1.95),"bd7954" if adobe else m.ROOF)
	if adobe:
		for x in [-1.13,1.13]:
			m.part(p+Vector3(x,height+.16,0),Vector3(.16,.28,1.94),wall,Vector3.ZERO,0,3)
		for j in 6:
			m.part(p+Vector3((j-2.5)*.415,height-.055,-.99),Vector3(.109,.11,.34),m.WOOD)
	else:
		for j in 7:
			m.part(p+Vector3(0,.39+.218*j,-.925),Vector3(2.38,.022,.025),ink,Vector3.ZERO,5)
		m.part(p+Vector3(0,height+.1,-.89),Vector3(2.43,.48,.17),wall)
		for x in [-1.15,1.15]:
			m.part(p+Vector3(x,height*.5+.15,-.96),Vector3(.114,height+.29,.12),trim)
		m.part(p+Vector3(0,height+.34,-.93),Vector3(2.56,.128,.28),trim)
		m.part(p+Vector3(0,height+.22,-1.),Vector3(2.46,.08,.17),ink,Vector3.ZERO,5)
	# Glazed door, recessed shop window, sill and painted sash.
	m.part(p+Vector3(.68,.99,-.94),Vector3(.78,1.67,.11),trim)
	m.part(p+Vector3(.68,.99,-1.01),Vector3(.62,1.54,.06),ink)
	m.part(p+Vector3(.68,1.31,-1.05),Vector3(.49,.73,.044),"7ba4a1",Vector3.ZERO,5,14)
	m.part(p+Vector3(.68,.56,-1.05),Vector3(.47,.48,.033),trim,Vector3.ZERO,5)
	m.part(p+Vector3(.429,.945,-1.094),Vector3(.055,.07,.066),m.BRASS,Vector3.ZERO,5)
	m.part(p+Vector3(-.46,1.19,-.97),Vector3(1.19,1.22,.14),trim)
	m.part(p+Vector3(-.46,1.19,-1.046),Vector3(1.06,1.1,.05),"253e42",Vector3.ZERO,5,15)
	m.part(p+Vector3(-.46,.59,-1.058),Vector3(1.23,.088,.24),trim)
	for k in 2:
		m.part(p+Vector3(-.64+.36*k,1.19,-1.088),Vector3(.034,1.12,.038),"f5cf91",Vector3.ZERO,5)
	var y := height-.31 if adobe else height+.009
	m.part(p+Vector3(0,y,-1.014),Vector3(2.12,.36,.1),ink)
	var sign := Label3D.new()
	sign.position = p+Vector3(0,y,-1.079)
	sign.rotation.y = PI
	sign.font_size = 56
	sign.pixel_size = .0042
	sign.outline_size = 0
	sign.modulate = Color("ffe3ad")
	sign.double_sided = false
	sign.visibility_range_end = WINDOW_RANGE
	sign.text = ["SURVEY","FEED & SEED","TINSMITH","READING ROOM","PANADERÍA"][i]
	m.add_child(sign)
	if i in [2,4]:
		m.part(p+Vector3(-.71,height+.35,.46),Vector3(.35,.83,.38),"8d442c")
		m.part(p+Vector3(-.71,height+.76,.46),Vector3(.46,.125,.47),"76362b")
	if i==3:
		for j in 12:
			var h := .27+.06*(j%3)
			m.part(p+Vector3(-.89+j*.079,.65+h*.5,-1.125),Vector3(.071,h,.085),["84582e","a34632","34674f","b98945"][j%4],Vector3.ZERO,5)
	if i in [1,4]:
		for j in 11:
			m.part(p+Vector3((j-5)*.21,1.944,-1.263),Vector3(.21,.07,.64),trim if j%2 else "ffe6b3",Vector3(-.28,0,0),5)
		for side in [-1,1]:
			m.part(p+Vector3(1.02*side,1.,-1.432),Vector3(.062,1.68,.061),trim)
	# A trade at each window, down to the little folded lip on the pails.
	var sill := p+Vector3(-.46,.65,-1.18)
	match i:
		0:
			for j in 4:
				var roll := sill+Vector3((j-1.5)*.193,.07,-.03)
				m.part(roll,Vector3(.14,.29,.14),"efd095",Vector3(PI*.5,0,0),1)
				m.part(roll+Vector3(0,0,-.146),Vector3(.083,.008,.083),"75432c",Vector3(PI*.5,0,0),1)
		1:
			for j in 3:
				var bale := sill+Vector3(.235 if j==0 else -.235 if j==1 else 0.,.118+.238*int(j==2),-.02)
				m.part(bale,Vector3(.44,.22,.27),"daa451",Vector3.ZERO,5)
				for side in [-1,1]:
					m.part(bale+Vector3(.124*side,0,0),Vector3(.025,.232,.282),"713f24",Vector3.ZERO,5)
		2:
			for j in 3:
				var jar := sill+Vector3((j-1)*.31,.0,0)
				var h := .24+.083*j
				m.part(jar+Vector3.UP*h*.5,Vector3(.25,h,.25),"a4b2b3",Vector3.ZERO,1,2)
				m.part(jar+Vector3.UP*h,Vector3(.28,.033,.28),"ddede0",Vector3.ZERO,1,2)
				m.part(jar+Vector3.UP*(h+.034),Vector3(.072,.05,.072),m.BRASS,Vector3.ZERO,1,2)
		4:
			m.part(sill+Vector3(0,.028,0),Vector3(1.08,.052,.36),"a66938",Vector3.ZERO,5)
			for j in 3:
				var loaf := sill+Vector3((j-1)*.343,.13,0)
				m.part(loaf,Vector3(.322,.224,.275),"efaa4f",Vector3.ZERO,2)
				for side in [-1,1]:
					m.part(loaf+Vector3(.049*side,.093,0),Vector3(.024,.025,.134),"a7542a",Vector3(0,.35,0),2)
