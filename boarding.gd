extends RefCounted

# Only the two active loading sequences touch instance transforms.
var group
var car
var freight: bool
var elapsed := -1.0
var finished := false
var needs_reset := false
var doorway: Vector3
var request := ""
var book := -1
var belonging := -1
var visitor := -1
# Signed limb indices distinguish left and right. Reserve a separate slot
# for the waving upper arm (-5) and the head (4).
var joints: Array[Transform3D] = []

func _init(people_or_crates, coach, goods: bool):
	joints.resize(11)
	group = people_or_crates
	car = coach
	freight = goods
	doorway = Vector3(-0.93 if goods else -1.14,0.83,-0.525)
	car.slide(0.0)

func begin():
	if elapsed<0 and not finished:
		elapsed = 0

func sync(booked: bool, moving: bool, hidden: bool):
	if moving or (booked and elapsed<0):
		if not finished:
			car.slide(0.0)
		finished = true
		elapsed = -1
	elif not booked and finished:
		finished = false
		if needs_reset:
			for actor in group.actors:
				pose(actor,actor[0],0,0)
			needs_reset = false
	group.visible = not hidden and not finished

func show_booking(value: String, parcel := -1, room := -1, item := -1):
	if finished or (value==request and book==parcel and visitor==room and belonging==item):
		return
	request = value
	book = parcel
	visitor = room
	if freight:
		belonging = item
		group.prepare(request,book,item)
	else:
		group.prepare(request,visitor)
	if elapsed>=0:
		# A changed load must stay on the ramp even if the leading item
		# has already passed through the door.
		advance(0,true)

func advance(delta: float, refresh_pose := false):
	if elapsed<0:
		return
	elapsed += delta
	var spacing := 0.83 if freight else 0.63
	var end: float = 1.88 + spacing*(group.actors.size()-1)
	if elapsed>=end:
		elapsed = -1
		sync(true,false,false)
		return
	car.slide(smoothstep(0.0,0.32,elapsed)*(1.0-smoothstep(end-0.29,end,elapsed)))
	for i in group.actors.size():
		var age: float = elapsed-0.16-i*spacing
		# The last traveler turns to wave while the others take the steps.
		if not freight and i==2 and age<=0:
			var turn := smoothstep(0.08,0.65,elapsed)*(1.-smoothstep(1.04,1.42,elapsed))
			var wave := smoothstep(0.39,0.72,elapsed)*(1.-smoothstep(1.0,1.3,elapsed))
			var last: Array = group.actors[i]
			needs_reset = true
			var glance := smoothstep(0.,0.44,elapsed)*(1.-smoothstep(0.94,1.25,elapsed))
			pose(last,last[0],turn*2.58,0,0,wave,glance*2.68-turn*2.58)
			continue
		# Write the final pose once, even when a frame skips over the sill.
		if age<=0 or (not refresh_pose and age-delta>=1.4):
			continue
		var t := minf(age/1.4,1.0)
		var sill: Vector3 = car.transform*doorway
		if freight:
			group.roll(i,t,car,sill)
			continue
		# Freight is repacked as parked crates on arrival. Only passengers
		# can reuse their walking model for the next platform queue.
		needs_reset = true
		var actor: Array = group.actors[i]
		var start: Vector3 = actor[0]
		var forward: Vector3 = car.basis.z
		var landing := sill-forward*0.84
		landing.y = start.y
		var walk := smoothstep(0,0.39,t)
		var climb := smoothstep(0.28,0.81,t)
		var inside := smoothstep(0.75,1.0,t)
		var position := start.lerp(landing,walk).lerp(sill,climb)+forward*(inside*0.48)
		position += car.basis.x*(smoothstep(0.87,1.0,t)*0.78)
		var angle: float = car.rotation.y*walk
		var pace: float = t*TAU*(3.0+i)
		angle += (1.36 if i>0 else 0.0)*sin(PI*walk)
		var stride := sin(pace)*0.39
		var lift := cos(pace)*sin(PI*t)
		position.y += 0.036*absf(sin(pace))
		pose(actor,position,angle,stride,lift,0,-0.32*sin(PI*walk) if i>0 else 0.)

func pivoted(axis: Vector3, radians: float, center: Vector3) -> Transform3D:
	var spin := Basis(axis,radians)
	return Transform3D(spin,center-spin*center)

func pose(actor: Array, position: Vector3, angle: float, stride: float, lift := 0.0, wave := 0.0, glance := 0.0):
	var root := Transform3D(Basis(Vector3.UP,angle),position)
	var size: float = actor[1]
	# Compute each joint once. Luggage follows the same wrist as the hand.
	joints.fill(root)
	if stride!=0 or lift!=0:
		for side in [-1,1]:
			var bend := maxf(-side*lift,0.0)
			var hip := root*pivoted(Vector3.RIGHT,stride*side-0.58*bend,Vector3.UP*0.42*size)
			joints[side] = hip
			joints[3*side] = hip*pivoted(Vector3.RIGHT,bend*1.05,Vector3.UP*0.22*size) if bend>0 else hip
			joints[2*side] = root*pivoted(Vector3.RIGHT,-stride*side*0.63,Vector3.UP*0.67*size)
		joints[-5] = joints[-2]
	if wave>0:
		var shoulder := Vector3(-0.143,0.681,-0.017)*size
		var elbow := Vector3(-0.167,0.523,0.02)*size
		joints[-5] = root*pivoted(Vector3.FORWARD,wave*2.04,shoulder)
		joints[-2] = joints[-5]*pivoted(Vector3.FORWARD,wave*(0.97+0.41*sin(20*elapsed)),elbow)
	if glance!=0 or wave!=0 or lift!=0:
		var neck := Vector3.UP*0.699*size
		joints[4] = root*pivoted(Vector3.UP,glance,neck)*pivoted(Vector3.RIGHT,0.1*absf(lift)-0.11*wave,neck)
	for piece in actor[2]:
		group.batches[piece[0]].set_instance_transform(piece[1],joints[piece[3]]*piece[2])
