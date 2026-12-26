extends "res://model.gd"

# A cutaway beyond the railway table. All moving fittings share the coach
# batches. Position the feet and spokes from distance, independent of FPS.
const Model = preload("res://model.gd")
const PAINT := ["ae311d","206058","284e77"]
const AXLE := .31
const STRIDE := 1.16
var carriage = Model.new()
var spokes := []
var legs := []
var elapsed := 0.
var miles := 0.
var town := -1
var supplier := -1
var dispatch_town := -1
var travelers := []
var tickets := []
var pickup := -1
var waving := []
const Uniforms = preload("res://booking_windows.gd")
static var polished: ArrayMesh

func ball(p: Vector3,size: Vector3,color: String,angle := 0.):
	carriage.part(p,size,color,Vector3(0,0,angle),2)

func rod(a: Vector3,b: Vector3,width: float,color: String):
	var axis := b-a
	carriage.part((a+b)*.5,Vector3(width,axis.length(),width),color,Vector3(0,0,atan2(-axis.x,axis.y)),1)

func wheel(x: float,z: float):
	var hub := Vector3(x,AXLE,z)
	for i in 24:
		var a := TAU*i/24
		var radial := Vector3(cos(a),sin(a),0)
		carriage.part(hub+radial*.293,Vector3(.036,.082,.052),"b66a26",Vector3(0,0,a))
		carriage.part(hub+radial*.306,Vector3(.012,.083,.054),IRON,Vector3(0,0,a))
	for i in 6:
		carriage.part(hub,Vector3(.021,.564,.027),"d89332",Vector3(0,0,i*PI/6))
		spokes.append([carriage.groups[0].size()-1,carriage.groups[0].back()[0]])
	carriage.part(hub,Vector3(.108,.11,.108),"923521",Vector3(PI/2,0,0),1)
	carriage.part(hub,Vector3(.054,.125,.054),BRASS,Vector3(PI/2,0,0),1)

func team(z: float,coat: String):
	var root := Vector3(1.84+(.145 if z<0 else 0.),0,z)
	ball(root+Vector3.UP*.67,Vector3(1.04,.419,.365),coat)
	ball(root+Vector3(-.335,.69,0),Vector3(.42,.41,.365),coat)
	ball(root+Vector3(.345,.85,0),Vector3(.359,.67,.319),coat,-.41)
	ball(root+Vector3(.275,.995,0),Vector3(.166,.46,.20),"352328",-.44)
	ball(root+Vector3(.557,1.081,0),Vector3(.405,.238,.218),coat,-.62)
	ball(root+Vector3(.706,.977,0),Vector3(.151,.167,.196),"4b3330",-.62)
	ball(root+Vector3(-.594,.535,0),Vector3(.123,.543,.125),"352328",-.53)
	ball(root+Vector3(-.702,.322,0),Vector3(.103,.266,.113),"352328",-.18)
	for side in [-1,1]:
		var edge: Vector3 = root+Vector3.BACK*.11*side
		ball(root+Vector3(.475,1.213,.066*side),Vector3(.059,.163,.051),coat,.18)
		ball(edge+Vector3(.56,1.105,0),Vector3(.041,.043,.024),"18131a")
		ball(edge+Vector3(.57,1.112,.011*side),Vector3.ONE*.009,"fffed8")
		ball(edge+Vector3(.74,.984,-.024*side),Vector3(.032,.019,.02),"151116")
		rod(edge+Vector3(.471,1.176,0),edge+Vector3(.658,.963,0),.022,"41201b")
		rod(edge+Vector3(.636,.924,0),edge+Vector3(.736,1.062,0),.021,"542916")
		ball(edge+Vector3(.658,.971,0),Vector3.ONE*.039,BRASS)
		rod(edge+Vector3(.64,.971,0),Vector3(.99,1.079,edge.z),.009,"49251b")
		var trace: Vector3 = root+Vector3.BACK*.192*side
		rod(trace+Vector3(.305,.78,0),Vector3(.41,.455,trace.z),.023,"613928")
		for fore in [-1,1]:
			var hip := root+Vector3(fore*.302,.609,.105*side)
			ball(hip,Vector3(.214,.308,.152),coat)
			legs.append([hip,fore,side,carriage.groups[1].size(),carriage.groups[2].size(),z])
			for paint in [coat,"533329","221719"]:
				carriage.part(hip,Vector3.ONE,paint,Vector3.ZERO,1)
			ball(hip,Vector3(.09,.098,.086),coat)
	for x in [-.13,.296]:
		ball(root+Vector3(x,.693,0),Vector3(.081,.463,.407),"412721",-.21 if x>0 else 0.)
		ball(root+Vector3(x,.704,.202),Vector3.ONE*.047,BRASS)

# The roof rail and door medallions bear the sending town's colours.
# Keep the fittings in the same box batch as the carriage panels.
# Use the number on the train ticket even when a party stays on the train.
# Coordinates are millimetres on the enamel plate, viewed from the road.
const NUMERALS := [
	[[-15,22,3,32],[3,32,3,-32],[-15,-32,19,-32]],
	[[-21,17,-12,32],[-12,32,13,32],[13,32,21,21],[21,21,21,10],[21,10,-21,-32],[-21,-32,21,-32],[21,-32,21,-22]],
	[[-20,24,-10,32],[-10,32,12,32],[12,32,20,23],[20,23,20,10],[20,10,9,1],[-6,1,9,1],[9,1,21,-9],[21,-9,21,-22],[21,-22,11,-32],[11,-32,-12,-32],[-12,-32,-22,-23]]
]

func ticket_plate(center: Vector3,row: int):
	carriage.part(center,Vector3(.174,.121,.012),BRASS)
	carriage.part(center+Vector3.BACK*.007,Vector3(.161,.108,.006),"25322f")
	for d in [-1,1]:
		carriage.part(center+Vector3(.063*d,0,.011),Vector3(.012,.012,.006),BRASS,Vector3(0,0,PI/4))
	for stroke in NUMERALS[row]:
		var a := Vector2(stroke[0],stroke[1])*.001
		var b := Vector2(stroke[2],stroke[3])*.001
		var mid := (a+b)*.5
		carriage.part(center+Vector3(mid.x,mid.y,.011),Vector3(a.distance_to(b)+.006,.012,.004),"ffde91",Vector3(0,0,(b-a).angle()))

func livery(side: int):
	var enamel: String = PAINT[dispatch_town]
	var gold := "f4be62"
	var rim := Vector3(0,1.363,side*.407)
	carriage.part(rim,Vector3(1.279,.053,.013),enamel)
	for y in [-.025,.025]:
		carriage.part(rim+Vector3.UP*y,Vector3(1.27,.008,.019),gold)
	for slot in 3:
		var x := (slot-1)*.377
		var center := Vector3(x,.817,side*.397)
		if side>0 and slot<tickets.size():
			ticket_plate(center,tickets[slot])
		elif side>0 or not tickets:
			# The far lower panels are hidden throughout the spring ride.
			for d in [-1,1]:
				carriage.part(center+Vector3.RIGHT*d*.09,Vector3(.074,.009,.008),gold)
				carriage.part(center+Vector3.RIGHT*d*.122,Vector3(.016,.016,.009),gold,Vector3(0,0,PI/4))
			for layer in 2:
				var length := .099-.017*layer
				carriage.part(center+Vector3.BACK*side*.005*layer,Vector3(length,length,.008),gold if not layer else enamel,Vector3(0,0,PI/4))
			for spoke in (3 if dispatch_town==1 else 4):
				var angle := PI*spoke/(3 if dispatch_town==1 else 4)
				carriage.part(center+Vector3.BACK*side*.011,Vector3(.012,.064,.005),CREAM,Vector3(0,0,angle))
		var shade := Vector3(x,1.272,side*.389)
		carriage.part(shade,Vector3(.323,.043,.018),enamel)
		carriage.part(shade-Vector3.UP*.021,Vector3(.326,.009,.024),gold)
		for d in [-1,1]:
			carriage.part(shade+Vector3.RIGHT*d*.117,Vector3(.018,.055,.025),"6d3924")
	for x in [-.172,.172]:
		carriage.part(Vector3(x,.918,.384*side),Vector3(.018,.054,.022),BRASS)
		carriage.part(Vector3(x,.918,.402*side),Vector3(.034,.011,.022),gold)
	for i in 3:
		var p := Vector3(-.41+.405*i,1.49,.284*side)
		carriage.part(p,Vector3(.183,.012,.017),"47251a")
		for d in [-1,1]:
			carriage.part(p+Vector3.RIGHT*d*.093,Vector3(.031,.034,.016),BRASS)

func passengers():
	for i in travelers.size():
		if i==pickup: continue
		var city: int = travelers[i][0]
		var style: int = travelers[i][1]
		var feet := Vector3((i-1)*.37,.749,.151)
		var sleeves := []
		Uniforms.passenger(carriage,feet,.508,city,style,sleeves)
		waving.append(sleeves[1])

func assemble_stage():
	var paint: String = PAINT[supplier if supplier>=0 else town]
	for side in [-1,1]:
		if dispatch_town>=0: livery(side)
		var x: float = .562*side
		carriage.part(Vector3(x,AXLE,0),Vector3(.065,.065,.925),IRON)
		for z in [-.435,.435]: wheel(x,z)
		var z: float = side*.348
		carriage.part(Vector3(0,.46,z),Vector3(1.62,.067,.069),"8e3219")
		carriage.part(Vector3(0,.829,z),Vector3(1.144,.32,.041),paint)
		for h in [.691,.95,1.327]:
			carriage.part(Vector3(0,h,z*1.07),Vector3(1.158,.017,.022),BRASS)
		for post in [-.562,-.195,.195,.562]:
			carriage.part(Vector3(post,1.146,z),Vector3(.049,.417,.053),paint)
		for panel in [-.377,0.,.377]:
			carriage.part(Vector3(panel,.817,z*1.07),Vector3(.302,.185,.02),"d49a49")
			carriage.part(Vector3(panel,.817,z*1.11),Vector3(.284,.164,.018),paint)
			carriage.part(Vector3(panel,1.273,z),Vector3(.337,.065,.06),"b58350")
		for post in [-.18,.18]:
			carriage.part(Vector3(post,.521,z*1.161),Vector3(.016,.283,.018),IRON)
		carriage.part(Vector3(0,.394,z*1.23),Vector3(.398,.04,.17),"67402d")
		carriage.part(Vector3(x,.841,0),Vector3(.047,.36,.711),paint)
		var height := .856 if supplier>=0 else 1.17
		carriage.part(Vector3(.563,height,z*1.088),Vector3(.052,.06,.102),IRON)
		carriage.part(Vector3(.563,height,z*1.19),Vector3(.097,.142,.104),BRASS)
		carriage.part(Vector3(.563,height,z*1.19),Vector3(.105,.086,.109),"ffe3a1")
		carriage.part(Vector3(0,1.466,z),Vector3(1.19,.021,.022),IRON)
		for post in [-.571,0.,.571]: carriage.part(Vector3(post,1.418,z),Vector3(.018,.102,.019),IRON)
	carriage.part(Vector3(0,.575,0),Vector3(1.026,.186,.654),paint)
	carriage.part(Vector3(0,.639,0),Vector3(1.147,.073,.72),paint)
	carriage.part(Vector3(0,1.369,0),Vector3(1.288,.076,.808),"432620")
	for i in 3:
		var p := Vector3(-.41+.405*i,1.492,0)
		carriage.part(p,Vector3(.374,.173,.553),["8a4a2a","b37439","6d3424"][i])
		for d in [-1,1]: carriage.part(p+Vector3.RIGHT*.108*d,Vector3(.032,.178,.56),"402924")
	carriage.part(Vector3(.758,.927,0),Vector3(.374,.144,.66),"653320")
	carriage.part(Vector3(.952,.674,0),Vector3(.28,.054,.636),"5d3927")
	carriage.part(Vector3(1.364,.516,0),Vector3(1.67,.058,.055),"7f411a")
	# Driver faces down the road, passengers face the near windows.
	var first := []
	for items in carriage.groups: first.append(items.size())
	var arms := []
	carriage.figure(Vector3(0,.727,0),"395162","ebc27c","b37958",.659,false,"512816",arms)
	for arm in arms:
		var shoulder: Vector3 = arm[1].origin+Vector3.UP*.095
		var hand := Vector3(shoulder.x,1.079,.255)
		var reach := hand-shoulder
		carriage.groups[1][arm[0]][0] = Transform3D(Basis(Vector3.RIGHT,atan2(reach.z,reach.y)).scaled_local(Vector3(.078,reach.length(),.078)),(hand+shoulder)*.5)
		carriage.groups[2][arm[2]][0].origin = hand
	for shape in first.size():
		for i in range(first[shape],carriage.groups[shape].size()):
			var tr: Transform3D = carriage.groups[shape][i][0]
			tr = Transform3D(Basis(Vector3.UP,PI/2),Vector3(.735,0,0))*tr
			if tr.origin.y<.956 and shape!=HEAD: tr.origin.x += .158
			carriage.groups[shape][i][0] = tr
	if travelers: passengers()
	for i in (0 if travelers else 3):
		var feet := Vector3((i-1)*.37,.735,.152)
		var skin: String = ["bf875f","db9c6b","ad7048"][i] if supplier>=0 else "bf875f"
		var hair: String = ["45231a","aba29a","402622"][i] if supplier>=0 else "41281b"
		carriage.figure(feet,["734638","355460","8f301c"][i],["dbb980","412c22","dfb488"][i],skin,.508,false,hair,null,supplier>=0)
		if supplier>=0: carriage.tailor(feet,.508,hair,i)
	team(-.238,"59362a")
	team(.238,"a65328")
	add_child(carriage)
	carriage.finish(true)
	if not polished:
		var carving := SphereMesh.new()
		carving.rings = 6
		carving.radial_segments = 14
		carving.material = carriage.batches[2].mesh.surface_get_material(0)
		polished = round_mesh(carving)
	carriage.batches[2].mesh = polished

func backdrop():
	var sky := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(140,36)
	var sky_paint := ShaderMaterial.new()
	sky_paint.shader = preload("res://stage_sky.gdshader")
	sky_paint.set_shader_parameter("daylight",supplier<0)
	panel.material = sky_paint
	sky.mesh = panel
	sky.position = Vector3(0,6,-20.)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	var stop := Vector3(8.55,1.648,-1.231)
	for side in [-1,1]:
		part(stop+Vector3(side*.621,-.712,0),Vector3(.085,1.896,.087),"743d26")
		part(stop+Vector3(0,side*.154,.018),Vector3(1.56,.026,.136),BRASS)
	part(stop,Vector3(1.5,.29,.115),PAINT[town])
	var ink := Label3D.new()
	ink.text = ["RED BLUFF","COTTONWOOD","SILVER BEND"][town]
	ink.position = stop+Vector3.BACK*.06
	ink.font_size = 64
	ink.outline_size = 0
	ink.pixel_size = .0028
	ink.modulate = Color("ffedbc")
	add_child(ink)

# The last stretch of road belongs to the town. Keep the structures in
# the static scenery batches, with just the greeter's arm moving.
var wave_arm := []
var cistern := 0
var landing := Vector3(4.18,0,-2.68)
const CREAM := "f9dfaa"
const PLANK := "92502d"

func board(x: float,y: float,z: float,w: float,h: float,d: float,paint: String,angle := 0.):
	part(landing+Vector3(x,y,z),Vector3(w,h,d),paint,Vector3(0,0,angle))

func forge():
	board(0,1.,-.35,3.48,1.98,1.58,"ac5133")
	for side in [-1,1]:
		board(side*.947,2.237,.04,2.03,.105,2.65,"553733",-.27*side)
		for j in 10:
			board(side*.947,2.29,1.28-j*.265,2.04,.036,.025,"794332",-.27*side)
		board(side*1.64,1.,1.215,.127,2.,.127,PLANK)
		board(side*1.49,1.71,1.215,.065,.55,.086,PLANK,-side*.67)
		board(side*1.23,1.13,.45,.623,.875,.056,"332b29")
		for y in [.714,1.115,1.554]: board(side*1.23,y,.49,.69,.042,.045,CREAM)
		board(side*1.23,1.135,.49,.033,.84,.047,CREAM)
	board(0,2.08,.43,1.98,.22,.07,"ac5133")
	board(0,2.24,.43,.97,.14,.07,"ac5133")
	board(0,1.975,1.215,3.53,.132,.137,"6e3b28")
	board(0,.854,.451,1.564,1.708,.05,"39201e")
	for i in 8:
		board(0,.34+i*.065,.493,.734-i*.052,.064,.03,["ffb53b","f98b23","db4612"][i%3])
	for j in 3: board(0,1.35+j*.103,.493,1.29-j*.32,.115,.06,"552a21")
	for i in 10: board(-1.18,2.12+.103*i,-.52,.46,.102,.49,["8e402c","a84b2c","af5c38"][i%3])
	board(-1.18,3.15,-.52,.556,.112,.563,"5c372a")
	for x in [-1.2,1.2]:
		board(x,.43,.914,.374,.53,.397,PLANK)
		board(x,.73,.914,.33,.095,.267,IRON)
		board(x,.855,.914,.148,.162,.18,IRON)
		board(x+.056,.969,.914,.487,.084,.183,IRON)

func orchard():
	board(0,.26,.5,.65,.19,.41,PLANK)
	for side in [-1,1]:
		var trunk := landing+Vector3(side*1.46,0,-.58)
		part(trunk+Vector3.UP*.8,Vector3(.198,1.64,.2),PLANK,Vector3.ZERO,1)
		for j in 7:
			var angle := j*TAU/6.
			var bough := Vector3(cos(angle),0,sin(angle))*(.56 if j<6 else 0.)
			var center := trunk+bough+Vector3.UP*(1.75+.138*(j%3) if j<6 else 2.42)
			part(center,Vector3(1.21,1.03,1.18),["738238","9caa43","b5b541"][j%3],Vector3(0,angle,.22),2)
			for k in 5:
				var offset := Vector3(.51*cos(k*2.4),-.21+.115*k,.505*sin(k*2.4))
				part(center+offset,Vector3.ONE*.133,"cb3821" if k%2 else "ef8132",Vector3.ZERO,2)
		board(side*1.09,1.06,.85,.081,1.87,.081,PLANK)
	for i in 13:
		var paint := CREAM if i%2 else PAINT[1]
		var x := (i-6)*.2
		part(landing+Vector3(x,2.,.41),Vector3(.201,.061,1.83),paint,Vector3(.16,0,0))
		board(x,1.77,1.3,.201,.194,.056,paint)
	board(0,.453,.99,2.24,.592,.46,"976232")
	for i in 4:
		var x := (i-1.5)*.554
		board(x,.827,.99,.532,.168,.42,"cc9957")
		for j in 12:
			part(landing+Vector3(x+(j%4-1.5)*.121,.935,.87+.12*(j/4)),Vector3.ONE*.118,"dfa72b" if i%2 else "cb4522",Vector3.ZERO,2)

func bandstand():
	for y in [.25,.371,2.143,2.242]:
		part(landing+Vector3.UP*y,Vector3(3.99,.118,2.97),CREAM if y<.3 or y>2.2 else PAINT[2],Vector3.ZERO,1)
	for i in 8:
		var a := i*PI/4.+PI/8.
		var post := Vector3(1.795*cos(a),0,1.321*sin(a))
		board(post.x,1.253,post.z,.089,1.71,.089,CREAM)
		for y in [.57,1.93]: board(post.x,y,post.z,.163,.235,.163,"bd753e")
	for i in 6:
		var width := 4.-i*.589
		part(landing+Vector3.UP*(2.328+i*.1),Vector3(width,.113,width*.75),["943529","ae4533"][i%2],Vector3.ZERO,1)
	board(0,3.,0,.044,.476,.044,BRASS)
	board(.238,3.105,0,.444,.221,.039,PAINT[2])
	for i in 9:
		var x := (i-4)*.346
		var y := 1.79+.018*(i-4)*(i-4)
		board(x,(y+2.11)*.5,1.23,.018,2.11-y,.019,PLANK)
		part(landing+Vector3(x,y,1.23),Vector3(.11,.145,.11),"ffd86c",Vector3.ZERO,2)
	for side in [-1,1]:
		figure(landing+Vector3(.91*side,.43,.186),"942d23",CREAM,"be825b",1.02,false,"41251c")
		part(landing+Vector3(.91*side,.934,.47),Vector3(.435,.33,.425),"bd4428",Vector3.ZERO,1)
		for y in [.77,1.11]:
			part(landing+Vector3(.91*side,y,.47),Vector3(.454,.042,.438),CREAM,Vector3.ZERO,1)

func arrival():
	if cistern:
		preload("res://cistern.gd").carve(self,Vector3(7.13,0,-2.55),.81,town,cistern==2,false)
	var sleeves := []
	var feet := Vector3(0,.164,1.) if town==0 else (Vector3(0,.355,.56) if town==1 else Vector3(0,.43,.66))
	if town<2:
		for i in 13:
			board((i-6)*.274,.078,.58,.27,.17,1.5,"a06840" if i%2 else "b47b49")
	match town:
		0: forge()
		1: orchard()
		2: bandstand()
	figure(landing+feet,PAINT[town],CREAM,"b97a51",1.14,town==1,"442719",sleeves)
	wave_arm = sleeves[1]

func lamp(parent: Node3D,where: Vector3,reach: float,power: float):
	var light := OmniLight3D.new()
	light.position = where
	light.light_color = Color("ffb568")
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.55
	parent.add_child(light)

func build(city: int,coach_town := -1):
	supplier = coach_town
	town = city
	backdrop()
	position.x = 144.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887+city
	part(Vector3(0,-.112,-7),Vector3(56,.20,35),"c78b58")
	part(Vector3(0,-.047,0),Vector3(35,.094,1.94),"d9a674")
	for z in [-.45,.45]: part(Vector3(0,0,z),Vector3(34,.002,.079),"bd8755")
	preload("res://stage_country.gd").build(self)
	for i in 470:
		var x := rng.randf_range(-15.,12.)
		var z := rng.randf_range(-5.35,2.9)
		var p := Vector3(x,0,z)
		var size := rng.randf_range(.04,.52)
		if x< -10. or z>2.3: continue
		if x>1.6 and z< -1. and z> -4.7: continue
		if absf(z)<1.:
			part(p,Vector3(size*.29,.003,.025),"c99364")
		elif i%3:
			part(p,Vector3(size,size*.79,size*.89),["b2794d","dc985e","925c3c"][i%3],Vector3.ZERO,2)
		else:
			# The far side of the fence stays out of focus for the entire ride.
			var blades := 3 if z< -2. else 5
			for j in blades:
				var r := TAU*j/blades
				part(p+Vector3(cos(r),.65,sin(r))*size*.35,Vector3(.08,size,.078),["989245","b49b4b","85813d"][j%3],Vector3(.89,r,.13),2)
	for i in 10:
		var p := Vector3(-13.+i*2.49,0,rng.randf_range(-4.9,-1.88))
		var h := rng.randf_range(.71,2.32)
		if p.x>1.6: continue
		part(p+Vector3.UP*h*.5,Vector3(.166,h,.166),"627142",Vector3.ZERO,1)
		for side in [-1,1]:
			var arm := p+Vector3(0,h*(.54+side*.11),0)
			part(arm+Vector3.RIGHT*.142*side,Vector3(.112,.288,.112),"687942",Vector3(0,0,PI/2),1)
			part(arm+Vector3(.241*side,.155,0),Vector3(.133,.412,.133),"768448",Vector3.ZERO,1)
	for i in 10:
		var p := Vector3(i*2.-10,0,-1.33)
		part(p+Vector3.UP*.331,Vector3(.073,.702,.081),"805033",Vector3(0,0,.037*i-.16))
		if i==7 or i==9: continue
		for y in [.247,.523]: part(p+Vector3(.99,y,0),Vector3(2.09,.064,.04),"97613d")
	arrival()
	finish(true)
	assemble_stage()
	if supplier>=0:
		lamp(carriage,Vector3(.89,1.21,.84),3.9,1.05)
		lamp(carriage,Vector3(-.31,1.12,.68),1.45,.43)
		lamp(self,landing+Vector3(.44,1.87,2.27),4.6,2.0)
		lamp(self,Vector3(8.55,1.96,-.62),3.,.62)
	advance(0.)

func window_pose(i: int,clock: float) -> Transform3D:
	var time := clock-i*.45
	var amount := smoothstep(.25,1.2,time)*(1.-smoothstep(5.1,6.2,time))
	# Swing towards the open window, inside the jambs. A sideways
	# platform wave would put the hand through the wooden divider.
	var shoulder: Vector3 = waving[i][1]*Vector3(0,.5,0)
	var turn := Basis(Vector3.RIGHT,-amount*(1.68+.14*sin(time*6.)))
	return Transform3D(turn,shoulder-turn*shoulder)

func advance(delta: float,travel := -1.,pace := -1.):
	elapsed = minf(8.,travel*2./3. if travel>=0 else elapsed+delta)
	for i in waving.size():
		var pose := window_pose(i,elapsed)
		var arm: Array = waving[i]
		carriage.batches[1].set_instance_transform(arm[0],pose*arm[1])
		carriage.batches[2].set_instance_transform(arm[2],pose*arm[3])
	wave_hand(wave_arm,smoothstep(4.5,5.2,elapsed),elapsed)
	var t := elapsed/8.
	miles = travel if travel>=0 else 12.*t*t*(3.-2.*t)
	carriage.position.x = miles-6.
	for item in spokes:
		var tr: Transform3D = item[1]
		tr.basis = Basis(Vector3.BACK,-miles/AXLE)*tr.basis
		carriage.batches[0].set_instance_transform(item[0],tr)
	var weight := smoothstep(0.,.6,elapsed)*smoothstep(0.,.6,8.-elapsed)
	pose_team(smoothstep(0.,.5,pace) if travel>=0 else weight)

func pose_team(weight: float):
	for leg in legs:
		var hip: Vector3 = leg[0]
		var fore: int = leg[1]
		var phase := fposmod(miles/STRIDE+(.5 if leg[2]==fore else 0.)+leg[5]*.29,1.)
		# The planted hoof tracks the road for half a stride. The other
		# diagonal pair swings forward, folding at knee or hock.
		var reach := .25-phase if phase<.5 else .5*smoothstep(.5,1.,phase)-.25
		var foot := Vector3(hip.x+weight*STRIDE*reach,.073+weight*.135*sin(TAU*maxf(0.,phase-.5)),hip.z)
		var axis := foot-hip
		var segment := lerpf(.269,.305,weight)
		var knee := hip+axis*.5+Vector3(-axis.y,axis.x,0).normalized()*fore*sqrt(maxf(0.,segment*segment-axis.length_squared()*.25))
		var points := [hip,knee,foot]
		for i in 2:
			var a: Vector3 = points[i]
			var b: Vector3 = points[i+1]
			var d := b-a
			var w := .087 if i==0 else .062
			var basis := Basis(Vector3.BACK,atan2(-d.x,d.y)).scaled_local(Vector3(w,d.length(),w))
			carriage.batches[1].set_instance_transform(leg[3]+i,Transform3D(basis,(a+b)*.5))
		carriage.batches[1].set_instance_transform(leg[3]+2,Transform3D(Basis.from_scale(Vector3(.109,.085,.082)),foot+Vector3(.015,-.03,0)))
		carriage.batches[2].set_instance_transform(leg[4],Transform3D(Basis.from_scale(Vector3(.09,.098,.086)),knee))
