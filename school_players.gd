extends RefCounted

# These are in each pupil's unscaled coordinates, facing +Z. Keep the
# hands and sleeves in the same batches as the everyday porch figures.
const FEET := [Vector3(23.40,.25,.82),Vector3(24.08,.25,.79)]
const SCALE := [.71,.64]
const COAT := ["457078","b75636"]
const SKIN := ["be805b","b36c45"]
const SHOULDER := Vector3(.15,.64,.012)
const NECK := Vector3(.92,.39,0)
const BODY := Vector3(-.055,.486,.211)
const LIP := Vector3(0,.742,.135)
var guests
var arms := []
var counts := {}
var jug := []
var active := false
var breath := -1.
var pick := -1.

func figure(model, i: int):
	model.figure(FEET[i],COAT[i],"ac6b46" if not i else "e6b885",SKIN[i],SCALE[i],i==1,
		"693525" if not i else "432621",arms)

func place(model, i: int, p: Vector3, size: Vector3, color: String, shape: int, tilt := 0.):
	model.part(FEET[i]+p*SCALE[i],size*SCALE[i],color,Vector3(0,0,tilt),shape)

func build(model):
	for shape in [1,2,5]: counts[shape] = model.groups[shape].size()
	for i in 2:
		for j in 2:
			place(model,i,Vector3.UP*.52,Vector3(.078,.17,.078),COAT[i],1)
			place(model,i,Vector3.UP*.52,Vector3.ONE*.091,COAT[i],2)
	# Glazed stoneware, cork rim and foot, all relative to the mouth.
	for row in [[.033,.066,.067,"9c5b2b",1],[.008,.084,.026,"f1ca87",1],
			[.123,.22,.16,"9c5629",2],[.222,.22,.196,"e9bc79",1],
			[.168,.224,.025,"783825",1],[.314,.215,.028,"71412c",1]]:
		var shape: int = row[4]
		jug.append([shape,model.groups[shape].size(),row[0],Vector3(row[1],row[2],row[1])])
		place(model,0,Vector3.UP*.52,jug.back()[3],row[3],shape)
	# A spruce top, oval sound hole, dark fingerboard and paired courses.
	place(model,1,BODY,Vector3(.337,.29,.164),"96441e",2,.4)
	place(model,1,BODY+Vector3(0,0,.041),Vector3(.322,.276,.106),"efb557",2,.4)
	place(model,1,BODY+Vector3(.043,.018,.098),Vector3(.105,.09,.017),"341c18",2,.4)
	place(model,1,BODY-NECK*.093+Vector3.BACK*.092,Vector3(.022,.115,.029),"502416",5,.4)
	place(model,1,BODY+NECK*.273+Vector3.BACK*.066,Vector3(.36,.06,.048),"452821",5,.4)
	place(model,1,BODY+NECK*.475+Vector3.BACK*.063,Vector3(.106,.082,.047),"af6329",5,.4)
	for signum in [-1,1]:
		place(model,1,BODY+NECK*.177+Vector3(0,signum*.012,.109),Vector3(.544,.006,.006),"ffe6ac",5,.4)
		for peg in [.448,.493]:
			place(model,1,BODY+NECK*peg+Vector3(0,signum*.046,.064),Vector3(.023,.028,.023),"ebbf82",5)

func rest(model):
	for shape in counts: model.batches[shape].visible_instance_count = counts[shape]
	if active:
		for arm in arms:
			model.batches[1].set_instance_transform(arm[0],arm[1])
			model.batches[2].set_instance_transform(arm[2],arm[3])
	active = false
	breath = -1.
	pick = -1.

func limb(model, index: int, a: Vector3, b: Vector3, width: float):
	var axis := b-a
	var basis := Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(width,axis.length(),width))
	model.batches[1].set_instance_transform(index,Transform3D(basis,(a+b)*.5))

func reach(model, i: int, side: int, elbow: Vector3, hand: Vector3):
	var slot := i*2+int(side>0)
	var arm: Array = arms[slot]
	var start: Vector3 = FEET[i]+SHOULDER*Vector3(side,1,1)*SCALE[i]
	var joint: Vector3 = FEET[i]+elbow*SCALE[i]
	var grip: Vector3 = FEET[i]+hand*SCALE[i]
	limb(model,arm[0],start,joint,.095*SCALE[i])
	limb(model,counts[1]+slot,joint,grip,.078*SCALE[i])
	var palm: Transform3D = arm[3]
	palm.origin = grip
	model.batches[2].set_instance_transform(arm[2],palm)
	model.batches[2].set_instance_transform(counts[2]+slot,Transform3D(palm.basis,joint))

# Use the recorded two-step's bar and stroke timings (tests/east_music.py).
func perform(model, edition: int, seconds: float):
	if not active:
		for shape in counts: model.batches[shape].visible_instance_count = -1
		active = true
	var bar := floori((seconds-.1)/1.6)
	var t := fposmod(seconds-.1,1.6)
	var lift := 0.
	if edition!=0:
		lift = smoothstep(2.5,3.3,seconds)*(1.-smoothstep(24.98,25.8,seconds))
		lift *= 1.-smoothstep(16.65,17.65,seconds)+smoothstep(20.12,20.9,seconds)
		if bar>=2 and bar<=14 and bar not in [11,12]:
			lift *= 1.-.12*smoothstep(.36,.59,fposmod(t,.8))*(1.-smoothstep(.59,.8,fposmod(t,.8)))
	if lift!=breath:
		breath = lift
		var rim := LIP+Vector3(0,-.18,.05)*(1.-lift)
		var tilt := Basis(Vector3.RIGHT,-.21-.63*lift)
		for row in jug:
			var center: Vector3 = rim+tilt.y*(-row[2])
			model.batches[row[0]].set_instance_transform(row[1],Transform3D(tilt.scaled_local(row[3]*SCALE[0]),FEET[0]+center*SCALE[0]))
		for side in [-1,1]:
			reach(model,0,side,Vector3(side*.204,.418+lift*.06,.15),rim-tilt.y*.193+Vector3.RIGHT*side*.119)
	var stroke := 0.
	if edition!=1 and bar in [2,3,5,6,7,8,9,10,13,14,15]:
		var beat := int(t>=.8)
		var count := 6 if bar in [7,15] and not beat else (3 if beat else 2)
		var elapsed := t-(0. if bar==15 else .4+.8*beat)
		if elapsed>=-.06 and elapsed<.095*count and (bar!=15 or not beat):
			stroke = sin(elapsed*PI/.095)*smoothstep(-.06,0.,elapsed)
	if stroke!=pick:
		pick = stroke
		reach(model,1,-1,Vector3(-.233,.438,.17),BODY+Vector3(-.042,.011+.062*pick,.128))
		reach(model,1,1,Vector3(.221,.475,.133),BODY+NECK*.317+Vector3.BACK*.101)

func sync(model, music, camera):
	var near: bool = music.playing and camera.position.distance_squared_to(FEET[0])<225.
	if guests and model.recital[2]:
		var lead: int = preload("res://seed_reel.gd").TRACKS.find(music.stream.resource_path) if near else -1
		if lead>=0: guests.perform(model,lead,music.get_playback_position())
		else:
			for i in 2: guests.lower(model,i,.91)
	if near:
		var edition: int = music.school_edition()
		if edition>=0 and camera.is_position_in_frustum(FEET[0]+Vector3.UP*.4):
			perform(model,edition,music.get_playback_position())
			return
	if active: rest(model)
