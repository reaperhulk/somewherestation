extends "res://model.gd"

const SQUARE := Vector3(0,2.25,-15.)
const TRIM := "ffe0b2"

func courtyard():
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flora := preload("res://flora.gd").new()
	flora.rng.seed = 1890
	for j in 17:
		for i in 33:
			var x := (i-16)*.5
			var z := (j-8)*.5
			var path := minf(absf(x),absf(z-1.89+.23*cos(x*1.5)))
			var sun := Color("fac582").lerp(Color("d88e58"),smoothstep(.23,1.,path))
			var shade := smoothstep(2.,3.3,-z)
			tool.set_color(sun.lerp(Color("9c5436"),shade*.67).srgb_to_linear())
			tool.add_vertex(SQUARE+Vector3(x,0,z))
			if i and j:
				for k in [-34,-33,0,-34,0,-1]: tool.add_index(j*33+i+k)
	tool.generate_normals()
	var top := MeshInstance3D.new()
	top.mesh = tool.commit()
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sand.gdshader")
	paint.set_shader_parameter("grain",noise_texture())
	paint.set_shader_parameter("grit_tex",preload("res://art/grit.png"))
	paint.set_shader_parameter("sediment",preload("res://art/silt.png"))
	top.material_override = paint
	add_child(top)
	for i in 190:
		var x := flora.rng.randf_range(-7.8,7.8)
		var z := flora.rng.randf_range(-3.8,3.8)
		if absf(x)<6. and z> -2. and (z<2.38 or absf(x)<1.66): continue
		# Leave the post office pad clear, including the writer’s step.
		if x< -6. and z>-.65 and z<1.55: x = -7.74
		var r := flora.rng.randf_range(.22,.85)
		# Keep the approach clear through the buffer stop. Shift brush
		# without resampling, so later plants retain their seeded poses.
		if x< -6.15 and z>.55 and z<2.4: z = 2.5+.29*(z-.55)
		if x>6.11 and z>1.08 and z<2.41: z = 2.54+.26*(z-1.08)
		# Leave the infirmary gallery and its steps clear of sagebrush.
		if absf(x-4.)<1.69 and z< -1.95 and z> -3.44: z = -3.44
		flora.plant(SQUARE+Vector3(x,-.035,z),r,r,[2,3,5,4][i%4])
	add_child(flora)
	flora.upload()

func shelf():
	# Match the stacked stain, brass bead and varnished base of the valley.
	for trim in [[-2.11,.35,8.4,"452620"],[-2.225,.10,8.4,"71381e"],[-1.99,.048,8.315,"ca864a"],[-1.92,.09,8.115,"a66532"]]:
		part(Vector3(0,trim[0],-15.),Vector3(16.+2.*(trim[2]-8.),trim[1],trim[2]),trim[3])
	for layer in 7:
		part(Vector3(0,-1.61+.59*layer,-15.),Vector3(16.-.14*(layer%3),.6,8.-.08*(layer%3)),["9b5334","b9663c","cb7143"][layer%3])
	courtyard()
	var ridge := preload("res://mesas.gd").new()
	ridge.mesh = ridge.cast([[-6.48,-17.41,1.42,1.26,3.17,16],[6.92,-16.39,.92,1.71,2.54,16],[-1.03,-17.92,2.57,.85,3.88,20]])
	ridge.position.y = SQUARE.y
	add_child(ridge)
	# The short station stair climbs between the two original mesas.
	part(Vector3(-.66,.148,-8.77),Vector3(1.9,.42,.6),"ba7846",Vector3.ZERO,0,DECKING,21)
	for i in 11:
		var y := .36+(SQUARE.y-.36)*(i+1)/11.
		part(Vector3(-.66,y*.5,-8.98-i*.11),Vector3(1.58,y,.115),"995531")
		part(Vector3(-.66,y,-8.98-i*.11),Vector3(1.64,.044,.128),"eab877")
		if i%5==0:
			for side in [-1,1]: part(Vector3(-.66+.806*side,y+.294,-8.98-i*.11),Vector3(.072,.62,.072),WOOD)
	part(Vector3(-.66,2.08,-10.53),Vector3(1.64,.34,1.),"ae6d3d",Vector3.ZERO,0,DECKING,10)
	for side in [-1,1]:
		part(Vector3(-.66+.806*side,2.,-9.53),Vector3(.092,.085,2.1),WOOD,Vector3(1.,0,0))
		var p := SQUARE+Vector3(side*5.22,0,2.72)
		for j in 4:
			part(p+Vector3(j*.73-side,.38,0),Vector3(.105,.8,.105),WOOD)
		for y in [.26,.57]: part(p+Vector3(1.1-side,y,0),Vector3(2.28,.098,.075),"b47446")
	finish()

var inlays := []
var lantern: OmniLight3D
const ENAMEL := ["e75632","ffe5a6","29cfca"]
var angles := [0.,0.,0.]

func balcony():
	# Hang the eight settings from the two back uprights. The three
	# heights let a player read the tune without distinguishing hues.
	var center := SQUARE+Vector3(0,1.65,-1.31)
	part(center,Vector3(2.8,.313,.107),"163c39")
	for side in [-1,1]:
		part(center+Vector3(0,side*.153,0),Vector3(2.83,.037,.15),TRIM)
		part(center+Vector3(0,side*.119,.055),Vector3(2.8,.012,.007),BRASS,Vector3.ZERO,5)
		var p := center+Vector3(side*1.37,-.13,.32)
		part(p+Vector3.UP*.4,Vector3(.025,.43,.025),IRON)
		part(p+Vector3.UP*.19,Vector3(.31,.121,.31),IRON,Vector3.ZERO,0,9)
		part(p,Vector3(.181,.27,.181),"ffcc77",Vector3.ZERO,4)
		part(p-Vector3.UP*.15,Vector3(.229,.055,.229),BRASS)
		part(p-Vector3.UP*.204,Vector3.ONE*.079,BRASS,Vector3.ZERO,2)
	for i in 8:
		var socket := center+Vector3((i-3.5)*.29,0,.062)
		part(socket,Vector3(.156,.156,.014),BRASS,Vector3(0,0,PI/4),5,0)
		var slot: int = groups[5].size()
		part(socket+Vector3.BACK*.011,Vector3(.1,.1,.012),IRON,Vector3(0,0,PI/4),5)
		inlays.append([slot,groups[5][slot][0]])
	# One shadowless fill shared by both lanterns.
	lantern = OmniLight3D.new()
	lantern.position = SQUARE+Vector3(0,1.76,.92)
	lantern.omni_range = 2.6
	lantern.distance_fade_enabled = true
	lantern.distance_fade_begin = 6.
	lantern.distance_fade_length = 4.
	lantern.light_color = Color("ffc27a")
	add_child(lantern)

func enamel(i: int, voice: int):
	var tile: Transform3D = inlays[i][1]
	if voice>=0: tile.origin.y += (voice-1)*.034
	var batch: MultiMesh = batches[5]
	batch.set_instance_transform(inlays[i][0],tile)
	batch.set_instance_color(inlays[i][0],linear_paint(ENAMEL[voice] if voice>=0 else IRON))

func display_score(parts: Array):
	for i in inlays.size(): enamel(i,parts[i] if parts.size()==8 else -1)

var visitors := [-1,-1]

func guest(i: int):
	var a := SQUARE+Vector3(-.49 if i==0 else .49,.39,-.48)
	var coat := "216b68" if i==0 else "425996"
	var hair := "2c1912" if i==0 else "765544"
	var sleeve: int = groups[1].size()+1
	var hands: int = groups[2].size()
	figure(a,coat,"bb8542" if i==0 else "f4dea8","b5724c" if i==0 else "e6af7e",1.,true,hair,null,true)
	tailor(a,1.,hair,i*2)
	var pieces := []
	for side in 2:
		var hand := Vector3((side*2-1)*.074,.695,.169)
		if i==1: hand = Vector3(-.255+.18*side,.686+.025*side,.166)
		var shoulder := Vector3((2*side-1)*.14,.644,0)
		var axis := hand-shoulder
		var arm := Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(.09,axis.length(),.09)),a+shoulder.lerp(hand,.5))
		groups[1][sleeve+side*2][0] = arm
		groups[2][hands+side][0].origin = a+hand
		pieces.append([1,sleeve+side*2,arm])
		pieces.append([2,hands+side,groups[2][hands+side][0]])
	var first: int = groups[5].size()
	var mouth := a+Vector3(0,.72,.128)
	if i==0:
		part(mouth,Vector3(.183,.047,.059),IRON,Vector3.ZERO,5)
		for h in [-.018,.018]: part(mouth+Vector3.UP*h,Vector3(.19,.012,.065),BRASS,Vector3.ZERO,5)
	else:
		var tilt := Vector3(0,0,.14)
		part(mouth+Vector3(-.167,-.023,0),Vector3(.516,.031,.034),"57311c",tilt,5)
		for j in 6:
			part(mouth+Vector3(.062-j*.092,.009-j*.013,0),Vector3(.014,.038,.041),BRASS,tilt,5)
	for j in range(first,groups[5].size()): pieces.append([5,j,groups[5][j][0]])
	visitors[i] = brass.size()
	players_at.append(a+Vector3.UP*.644)
	angles.append(0.)
	brass.append(pieces)

func populate(stage: int, waiting: int, lineup: int):
	street_details = true
	bandstand(stage>0,waiting==1)
	if players_at:
		horns = Cornet.new()
		add_child(horns)
		horns.build(players_at)
	for i in 2:
		if lineup & (1<<i): guest(i)
	if stage>=2 or (stage==1 and waiting): spring(stage>=2,waiting==1)
	if stage>=3 or (stage==2 and waiting): clinic(stage>=3 or waiting==1,stage>=3 or waiting==2)
	finish(true)
	if fountain: watch_pool(fountain.position+Vector3.UP*.415)

var players_at := []
var brass := []

const Cornet = preload("res://cornet.gd")
var horns: Cornet
var elbows := []
var pistons := []
var fingering := [0,0,0]

static func segment(start: Vector3, finish: Vector3, width: float) -> Transform3D:
	var span := finish-start
	var axis := Basis(Quaternion(Vector3.UP,span.normalized()))
	return Transform3D(axis.scaled_local(Vector3(width,span.length()+.02,width)),(start+finish)*.5)

# Two equal links meet on a circle perpendicular to shoulder–wrist.
# Use a relaxed outward bend and keep both shoulders fixed to the coat.
static func joint(shoulder: Vector3, wrist: Vector3, side: float) -> Vector3:
	var span := wrist-shoulder
	var bend := Vector3(side*.51,-1.,0.).slide(span.normalized()).normalized()
	return (shoulder+wrist)*.5+bend*sqrt(maxf(0.,.215*.215-span.length_squared()*.25))

func conduct(i: int, angle: float, note := -1):
	var keys := Cornet.fingering(note)
	var resident := i<3
	if angles[i]==angle and (not resident or fingering[i]==keys): return
	var pivot: Vector3 = players_at[i]
	var motion := Transform3D(Basis(Vector3.RIGHT,angle),pivot)
	motion.origin -= motion.basis*pivot
	if angles[i]!=angle:
		angles[i] = angle
		for item in brass[i]:
			batches[item[0]].set_instance_transform(item[1],motion*item[2])
		if resident:
			horns.multimesh.set_instance_transform(i,Transform3D(motion.basis,pivot-motion.basis*Cornet.MOUTH))
			for arm in elbows[i]:
				var wrist: Vector3 = motion*arm[1]
				var elbow := joint(arm[0],wrist,arm[2])
				batches[1].set_instance_transform(arm[3],segment(arm[0],elbow,.101))
				batches[1].set_instance_transform(arm[4],segment(elbow,wrist,.084))
				batches[2].set_instance_transform(arm[5],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.096),elbow))
	if not resident: return
	fingering[i] = keys
	for j in 3:
		var drop := Vector3.DOWN*(.019 if keys&(1<<j) else 0.)
		for item in pistons[i][j]:
			batches[item[0]].set_instance_transform(item[1],motion*item[2].translated(drop))

func musician(a: Vector3, i: int):
	var skin: String = ["bb754c","d69a64","9c5839"][i]
	var hair: String = ["40241b","4b2f20","271717"][i]
	var red: String = ["942620","ae2922","8c1c21"][i]
	var sleeve: int = groups[1].size()+1
	var hands: int = groups[2].size()
	figure(a,red,"241b1a",skin,1.,false,hair,null,true)
	# Braid, piping and a pinned rosette on each cap.
	for trim in [[.901,.046,.231,"962421"],[.879,.009,.236,BRASS],[.926,.008,.231,BRASS]]:
		part(a+Vector3.UP*trim[0],Vector3(trim[2],trim[1],trim[2]),trim[3],Vector3.ZERO,1)
	part(a+Vector3(0,.918,.118),Vector3(.047,.047,.009),BRASS,Vector3(0,0,.785),5)
	for side in [-1,1]:
		part(a+Vector3(.122*side,.675,0),Vector3(.093,.027,.14),"ffc568",Vector3(0,0,-side*.165),5)
		part(a+Vector3(.037*side,.67,.109),Vector3(.064,.064,.014),TRIM,Vector3(0,side*.24,.54*side),5)
		if i==1:
			part(a+Vector3(.027*side,.752,.106),Vector3(.063,.022,.026),hair,Vector3(0,.17*side,-.19*side),2)
		for n in 4:
			part(a+Vector3(.046*side,.445+n*.054,.111),Vector3(.017,.017,.008),BRASS,Vector3.ZERO,5)
		part(a+Vector3(.134*side,.225,0),Vector3(.009,.349,.022),"cc9438",Vector3.ZERO,5)
	var arms := []
	var pieces := []
	for j in 2:
		var side := j*2.-1.
		var wrist := a+(Vector3(-.065,.734,.282) if j==0 else Vector3(.061,.64,.242))
		var shoulder := a+Vector3(side*.138,.635,0)
		var elbow := joint(shoulder,wrist,side)
		groups[1][sleeve+j*2][0] = segment(shoulder,elbow,.101)
		var lower_arm: int = groups[1].size()
		part(elbow,Vector3.ONE,red,Vector3.ZERO,1)
		groups[1][lower_arm][0] = segment(elbow,wrist,.084)
		arms.append([shoulder,wrist,side,sleeve+j*2,lower_arm,groups[2].size()])
		part(elbow,Vector3.ONE*.096,red,Vector3.ZERO,2)
		var palm := Transform3D(Basis.IDENTITY.scaled(Vector3(.076,.079,.121)),wrist)
		groups[2][hands+j][0] = palm
		pieces.append([2,hands+j,palm])
	elbows.append(arms)
	var buttons := []
	for j in 3:
		var valve := a+Vector3(0,.657,.236+j*.046)
		var barrel: int = groups[1].size()
		part(valve,Vector3(.036,.166,.036),"b37027",Vector3.ZERO,1,2)
		pieces.append([1,barrel,groups[1][barrel][0]])
		var cap: int = groups[5].size()
		part(valve+Vector3.UP*.081,Vector3(.041,.012,.041),BRASS,Vector3.ZERO,5)
		pieces.append([5,cap,groups[5][cap][0]])
		var pin: int = groups[5].size()
		part(valve+Vector3.UP*.097,Vector3(.012,.035,.012),IRON,Vector3.ZERO,5)
		part(valve+Vector3.UP*.113,Vector3(.033,.009,.033),"ffe3ab",Vector3.ZERO,5)
		var finger: int = groups[2].size()
		part(valve+Vector3(-.028,.125,0),Vector3(.083,.025,.025),skin,Vector3(0,0,.15),2)
		buttons.append([[5,pin,groups[5][pin][0]],[5,pin+1,groups[5][pin+1][0]],[2,finger,groups[2][finger][0]]])
	pistons.append(buttons)
	players_at.append(a+Cornet.MOUTH)
	brass.append(pieces)

func lower():
	for i in brass.size(): conduct(i,0.)

func bandstand(ready: bool, players: bool):
	var p := SQUARE
	part(p+Vector3.UP*.164,Vector3(3.46,.33,3.46),"965634",Vector3.ZERO,1)
	part(p+Vector3.UP*.342,Vector3(3.62,.079,3.62),"daa468",Vector3.ZERO,1)
	part(p+Vector3(0,.085,1.79),Vector3(1.45,.17,.412),WOOD)
	for i in 8:
		if i in [5,6]: continue
		var leg := p+Vector3(1.55,0,0).rotated(Vector3.UP,(i+.5)*PI/4)
		part(leg+Vector3.UP*1.29,Vector3(.103,1.91,.103),TRIM,Vector3.ZERO,1)
		part(leg+Vector3.UP*.58,Vector3(.162,.46,.162),GREEN,Vector3.ZERO,1)
	if ready:
		balcony()
		part(p+Vector3.UP*2.2,Vector3(3.93,.18,3.93),TRIM,Vector3.ZERO,1)
		# Shallow rolled roof, with a low vent below the later theatre bell.
		part(p+Vector3.UP*2.638,Vector3(4.,.712,4.),"23625f",Vector3.ZERO,1,9)
		part(p+Vector3.UP*3.017,Vector3(.453,.061,.453),BRASS,Vector3.ZERO,1)
	for i in 3:
		var a := p+Vector3((i-1)*.86,.39,.37 if i==1 else .01)
		if ready or players:
			musician(a,i)
		if ready or not players:
			var panel := a+Vector3(0,.483,.71)
			var slope := Basis(Vector3.RIGHT,.33)
			for edge in [-1,1]:
				part(panel+slope*Vector3(0,edge*.091,.018),Vector3(.323,.009,.006),BRASS,Vector3(.33,0,0),5)
			part(panel+slope*Vector3(0,0,.019),Vector3(.071,.071,.007),BRASS,Vector3(.33,0,PI/4),5)
			part(a+Vector3(0,.235,.71),Vector3(.034,.47,.034),IRON)
			part(a+Vector3(0,.483,.71),Vector3(.37,.237,.032),WOOD,Vector3(.33,0,0))
			part(a+Vector3(0,.51,.686),Vector3(.299,.224,.012),TRIM,Vector3(.33,0,0),5)

var fountain: MeshInstance3D
var brothers := []

func watch_pool(target: Vector3, ramon := 0., brother := 0.):
	for i in brothers.size():
		brothers[i].watch(batches,target,ramon if i==0 else brother)

func spring(done: bool, people: bool):
	fountain = preload("res://fountain.gd").new()
	fountain.build(done,done or people)
	add_child(fountain)
	var p := fountain.position
	for h in [0.,.26]: part(p+Vector3.UP*(.065+h),Vector3(2.37,.13,2.37),"c68a5d",Vector3.ZERO,1)
	part(p+Vector3.UP*.19,Vector3(2.14,.28,2.14),"b36e48",Vector3.ZERO,1)
	part(p+Vector3.UP*.379,Vector3(2.08,.035,2.08),"439893" if done else "78482e",Vector3.ZERO,1)
	if done or people:
		part(p+Vector3.UP*.83,Vector3(.29,1.,.29),TRIM,Vector3.ZERO,1)
		part(p+Vector3.UP*1.32,Vector3(.83,.29,.83),"daac76",Vector3.ZERO,1,21)
		part(p+Vector3.UP*1.6,Vector3.ONE*.29,BRASS,Vector3.ZERO,2)
		for side in [-1,1]:
			var worker := preload("res://diaz.gd").new()
			worker.build(self,p+Vector3(side*1.348,0,.562),side)
			brothers.append(worker)
	if not done and not people:
		for i in 4: part(p+Vector3(0,.102+.19*(i/2),1.42+.183*(i%2)),Vector3(.18,1.56,.18),IRON,Vector3(0,0,PI/2),1)

func clinic(people: bool, goods: bool):
	var p := SQUARE+Vector3(4.,0,-.31)
	part(p+Vector3.UP*1.13,Vector3(3.44,2.26,2.76),"ecb673")
	part(p+Vector3.UP*2.33,Vector3(3.65,.21,2.98),TRIM)
	part(p+Vector3.UP*2.445,Vector3(3.28,.029,2.64),"bc7551")
	part(p+Vector3(0,.09,1.69),Vector3(1.2,.18,.63),"945237")
	part(p+Vector3(0,1.79,1.42),Vector3(1.05,.14,.18),WOOD)
	part(p+Vector3(.261,.84,1.46),Vector3.ONE*.076,BRASS,Vector3.ZERO,2)
	for side in [-1,1]:
		part(p+Vector3(side*1.64,1.07,1.388),Vector3(.139,2.14,.101),TRIM)
	for i in 8: part(p+Vector3((i-3.5)*.43,2.09,1.48),Vector3(.143,.39,.143),WOOD,Vector3(PI/2,0,0),1)
	part(p+Vector3(0,.85,1.405),Vector3(.77,1.7,.09),GREEN)
	for side in [-1,1]:
		part(p+Vector3(side*.421,.94,1.426),Vector3(.073,1.54,.108),WOOD)
		part(p+Vector3(side*.154,.539,1.46),Vector3(.244,.51,.024),"38675d")
		var pane := p+Vector3(side*1.067,1.11,1.402)
		part(pane+Vector3(0,-.604,.048),Vector3(.842,.084,.195),WOOD)
		part(pane+Vector3(0,.61,.036),Vector3(.826,.086,.124),WOOD)
		part(pane,Vector3(.65,1.07,.052),"23404a",Vector3.ZERO,5,15)
		for x in [-.34,0,.34]: part(pane+Vector3(x,0,.033),Vector3(.048,1.14,.05),TRIM)
		for y in [-.54,0,.54]: part(pane+Vector3(0,y,.033),Vector3(.74,.054,.05),TRIM)
	# Painted porcelain on the door, repeated on the medicine cases.
	part(p+Vector3(0,1.29,1.475),Vector3(.39,.031,.39),TRIM,Vector3(PI/2,0,0),1)
	for w in [.065,.256]:
		part(p+Vector3(0,1.29,1.499),Vector3(w,.01664/w,.011),"245987",Vector3.ZERO,5)
	part(p+Vector3(0,.871,1.461),Vector3(.721,.055,.032),"38675d")
	if people: figure(p+Vector3(-.41,.18,1.804),"efe1cb","fbdfad","c58e63",1.06,true,"251d16")
	if goods:
		for i in 3:
			var box := p+Vector3(.84+(i%2)*.5,.19+(i/2)*.39,1.75)
			part(box,Vector3(.462,.374,.45),"fff2cb")
			for w in [.063,.235]: part(box+Vector3(0,0,.23),Vector3(w,.015/w,.012),"245987",Vector3.ZERO,5)
