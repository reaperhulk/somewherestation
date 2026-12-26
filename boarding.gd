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
var cider := -1
# Signed limb indices distinguish left and right. Reserve a separate slot
# for the left upper arm (-5), the head (4), hips (5) and boots (±6).
var joints: Array[Transform3D] = []

func _init(people_or_crates, coach, goods: bool):
	joints.resize(13)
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
	group.visible = not hidden and (not finished or landed>=0.)

func show_booking(value: String, parcel := -1, room := -1, item := -1, order := -1, packet := -1, winter := [], badges := [], numbers := []):
	# A resumed train can already be loaded. Rebuild its hidden models
	# from the booking so the destination has the same party and cargo.
	if value==request and book==parcel and visitor==room and belonging==item and cider==order and group.seed_job<0 and (group.packet==packet and group.winter_load==winter and group.winter_ids==numbers if freight else group.badges==badges):
		return
	request = value
	book = parcel
	visitor = room
	if freight:
		belonging = item
		cider = order
		group.prepare(request,book,item,order,packet,-1,winter,numbers)
	else:
		group.prepare(request,visitor,false,-1,badges)
	if elapsed>=0:
		# A changed load must stay on the ramp even if the leading item
		# has already passed through the door.
		advance(0,true)

const WALK := 1.4
const APPROACH := 0.32
const ENTER := 0.84

func footsteps(pool, actor: Array, previous: float, current: float):
	# One boot settles on the platform, three on the brass-edged
	# treads, then two on the coach floor as the other foot catches up.
	for step in 6:
		var at := lerpf(APPROACH,ENTER,step/5.)
		if previous<at and at<=current:
			var mark: Vector2 = MARKS[mini(step,4)]
			var side := 1. if step%2 else -1.
			var point: Vector3 = car.transform*Vector3(doorway.x+side*0.076*actor[1],mark.y,mark.x)
			var pitch: float = 1.24-0.28*actor[1]+0.031*side
			var tread := step>0 and step<4
			pool.contact(point,preload("res://audio/tread.wav") if tread else preload("res://audio/board.wav"),pitch,-19 if tread else -21)

func advance(delta: float, refresh_pose := false, pool = null):
	if elapsed<0:
		return
	var before := elapsed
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
		if age<=0: continue
		var inside_shift := 0.
		if freight and age>=WALK:
			var remaining: int = group.actors.size()-1-i
			inside_shift = group.queue_offset(age-WALK,remaining,spacing)
			if not refresh_pose and age-delta>=WALK and inside_shift==group.queue_offset(age-delta-WALK,remaining,spacing): continue
		elif not refresh_pose and age-delta>=WALK: continue
		var t := minf(age/WALK,1.0)
		var sill: Vector3 = car.transform*doorway
		# A rebooking seeks in place. Never replay a backlog after a pause.
		if pool and group.visible and not refresh_pose and delta>0. and delta<=0.125:
			var previous: float = (before-0.16-i*spacing)/WALK
			if freight: group.axle_sounds(pool,i,previous,t,car,sill)
			else: footsteps(pool,group.actors[i],previous,t)
		if freight:
			group.roll(i,t,car,sill,inside_shift)
			continue
		# Freight is repacked as parked crates on arrival. Only passengers
		# can reuse their walking model for the next platform queue.
		needs_reset = true
		var actor: Array = group.actors[i]
		var start: Vector3 = actor[0]
		if t>=APPROACH and t<=ENTER:
			climb(actor,5.*inverse_lerp(APPROACH,ENTER,t))
			continue
		var walk := smoothstep(0.,APPROACH,t)
		var inside := smoothstep(ENTER,1.,t)
		var landing: Vector3 = car.transform*Vector3(doorway.x,start.y,MARKS[0].x)
		var position: Vector3 = start.lerp(landing,walk) if t<APPROACH else sill+car.basis.z*(MARKS[-1].x-doorway.z+inside*0.36)
		position += car.basis.x*(smoothstep(0.87,1.0,t)*0.78)
		var angle: float = car.rotation.y*walk
		var pace: float = t*TAU*(3.0+i)
		angle += (1.36 if i>0 else 0.0)*sin(PI*walk)
		var swing := 1.-smoothstep(0.22,APPROACH,t) if t<APPROACH else sin(PI*inside)
		var stride := sin(pace)*0.39*swing
		var lift := cos(pace)*sin(PI*t)*swing
		position.y += 0.036*absf(sin(pace))*swing
		pose(actor,position,angle,stride,lift,0,-0.32*sin(PI*walk) if i>0 else 0.,smoothstep(0.12,0.26,t) if t<APPROACH else 0.)

# Ankle marks in coach space (forward, height). The ball of each boot
# sits over the middle of a tread. Both feet meet again beyond the sill.
const MARKS := [Vector2(-1.435,0.34),Vector2(-1.178,0.466),Vector2(-0.931,0.613),
	Vector2(-0.684,0.76),Vector2(-0.405,0.83)]

# Lower rim of the tapered dress. Raise the front before the first
# brass edge and gradually lower it again as the feet clear the sill.
const HEM_RADIUS := 0.17*1.275
const EDGES := [Vector2(-1.2875,.466),Vector2(-1.0405,.613),Vector2(-.7935,.76),Vector2(-.53,.83)]

func hem(size: float, mid: float, height: float, phase: float) -> Vector3:
	var radius := HEM_RADIUS*size
	var slope := (.32+.16*smoothstep(0.,1.5,phase))*(1.-smoothstep(3.,4.9,phase))
	var sway := .032*sin(PI*phase)
	var rest := height+.046*size
	var center := maxf(rest,.35+radius*slope)
	for edge: Vector2 in EDGES:
		var distance := edge.x-mid
		if distance>radius+.11: break
		var clearance := edge.y+.012-clampf(distance,-radius,radius)*slope
		var approach := 1.-smoothstep(radius,radius+.11,distance)
		center = lerpf(center,maxf(center,clearance),approach)
	return Vector3((center-rest)/size,slope,sway)

func drape(actor: Array, motion: Vector3):
	# The skirt and its contrasting stripe share the same rim plane.
	group.batches[1].set_instance_custom_data(actor[3],Color(57,motion.x,motion.y,motion.z))
	if actor[4]>=0:
		group.batches[1].set_instance_custom_data(actor[4],Color(58,motion.x,motion.y,motion.z))

func climb(actor: Array, phase: float):
	var step := mini(4,int(phase))
	var t := phase-step
	var side := 1 if step%2==0 else -1
	var support: Vector2 = MARKS[step]
	var start: Vector2 = MARKS[maxi(0,step-1)]
	var end: Vector2 = MARKS[mini(4,step+1)]
	# Lift before swinging forward so the toe passes above the riser.
	var boot := Vector2(lerpf(start.x,end.x,smoothstep(0.24,0.96,t)),
		lerpf(start.y,end.y,smoothstep(0.,0.69,t))+0.052*sin(t*PI))
	var size: float = actor[1]
	var mid := (support.x+boot.x)*0.5
	var reach := 0.38*size
	# Ease the weight transfer where the lower leg changes sides. Keep
	# both knees just short of full extension while climbing.
	var shift := sin(PI*phase/5.)
	var gap := support.y-boot.y
	var low := (support.y+boot.y-sqrt(gap*gap+0.0004*shift*shift))*0.5
	var height := low+sqrt(reach*reach-(mid-support.x)*(mid-support.x))-reach-0.006*shift
	if actor[3]>=0: drape(actor,hem(size,mid,height,phase))
	var origin := Vector3(doorway.x,height,mid)
	var root: Transform3D = car.transform*Transform3D(Basis.IDENTITY,origin)
	joints.fill(root)
	# Move the chest over the supporting leg. Keep the pelvis level
	# so the planted sole stays flat through the weight transfer.
	var balance := sin(PI*phase)
	var lean := shift*(0.154+0.038*balance*balance)
	var roll := 0.082*balance
	var waist := Vector3.UP*0.42*size
	var tilt := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,lean)
	var torso := Transform3D(tilt,waist-tilt*waist)
	joints[0] = root*torso
	for leg in [-1,1]:
		var mark := boot if leg==side else support
		var offset := mark-Vector2(mid,height)
		# Solve in the plane of the stairs. Two rigid bones share the knee.
		var down := reach-offset.y
		var length := Vector2(offset.x,down).length()
		var thigh := 0.20*size
		var shin := 0.18*size
		var flex := acos(clampf((length*length-thigh*thigh-shin*shin)/(2.*thigh*shin),-1.,1.))
		var pitch := atan2(-offset.x,down)-atan2(shin*sin(flex),thigh+shin*cos(flex))
		var hip := root*pivoted(Vector3.RIGHT,pitch,Vector3.UP*0.42*size)
		joints[leg] = hip
		joints[3*leg] = hip*pivoted(Vector3.RIGHT,flex,Vector3.UP*0.22*size)
		joints[6*leg] = root.translated_local(Vector3(0.,offset.y,offset.x))
		var arm: float = (boot.x-support.x)*leg*side
		var shoulder := Vector3(-SHOULDER.x*leg,SHOULDER.y,SHOULDER.z)*size
		# Let the bag hang below its shoulder as the passenger bends.
		var swivel := Basis(Vector3.RIGHT,arm)
		joints[2*leg] = root*Transform3D(swivel,torso*shoulder-swivel*shoulder)
	joints[-5] = joints[-2]
	var grip := smoothstep(1.96,3.,phase)*(1.-smoothstep(4.,4.95,phase))
	if grip>0.:
		reach_rail(root,origin,torso,size,grip)
	# Watch the first tread, then look up through the doorway.
	var neck := Vector3.UP*0.699*size
	var gaze := 0.25*shift*(1.-smoothstep(2.,4.2,phase))
	var nod := Basis(Vector3.BACK,roll*0.32)*Basis(Vector3.RIGHT,gaze)
	joints[4] = root*Transform3D(nod,torso*neck-nod*neck)
	apply_pose(actor)

const SHOULDER := Vector3(-0.143,0.681,-0.017)
const ELBOW := Vector3(-0.167,0.523,0.02)
const PALM := Vector3(-0.19,0.345,0.074)

# Solve in the passenger's frame. Keep the grasp fixed in coach space
# through the last high step, then blend back into the walking swing.
func reach_rail(root: Transform3D, origin: Vector3, torso: Transform3D, size: float, grip: float):
	var shoulder := SHOULDER*size
	var elbow := ELBOW*size
	var upper := elbow-shoulder
	var lower := PALM*size-elbow
	var grasp: Vector3 = car.GRAB_RAIL+Vector3(0.035,0.68*(size-0.81)-0.084,-0.011)
	var pivot := torso*shoulder
	var reach: Vector3 = grasp-origin-pivot
	var axis := reach.normalized()
	var length := minf(reach.length(),upper.length()+lower.length()-0.001)
	var along := (length*length+upper.length_squared()-lower.length_squared())/(2.*length)
	# Point the elbow down and back so the sleeve clears the door jamb.
	var bend := Vector3(0,-1,-0.54).slide(axis).normalized()
	var joint := axis*along+bend*sqrt(maxf(0.,upper.length_squared()-along*along))
	var swing := (root.basis.transposed()*joints[-2].basis).get_rotation_quaternion()
	var arm := Basis(swing.slerp(Quaternion(upper.normalized(),joint.normalized()),grip))
	var fore := Basis(swing.slerp(Quaternion(lower.normalized(),(axis*length-joint).normalized()),grip))
	joints[-5] = root*Transform3D(arm,pivot-arm*shoulder)
	joints[-2] = Transform3D(root.basis*fore,joints[-5]*elbow-root.basis*fore*elbow)

func pivoted(axis: Vector3, radians: float, center: Vector3) -> Transform3D:
	var spin := Basis(axis,radians)
	return Transform3D(spin,center-spin*center)

func pose(actor: Array, position: Vector3, angle: float, stride: float, lift := 0.0, wave := 0.0, glance := 0.0, gather := 0.0, clock := elapsed):
	var root := Transform3D(Basis(Vector3.UP,angle),position)
	var size: float = actor[1]
	if actor[3]>=0:
		var motion := hem(size,MARKS[0].x,MARKS[0].y,0.)*gather if gather>0. else Vector3.ZERO
		drape(actor,motion)
	# Compute each joint once. Luggage follows the same wrist as the hand.
	joints.fill(root)
	if stride!=0 or lift!=0:
		for side in [-1,1]:
			var bend := maxf(-side*lift,0.0)
			var hip := root*pivoted(Vector3.RIGHT,stride*side-0.58*bend,Vector3.UP*0.42*size)
			joints[side] = hip
			joints[3*side] = hip*pivoted(Vector3.RIGHT,bend*1.05,Vector3.UP*0.22*size) if bend>0 else hip
			joints[2*side] = root*pivoted(Vector3.RIGHT,-stride*side*0.63,Vector3.UP*0.67*size)
			joints[6*side] = joints[3*side]
		joints[-5] = joints[-2]
	if wave>0:
		var shoulder := SHOULDER*size
		var elbow := ELBOW*size
		joints[-5] = root*pivoted(Vector3.FORWARD,wave*2.04,shoulder)
		joints[-2] = joints[-5]*pivoted(Vector3.FORWARD,wave*(0.97+0.41*sin(20*clock)),elbow)
	if glance!=0 or wave!=0 or lift!=0:
		var neck := Vector3.UP*0.699*size
		joints[4] = root*pivoted(Vector3.UP,glance,neck)*pivoted(Vector3.RIGHT,0.1*absf(lift)-0.11*wave,neck)
	apply_pose(actor)

func apply_pose(actor: Array):
	for piece in actor[2]:
		group.batches[piece[0]].set_instance_transform(piece[1],joints[piece[3]]*piece[2])

# Both branch docks share the tread and deck heights of the home platform.
# Back down holding the rail, then clear the foot of the steps for the
# next traveler. Leave the party on the dock until the run ends.
const EMPTY_AT := 1.55
var landed := -1.

func disembark(seconds: float, pool, dock_x := -23.7):
	if seconds<0 or landed>=3.: return
	var previous := landed
	if seconds>=EMPTY_AT and previous<EMPTY_AT:
		car.boxes.mesh.material.set_shader_parameter("occupied",false)
	landed = seconds
	needs_reset = true
	group.show()
	car.slide(smoothstep(0.,.22,seconds)*(1.-smoothstep(2.64,2.97,seconds)))
	for i in group.actors.size():
		var actor: Array = group.actors[i]
		var age: float = seconds-.23-i*.68
		if age<0.:
			var approach := smoothstep(-.17,0.,age)
			var offset := clampf((-age-.17)*2.,0.,.78)
			var feet := Vector3(doorway.x+offset,.83,lerpf(-.12,MARKS[-1].x,approach))
			pose(actor,car.transform*feet,car.rotation.y,0.)
			continue
		if pool and seconds-previous<=.125 and age<.84:
			# Reverse the existing footfall timeline with the descent.
			var from := lerpf(ENTER,APPROACH,age/.71)
			var to := lerpf(ENTER,APPROACH,(age-(seconds-previous))/.71)
			footsteps(pool,actor,from,to)
		if age<.71:
			climb(actor,5.*(1.-age/.71))
			continue
		var walk := smoothstep(.71,1.6 if i<2 else 1.19,age)
		var start: Vector3 = car.transform*Vector3(doorway.x,.34,MARKS[0].x)
		var point := start.lerp(Vector3(dock_x+[.07,-2.22,-1.14][i],.34,3.75),walk)
		var side := 1. if i==0 else -1.
		var turn := side*(smoothstep(0.,.3,walk)*1.76+smoothstep(.64,1.,walk)*(1.63 if i<2 else 1.12))
		var pace := TAU*walk*(.5 if i==2 else 2.)
		var wave := smoothstep(.96,1.21,age)*(1.-smoothstep(1.29,1.41,age)) if i==2 else 0.
		var glance := side*(.34*sin(PI*walk)-.15*walk)
		if i==0 and group.seed_job>=0:
			wave = .89*smoothstep(1.62,1.99,age)*(1.-smoothstep(2.25,2.67,age))
			glance += .48*wave
		pose(actor,point,turn,sin(pace)*.4,cos(pace)*sin(PI*walk),wave,glance,1.-walk,seconds)

func unload(seconds: float, pool, deck: ShaderMaterial, dock_x := -23.7):
	if seconds<0. or landed>=3.: return
	if landed<0.:
		group.docked = true
		group.dock_x = dock_x
		group.boardwalk = deck
		group.show()
	car.slide(smoothstep(0.,.21,seconds)*(1.-smoothstep(2.61,2.98,seconds)))
	group.unload(car,car.transform*doorway,landed,seconds,pool)
	landed = seconds

func return_home(home: ShaderMaterial):
	if freight and group.docked:
		group.hide()
		group.docked = false
		group.boardwalk = home
	landed = -1.
	car.slide(0.)
