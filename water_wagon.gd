extends "res://model.gd"

# A removable fifth car. Keep the brake platform at the rear and leave
# enough space for the adjacent corners to swing past on the tight bends.
const GAP := 3.81
const LIVERY := ["983928","38664c","31587a","246569"]
const VALVE := Vector3(1.36,1.39,.342)
var count := 0
var metered := false
var destination := -1
var spokes := []
var turn := 0.
var centers := []
var drawbar := -1
var simple := Vector2i()
var reduced := false

func build(amount: int,town: int,measured: bool):
	count = amount
	destination = town
	metered = measured
	var paint: String = LIVERY[town]
	part(Vector3(0,.717,0),Vector3(3.36,.214,1.06),IRON)
	part(Vector3(0,.837,0),Vector3(3.35,.065,1.128),"ad7040",Vector3.ZERO,0,DECKING,23)
	for x in CAR_AXLES:
		for side in [-1,1]:
			part(Vector3(x,.42,side*.465),Vector3(.48,.16,.48),IRON,Vector3(PI/2,0,0),1,7)
	for side in [-1,1]:
		part(Vector3(0,.738,side*.552),Vector3(3.38,.145,.054),paint)
		part(Vector3(0,.787,side*.581),Vector3(3.35,.009,.006),BRASS)
		part(Vector3(1.535*side,.916,0),Vector3(.065,.098,1.112),WOOD)
		for x in [-1.54,-.68,.31,1.11]:
			part(Vector3(x,1.027,side*.514),Vector3(.054,.383,.056),WOOD)
			part(Vector3(x,.855,side*.553),Vector3(.082,.227,.037),IRON)
		for y in [.946,1.123]:
			part(Vector3(-.214,y,side*.465),Vector3(2.73,.111,.039),paint)
			part(Vector3(-.214,y+.043,side*.486),Vector3(2.71,.009,.005),BRASS)
	for x in [-1.539,1.11]:
		part(Vector3(x,1.091,0),Vector3(.048,.163,.884),paint)
	drawbar = groups[0].size()
	part(Vector3(-1.9,.676,0),Vector3(.54,.081,.087),"534339")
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
	# Keep moving parts ahead of the optional detail in both batches.
	simple = Vector2i(groups[0].size(),groups[1].size())
	trucks()
	for side in [-1,1]:
		for x in [-1.54,-.68,.31,1.11]:
			for y in [.785,.912]:
				part(Vector3(x,y,side*.577),Vector3(.028,.028,.018),BRASS,Vector3(PI/2,0,0),1)
	for p in centers:
		part(p+Vector3(.067, .482,0),Vector3(.054,.015,.054),BRASS,Vector3.ZERO,1)
	finish(true)

func select_detail(depth: float,pixels: float):
	var small := depth*(24. if reduced else 20.)>pixels*.48
	if reduced==small: return
	reduced = small
	for shape in 2:
		batches[shape].visible_instance_count = simple[shape] if small else -1

func place(line: Curve3D,offset: float,seconds: float,van: Transform3D):
	transform = line.sample_baked_with_rotation(fposmod(offset-GAP,line.get_baked_length()),true).rotated_local(Vector3.UP,-PI/2)
	# Pin both ends inside the sills so the link stays connected on curves.
	var hitch := Vector3(-1.61,.676,0)
	var end := transform.inverse()*(van*Vector3(1.61,.676,0))
	var axis := end-hitch
	var basis := Basis(Vector3.UP,atan2(-axis.z,axis.x)).scaled_local(Vector3(axis.length(),.081,.087))
	batches[0].set_instance_transform(drawbar,Transform3D(basis,(hitch+end)*.5))
	if not metered: return
	var angle := TAU*smoothstep(0.,2.6,seconds)
	if angle==turn: return
	turn = angle
	for spoke in spokes:
		var tr: Transform3D = spoke[1]
		tr.basis = Basis(Vector3.BACK,angle)*tr.basis
		batches[0].set_instance_transform(spoke[0],tr)
