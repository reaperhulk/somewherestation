extends "res://model.gd"

const Keeper = preload("res://shopkeepers.gd")
var visiting := -1
var elapsed := 0.
var lamp := false
var clock_hands := []

func dress_clerk(level: int, feet: Vector3):
	var first := []
	for group in groups: first.append(group.size())
	super.dress_clerk(level,Vector3.ZERO)
	# Split the sleeve facing the lamp. Its two halves overlap at the elbow.
	var sleeve: Array = groups[1][first[1]+1]
	var upper: Transform3D = sleeve[0]
	var offset := upper.basis.y*.234
	upper.basis = upper.basis.scaled_local(Vector3(1,.55,1))
	var lower: int = groups[1].size()
	groups[1].append([upper.translated(-offset),sleeve[1],sleeve[2]])
	sleeve[0] = upper.translated(offset)
	var pieces := []
	for shape in groups.size():
		for j in range(first[shape],groups[shape].size()):
			var local: Transform3D = groups[shape][j][0]
			var joint := -1
			if shape==1 and j==first[1]+1: joint = 0
			elif (shape==1 and j==lower) or (shape==2 and j==first[2]): joint = 1
			elif shape==HEAD or local.origin.y>.71: joint = 2
			if joint>=0: pieces.append([shape,j,local,joint])
			groups[shape][j][0] = local.translated(feet)
	actors.append([feet,pieces])

func greet(i: int, at_lamp: bool):
	rest()
	visiting = i
	lamp = at_lamp
	elapsed = 0.

func rest():
	if visiting<0: return
	pose(0.,0.,0.)
	visiting = -1

func advance(delta: float):
	elapsed += delta
	var t: float = elapsed*[1.,1.13,.89][visiting]
	if t>=2.8:
		rest()
		return
	var look := smoothstep(0.,.38,t)*(1.-smoothstep(2.18,2.8,t))
	var lift := smoothstep(.21,.83,t)*(1.-smoothstep(1.85,2.5,t))
	var beat := sin(9.8*(t-.83))*smoothstep(.63,.92,t)
	pose(lift,look,beat)

func pose(lift: float, look: float, beat: float):
	var actor: Array = actors[visiting]
	var root := Transform3D(Basis.IDENTITY,actor[0])
	var shoulder := Vector3(-.167,.689,-.02)
	var elbow := Vector3(-.167,.523,.02)
	var arm := root*Keeper.pivot(Vector3.FORWARD,lift*1.24,shoulder)
	var hand := arm*Keeper.pivot(Vector3.FORWARD,lift*(1.62+.43*beat),elbow)
	var neck := Vector3.UP*.699
	var head := root*Keeper.pivot(Vector3.UP,look*(-.76 if lamp else -.24),neck)
	head *= Keeper.pivot(Vector3.RIGHT,-.12*look+.085*lift*beat,neck)
	var joints := [arm,hand,head]
	for piece in actor[1]:
		batches[piece[0]].set_instance_transform(piece[1],joints[piece[3]]*piece[2])

var bunting: MeshInstance3D
var stalls_visible := true

func dress_fair(flags):
	if not flags.count(): return
	if not bunting:
		bunting = preload("res://fair_line.gd").new()
		add_child(bunting)
		bunting.visible = stalls_visible
	if bunting.pieces!=flags.count(): bunting.mount(flags.dates)

func show_fair(enabled: bool):
	super.show_fair(enabled)
	stalls_visible = enabled
	if bunting: bunting.visible = enabled

# A brass locomotive cutout on the false front, batched with the shop.
func brass_engine():
	var base := Vector3(SHOP_X[0],2.962,-1.04)
	part(base,Vector3(1.74,.094,.16),IRON)
	part(base+Vector3(0,.19,0),Vector3(1.52,.055,.07),BRASS)
	for x in [-.57,-.31,-.05,.37,.58]:
		var d := .24 if x<0 else .155
		part(base+Vector3(x,.14,0),Vector3(d,.08,d),BRASS,Vector3(PI/2,0,0),1)
		part(base+Vector3(x,.14,.044),Vector3(d*.58,.025,d*.58),IRON,Vector3(PI/2,0,0),1)
	part(base+Vector3(.19,.336,0),Vector3(.94,.218,.11),BRASS)
	part(base+Vector3(-.49,.411,0),Vector3(.414,.368,.10),BRASS)
	part(base+Vector3(-.49,.45,.054),Vector3(.215,.19,.022),IRON)
	part(base+Vector3(-.49,.616,0),Vector3(.536,.055,.156),BRASS)
	part(base+Vector3(.49,.538,0),Vector3(.137,.218,.09),BRASS)
	part(base+Vector3(.49,.662,0),Vector3(.215,.076,.116),BRASS)
	part(base+Vector3(.012,.48,0),Vector3(.184,.137,.084),BRASS)
	for x in [-.57,-.31,-.05]:
		part(base+Vector3(x,.12,.067),Vector3(.057,.028,.057),BRASS,Vector3(PI/2,0,0),1)
	part(base+Vector3(-.31,.12,.089),Vector3(.59,.023,.021),BRASS)
	part(base+Vector3(.748,.131,0),Vector3(.044,.193,.118),BRASS,Vector3(0,0,.63))
	part(base+Vector3(-.49,.45,.073),Vector3(.027,.21,.014),BRASS)

# Brass trade emblems sit on the outer end of each false front.
# Reuse the street's existing box and turned-metal batches.
func council_crests(c):
	for i in 3:
		var count: int = c.built.count(i)
		if not count: continue
		var base := Vector3(SHOP_X[i]+1.25,[2.912,3.232,4.532][i],-1.04)
		var paint: String = ["9f3827","1a604b","234a6a"][i]
		var face := Vector3(PI/2,0,0)
		part(base+Vector3.UP*.068,Vector3(.68,.135,.22),IRON)
		part(base+Vector3.UP*.16,Vector3(.78,.055,.25),BRASS)
		var center := base+Vector3.UP*.55
		part(center,Vector3(.87,.114,.87),BRASS,face,1)
		part(center+Vector3.BACK*.05,Vector3(.77,.05,.77),paint,face,1)
		for pin in count:
			var angle := -.96+.384*pin
			part(center+Vector3(sin(angle)*.321,-cos(angle)*.321,.09),Vector3(.066,.025,.066),"ffdf8a",face,1)
		var icon := center+Vector3(0,.052,.095)
		if i==0:
			for tooth in 6:
				part(icon,Vector3(.45,.061,.052),BRASS,Vector3(0,0,tooth*PI/6))
			part(icon+Vector3.BACK*.028,Vector3(.36,.035,.36),BRASS,face,1)
			part(icon+Vector3.BACK*.051,Vector3(.16,.02,.16),IRON,face,1)
		elif i==1:
			for x in [-.073,.073]:
				part(icon+Vector3(x,-.038,.014),Vector3(.24,.067,.24),"c64828",face,1)
			part(icon+Vector3(.016,.133,0),Vector3(.036,.16,.044),BRASS,Vector3(0,0,-.26))
			part(icon+Vector3(-.064,.158,0),Vector3(.124,.049,.036),"b3c268",Vector3(0,0,-.45))
		else:
			for x in [-.16,.092]:
				part(icon+Vector3(x,-.116+x*.24,0),Vector3(.133,.04,.133),BRASS,face,1)
				part(icon+Vector3(x+.052,.024+x*.24,0),Vector3(.038,.312,.038),BRASS)
			part(icon+Vector3(.02,.162,0),Vector3(.30,.07,.041),BRASS,Vector3(0,0,.24))
		if c.home==i:
			for side in [-1,0,1]:
				part(center+Vector3(.127*side,.455,.005),Vector3(.105,.168,.088),BRASS,Vector3(0,0,-.34*side))

# The clock cases and hands share the shop's wood and turned-metal batches.
func noon_bells(clocks):
	if not clocks.awards and clocks.active<0: return
	var face := Vector3(PI/2,0,0)
	for town in 3:
		var color: String = ["7b3124","1a5b4b","284b68"][town]
		var base := Vector3(SHOP_X[town]-1.22,[2.912,3.232,4.532][town],-.96)
		part(base+Vector3.UP*.045,Vector3(.87,.09,.28),IRON)
		part(base+Vector3.UP*.13,Vector3(.72,.09,.23),color)
		part(base+Vector3.UP*.19,Vector3(.8,.042,.26),BRASS)
		var center := base+Vector3.UP*.62
		part(center,Vector3(1.08,.18,1.08),color,face,1)
		part(center+Vector3.BACK*.061,Vector3(1.028,.082,1.028),IRON,face,1)
		part(center+Vector3.BACK*.107,Vector3(.993,.065,.993),BRASS,face,1,preload("res://platform.gd").DIAL)
		clock_hands.append([groups[0].size(),center])
		var hands := hand_transforms(center,clocks.left[town])
		for tr in hands:
			groups[0].append([tr,linear_paint("8d261a"),Color(0,center.x,center.z,1)])
		part(center+Vector3(0,.132,.2),Vector3(.026,.398,.014),IRON)
		part(center+Vector3.BACK*.223,Vector3(.088,.05,.088),BRASS,face,1)
		if not clocks.awards&(1<<town): continue
		if clocks.jewels&(1<<town):
			for side in [-1,1]:
				var mount := center+Vector3(.51*side,0,.051)
				part(mount,Vector3(.156,.145,.119),BRASS,Vector3(0,0,PI/4))
				part(mount+Vector3.BACK*.072,Vector3(.112,.112,.08),"b20a27",Vector3(0,0,PI/4),2)
		var top := center+Vector3.UP*.56
		part(top,Vector3(.36,.065,.14),BRASS)
		if town==0:
			part(top+Vector3.UP*.085,Vector3(.16,.17,.103),BRASS)
			part(top+Vector3(.042,.185,0),Vector3(.43,.112,.138),BRASS)
			part(top+Vector3(-.219,.215,0),Vector3(.116,.052,.099),BRASS,Vector3(0,0,-.21))
			part(top+Vector3(.08,.19,.077),Vector3(.25,.026,.02),IRON)
		elif town==1:
			for x in [-.066,.066]:
				part(top+Vector3(x,.161,0),Vector3(.231,.265,.145),"bd3525",Vector3.ZERO,2)
			part(top+Vector3(.015,.295,0),Vector3(.035,.123,.05),BRASS,Vector3(0,0,-.22))
			part(top+Vector3(-.08,.323,0),Vector3(.162,.074,.048),"90a339",Vector3(0,0,-.42),2)
		else:
			for sign_x in [-1,1]:
				part(top+Vector3(.152*sign_x,.19,0),Vector3(.054,.34,.07),BRASS,Vector3(0,0,-.23*sign_x))
				part(top+Vector3(.188*sign_x,.362,0),Vector3.ONE*.089,BRASS,Vector3.ZERO,2)
			part(top+Vector3.UP*.276,Vector3(.366,.046,.06),BRASS)
			for x in [-.072,0,.072]: part(top+Vector3(x,.15,0),Vector3(.016,.24,.022),"ffcf7e")

func hand_transforms(center: Vector3, deficit: int) -> Array:
	var pivot := Transform3D(Basis(Vector3.BACK,TAU*deficit/12.),center)
	return [
		pivot*Transform3D(Basis.from_scale(Vector3(.052,.33,.023)),Vector3(0,.11,.172)),
		pivot*Transform3D(Basis(Vector3.BACK,PI/4).scaled_local(Vector3(.077,.077,.024)),Vector3(0,.255,.175))
	]

func wind_hands(clocks):
	for i in clock_hands.size():
		var hand: Array = clock_hands[i]
		var poses := hand_transforms(hand[1],clocks.left[i])
		for j in 2: batches[0].set_instance_transform(hand[0]+j,poses[j])

# Keepsakes on the cornice between the town clock and the trade crest.
func stage_prizes(bills: Array):
	var counts := [0,0,0]
	for bill in bills: counts[bill[1]] += 1
	var placed := [0,0,0]
	var face := Vector3(PI/2,0,0)
	for act in bills.size():
		var town: int = bills[act][1]
		var x: float = SHOP_X[town]+.055+.408*(placed[town]-(counts[town]-1)*.5)
		placed[town] += 1
		var foot := Vector3(x,[2.912,3.232,4.532][town],-1.02)
		part(foot+Vector3.UP*.048,Vector3(.365,.096,.214),"772b22")
		part(foot+Vector3.UP*.105,Vector3(.39,.026,.23),BRASS)
		var p := foot+Vector3.UP*.292
		match act:
			0:
				part(p,Vector3(.352,.132,.352),BRASS,face,1)
				part(p+Vector3.BACK*.064,Vector3(.297,.041,.297),"fff1bb",face,1)
				part(p+Vector3(.043,.027,.091),Vector3(.121,.024,.018),IRON,Vector3(0,0,.56))
				part(p+Vector3(-.04,.043,.095),Vector3(.021,.136,.018),IRON,Vector3(0,0,.76))
				part(p+Vector3.UP*.187,Vector3(.062,.044,.05),BRASS)
			1:
				part(p-Vector3.UP*.058,Vector3(.052,.235,.062),BRASS)
				for pair in [Vector2(-.077,.036),Vector2(.077,.036),Vector2(0,.137)]:
					var leaf := p+Vector3(pair.x,pair.y,0)
					part(leaf,Vector3(.205,.104,.205),"387048",face,1)
					part(leaf+Vector3.BACK*.059,Vector3(.063,.035,.063),"d22a14",face,1)
			2:
				part(p-Vector3.UP*.136,Vector3(.069,.087,.069),BRASS,Vector3.ZERO,1)
				for i in 7:
					var diameter := [.349,.31,.279,.258,.247,.222,.156][i] as float
					part(p+Vector3.UP*(.041*i-.096),Vector3(diameter,.044,diameter),BRASS,Vector3.ZERO,1)
				part(p+Vector3.UP*.184,Vector3(.073,.053,.071),BRASS)
