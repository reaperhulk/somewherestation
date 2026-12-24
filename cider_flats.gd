extends "res://branch.gd"

# Keep both Cottonwood approaches. At the creek the Flats rails carry
# straight on where the school train takes the short semicircle.
const TURN := 44.
const WATER := Vector3(40.,0.,-5.5)
const FOCUS := Vector3(40.3,1.82,-3.86)
const EAST = preload("res://cottonwood_line.gd")
const FIRST := EAST.START+115
const LAST := FIRST+80
var east: EAST
var extension := 0.
var refill := 0.
var water_stop := 0.
var tower := Model.new()
var distant := MeshInstance3D.new()
var wide := false
var crane := preload("res://water_crane.gd").new()
var brush := preload("res://flora.gd").new()
var wind := Model.new()
var stand := preload("res://switch_stand.gd").new()

static func alignment() -> Curve3D:
	var path := Curve3D.new()
	for i in 81: path.add_point(Vector3(28.+i*.2,0,-5.5))
	for i in range(1,81):
		var a := PI*i/80.
		path.add_point(Vector3(TURN+5.5*sin(a),0,-5.5*cos(a)))
	for i in range(79,-1,-1): path.add_point(Vector3(28.+i*.2,0,5.5))
	return path

# Span between the fourth and fifth full timber intervals. Use the same
# tie spacing, cap centers and stringers as the finished outside track.
static func works(town, model, stage: int):
	if stage<1 or stage>=6: return
	var path := alignment()
	var span := path.get_baked_length()
	var step := span/roundi(span/.262)
	var west := path.sample_baked_with_rotation(16*step)
	var east_bank := path.sample_baked_with_rotation(20*step)
	for frame in [west,east_bank]:
		var foot: Vector3 = frame.origin+Vector3.FORWARD*.76
		var ground: float = town.elevation(foot.x,foot.z)
		model.part(foot+Vector3.UP*(ground+.65)*.5,Vector3(.054,.65-ground,.054),"c79158")
		model.part(foot+Vector3(.158,.536,0),Vector3(.316,.185,.022),"d84022",Vector3(.11,0,-.11),5)
		model.part(foot+Vector3(.066,.546,-.013),Vector3(.042,.187,.012),"ffe2a3",Vector3(.11,0,-.11),5)
	if stage>=3:
		model.trestle_bent(town,west,Transform3D.IDENTITY,west.basis.get_euler())
	if stage>=2:
		model.trestle_bent(town,east_bank,west if stage>=3 else Transform3D.IDENTITY,east_bank.basis.get_euler())
	if stage>=4: stringers(path,model,16*step,20*step)
	if stage>=5:
		for i in range(16,21):
			var frame := path.sample_baked_with_rotation(i*step)
			model.part(frame.origin+Vector3.UP*.074,Vector3(1.15,.08,.13),model.WOOD,frame.basis.get_euler(),5,8)

func build(game):
	east = game.east
	for i in FIRST: route.add_point(east.route.get_point_position(i))
	section = alignment()
	for i in section.point_count: route.add_point(section.get_point_position(i))
	for i in range(LAST+1,east.route.point_count): route.add_point(east.route.get_point_position(i))
	departure = route.get_closest_offset(section.get_point_position(0))
	extension = route.get_baked_length()-east.route.get_baked_length()
	extra = east.extra+extension
	duration = DWELL*2.+14.*route.get_baked_length()/game.path.get_baked_length()
	var m := Model.new()
	add_child(m)
	add_child(rail)
	add_child(brush)
	add_child(stand)
	stand.build(section)
	ground(game,m)
	packing_house(m)
	furnish(game.service.packing.dates.size())
	set_lunch(game.service.packing.casks.dates.size(),game.service.packing.book.dates.size(),game.service.packing.chair.keys)
	m.street_details = true
	wind.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(51.46,0,-1.72))
	add_child(wind)
	wind.pump_frame()
	wind.finish()
	lay(game,m,game.cottonwood)
	m.finish(true)
	# This box batch is local to the Flats. Use its sign slot for the mill.
	m.batches[0].mesh.surface_get_material(0).set_shader_parameter("signs",preload("res://art/flats_sign.png"))
	m.batches.clear()
	add_child(tower)
	waterworks()
	dock_x = east.dock_x
	deck = east.deck
	water_stop = route.get_closest_offset(WATER)+game.CAR_OFFSETS[1]-game.PARKED
	refill = water_stop/route.get_baked_length()*(duration-2.*DWELL)

const TITLES := ["Creek and Spout","Barrel Stave","Two Over the Creek"]
const TRACKS := ["flats","flats_goods","flats_pair"]
var tune := 0

func score(manifest: Array) -> int:
	if manifest[1]!=1: return 0
	return 2 if manifest[0]==1 else 1

func start(game):
	# Dispatch clears both bookings before the whistle sounds.
	tune = score(game.service.manifest)
	east.start(game)
	active = true
	stand.west = true
	car = east.car
	stop = east.stop+extension
	arrival = stop/route.get_baked_length()*(duration-2.*DWELL)+DWELL
	crane.indicate(tower.batches,1.)

func mileage(t: float) -> float:
	var at := t*duration
	if at<=refill: return water_stop*smoothstep(0.,refill,at)
	if at<=arrival: return lerpf(water_stop,stop,smoothstep(refill+DWELL,arrival,at))
	return super.mileage(t)

func local_offset(progress: float, parked: float) -> float:
	var portion := clampf((progress+parked-departure)/section.get_baked_length(),0.,1.)
	return east.local_offset(progress-extension*portion,parked)

# Both routes share the first few sleepers. Widen the existing timbers
# towards the straight and stop sharing once the rails have separated.
func fan(_game, reverse: bool) -> float:
	var last := 0.
	var batch := east.ties
	for i in batch.instance_count:
		var pose := batch.get_instance_transform(i)
		var p := pose.origin
		if p.x<28. or p.x>32. or (p.z>0.)!=reverse or absf(p.z)<4.32: continue
		if not is_equal_approx(p.y,.074): continue
		var spread := 5.5-absf(p.z)
		pose.origin.z += signf(p.z)*spread*.5
		pose.basis.x *= 1.+spread/1.15
		batch.set_instance_transform(i,pose)
		last = maxf(last,p.x-28.)
	return last

func sound_joints(game):
	rail.length = route.get_baked_length()
	rail.section(section,track,game.PARKED,game.CAR_OFFSETS,departure)
	rail.section(east.section,east.track,game.PARKED,game.CAR_OFFSETS,east.departure,null,null,self)
	rail.section(game.path,game.scenery.track,game.PARKED,game.CAR_OFFSETS,0.,east,null,self)

func waterworks():
	tower.transform = Transform3D(Basis(Vector3.UP,PI),Vector3(43.4,0,2.15))
	tower.water_tower()
	tower.part(Vector3(2.89,.164,5.12),Vector3(3.61,.344,3.30),"985528",Vector3.ZERO,0,tower.DECKING,28)
	for side in [-1,1]:
		tower.post(3.3+side*.79,5.32,2.11,tower.GREEN,.11)
	tower.part(Vector3(3.3,1.72,5.32),Vector3(1.86,.452,.081),tower.GREEN)
	for side in [-1,1]:
		tower.part(Vector3(3.3,1.72+side*.207,5.37),Vector3(1.86,.028,.025),tower.BRASS)
	var sign := Label3D.new()
	sign.text = "CIDER FLATS"
	sign.position = Vector3(3.3,1.72,5.38)
	sign.font_size = 64
	sign.pixel_size = .0039
	sign.modulate = Color("ffe8b6")
	sign.outline_size = 0
	sign.visibility_range_end = 23.
	tower.add_child(sign)
	tower.figure(Vector3(4.16,.341,6.04),"37666a","e1bc75","ac6e44",.94,false,"34251a")
	crane.build(tower)
	var boxes: Array = tower.groups[0].duplicate()
	tower.street_details = true
	tower.finish(true)
	var tender := route.sample_baked_with_rotation(route.get_closest_offset(WATER),true).rotated_local(Vector3.UP,-PI/2)
	crane.align(tower.batches,tower.transform.affine_inverse()*tender)

	distant.mesh = preload("res://distant_tower.gd").new().build(boxes,crane)
	distant.transform = tower.transform
	distant.hide()
	add_child(distant)

func fit_tower(camera: Camera3D, pixels: float):
	var center := tower.transform*crane.TANK
	var depth := (camera.position-center).dot(camera.basis.z)-3.
	# Leave room for the arm and do not swap the mechanism mid-pour.
	var use_wide := not active and depth*(28. if wide else 23.)>pixels
	if wide==use_wide: return
	wide = use_wide
	tower.visible = not wide
	distant.visible = wide

func advance_water(game, previous: float, at: float):
	var start := refill+.29
	if previous<start and at>=start and at<start+crane.DURATION:
		crane.start()
		game.play_effect(preload("res://audio/water.wav"))
	crane.advance(tower.batches,at-maxf(previous,start) if at>=start else 0.)

static func grade(x: float,z: float) -> float:
	return absf(Vector2(maxf(0.,x-TURN),z).length()-5.5)

static func height(town,x: float,z: float) -> float:
	var noise: float = town.terrain.noise.get_noise_2d(x,z)
	var rise := smoothstep(6.,10.6,absf(z))+smoothstep(48.,52.,x)
	var h := (1.6+noise)*rise*smoothstep(1.,2.15,grade(x,z))-.012
	return lerpf(town.elevation(36.,z),h,smoothstep(36.,38.,x))

const Valley = preload("res://valley.gd")

static func cut(town) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for row in 91:
		var z := clampf(row*.25-11.25,-11.,11.)
		for col in 34:
			var x := minf(36.+col*.5,52.)
			var y := -1.89 if row==0 or row==90 or col==33 else height(town,x,z)
			colors.append(Color("eeb273").lerp(Color("ac522a"),smoothstep(.15,1.4,y)).srgb_to_linear())
			points.append(Vector3(x,y,z))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var above := PackedInt32Array()
	var count := 0
	for row in 91:
		var current := PackedInt32Array()
		for col in 34:
			var i := row*34+col
			# Share long horizontal spans only across level ground, with
			# a guard column either side for normals beside the banks.
			if row>1 and row<89 and col>=2 and col<32 and col%12 and town.level_run(points,colors,i,34):
				current.append(-1)
				continue
			current.append(count)
			count += 1
			tool.set_color(colors[i])
			tool.add_vertex(points[i])
		if row: Valley.stitch(tool,above,current,row==1 or row==90,false)
		above = current
	tool.generate_normals()
	tool.optimize_indices_for_cache()
	tool.deindex()
	tool.index()
	return tool.commit()

func ground(game,m):
	var town = game.cottonwood
	var land := MeshInstance3D.new()
	land.mesh = cut(town)
	land.material_override = town.terrain.get_child(0).material_override
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	for trim in [[-2.11,.35,22.6,"452620"],[-2.225,.10,22.8,"71381e"],[-1.99,.048,22.63,"ca864a"],[-1.92,.09,22.23,"a66532"]]:
		m.part(Vector3(44.16,trim[0],0),Vector3(16.,trim[1],trim[2]),trim[3])
	brush.rng.seed = 1893
	for i in 950:
		var x := brush.rng.randf_range(36.04,51.8)
		var z := brush.rng.randf_range(-10.8,10.8)
		if grade(x,z)<1.1 or (x<46.4 and x>37.4 and z<4.31 and z> -5.): continue
		var r := brush.rng.randf_range(.22,.78)
		# Keep the scatter sequence stable when clearing the dock apron.
		if absf(x-43.7)<2.285+.64*r and z<4.136+.64*r:
			for skip in 3: brush.rng.randf()
			continue
		brush.plant(Vector3(x,height(town,x,z)-.045,z),r,r,[2,4,5,2,3][i%5])
	brush.upload()
	brush.configure(game.quality)

const WAGON_DOORS := Vector3(41.46,1.27,1.55)
const LOADING_DOCK := Vector3(43.7,1.42,3.18)

static func packing_house(m):
	# The orchard supplies the mill. Face the wagon doors down the
	# lane towards Cottonwood and put the loading dock along the south.
	var p := Vector3(43.7,0,1.55)
	var lime := "efd0a0"
	var red := "96392a"
	# Both rake boards cover the ends of the tapered attic. Its apex
	# and lower edge sit within the thickness of the two tin sheets.
	m.part(p+Vector3.UP*1.18,Vector3(4.38,2.36,2.6),red,Vector3.ZERO,0,m.DEPOT_SIDING,-1)
	m.part(p+Vector3.UP*2.739,Vector3(4.404,.786,2.684),red,Vector3.ZERO,0,m.DEPOT_SIDING,0)
	for side in [-1,1]:
		m.part(p+Vector3(0,2.71,side*.734),Vector3(4.78,.084,1.82),m.ROOF,Vector3(side*.529,0,0),0,4,side*14)
		m.part(p+Vector3(2.24*side,2.105,0),Vector3(2.207,.345,.119),"174b43",Vector3(0,side*PI/2,0),0,m.SIGN,-1)
		m.part(p+Vector3(0,2.235,side*1.51),Vector3(4.81,.125,.091),lime)
		for x in [-2.23,2.23]:
			m.part(p+Vector3(x,2.68,side*.75),Vector3(.127,.137,1.82),lime,Vector3(side*.529,0,0))
			m.post(p.x+x,p.z+side*1.264,2.28,lime,.124)
		for i in 20:
			m.part(p+Vector3((i-9.5)*.215,1.21,side*1.303),Vector3(.02,2.17,.032),"b44b33",Vector3.ZERO,5)
		m.part(p+Vector3(-2.21,.923,side*.467),Vector3(.91,1.84,.11),"57291d",Vector3(0,-PI/2,0),0,m.DECKING,8)
		for y in [.355,1.492]:
			m.part(p+Vector3(-2.278,y,side*.798),Vector3(.024,.076,.341),m.IRON,Vector3.ZERO,5)
		m.part(p+Vector3(-2.286,.978,side*.084),Vector3(.056,.155,.044),m.BRASS,Vector3.ZERO,5)
		m.part(p+Vector3(-2.277,.925,side*.467),Vector3(.054,1.925,.096),lime,Vector3(side*.463,0,0))
		for h in [.12,1.8]:
			m.part(p+Vector3(-2.28,h,side*.47),Vector3(.068,.104,.97),lime)
		m.part(p+Vector3(side*1.43,1.41,1.34),Vector3(.82,1.04,.091),lime)
		m.part(p+Vector3(side*1.43,1.41,1.399),Vector3(.691,.89,.038),"34474a",Vector3.ZERO,5,14)
		for span in [Vector3(.038,.93,.038),Vector3(.712,.041,.038)]:
			m.part(p+Vector3(side*1.43,1.41,1.433),span,lime)
	m.part(p+Vector3.UP*3.18,Vector3(4.87,.1,.14),m.IRON)
	# Sliding doors, worn brass pulls and a track under the eave.
	m.part(p+Vector3(0,2.048,1.372),Vector3(1.96,.074,.084),m.IRON)
	for side in [-1,1]:
		m.part(p+Vector3(.39*side,1.22,1.358),Vector3(.763,1.48,.124),"663523",Vector3.ZERO,0,m.DECKING,7)
		m.part(p+Vector3(.39*side,1.218,1.437),Vector3(.067,1.554,.042),lime,Vector3(0,0,-side*.458),5)
		for y in [.54,1.91]:
			m.part(p+Vector3(.39*side,y,1.435),Vector3(.762,.084,.048),lime,Vector3.ZERO,5)
		m.part(p+Vector3(.078*side,1.407,1.439),Vector3(.047,.207,.045),m.BRASS,Vector3.ZERO,5)
		m.part(p+Vector3(.57*side,1.989,1.447),Vector3(.08,.18,.032),m.IRON,Vector3.ZERO,5)
	# High sash at the east end.
	var sash := p+Vector3(2.22,1.287,0)
	var face := Vector3(0,PI/2,0)
	m.part(sash,Vector3(1.27,1.065,.087),lime,face)
	m.part(sash+Vector3.RIGHT*.056,Vector3(1.13,.927,.032),"34474a",face,5,14)
	for span in [Vector3(.046,.97,.031),Vector3(1.19,.044,.031)]:
		m.part(sash+Vector3.RIGHT*.082,span,lime,face,5)
	m.part(p+Vector3(0,.24,1.965),Vector3(4.57,.48,1.241),"9e5c36",Vector3.ZERO,0,m.DECKING,31)
	for j in 5:
		var at := p+Vector3((j-2)*.78,.8265,1.9)
		m.cask(at,.556,.693,["b0703c","9c5d2b","b87843"][j%3],(j-2)*.39,1)
	for j in 4:
		var crate := Vector3(40.77,.21,.2+.76*j)
		m.part(crate,Vector3(.62,.44,.67),"ac6833",Vector3.ZERO,0,m.DECKING,6)
		for k in 9:
			m.part(crate+Vector3((k%3-1)*.17,.22,.175*(k/3-1)),Vector3.ONE*.174,["b62715","d3a43b","94ae2b"][j%3],Vector3.ZERO,2)
	for i in 7:
		m.post(37.62,-2.56+i*.94,.92,m.WOOD,.115)
		if i<6:
			for h in [.38,.77]:
				m.part(Vector3(37.62,h,-2.09+i*.94),Vector3(.074,.108,.96),"ad6f3a")

var spoon := preload("res://cup_spoon.gd").new()
var counter: Model
var stage := 0

func furnish(n: int):
	if n==stage: return
	stage = n
	if counter: counter.free()
	if not n: return
	counter = Model.new()
	add_child(counter)
	counter.position = Vector3(39.05,-.012,1.72)
	var m := counter
	m.street_details = true
	var cream := "ffe1aa"
	var red := "bf4025"
	for side in [-1,1]:
		for z in [.18,.54]:
			m.post(side*.82,z,.6,"794129",.087)
		m.part(Vector3(0,.168,.36+side*.17),Vector3(1.74,.076,.056),"a7592d")
		m.part(Vector3(0,.565,.36+side*.21),Vector3(1.78,.112,.048),"307168")
	m.part(Vector3(0,.63,.36),Vector3(1.96,.085,.565),"d68e4b",Vector3.ZERO,0,m.DECKING,12)
	# A bin of windfalls at the end of the counter.
	m.part(Vector3(-.65,.733,.35),Vector3(.47,.127,.34),"975229",Vector3.ZERO,0,m.DECKING,5)
	for i in 12:
		m.part(Vector3(-.82+i%4*.111,.803,.24+i/4*.112),Vector3.ONE*.115,["da3020","df8119","9eae32"][i%3],Vector3.ZERO,2)
	if n>=2:
		for side in [-1,1]:
			for z in [-.49,.55]:
				m.post(1.07*side,z,1.47,"984e26",.075)
				m.part(Vector3(1.07*side,1.43,z),Vector3(.102,.106,.102),m.BRASS)
			m.part(Vector3(0,1.432,.03+.52*side),Vector3(2.22,.091,.086),"663729")
		for i in 15:
			var x := (i-7)*.164
			var tint := cream if i%2 else red
			for side in [-1,1]:
				m.part(Vector3(x,1.586,.03+side*.364),Vector3(.165,.032,.804),tint,Vector3(side*.424,0,0))
			m.part(Vector3(x,1.357,.76),Vector3(.165,.142,.036),tint)
			m.part(Vector3(x,1.293,.76),Vector3(.163,.036,.158),tint,Vector3(PI/2,0,0),1)
	if n==3:
		m.figure(Vector3(-.32,0,-.07),"287677","e8b761","b97143",1.07,true,"302323",null,true)
		m.tailor(Vector3(-.32,0,-.07),1.07,"302323",2)
		# An empty apple box puts the youngest server above the cups.
		m.part(Vector3(.49,.146,-.13),Vector3(.53,.292,.47),"b26839",Vector3.ZERO,0,m.DECKING,5)
		for y in [.03,.258]:
			m.part(Vector3(.49,y,-.13),Vector3(.565,.056,.496),"834528")
		var child := Vector3(.49,.292,-.08)
		spoon.setup(m)
		m.figure(child,"b73625","f2cf85","c98858",.86,false,"482422",null,true)
		m.tailor(child,.86,"482422",-1)
		for i in 3:
			spoon.register(m)
			var p := Vector3(.02+.27*i,.754,.4)
			m.part(p,Vector3(.137,.161,.137),"96a7a1",Vector3.ZERO,1)
			m.part(p+Vector3.UP*.082,Vector3(.152,.016,.152),"ebe6c6",Vector3.ZERO,1)
			m.part(p+Vector3.UP*.092,Vector3(.124,.009,.124),"b25d1c",Vector3.ZERO,1)
			for y in [-.034,.041]:
				m.part(p+Vector3(.088,y,0),Vector3(.062,.017,.021),"ddd4b3")
			m.part(p+Vector3(.116,.003,0),Vector3(.016,.089,.021),"ddd4b3")
	m.finish(n==3)
	if n==3: spoon.remember(m)
	for mesh in m.get_children():
		if not mesh.visibility_range_end: mesh.visibility_range_end = 30.

const Lunch = preload("res://sunday_table.gd")
var lunch: Lunch

func set_lunch(n: int, recipes := 0, parts := []):
	if not n: return
	if not lunch:
		lunch = Lunch.new()
		add_child(lunch)
	lunch.set_places(n,recipes,parts)
