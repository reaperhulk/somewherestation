extends "res://model.gd"

# The two equal hangers form a parallelogram. Both attachment points
# follow the same arc, so the seat stays level throughout the stroke.
const LENGTH := 1.68
const ANCHOR := Vector3(-22.41,2.456,4.088)
var seat
var hangers
var angle := 0.
var speed := 0.

func build():
	position = ANCHOR
	seat = preload("res://model.gd").new()
	hangers = preload("res://model.gd").new()
	add_child(seat)
	add_child(hangers)
	for side in [-1,1]:
		var x: float = side*.498
		part(Vector3(x,0,0),Vector3(.119,.083,.109),IRON)
		part(Vector3(x,-.028,.062),Vector3(.059,.059,.027),BRASS)
		hangers.part(Vector3(x,-LENGTH*.5,0),Vector3(.022,LENGTH,.022),"dbb779")
		for i in 3:
			hangers.part(Vector3(x,-LENGTH+.087+.018*i,0),Vector3(.035,.012,.035),"823819")
		for end in [-1,1]:
			seat.strut(Vector3(x,0,0),Vector3(x*.97,-.109,.147*end),.023,"dbb779")
			seat.part(Vector3(x*.96,-.125,.147*end),Vector3(.064,.053,.045),BRASS)
		seat.part(Vector3(x*.96,-.145,0),Vector3(.069,.07,.419),"603821")
		seat.part(Vector3(x*.86,.033,-.15),Vector3(.059,.414,.055),"733220",Vector3(-.12,0,0))
		seat.part(Vector3(x*.86,-.014,.13),Vector3(.051,.258,.052),"73261a")
		seat.part(Vector3(x*.86,.12,0),Vector3(.077,.042,.35),"edb86b")
	for i in 5:
		seat.part(Vector3(0,-.091,(i-2)*.078),Vector3(.9,.044,.071),"ab3823")
	for i in 9:
		seat.part(Vector3((i-4)*.094,.087,-.155),Vector3(.082,.312+.036*cos(i*PI/4.),.034),"bd4229",Vector3(-.12,0,0))
	seat.part(Vector3(0,.254,-.174),Vector3(.945,.068,.061),"ffce84")
	seat.part(Vector3(0,-.118,.206),Vector3(.91,.086,.033),"833022")
	for i in 5:
		seat.part(Vector3((i-2)*.155,-.118,.228),Vector3(.041,.041,.011),BRASS,Vector3(0,0,PI/4))
	# A quilt with a pieced star, tucked over the back rail.
	for j in 5:
		for i in 5:
			var r := absi(i-2)+absi(j-2)
			var color := "eeb755" if r==0 else "fff2c6" if r<=2 else "167576"
			seat.part(Vector3(.19+.043*(i-2),.256-.041*j,-.122+.005*j),Vector3(.044,.042,.013),color,Vector3(-.12,0,0))
	for piece in [seat,hangers,self]:
		piece.finish()
		for child in piece.get_children():
			if child is MultiMeshInstance3D:
				child.visibility_range_end = 18.
				child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose()

func pose():
	hangers.rotation.x = -angle
	seat.position = Vector3(0,-LENGTH*cos(angle),LENGTH*sin(angle))

func advance(delta: float):
	# Integrate at small steps even when a renderer drops a frame.
	var left := minf(delta,.12)
	while left>0.:
		var dt := minf(left,1./120.)
		speed -= (9.81/LENGTH*sin(angle)+.095*speed)*dt
		angle += speed*dt
		left -= dt
	pose()

func rest():
	angle = 0.
	speed = 0.
	pose()
