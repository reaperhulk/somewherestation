extends "res://flatcar.gd"

const VALVE := Vector3(1.36,1.39,.342)
var stage_town := -1
var metered := false
var destination := -1
var spokes := []
var turn := 0.
var centers := []

var founders := []
var enamel: MeshInstance3D
var motion := []
var pump_title := ""
var gate_crew := -1
var brigade := -1
var honors := []
var reel := false

func build(amount: int,town: int,measured: bool,owners := []):
	founders = owners.duplicate()
	count = amount
	destination = town
	metered = measured
	deck(LIVERY[town])
	# Two rows of seven. Center the final odd barrel on the wagon.
	var rows := (amount+1)/2
	for i in amount:
		var z := 0. if i==amount-1 and amount%2 else (.206 if i%2 else -.206)
		var p := Vector3(-.215+(i/2-(rows-1)*.5)*.368,.87,z)
		centers.append(p)
		if stage_town>=0:
			var color: String = LIVERY[town if i==0 else stage_town]
			part(p+Vector3.UP*.48,Vector3(.301,.013,.301),color,Vector3.ZERO,1)
			part(p+Vector3.UP*.49,Vector3(.165,.009,.035),"fff1ba")
		cask(p+Vector3.UP*.238,.347,.476,["c4884e","a46938","ba743c"][i%3],.43*i)
	# Hand pump and discharge line. The red valve is fitted only on
	# measured orders. Animate its spokes inside the existing box batch.
	part(Vector3(1.36,1.119,0),Vector3(.164,.5,.164),"975125",Vector3.ZERO,1,2)
	for y in [.91,1.285,1.357]:
		part(Vector3(1.36,y,0),Vector3(.206,.042,.206),BRASS,Vector3.ZERO,1)
	part(Vector3(1.36,1.18,-.192),Vector3(.069,.343,.069),"b36733",Vector3(PI/2,0,0),1,2)
	if measured:
		part(Vector3(1.36,1.39,.162),Vector3(.06,.4,.06),BRASS,Vector3(PI/2,0,0),1)
		for k in 16:
			var angle := TAU*k/16
			var radial := Vector3(cos(angle),sin(angle),0)
			part(VALVE+radial*.166,Vector3(.023,.069,.028),"bd341c",Vector3(0,0,angle),0,2)
		for k in 3:
			part(VALVE,Vector3(.018,.317,.018),"bd341c",Vector3(0,0,PI*k/3),0,2)
			spokes.append([groups[0].size()-1,groups[0].back()[0]])
		part(VALVE+Vector3.BACK*.02,Vector3(.069,.051,.069),BRASS,Vector3(PI/2,0,0),1)
	reel = brigade>=0 and not founders and count<=4
	if reel: brigade_frame()
	running_parts()
	for p in centers:
		part(p+Vector3(.067, .482,0),Vector3(.054,.015,.054),BRASS,Vector3.ZERO,1)
	if founders: fit_pump()
	if gate_crew>=0: mark_gate()
	if brigade>=0: fit_brigade()
	finish(true)

func place(line: Curve3D,offset: float,seconds: float,van: Transform3D):
	super.place(line,offset,seconds,van)
	if not metered: return
	var angle := TAU*smoothstep(0.,2.6,seconds)
	if angle==turn: return
	turn = angle
	if motion and not reduced: stroke(angle)
	for spoke in spokes:
		var tr: Transform3D = spoke[1]
		tr.basis = Basis(Vector3.BACK,angle)*tr.basis
		batches[0].set_instance_transform(spoke[0],tr)

# The founders' portable pump occupies the two unused ends of the deck.
# Its crosshead and crank share the existing batches with the handwheel.
const THROW := .093
const LINK := .384
const PIN := Vector3(1.36,1.39,.386)

func fit_pump():
	assert(metered and count==(2 if founders[0]==founders[1] else 1))
	pump_title = "Guild" if count==2 else "Co-op"
	var left: String = LIVERY[founders[0]]
	var right: String = LIVERY[founders[1]]
	for side in [-1,1]:
		part(Vector3(-.185,1.053,side*.508),Vector3(.902,.294,.044),BRASS)
		part(Vector3(-.185,1.053,side*.533),Vector3(.87,.262,.012),"192e35")
		for i in 2:
			var x := -.185+(i-.5)*.522
			part(Vector3(x,1.053,side*.543),Vector3(.25,.014,.25),BRASS,Vector3(PI/2,0,0),1)
		for i in count:
			part(Vector3(-.185+(i-.5*(count-1))*.071,1.053,side*.544),Vector3(.033,.155,.012),"ffdf89")
		for y in [.974,1.132]:
			part(Vector3(-.185,y,side*.544),Vector3(.059+.072*(count-1),.018,.012),"ffdf89")
	# Brass hoops and a capped air vessel on a cast foot.
	var foot := Vector3(-1.049,0,0)
	part(foot+Vector3.UP*.925,Vector3(.63,.11,.61),IRON)
	for ring in [[1.202,.412,.457,left],[.992,.49,.052,BRASS],[1.083,.43,.025,BRASS],[1.345,.43,.026,BRASS],[1.426,.446,.05,BRASS],[1.477,.34,.053,left],[1.515,.198,.031,BRASS],[1.564,.097,.07,IRON],[1.611,.143,.027,BRASS]]:
		part(foot+Vector3.UP*ring[0],Vector3(ring[1],ring[2],ring[1]),ring[3],Vector3.ZERO,1,2)
	for side in [-1,1]:
		part(Vector3(.568,1.094,side*.252),Vector3(.227,.44,.102),IRON)
		part(Vector3(.568,1.304,side*.252),Vector3(.313,.054,.296),BRASS)
		part(Vector3(.568,1.39,side*.34),Vector3(.226,.336,.226),right,Vector3(0,0,PI/2),1,2)
		for x in [.417,.719]:
			part(Vector3(x,1.39,side*.34),Vector3(.251,.04,.251),BRASS,Vector3(0,0,PI/2),1)
	# Return pipe to the pressure vessel runs along the platform side.
	part(Vector3(-.336,1.39,-.34),Vector3(.067,1.49,.067),"cf7a44",Vector3(0,0,PI/2),1,2)
	part(Vector3(-1.049,1.39,-.253),Vector3(.067,.211,.067),"cf7a44",Vector3(PI/2,0,0),1,2)
	# One rod couples the valve wheel to the outboard piston.
	for paint in [BRASS,"635142",BRASS,BRASS]:
		motion.append(groups[0].size())
		part(Vector3.ZERO,Vector3.ONE,paint,Vector3.ZERO,0,2)
	stroke(0.)
	crests()

func pose(index: int,a: Vector3,b: Vector3,width: float):
	var v := b-a
	var basis := Basis(Vector3.BACK,atan2(v.y,v.x)).scaled_local(Vector3(v.length(),width,width))
	var tr := Transform3D(basis,(a+b)*.5)
	if batches: batches[0].set_instance_transform(motion[index],tr)
	else: groups[0][motion[index]][0] = tr

func crank_pin(angle: float) -> Vector3:
	return PIN+Vector3(-sin(angle),cos(angle),0)*THROW

func crosshead(pin: Vector3) -> Vector3:
	var slide := PIN
	slide.x = pin.x-sqrt(LINK*LINK-pow(pin.y-PIN.y,2))
	return slide

func stroke(angle: float):
	var pin := crank_pin(angle)
	var slide := crosshead(pin)
	pose(0,Vector3(.71,1.39,.34),slide-Vector3.BACK*.046,.049)
	pose(1,slide,pin,.033)
	pose(2,slide-Vector3.BACK*.065,slide+Vector3.BACK*.035,.063)
	pose(3,pin-Vector3.BACK*.052,pin+Vector3.BACK*.037,.046)

func select_detail(depth: float,pixels: float):
	var was_small := reduced
	super.select_detail(depth,pixels)
	if enamel and was_small!=reduced:
		enamel.visible = not reduced
		if not reduced: stroke(turn)

# Crop both brass medallions from the charter artwork in one unshadowed draw.
func crests():
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		tool.set_normal(Vector3.BACK*side)
		for i in 2:
			var center := Vector2(224,150+300*founders[i])
			for k in 24:
				for j in [-1,k,k+1]:
					var r := Vector2.ZERO if j<0 else Vector2.from_angle(TAU*j/24)
					tool.set_uv((center+106.*r)/Vector2(600,900))
					tool.add_vertex(Vector3(-.185+side*((i-.5)*.522+r.x*.115),1.053-r.y*.115,side*.552))
	enamel = MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://art/charter_silk.svg")
	paint.roughness = .73
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission = Color.WHITE
	paint.emission_energy_multiplier = .055
	enamel.mesh = tool.commit()
	enamel.material_override = paint
	enamel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(enamel)

# Night irrigation signs occupy the gap between the two centre stakes.
# All parts join the existing close-range box batch.
func mark_gate():
	for sign in [-1,1]:
		var p := Vector3(-.185,1.055,.518*sign)
		var face: Vector3 = Vector3.BACK*sign
		part(p,Vector3(.72,.285,.052),IRON)
		part(p+face*.029,Vector3(.697,.265,.009),BRASS)
		part(p+face*.036,Vector3(.674,.242,.008),LIVERY[gate_crew])
		for side in [-1,1]:
			for edge in [-1,1]:
				part(p+Vector3(side*.308,edge*.093,.042*sign),Vector3(.016,.016,.009),BRASS)
		var ivory := "ffedb7"
		var centre: Vector3 = p+face*.044
		for side in [-1,1]:
			match gate_crew:
				0: # Twin sluices
					var x: Vector3 = centre+Vector3.RIGHT*side*.101
					part(x,Vector3(.03,.16,.007),ivory)
					for k in [-1,1]:
						part(x+Vector3(.028*k,-.052,.003*sign),Vector3(.102,.027,.008),ivory,Vector3(0,0,.77*k))
				1: # Two channels leaving one inlet
					part(centre+Vector3(side*.086,-.018,0),Vector3(.218,.031,.008),ivory,Vector3(0,0,-side*.54))
					part(centre+Vector3(side*.18,-.074,0),Vector3(.061,.031,.008),ivory)
				2: # Pump handle above two waves
					part(centre+Vector3(.04*side,.041,0),Vector3(.138,.027,.008),ivory,Vector3(0,0,-side*.77))
					part(centre+Vector3(.134*side,-.065,0),Vector3(.136,.022,.008),ivory)
		if gate_crew!=0: part(centre+Vector3(0,.054 if gate_crew==1 else 0,.004*sign),Vector3(.03,.075 if gate_crew==1 else .156,.008),ivory)

# Dispatch can finish the drill. Keep the departure town and take the
# new award on board before the train rolls out.
func equip(base: int,drills: Array,medals: Array):
	brigade = base
	for i in 3: honors.append(2 if medals[i] else 1 if drills[i] else 0)

# The centre bay stays free for the founders' pump plate. The outer
# stakes carry the brigade's crossed axes and three town medals.
func fit_brigade():
	var paint: String = LIVERY[brigade]
	var across := Vector3(PI/2,0,0)
	for side in [-1,1]:
		var face: Vector3 = Vector3.BACK*side
		var shield := Vector3(-1.113,1.087,.508*side)
		for layer in [[0.,.422,BRASS],[.019,.384,paint]]:
			part(shield+face*layer[0],Vector3(layer[1],.035,layer[1]),layer[2],across,1)
		for sign_x in [-1,1]:
			part(shield+face*(.044+sign_x*.005),Vector3(.025,.311,.009),"ffe2a2",Vector3(0,0,-.75*sign_x))
			part(shield+face*.052+Vector3(.094*sign_x,.097,0),Vector3(.101,.058,.014),"fff2cc",Vector3(0,0,.54*sign_x))
		var board := Vector3(.705,1.077,.509*side)
		part(board,Vector3(.714,.252,.043),BRASS)
		part(board+face*.023,Vector3(.691,.226,.012),"251f20")
		for town in 3:
			var p: Vector3 = board+Vector3.RIGHT*(town-1)*side*.219
			part(p+face*.034,Vector3(.186,.012,.186),LIVERY[town],across,1)
			if not honors[town]: continue
			var metal := "ffd366" if honors[town]==2 else "d1d8da"
			part(p+face*.044,Vector3(.135,.015,.135),metal,across,1)
			part(p+face*.054,Vector3(.056,.056,.009),"864222",Vector3(0,0,PI/4))
		if not founders:
			# Brass branch pipe in leather loops along the middle rail.
			var p := Vector3(-.18,1.072,.541*side)
			part(p,Vector3(.077,.773,.077),BRASS,Vector3(0,0,PI/2),1)
			for x in [-.244,.244]:
				part(p+Vector3.RIGHT*x,Vector3(.109,.065,.109),"60291d",Vector3(0,0,PI/2),1)
				part(p+Vector3.RIGHT*x-face*.037,Vector3(.065,.17,.042),"60291d")
			part(p+Vector3.LEFT*.358,Vector3(.13,.077,.13),"cd792c",Vector3(0,0,PI/2),1)
	if not reel: return
	# A removable reel fits between the left fence and the first cask
	# with at least 6 cm to spare. Wraps and flanges share the axle.
	var hub := Vector3(-1.054,1.36,0)
	for side in [-1,1]:
		var face: Vector3 = Vector3.BACK*side
		part(hub+face*.368+Vector3.DOWN*.457,Vector3(.651,.064,.085),IRON)
		for leg in [-1,1]:
			part(hub+face*.368+Vector3(leg*.127,-.206,0),Vector3(.071,.507,.073),"a72818",Vector3(0,0,leg*.55))
		part(hub+face*.308,Vector3(.781,.043,.781),"a92916",across,1,2)
		part(hub+face*.333,Vector3(.70,.012,.70),BRASS,across,1)
		part(hub+face*.341,Vector3(.657,.01,.657),paint,across,1)
		for spoke in 4:
			part(hub+face*.35,Vector3(.614,.032,.014),"ebbb68",Vector3(0,0,PI*spoke/4))
		part(hub+face*.39,Vector3(.17,.064,.17),BRASS,across,1)
		part(hub+face*.427,Vector3(.084,.031,.084),IRON,across,1)
	for k in 9:
		part(hub+Vector3.BACK*(k-4)*.064,Vector3(.653,.061,.653),"d8b27a" if k%2 else "eaca93",across,1)
	# Cast bell hanging over the other end of the bed.
	for ring in [[1.6,.104,.092],[1.538,.241,.05],[1.49,.308,.055],[1.407,.341,.117],[1.327,.381,.047],[1.284,.438,.05],[1.25,.49,.04],[1.236,.408,.02]]:
		part(Vector3(.702,ring[0],0),Vector3(ring[1],ring[2],ring[1]),IRON if ring[0]<1.24 else BRASS,Vector3.ZERO,1,2)
	part(Vector3(.702,1.194,0),Vector3(.088,.104,.088),"783216",Vector3.ZERO,1)

# Keep the reel, its pedestal, bell and yoke visible on the approach.
# The close model sleeves these two cores with the hose and brass rings.
func brigade_frame():
	part(Vector3(-1.054,1.36,0),Vector3(.643,.58,.643),"b78a58",Vector3(PI/2,0,0),1)
	part(Vector3(-1.054,.971,0),Vector3(.413,.205,.477),IRON)
	part(Vector3(.702,1.409,0),Vector3(.295,.29,.295),BRASS,Vector3.ZERO,1)
	for side in [-1,1]:
		part(Vector3(.702,1.264,.279*side),Vector3(.06,.793,.063),LIVERY[brigade])
	part(Vector3(.702,1.662,0),Vector3(.092,.074,.653),"af301c")
