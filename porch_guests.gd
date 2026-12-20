extends RefCounted

# The music and the two alternating solos share the bar numbers in
# tests/east_music.py. Keep the guests in the school's existing batches.
const FEET := [Vector3(22.75,.25,.78),Vector3(24.63,.25,.86)]
const COATS := ["254c4a","81334b"]
const SKINS := ["b87852","cb855e"]
var parts := [[],[]]
var angles := [0.,0.]

func build(model, dates: Array):
	for i in 2:
		if dates[i]:
			soloist(model,i)
			lower(model,i,.91,true)
	if dates[1]:
		for i in 3:
			var at := Vector3(23.91+.15*i,.13,1.19)
			model.part(at+Vector3.UP*.081,Vector3(.121,.16,.121),["2c8485","c14e28","254c4a"][i],Vector3.ZERO,1)
			for h in [.017,.111,.157]:
				model.part(at+Vector3.UP*h,Vector3(.127,.014,.127),"f6c777",Vector3.ZERO,1)
	if dates[2]: listeners(model)

func soloist(model, i: int):
	var p: Vector3 = FEET[i]
	var arms := []
	model.figure(p,COATS[i],"b5723c" if not i else "ffda95",SKINS[i],1.,i==1,"3d2119",arms)
	model.part(p+Vector3.UP*.9,Vector3(.23,.036,.23),COATS[1-i],Vector3.ZERO,1)
	for side in [-1,1]:
		model.part(p+Vector3(side*.045,.642,.106),Vector3(.09,.078,.024),"fff1ce",Vector3(0,side*.24,-side*.5),5)
	var first := []
	for group in model.groups: first.append(group.size())
	var mouth := p+Vector3(0,.739,.14)
	if i==0:
		var flute := mouth+Vector3(-.208,0,.022)
		model.part(flute,Vector3(.034,.607,.034),"452217",Vector3(0,0,PI/2),1)
		for x in [-.296,-.24,-.15,-.1,.02,.064,.105,.23,.29]:
			model.part(flute+Vector3.RIGHT*x,Vector3(.039,.014,.039),model.BRASS,Vector3(0,0,PI/2),1)
	else:
		model.part(mouth,Vector3(.193,.042,.058),model.IRON,Vector3.ZERO,5)
		for signum in [-1,1]:
			model.part(mouth+Vector3.UP*.023*signum,Vector3(.195,.012,.061),model.BRASS,Vector3.ZERO,5)
	for j in 2:
		var side := j*2-1
		var shoulder := p+Vector3(side*.151,.623,0)
		var elbow := p+Vector3(side*.244,.535,.177)
		var hand := mouth+Vector3(side*.091,-.014,.018)
		if i==0:
			hand = mouth+Vector3(-.36 if not j else -.084,-.018,.039)
			if j: elbow.x -= .12
		var upper: int = arms[j][0]
		var palm: int = arms[j][2]
		model.groups[1][upper][0] = sleeve(shoulder,elbow,.098)
		model.groups[2][palm][0].origin = hand
		parts[i].append([1,upper,model.groups[1][upper][0]])
		parts[i].append([2,palm,model.groups[2][palm][0]])
		model.part(elbow,Vector3.ONE*.096,COATS[i],Vector3.ZERO,2)
		model.part(elbow,Vector3.ONE,COATS[i],Vector3.ZERO,1)
		model.groups[1].back()[0] = sleeve(elbow,hand,.083)
	for shape in [1,2,5]:
		for index in range(first[shape],model.groups[shape].size()):
			parts[i].append([shape,index,model.groups[shape][index][0]])

func sleeve(a: Vector3, b: Vector3, width: float) -> Transform3D:
	var basis := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
	return Transform3D(basis.scaled_local(Vector3(width,a.distance_to(b),width)),(a+b)*.5)

func lower(model, i: int, angle: float, building := false):
	if angles[i]==angle: return
	angles[i] = angle
	var pivot: Vector3 = FEET[i]+Vector3.UP*.623
	var turn := Basis(Vector3.RIGHT,angle)
	var motion := Transform3D(turn,pivot-turn*pivot)
	for piece in parts[i]:
		var pose: Transform3D = motion*piece[2]
		if building: model.groups[piece[0]][piece[1]][0] = pose
		else: model.batches[piece[0]].set_instance_transform(piece[1],pose)

func perform(model, lead: int, seconds: float):
	var bar := (seconds-.1)/1.6
	for i in 2:
		var lift := 0.
		for start in ([0,8] if i==lead else [4,13]):
			var end: float = 11 if start==8 else (15.8 if start==13 else start+4)
			lift += smoothstep(start-.31,start,bar)*(1.-smoothstep(end,end+.25,bar))
		lower(model,i,.91*(1.-lift))

func listeners(model):
	var first := []
	for group in model.groups: first.append(group.size())
	var center := Vector3(22.88,.0,1.87)
	for signum in [-1,1]:
		model.part(center+Vector3(signum*.43,.127,0),Vector3(.071,.26,.32),model.WOOD)
	model.part(center+Vector3.UP*.26,Vector3(1.12,.052,.32),"be8246")
	for j in 2:
		var p := center+Vector3(.26 if j else -.26,.036,0)
		var legs: int = model.groups[1].size()
		var boots: int = model.groups[0].size()
		model.figure(p,"3e6782" if j else "ac552d","edba71" if j else "9b582c","b87655",.72,false,"41251c")
		for k in 2:
			var x := (2*k-1)*.055
			model.groups[1][legs+2*k][0] = sleeve(p+Vector3(x,.285,0),p+Vector3(x,.27,.202),.084)
			model.part(p+Vector3(x,.158,.202),Vector3(.078,.235,.081),"36313b",Vector3.ZERO,1)
			model.groups[0][boots+k][0].origin = p+Vector3(x,.04,.227)
	var turn := Basis(Vector3.UP,PI-.57)
	var pose := Transform3D(turn,center-turn*center)
	for shape in first.size():
		for index in range(first[shape],model.groups[shape].size()):
			model.groups[shape][index][0] = pose*model.groups[shape][index][0]
