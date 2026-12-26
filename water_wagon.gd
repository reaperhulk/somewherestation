extends "res://flatcar.gd"

const VALVE := Vector3(1.36,1.39,.342)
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
	running_parts()
	for p in centers:
		part(p+Vector3(.067, .482,0),Vector3(.054,.015,.054),BRASS,Vector3.ZERO,1)
	if founders: fit_pump()
	if gate_crew>=0: mark_gate()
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
