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

func assemble_stage():
	var paint: String = PAINT[town]
	for side in [-1,1]:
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
		carriage.part(Vector3(.563,1.17,z*1.088),Vector3(.052,.06,.102),IRON)
		carriage.part(Vector3(.563,1.17,z*1.19),Vector3(.097,.142,.104),BRASS)
		carriage.part(Vector3(.563,1.17,z*1.19),Vector3(.105,.086,.109),"ffe3a1")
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
	for i in 3:
		carriage.figure(Vector3((i-1)*.37,.735,.152),["734638","355460","8f301c"][i],["dbb980","412c22","dfb488"][i],"bf875f",.508,false,"41281b")
	team(-.238,"59362a")
	team(.238,"a65328")
	add_child(carriage)
	carriage.finish(true)
	var carving := SphereMesh.new()
	carving.rings = 6
	carving.radial_segments = 14
	carving.material = carriage.batches[2].mesh.surface_get_material(0)
	carriage.batches[2].mesh = round_mesh(carving)

func backdrop():
	var sky := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(140,36)
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color("ffd8ae")
	panel.material = haze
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

func build(city: int):
	town = city
	backdrop()
	position.x = 144.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887+city
	part(Vector3(0,-.112,-7),Vector3(56,.20,35),"c78b58")
	part(Vector3(0,-.047,0),Vector3(35,.094,1.94),"d9a674")
	for z in [-.45,.45]: part(Vector3(0,0,z),Vector3(34,.002,.079),"bd8755")
	for i in 36:
		var p := Vector3(rng.randf_range(-25,20),0,rng.randf_range(-17,-8))
		var h := rng.randf_range(1.4,6.7)
		var w := rng.randf_range(1.6,5.1)
		for k in 5:
			part(p+Vector3.UP*h*(.1+.2*k),Vector3(w*(1.1-.12*k),h*.212,w*.855),["a75b3e","bb6545","bb734f","b96041","d18451"][k],Vector3(0,.29+.05*k,0),1)
	for i in 600:
		var x := rng.randf_range(-15.,12.)
		var z := rng.randf_range(-7.,2.9)
		var p := Vector3(x,0,z)
		var size := rng.randf_range(.04,.52)
		if absf(z)<1.:
			part(p,Vector3(size*.29,.003,.025),"c99364",Vector3.ZERO,2)
		elif i%3:
			part(p,Vector3(size,size*.79,size*.89),["b2794d","dc985e","925c3c"][i%3],Vector3.ZERO,2)
		else:
			for j in 7:
				var r := TAU*j/7
				part(p+Vector3(cos(r),.65,sin(r))*size*.35,Vector3(.08,size,.078),["989245","b49b4b","85813d"][j%3],Vector3(.89,r,.13),2)
	for i in 10:
		var p := Vector3(-13.+i*2.49,0,rng.randf_range(-4.9,-1.88))
		var h := rng.randf_range(.71,2.32)
		part(p+Vector3.UP*h*.5,Vector3(.166,h,.166),"627142",Vector3.ZERO,1)
		for side in [-1,1]:
			var arm := p+Vector3(0,h*(.54+side*.11),0)
			part(arm+Vector3.RIGHT*.142*side,Vector3(.112,.288,.112),"687942",Vector3(0,0,PI/2),1)
			part(arm+Vector3(.241*side,.155,0),Vector3(.133,.412,.133),"768448",Vector3.ZERO,1)
	for i in 10:
		var p := Vector3(i*2.-10,0,-1.33)
		part(p+Vector3.UP*.331,Vector3(.073,.702,.081),"805033",Vector3(0,0,.037*i-.16))
		for y in [.247,.523]: part(p+Vector3(.99,y,0),Vector3(2.09,.064,.04),"97613d")
	finish()
	assemble_stage()
	advance(0.)

func advance(delta: float):
	elapsed = minf(8.,elapsed+delta)
	var t := elapsed/8.
	miles = 12.*t*t*(3.-2.*t)
	carriage.position.x = miles-6.
	for item in spokes:
		var tr: Transform3D = item[1]
		tr.basis = Basis(Vector3.BACK,-miles/AXLE)*tr.basis
		carriage.batches[0].set_instance_transform(item[0],tr)
	var weight := smoothstep(0.,.6,elapsed)*smoothstep(0.,.6,8.-elapsed)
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
