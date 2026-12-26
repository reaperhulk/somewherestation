extends RefCounted

# The long axis of the road runs west to east. Leave a clear band behind
# the buildings for the flume and the trestle, with the ridge beyond it.
const Mesas := preload("res://mesas.gd")
static var ridges := [null,null,null]

static func build(road):
	var city: int = road.town
	var ridge := Mesas.new()
	if not ridges[city]:
		var specs := []
		var rng := RandomNumberGenerator.new()
		rng.seed = 327+city
		for j in 9:
			var x := -24.+j*5.5
			var h := rng.randf_range(2.6,6.6)
			specs.append([x,-16.,rng.randf_range(3.3,5.3),2.8,h,16])
			if j%2==city%2:
				specs.append([x+2.,-13.7,1.28,1.6,h*.87,10])
		for j in 5:
			var x := -18.+j*8.1
			var h := rng.randf_range(2.7,5.3)
			if city==1: h *= .68
			specs.append([x,-10.7,3.,2.,h,18])
			specs.append([x-2.,-9.8,.85,1.1,h*.77,10])
		ridges[city] = ridge.cast(specs)
	ridge.mesh = ridges[city]
	# The entire ridge stays behind the focus plane. Keep the skyline
	# and caprock lips, and skip the intermediate shelves on this road.
	ridge.lod_bias = .02
	ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road.add_child(ridge)
	match city:
		0: mine(road)
		1: grove(road)
		2: crossing(road)

const OAK := "815137"
const DARK := "53362c"
const SAND := "d59759"

static func brace(r,a: Vector3,b: Vector3,w: float,paint := OAK):
	var v := b-a
	r.part((a+b)*.5,Vector3(w,v.length(),w),paint,Vector3(0,0,atan2(-v.x,v.y)))

# Ore bins and a timber headframe above the forge road.
static func mine(r):
	for x in [-8.7,1.4,11.]:
		var scale := .52 if x<0 else .68 if x<5 else .57
		tower(r,x,scale)

static func tower(r,x: float,scale: float):
	var start: int = r.groups[0].size()
	for z in [-7.6,-6.2]:
		for side in [-1,1]:
			brace(r,Vector3(x+side*1.22,0,z),Vector3(x+side*.54,3.8,z),.17)
			brace(r,Vector3(x+side*1.18,.23,z),Vector3(x-side*.86,1.8,z),.1,DARK)
			brace(r,Vector3(x+side*.86,1.8,z),Vector3(x-side*.58,3.37,z),.1,DARK)
		r.part(Vector3(x,1.8,z),Vector3(2.33,.18,.2),SAND)
	r.part(Vector3(x,3.48,-6.9),Vector3(2.1,.18,1.9),OAK)
	r.part(Vector3(x,3.97,-6.9),Vector3(1.47,.87,1.55),"9d4530")
	r.part(Vector3(x,4.44,-6.9),Vector3(1.84,.14,1.89),DARK)
	for i in 3:
		r.part(Vector3(x+.4*(i-1),3.98,-6.11),Vector3(.29,.39,.05),"392b29")
	r.part(Vector3(x-1.76,.56,-6.93),Vector3(1.9,1.16,1.4),"b45e38")
	r.part(Vector3(x-1.76,1.22,-6.93),Vector3(2.1,.15,1.67),DARK,Vector3(0,0,.17))
	# Scale about each tower's footing, so all the timber joints still meet.
	var foot := Vector3(x,0,-6.9)
	for i in range(start,r.groups[0].size()):
		var transform: Transform3D = r.groups[0][i][0]
		transform.origin = foot+(transform.origin-foot)*scale
		transform.basis = transform.basis.scaled(Vector3.ONE*scale)
		r.groups[0][i][0] = transform

# Orchard rows behind an open irrigation flume.
static func grove(r):
	for i in 19:
		var x := i*1.87-17.
		var p := Vector3(x,0,-7.29+.38*sin(i*1.8))
		if i%5!=1: r.part(p+Vector3.UP*.64,Vector3(.21,1.31,.21),DARK)
		for j in (0 if i%5==1 else 3):
			var h := 1.28+.23*sin(i*2.33)+(.48 if j==1 else 0.)
			r.part(p+Vector3(.48*(j-1),h,.14*cos(j+i)),Vector3(1.36,1.2,1.33),["7a873a","b4ac36","98a445"][(i+j)%3],Vector3(.13,i,.3),2)
		r.part(Vector3(x,.48,-5.73),Vector3(.137,1.,.15),OAK)
		brace(r,Vector3(x,.39,-5.73),Vector3(x+.52,.98,-5.73),.09)
	for z in [-5.9,-5.54]: r.part(Vector3(0.,1.,z),Vector3(36,.23,.09),SAND)
	r.part(Vector3(0.,1.07,-5.72),Vector3(36,.04,.32),"659595")

static func crossing(r):
	r.part(Vector3(0,.001,-6.9),Vector3(52,.022,2.55),"448484")
	for i in 21:
		var x := 2.*i-21.
		r.part(Vector3(x,.032,-6.25+.49*sin(i*1.8)),Vector3(.94,.006,.057),"a2c1af")
		for side in [-1,1]:
			brace(r,Vector3(x+.38*side,0,-7.),Vector3(x+.21*side,1.29,-7.),.16)
			brace(r,Vector3(x+1.+side*.73,.22,-6.9),Vector3(x+1.-side*.73,1.24,-6.9),.084,OAK)
		r.part(Vector3(x,1.32,-7.),Vector3(.94,.24,1.18),OAK)
		r.part(Vector3(x,1.72,-6.57),Vector3(.075,.64,.076),DARK)
	for y in [1.51,2.01]:
		r.part(Vector3(0,y,-7. if y<2. else -6.57),Vector3(44,.17 if y<2. else .07,.96 if y<2. else .07),OAK)
