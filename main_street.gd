extends "res://model.gd"

const Keeper = preload("res://shopkeepers.gd")
var visiting := -1
var elapsed := 0.
var lamp := false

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
