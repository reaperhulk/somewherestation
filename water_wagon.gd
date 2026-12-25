extends "res://flatcar.gd"

const VALVE := Vector3(1.36,1.39,.342)
var metered := false
var destination := -1
var spokes := []
var turn := 0.
var centers := []

func build(amount: int,town: int,measured: bool):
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
	# one-barrel orders. Animate its spokes inside the existing box batch.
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
	finish(true)

func place(line: Curve3D,offset: float,seconds: float,van: Transform3D):
	super.place(line,offset,seconds,van)
	if not metered: return
	var angle := TAU*smoothstep(0.,2.6,seconds)
	if angle==turn: return
	turn = angle
	for spoke in spokes:
		var tr: Transform3D = spoke[1]
		tr.basis = Basis(Vector3.BACK,angle)*tr.basis
		batches[0].set_instance_transform(spoke[0],tr)
