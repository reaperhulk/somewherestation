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
var visitor := -1

func _init(people_or_crates, coach, goods: bool):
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

func show_booking(value: String, parcel := -1, room := -1):
	if finished or (value==request and book==parcel and visitor==room):
		return
	request = value
	book = parcel
	visitor = room
	if freight:
		group.prepare(request,book)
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
			pose(last,last[0],turn*2.58,0,0,0,wave*(2.54+0.21*sin(20*elapsed)))
			continue
		# Write the final pose once, even when a frame skips over the sill.
		if age<=0 or (not refresh_pose and age-delta>=1.4):
			continue
		var t := minf(age/1.4,1.0)
		needs_reset = true
		var actor: Array = group.actors[i]
		var start: Vector3 = actor[0]
		var sill: Vector3 = car.transform*doorway
		var forward: Vector3 = car.basis.z
		var landing := sill-forward*(0.87 if freight else 0.84)
		landing.y = start.y
		var walk := smoothstep(0,0.39,t)
		var climb := smoothstep(0.28,0.81,t)
		var inside := smoothstep(0.75,1.0,t)
		var position := start.lerp(landing,walk).lerp(sill,climb)+forward*(inside*0.48)
		position += car.basis.x*(smoothstep(0.87,1.0,t)*0.78)
		var angle: float = car.rotation.y*walk
		var stride := 0.0
		var lift := 0.0
		if freight:
			position.y += 0.29*climb
			position.y += 0.034*sin(PI*climb)
		else:
			var pace: float = t*TAU*(3.0+i)
			angle += (1.36 if i>0 else 0.0)*sin(PI*walk)
			stride = sin(pace)*0.39
			lift = cos(pace)*sin(PI*t)
			position.y += 0.036*absf(sin(pace))
		var slope := -0.51*sin(PI*climb) if freight else 0.0
		pose(actor,position,angle,stride,slope,lift)

func pose(actor: Array, position: Vector3, angle: float, stride: float, slope := 0.0, lift := 0.0, wave := 0.0):
	var root := Transform3D(Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,slope),position)
	for piece in actor[2]:
		var local: Transform3D = piece[2]
		var limb: int = piece[3]
		if wave!=0 and limb==-2:
			var shoulder := Vector3(-0.143,0.681,-0.017)*float(actor[1])
			var salute := Basis(Vector3.FORWARD,wave)
			local.origin = shoulder+salute*(local.origin-shoulder)
			local.basis = salute*local.basis
		elif limb!=0 and (stride!=0 or lift!=0):
			var arm := absi(limb)==2
			var pivot := Vector3.UP*(0.67 if arm else 0.42)*float(actor[1])
			var bend := 0.0 if arm else maxf(-signi(limb)*lift,0.0)
			if absi(limb)==3 and bend>0:
				var knee := Vector3.UP*0.22*float(actor[1])
				var flex := Basis(Vector3.RIGHT,bend*1.05)
				local.origin = knee+flex*(local.origin-knee)
				local.basis = flex*local.basis
			var swing := Basis(Vector3.RIGHT,stride*signi(limb)*(-0.63 if arm else 1.0)-0.58*bend)
			local.origin = pivot+swing*(local.origin-pivot)
			local.basis = swing*local.basis
		group.batches[piece[0]].set_instance_transform(piece[1],root*local)
