extends "res://branch.gd"

const DOCK := Vector3(-23.7,0,5.45)
const HALT := Vector3(-33.5,0,0)
const START := 28
const END := 122
var stand := preload("res://switch_stand.gd").new()
var brush := preload("res://flora.gd").new()
var ridge := preload("res://mesas.gd").new(true)
var juniper := false
var halt_load := ""
var signing := false
var picnic_guest := -1
var companion := -1
var halt_model: Node3D
var halt_count := -1
const Party = preload("res://picnic_party.gd")
var party: Party
var visitors := 0
var ribbon := -1
var badged := false
const Print = preload("res://juniper_print.gd")
var portrait: Print
var signatures := 0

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
		portrait = null
		signatures = 0
	if signatures!=s.juniper.signatures():
		signatures = s.juniper.signatures()
		if not portrait:
			portrait = Print.new()
			halt_model.add_child(portrait)
			portrait.mount(s.juniper)
		portrait.sign_print(s.juniper)
	if portrait: portrait.pin_receipt(s.juniper)
	var maker: int = s.juniper.namesake()
	var finished: bool = s.juniper.pieces()==4
	if visitors==s.juniper.party() and ribbon==maker and badged==finished: return
	ribbon = maker
	badged = finished
	visitors = s.juniper.party()
	if party: party.free()
	party = null
	if visitors:
		party = Party.new()
		halt_model.add_child(party)
		party.places = s.juniper.places()
		party.gather_guests(s.juniper.guests,s.juniper.RIBBONS[ribbon] if ribbon>=0 else "b72113",badged)

func start(game, halt := false):
	if party: party.stop_visit()
	juniper = halt
	var book = game.service.juniper
	var guest: int = book.booking(game.service) if halt else -1
	halt_load = book.load_name(guest) if halt else ""
	picnic_guest = guest if guest>=0 and book.count()==4 and not book.guests[guest] else -1
	companion = book.companion(game.service,guest) if book.sharing else -1
	if companion>=0: halt_load += " + "+book.DISHES[companion]
	signing = guest>=0 and book.party()==4 and not book.signed_on[guest]
	active = true
	car = 3 if game.service.manifest[1]==0 else 2
	var target := HALT if halt else DOCK
	stop = route.get_closest_offset(target)+game.CAR_OFFSETS[car]-game.PARKED
	arrival = stop/route.get_baked_length()*(duration-DWELL)

static func survey(staffed := false) -> Node3D:
	var crew := Model.new()
	if staffed:
		# Face along the stake line. Bake the instrument and figures into
		# the same multimeshes as the flags.
		var frame := Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-14.94,0,5.94))
		crew.figure(Vector3.ZERO,"8a4924","f0c673","b5794b",1.06,true,"291914")
		var hub := Vector3(0,.667,.37)
		for j in 3:
			var foot := Vector3(0,0,.37)+Vector3(0,0,.287).rotated(Vector3.UP,j*TAU/3)
			crew.strut(foot,hub,.042,"814127")
			crew.strut(foot,foot.lerp(hub,.15),.046,"28201c")
		crew.part(hub,Vector3(.235,.064,.235),"be812d",Vector3.ZERO,1)
		crew.part(hub+Vector3.UP*.09,Vector3(.113,.16,.113),"3a2d27",Vector3.ZERO,1)
		var axis := hub+Vector3.UP*.16
		crew.part(axis,Vector3(.096,.4,.096),"d49a39",Vector3(PI/2,0,0),1)
		crew.part(axis+Vector3(0,0,.18),Vector3(.128,.095,.128),"241c19",Vector3(PI/2,0,0),1)
		crew.part(axis+Vector3(0,0,.23),Vector3(.088,.012,.088),"6cabb6",Vector3(PI/2,0,0),1)
		var assistant := Transform3D(Basis(Vector3.UP,PI),Vector3(-.216,0,2.15))
		var starts := []
		for group in crew.groups: starts.append(group.size())
		crew.figure(Vector3.ZERO,"336364","a15b28","a86945",.96,false,"30241d")
		for j in crew.groups.size():
			for k in range(starts[j],crew.groups[j].size()):
				crew.groups[j][k][0] = assistant*crew.groups[j][k][0]
		for j in 12:
			crew.part(Vector3(0,.05+.1*j,2.07),Vector3(.05,.1,.067),"fff1c7" if j%2 else "ad241c")
		for group in crew.groups:
			for part in group: part[0] = frame*part[0]
	for i in 4:
		var p := Vector3(-12.8-.88*i,0,5.09)
		crew.part(p+Vector3.UP*.39,Vector3(.065,.86,.065),"ffdb94")
		crew.part(p+Vector3.UP*.74,Vector3(.073,.16,.073),"bf331b")
		crew.part(p+Vector3(.17,.7,0),Vector3(.34,.127,.022),"d62e12",Vector3(.2,.1,-.22))
	crew.finish()
	return crew

# A westbound preview keeps the opposite ticket, even if a different
# pairing would earn more. With a free seat, prefer progress, then pay.
static func suggest(s,kind: int) -> int:
	if kind not in [0,1] or s.level<3-kind: return -1
	var best := -1
	var most := -1
	var pay := -1
	for other in 3:
		if s.manifest[1-kind]>=0 and s.manifest[1-kind]!=other: continue
		var p := other if kind else 0
		var f := 0 if kind else other
		var count: int = s.charter.awards(s,p,f).size()
		var fare: int = s.pair_quote(p,f)
		if count>most or (count==most and fare>pay):
			best = p*3+f
			most = count
			pay = fare
	return best

static func eligible(s) -> bool:
	return s.done==7 and s.album.selected<0 and s.level>=2 and (s.manifest[1]==0 or (s.level>=3 and s.manifest[0]==0))

# The survey and the eventual track share one set of easements.
static func west_curve(oval: Curve3D) -> Curve3D:
	var line := Curve3D.new()
	var p := oval.get_point_position(START)
	var tangent := oval.get_point_position(START+1)-oval.get_point_position(START-1)
	var q := p+tangent.normalized()*6.
	var out := PackedVector3Array()
	for i in 91:
		out.append(p.bezier_interpolate(q,Vector3(-15,0,5.5),Vector3(-28,0,5.5),i/90.))
	for point in out: line.add_point(point)
	for i in range(1,81):
		var a := PI*i/80.
		line.add_point(Vector3(-28.-5.5*sin(a),0,5.5*cos(a)))
	for i in range(89,-1,-1): line.add_point(out[i]*Vector3(1,1,-1))
	return line

func alignment(oval: Curve3D):
	# Retain the depot and tunnel samples exactly. Match both turnout
	# tangents with a pair of mirrored cubic easements.
	for i in START: route.add_point(oval.get_point_position(i))
	section = west_curve(oval)
	var p := oval.get_point_position(START)
	for i in section.point_count: route.add_point(section.get_point_position(i))
	for i in range(END+1,oval.point_count): route.add_point(oval.get_point_position(i))
	departure = oval.get_closest_offset(p)
	extra = route.get_baked_length()-oval.get_baked_length()
	duration = DWELL+14.*route.get_baked_length()/oval.get_baked_length()

# A roof can arrive before the trestle. Only mount the land and house
# until construction opens the line. Keep the railway nodes off the map.
func homestead(game):
	var terrain := preload("res://valley.gd").new()
	var model := Model.new()
	add_child(model)
	add_child(brush)
	add_child(ridge)
	ground(terrain,model)
	model.finish(true)
	brush.configure(game.quality)
	terrain.free()
	stand.free()
	track.free()
	rail.free()
	porch_light.free()

func build(game):
	alignment(game.path)
	add_child(stand)
	stand.build(section,true)
	var terrain := preload("res://valley.gd").new()
	var model := Model.new()
	add_child(model)
	add_child(rail)
	add_child(ridge)
	add_child(brush)
	ground(terrain,model)
	lay(game,model,terrain,stand)
	if game.service.trestle_paint: game.Works.rails(model,section,game.service.trestle_paint)
	depot(model)
	model.finish(true)
	deck = model.batches[0].mesh.material
	depot_glass = model.batches[5].mesh.material
	depot_glass.set_shader_parameter("dusk",game.evening)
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
	paint.set_shader_parameter("sediment",preload("res://art/silt.png"))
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
		if absf(x+18.56)<1.67 and absf(z-2.4)<1.53: continue
		if absf(x-Ortega.SITE.x+1.98)<.41 and absf(z-2.69)<.42: continue
		if absf(x-Ortega.SITE.x)<1.61 and z>0. and z<3.68: continue
		brush.plant(Vector3(x,height(terrain,x,z)-.05,z),size,size,[2,4,5,2,3][i%5])
	brush.upload()

const Ortega = preload("res://ortega_home.gd")
var home: Ortega

func settle_home(s,evening: float):
	if home and home.stage==Ortega.progress(s) and home.tile==s.seats.choices[1] and home.tinwork==s.tags.choices[1] and home.crop==s.rain.planted: return
	if home: home.free()
	home = Ortega.new()
	add_child(home)
	home.build(s)
	home.panes.set_shader_parameter("dusk",evening)
	home.visible = not open

# The Gazette can start printing before the station newsstand opens.
# Reuse the actual press, type drawers and ink that rode in the boxcar.
const PRINT_BENCH := Vector3(-26.26,0,.32)
var printer
var platen := []
var stroke: Tween

func pull_press():
	if stroke: stroke.kill()
	stroke = printer.create_tween().set_trans(Tween.TRANS_SINE)
	stroke.tween_method(set_platen,0.,.093,.23)
	stroke.tween_interval(.12)
	stroke.tween_method(set_platen,.093,0.,.38)

func platen_pose(i: int, drop: float) -> Transform3D:
	var pose: Transform3D = platen[i][2]
	if i==1:
		pose.origin.y -= drop*.5
		pose.basis.y.y += drop
	else:
		pose.origin.y -= drop
	return pose

func set_platen(drop: float):
	for i in platen.size():
		var row: Array = platen[i]
		printer.batches[row[0]].set_instance_transform(row[1],platen_pose(i,drop))

func press_view(game):
	game.reset_view()
	game.focus = PRINT_BENCH+Vector3(.25,.68,0)
	game.yaw = PI+.19
	game.pitch = .24
	game.distance = 4.08

func set_press():
	if printer: return
	printer = preload("res://freight.gd").new()
	add_child(printer)
	printer.visible = not open
	printer.position = PRINT_BENCH
	printer.part(Vector3(0,.604,0),Vector3(2.04,.082,.71),"a46131")
	for side in [-1,1]:
		for z in [-.26,.26]:
			printer.part(Vector3(.88*side,.273,z),Vector3(.092,.59,.087),"754032")
		printer.part(Vector3(0,.52,side*.3),Vector3(1.89,.13,.06),"814329")
	printer.hand_press(Vector3(0,.645,0),platen)
	printer.type_case(Vector3(.662,.645,0))
	printer.ink_kit(Vector3(-.662,.645,0))
	var start := []
	for group in printer.groups: start.append(group.size())
	printer.figure(Vector3.ZERO,"385269","edbf6c","be7f54",1.05,true,"362125")
	var pose := Transform3D(Basis(Vector3.UP,-2.24),Vector3(1.32,0,-.09))
	for j in printer.groups.size():
		for k in range(start[j],printer.groups[j].size()):
			printer.groups[j][k][0] = pose*printer.groups[j][k][0]
	printer.part(Vector3(0,.397,-.368),Vector3(1.41,.281,.046),"532d24")
	for side in [-1,1]:
		printer.part(Vector3(side*.64,.398,-.396),Vector3.ONE*.036,Model.BRASS,Vector3.ZERO,2)
	var sign := Label3D.new()
	sign.position = Vector3(0,.397,-.395)
	sign.rotation.y = PI
	sign.text = "RED BLUFF GAZETTE"
	sign.modulate = Color("ffe6ae")
	sign.font_size = 64
	sign.pixel_size = .0017
	sign.outline_size = 0
	printer.add_child(sign)
	# Reflected light from the sunlit dirt beneath the brim and awning.
	var bounce := SpotLight3D.new()
	bounce.position = Vector3(1.05,.73,-1.26)
	bounce.rotation = Vector3(.14,PI,0)
	bounce.spot_angle = 49.
	bounce.light_color = Color("ffe2bd")
	bounce.light_energy = .59
	bounce.spot_range = 2.25
	bounce.distance_fade_enabled = true
	bounce.distance_fade_begin = 5.
	bounce.distance_fade_length = 3.
	printer.add_child(bounce)
	printer.finish(true)
	for child in printer.get_children():
		if child is GeometryInstance3D: child.visibility_range_end = 17.

var shelter := {}
var deck_end := {}
var station_sign: Label3D
var swing
var porch_light := OmniLight3D.new()
var open := false

func cutaway(value: bool):
	if value==open: return
	open = value
	station_sign.visible = not value
	if swing: swing.visible = not value
	if paper_boxes: paper_boxes.visible = not value
	if shops: shops.visible = not value
	if home: home.visible = not value
	if printer: printer.visible = not value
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
	# Leave the nosing, iron straps and left luggage on the dock when
	# lifting the shed. Keep all three cart bays and the stairs clear.
	m.part(base+Vector3(0,.266,1.595),Vector3(7.62,.142,.056),"774326")
	m.part(base+Vector3(0,.342,1.553),Vector3(7.62,.009,.098),"f0c08a",Vector3.ZERO,5)
	for i in 7:
		m.part(base+Vector3((i-3)*1.19,.345,1.53),Vector3(.072,.013,.172),"604938",Vector3.ZERO,5)
	for i in 2:
		var p := base+Vector3(-3.04,.34+.176+i*.36,.43)
		var width := .83-.17*i
		m.part(p,Vector3(width,.35,.5),"2a5049" if not i else "924530")
		m.part(p+Vector3.UP*.057,Vector3(width+.016,.034,.515),"bd874c",Vector3.ZERO,5)
		for side in [-1,1]:
			m.part(p+Vector3.RIGHT*(width*.34*side),Vector3(.064,.366,.524),"533328")
			m.part(p+Vector3(width*.34*side,.045,-.271),Vector3(.082,.086,.024),m.BRASS,Vector3.ZERO,5)
		m.part(p+Vector3(0,-.022,-.263),Vector3(.152,.052,.04),m.IRON)
	for shape in [0,5]: deck_end[shape] = m.groups[shape].size()
	# Filtered plank joints let the walls and doors share the dock finish.
	# Fold the seams into the weathered tin, leaving geometry for the
	# silhouette, joinery and hardware instead of 32 full-length ribs.
	m.part(base+Vector3(0,1.53,-.45),Vector3(4.62,2.35,1.93),"b95331",Vector3.ZERO,0,45)
	m.part(base+Vector3(0,1.53,.518),Vector3(4.62,2.35,.019),"b95331",Vector3.ZERO,5,m.DECKING,33)
	m.part(base+Vector3(0,2.89,0),Vector3(4.62,.48,2.94),"a7482b",Vector3.ZERO,0,45,0)
	m.part(base+Vector3(0,3.225,0),Vector3(6.04,.086,.17),"884839")
	for side in [-1,1]:
		m.part(base+Vector3(0,2.88,.95*side),Vector3(5.98,.13,2.11),m.ROOF,Vector3(.29*side,0,0),0,4,16*side)
		m.part(base+Vector3(0,2.535,1.94*side),Vector3(5.98,.123,.09),"67412c",Vector3.ZERO,5)
		for end in [-1,1]:
			m.part(base+Vector3(2.97*end,2.827,.95*side),Vector3(.08,.18,2.11),"e3b375",Vector3(.29*side,0,0),5)
			m.part(base+Vector3(2.29*end,1.51,-.45+.94*side),Vector3(.135,2.33,.139),"f1c487",Vector3.ZERO,5)
		# A high pair of lights clears the stacked trunks at either end.
		var end_wall := base+Vector3(2.325*side,1.927,-.45)
		var turn := Vector3(0,side*PI*.5,0)
		m.part(end_wall,Vector3(1.403,.869,.104),"e6b87b",turn,5)
		for offset in [-.32,.32]:
			m.part(end_wall+Vector3(.065*side,0,offset),Vector3(.629,.752,.039),m.GREEN,turn,5,15)
		m.part(end_wall+Vector3(.033*side,-.45,0),Vector3(1.51,.087,.193),m.GREEN,turn,5)
		m.part(end_wall+Vector3(.033*side,.446,0),Vector3(1.51,.118,.16),m.GREEN,turn,5)
		var post := base+Vector3(2.62*side,0,1.32)
		m.part(post+Vector3.UP*1.48,Vector3(.15,2.29,.15),"f5d39c",Vector3.ZERO,0,m.PORCH_TRIM)
		m.part(post+Vector3.UP*.595,Vector3(.214,.51,.214),m.GREEN,Vector3.ZERO,5,m.PORCH_TRIM)
		m.part(post+Vector3.UP*.875,Vector3(.236,.064,.236),"edbd79",Vector3.ZERO,5)
		m.part(post+Vector3(-.245*side,2.205,0),Vector3(.105,.69,.1),m.GREEN,Vector3(0,0,.785*side),5,m.PORCH_TRIM)
		m.part(post+Vector3(0,2.38,0),Vector3(.241,.123,.227),m.GREEN,Vector3.ZERO,5)
		# Six panes face the track. Keep the outer sill proud of the glass.
		var window := base+Vector3(1.57*side,1.66,.55)
		m.part(window,Vector3(.96,1.24,.09),"edce94")
		m.part(window+Vector3(0,0,.06),Vector3(.869,1.165,.05),"234049",Vector3.ZERO,5,15)
		m.part(window+Vector3(0,-.61,.05),Vector3(1.066,.088,.204),"f0ce99",Vector3.ZERO,5)
		m.part(window+Vector3(0,.637,.015),Vector3(1.064,.089,.14),m.GREEN,Vector3.ZERO,5)
		m.part(window+Vector3(0,-.134,.1),Vector3(.74,.04,.04),"f4d69d",Vector3.ZERO,5)
		m.part(window+Vector3(0,0,.1),Vector3(.04,1.12,.04),"f4d69d",Vector3.ZERO,5)
		m.part(base+Vector3(side*.81,2.55,1.99),Vector3(.072,.32,.071),m.IRON,Vector3.ZERO,5)
		m.part(base+Vector3(side*1.59,1.66,-1.44),Vector3(.95,1.23,.11),"f0d5a4")
		m.part(base+Vector3(side*1.59,1.66,-1.52),Vector3(.8,1.08,.07),"233340",Vector3.ZERO,5,15)
		m.part(base+Vector3(side*1.59,1.66,-1.57),Vector3(.04,1.11,.04),"f0d5a4",Vector3.ZERO,5)
		# Paired diagonals, a sliding rail and brass-backed handles.
		var door := base+Vector3(.43*side,1.26,.59)
		m.part(door,Vector3(.849,1.8,.105),"37605a",Vector3.ZERO,5,m.DECKING,5)
		m.part(door+Vector3(0,0,.07),Vector3(.088,1.756,.054),m.GREEN,Vector3(0,0,-.413*side),5)
		m.part(door+Vector3(-side*.372,0,.072),Vector3(.083,1.8,.058),m.GREEN,Vector3.ZERO,5)
		for k in [-1,1]:
			m.part(door+Vector3(0,.843*k,.07),Vector3(.854,.114,.064),m.GREEN,Vector3.ZERO,5)
			m.part(door+Vector3(.294*k,.892,.105),Vector3(.071,.241,.047),m.IRON,Vector3.ZERO,5)
		m.part(door+Vector3(-side*.312,-.081,.107),Vector3(.095,.248,.036),m.IRON,Vector3.ZERO,5)
		m.part(door+Vector3(-side*.312,-.081,.142),Vector3(.038,.154,.047),m.BRASS,Vector3.ZERO,5)
		m.part(base+Vector3(side*.928,1.293,.59),Vector3(.124,1.905,.14),"efc78a",Vector3.ZERO,5)
		m.part(base+Vector3(side*1.068,2.36,2.036),Vector3(.042,.514,.056),"e6b469",Vector3.ZERO,5)
	m.part(base+Vector3(0,2.52,1.41),Vector3(5.86,.19,.18),"f2d196",Vector3.ZERO,0,m.PORCH_TRIM)
	m.part(base+Vector3(0,2.244,.647),Vector3(2.11,.151,.165),"e4b37e",Vector3.ZERO,5)
	m.part(base+Vector3(0,2.231,.744),Vector3(2.332,.054,.049),m.IRON,Vector3.ZERO,5)
	for y in [2.124,2.596]:
		m.part(base+Vector3(0,y,2.038),Vector3(2.136,.045,.055),"e6b469",Vector3.ZERO,5)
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

var paper_boxes: Node3D
var delivery_mask := 0

func display_papers(street):
	const Round = preload("res://paper_round.gd")
	var mask: int = street.papers+int(street.gold)*32
	if mask==delivery_mask: return
	delivery_mask = mask
	if paper_boxes:
		paper_boxes.free()
		paper_boxes = null
	if not mask: return
	var m := Model.new()
	for i in 5:
		if not mask&(1<<i): continue
		var p := Round.porch(self,i)
		Round.stand(m,p,"1c624f",street.gold)
		Round.bundle(m,p+Vector3.UP*.467)
	m.finish()
	for node in m.get_children():
		node.visibility_range_end = 17.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper_boxes = m
	add_child(m)
	m.visible = not open

var shops: Node3D
var opened := 0

static func lot(i: int) -> float:
	return -24.+(2-i)*2.64

const WINDOW_RANGE := 28.
var depot_glass: ShaderMaterial
var sash: ShaderMaterial
const Neighbors = preload("res://shopkeepers.gd")
var neighbors: Neighbors

func light_windows(evening: float):
	if halt_model: halt_model.light_platform(evening)
	depot_glass.set_shader_parameter("dusk",evening)
	if home: home.panes.set_shader_parameter("dusk",evening)
	if sash: sash.set_shader_parameter("dusk",evening)

const Rack = preload("res://brass_rack.gd")
var rack: Rack

func ring(game, ensemble := false):
	game.reset_view()
	game.focus = Rack.CENTER-Vector3.UP*.08
	game.yaw = PI-.63
	game.pitch = .2
	game.distance = 4.18
	if ensemble: rack.perform(game)
	else: rack.ring(true)

var signs

var yard_trim: MultiMesh
var front_count := 0
var receipt_slots := {}
var receipts := -1

func fit_yard(eye: Vector3):
	if not yard_trim: return
	# Drop the rear joinery behind the street and outside close views.
	var near := eye.z> -2.2 and eye.distance_squared_to(Vector3(-24,1,-1))<900.
	var limit := -1 if near else front_count
	if yard_trim.visible_instance_count!=limit: yard_trim.visible_instance_count = limit

func stamp_doors(parcels):
	if not yard_trim or not parcels or receipts==parcels.total(): return
	receipts = parcels.total()
	for code in receipt_slots:
		var stamp: int = parcels.stamp(code/3,code%3)
		var color := "22765a" if code%3==1 else "254c89"
		yard_trim.set_instance_color(receipt_slots[code],Model.linear_paint(color if stamp else "4b3024"))

func populate(street, evening: float, mask := 0,parcels = null):
	if street.pipes.count() and (not rack or rack.order.size()!=street.pipes.count()):
		if rack: rack.free()
		rack = Rack.new()
		add_child(rack)
		rack.build(street.pipes.tune())
	display_papers(street)
	if opened==street.count():
		stamp_doors(parcels)
		if mask: hang_signs(mask)
		return
	signs = null
	if shops:
		shops.hide()
		shops.queue_free()
	opened = street.count()
	var walk := Model.new()
	shops = walk
	shops.visible = not open
	add_child(walk)
	for i in 5:
		if street.dates[i]: storefront(walk,i)
	front_count = walk.groups[5].size()
	receipts = -1
	receipt_slots.clear()
	for i in 5:
		if street.dates[i]: delivery_door(walk,i)
	walk.finish()
	yard_trim = null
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
			yard_trim = node.multimesh
	stamp_doors(parcels)
	light_windows(evening)
	neighbors = Neighbors.new()
	walk.add_child(neighbors)
	neighbors.gather(self,street)
	if mask: hang_signs(mask)

func hang_signs(mask: int):
	if not signs:
		signs = preload("res://trade_signs.gd").new(self)
		shops.add_child(signs)
	signs.display(mask)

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

# A shop's rear counter faces the freight shed. All of its hardware and
# glazing share the shadowless sash batch, including the two parcel seals.
func delivery_door(m,i: int):
	var p := Vector3(lot(i),0,-1.035)
	var trim: String = ["27534c","efbc72","efd39c","376653","aa462e"][i]
	var paint: String = ["43766b","2c5553","873c2d","36536a","367164"][i]
	var height: float = [2.49,2.44,2.83,2.59,2.68][i]
	var hand := 1. if i%2 else -1.
	m.part(p+Vector3(0,height-.075,.028),Vector3(2.41,.125,.092),trim,Vector3.ZERO,5)
	for end in [-1,1]:
		m.part(p+Vector3(end*1.128,height*.5,.018),Vector3(.09,height,.068),trim,Vector3.ZERO,5)
	var door := p+Vector3(-.538*hand,1.,0)
	m.part(door+Vector3.BACK*.039,Vector3(.978,1.85,.104),trim,Vector3.ZERO,5)
	m.part(door+Vector3.BACK*.103,Vector3(.818,1.706,.042),paint,Vector3.ZERO,5,m.DECKING,8)
	m.part(door+Vector3(0,-.893,.186),Vector3(1.05,.205,.382),"865539",Vector3.ZERO,5,m.DECKING,7)
	for y in [-.6,.25]:
		m.part(door+Vector3(0,y,.137),Vector3(.81,.091,.045),trim,Vector3.ZERO,5)
	m.part(door+Vector3(0,-.175,.138),Vector3(1.066,.077,.043),trim,Vector3(0,0,.78*hand),5)
	m.part(door+Vector3(0,.554,.142),Vector3(.69,.434,.055),"63999a",Vector3.ZERO,5,14)
	m.part(door+Vector3(hand*.326,.047,.161),Vector3(.082,.083,.097),m.BRASS,Vector3.ZERO,5)
	var window := p+Vector3(.511*hand,1.354,.047)
	m.part(window,Vector3(.998,1.08,.115),trim,Vector3.ZERO,5)
	m.part(window+Vector3.BACK*.079,Vector3(.874,.957,.052),"447578",Vector3.ZERO,5,15)
	m.part(window+Vector3.BACK*.112,Vector3(.038,.895,.027),trim,Vector3.ZERO,5)
	m.part(window+Vector3(0,-.526,.11),Vector3(1.074,.087,.346),"7a4128",Vector3.ZERO,5)
	m.part(window+Vector3(0,.659,.102),Vector3(1.117,.08,.396),paint,Vector3(.19,0,0),5)
	for town in [1,2]:
		var seal := door+Vector3((town-1.5)*.326,1.107,.054)
		m.part(seal,Vector3(.229,.229,.044),m.BRASS,Vector3(0,0,PI/4),5)
		receipt_slots[i*3+town] = m.groups[5].size()
		m.part(seal+Vector3.BACK*.028,Vector3(.181,.181,.022),"4b3024",Vector3(0,0,PI/4),5)
	var sill := window+Vector3(0,-.482,.192)
	match i:
		0,3:
			for j in 4:
				m.part(sill+Vector3(0,.029+.059*j,0),Vector3(.526,.057,.228),"f0cd8a" if i==0 else "f2e0b4",Vector3(0,.05*sin(j*3.4),0),5)
			m.part(sill+Vector3(0,.121,0),Vector3(.051,.245,.259),paint,Vector3.ZERO,5)
		1:
			for j in 3:
				var hay := sill+Vector3((j-1)*.291,.163,0)
				m.part(hay,Vector3(.28,.326,.211),"dea349",Vector3.ZERO,5)
				m.part(hay,Vector3(.042,.336,.224),"844229",Vector3.ZERO,5)
		2:
			for j in 4:
				var tin := sill+Vector3((j-1.5)*.213,.107,0)
				m.part(tin,Vector3(.173,.214,.173),"8ba1a8",Vector3.ZERO,5,2)
				m.part(tin+Vector3.UP*.106,Vector3(.196,.032,.196),"ebdac1",Vector3.ZERO,5,2)
		4:
			for j in 7:
				m.part(sill+Vector3((j-3)*.126,.093,0),Vector3(.125,.168,.193),"49788b" if j%2 else "efdfa7",Vector3.ZERO,5)
