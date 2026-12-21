extends "res://model.gd"

const PITCH := .231
const RADIUS := .092
const CENTER := Vector3(0,1.55,-.018)
var fruit := []

static func cell(n: int) -> Vector3:
	return Vector3(n%9-4,0,n/9-1)*PITCH

func ring(p: Vector3, radius: float, width: float, paint: String):
	for j in 20:
		var angle := j*TAU/20.
		var radial := Vector3(sin(angle),0,cos(angle))
		part(p+radial*radius,Vector3(radius*.337,width,width),paint,Vector3(0,angle,0),5)

func peach(p: Vector3, r: float, i: int):
	var colors := ["f49d2d","ec7623","ffc04a"]
	part(p,Vector3(1.94,1.99,1.96)*r,colors[i],Vector3.ZERO,2)
	part(p+Vector3(.18,.14,.17)*r,Vector3(1.7,1.74,1.65)*r,"e95625",Vector3.ZERO,2)
	part(p+Vector3.UP*r,Vector3(.13,.34,.13)*r,"68451c",Vector3(.12,0,.24),5)
	part(p+Vector3(-.38,1.08,.038)*r,Vector3(1.07,.13,.52)*r,"54812a",Vector3(-.19,.6*i,-.24),2)

func build(puzzle):
	position = CENTER
	# Maple slats, turquoise edging and brass screw heads.
	for n in 9:
		part(Vector3((n-4)*PITCH,-.028,0),Vector3(.229,.055,.703),"ce9152" if n%2 else "dca663",Vector3.ZERO,0,DECKING)
	for side in [-1,1]:
		part(Vector3(0,.036,.37*side),Vector3(2.17,.184,.044),"185349")
		part(Vector3(1.064*side,.036,0),Vector3(.047,.184,.702),"185349")
		for n in 7:
			part(Vector3((n-3)*.34,.129,.37*side),Vector3(.024,.009,.024),BRASS,Vector3.ZERO,1)
		for i in 2:
			var x: float = side*(1.17+.124*i)
			part(Vector3(x,-.046,0),Vector3(.112,.163,.68),"814329")
			part(Vector3(x,.039,0),Vector3(.021,.014,.68),BRASS,Vector3.ZERO,5)
	for n in puzzle.BARS[puzzle.layout]:
		var p := cell(n)
		part(p+Vector3.UP*.061,Vector3(.212,.122,.212),"70351f")
		part(p+Vector3.UP*.124,Vector3(.188,.012,.188),"864123")
		for side in [-1,1]:
			part(p+Vector3.UP*.132,Vector3(.15,.009,.018),BRASS,Vector3(0,side*PI/4,0),5)
	for n in puzzle.GOAL[puzzle.layout]:
		var p := cell(n)
		part(p+Vector3.UP*.004,Vector3(.21,.009,.21),"17584c",Vector3.ZERO,1)
		ring(p+Vector3.UP*.011,.099,.019,"ffda69")
		ring(p+Vector3.UP*.015,.076,.015,"f5b54a")
	finish()
	for i in 3:
		var ball = get_script().new()
		add_child(ball)
		ball.peach(Vector3.ZERO,RADIUS,i)
		ball.finish()
		fruit.append(ball)
	rest(puzzle.fruit)

func rest(state: Array):
	rotation = Vector3.ZERO
	for i in 3: fruit[i].position = cell(state[i])+Vector3.UP*RADIUS

func roll(before: Array, after: Array, direction: Vector3, travel: float, incline: float):
	rotation = Vector3(direction.z,0,-direction.x)*incline
	var axis := Vector3.UP.cross(direction)
	for i in 3:
		var start := cell(before[i])
		var step := minf(travel,start.distance_to(cell(after[i])))
		var ball = fruit[i]
		var p := start+Vector3.UP*RADIUS
		var delta: float = step-(ball.position-p).dot(direction)
		ball.position = p+direction*step
		ball.basis = (Basis(axis,delta/RADIUS)*ball.basis).orthonormalized()

func hamper():
	position = Vector3(.84,2.631,-13.98)
	part(Vector3(0,.124,0),Vector3(.61,.248,.366),"aa5727")
	for side in [-1,1]:
		for j in 3:
			part(Vector3(0,.058+.102*j,.19*side),Vector3(.66,.071,.021),"e3a950")
		part(Vector3(side*.31,.151,0),Vector3(.038,.302,.384),"d58d3b")
	for j in 12:
		part(Vector3((j-5.5)*.043,.254,.032*sin(j*4.)),Vector3(.021,.019,.294),"f1c561",Vector3(.13*cos(j),sin(j)*.16,0),5)
	for i in 3: peach(Vector3(.185*(i-1),.277,.041 if i==1 else -.013),.092,i)
	var mark := Label3D.new()
	add_child(mark)
	mark.position = Vector3(0,.16,.205)
	mark.text = "ORTEGA"
	mark.font_size = 64
	mark.pixel_size = .00135
	mark.modulate = Color("462515")
	mark.outline_size = 0
	mark.visibility_range_end = 9.
	finish()
	for child in get_children():
		if child is MultiMeshInstance3D: child.visibility_range_end = 16.
