extends "res://model.gd"

# The low gate is flush with the car sill, the high gate with the plaza.
const LOW := .83
const HIGH := 2.25
const CENTER := Vector3(1.61,0,-8.796)
const END := 5.3
var floor_board := 0
var cables := []
var height := -1.
var rest := []
var bridge := {}
var span := -1.

func build():
	position = CENTER
	part(Vector3(0,HIGH-.076,-1.37),Vector3(2.56,.152,1.87),"ac6c3f",Vector3.ZERO,0,DECKING,18)
	bridge[0] = groups[0][0][0]
	for side in [-1,1]:
		var p := Vector3(1.287*side,0,0)
		for z in [-.39,.39]:
			part(p+Vector3(0,1.97,z),Vector3(.096,3.94,.108),WOOD)
			for y in [.75,2.2,3.68]: part(p+Vector3(0,y,z),Vector3(.116,.119,.126),IRON)
		part(p+Vector3.UP*3.819,Vector3(.171,.184,1.043),"884e2c")
		part(p+Vector3(0,HIGH+.24,-1.37),Vector3(.067,.07,1.84),WOOD)
		bridge[groups[0].size()-1] = groups[0].back()[0]
		for z in [-.53,-2.18]:
			part(p+Vector3(0,HIGH+.105,z),Vector3(.059,.27,.06),WOOD)
			bridge[groups[0].size()-1] = groups[0].back()[0]
		part(p+Vector3.UP*3.64,Vector3(.326,.152,.326),IRON,Vector3(0,0,PI/2),1)
		part(p+Vector3.UP*3.64,Vector3(.126,.21,.126),BRASS,Vector3(0,0,PI/2),1)
		cables.append(groups[0].size())
		part(p,Vector3.ONE,"4d3023")
	part(Vector3(0,3.945,0),Vector3(2.88,.135,.22),WOOD)
	floor_board = groups[0].size()
	part(Vector3(0,-.052,0),Vector3(2.45,.104,.866),"cf9559",Vector3.ZERO,0,DECKING,17)
	for side in [-1,1]:
		part(Vector3(1.17*side,.278,0),Vector3(.06,.61,.073),IRON)
		part(Vector3(1.17*side,.57,0),Vector3(.061,.051,.874),BRASS)
	for i in range(floor_board,groups[0].size()): rest.append(groups[0][i][0])
	finish(true)
	raise_to(LOW)
	extend_bridge(0.)

# Stow the gangway inside the raised square. Keep the deck and both
# handrails together, with the uphill end buried under the landing.
func extend_bridge(progress: float):
	if progress==span: return
	span = progress
	for slot in bridge:
		var beam: Transform3D = bridge[slot]
		beam.origin.z -= (1.-span)*1.88
		beam.origin.y -= (1.-span)*.31
		batches[0].set_instance_transform(slot,beam)

func raise_to(y: float):
	if height==y: return
	height = y
	for i in rest.size():
		batches[0].set_instance_transform(floor_board+i,rest[i].translated(Vector3.UP*y))
	for i in 2:
		var cable := Transform3D(Basis.from_scale(Vector3(.027,3.64-y-.57,.027)),Vector3((2*i-1)*1.17,(3.64+y+.57)*.5,0))
		batches[0].set_instance_transform(cables[i],cable)

func transfer(seq, seconds: float, pool):
	if seconds<0. or seq.landed>=END: return
	var before: float = seq.landed
	seq.landed = seconds
	seq.car.slide_outer(smoothstep(0.,.22,seconds)*(1.-smoothstep(1.84,2.08,seconds)))
	if before<0.:
		seq.group.show()
		if seq.freight:
			seq.group.docked = true
			seq.group.boardwalk = batches[0].mesh.material
		else:
			seq.needs_reset = true
	if not seq.freight and before<seq.EMPTY_AT and seconds>=seq.EMPTY_AT:
		seq.car.boxes.mesh.material.set_shader_parameter("occupied",false)
	extend_bridge(smoothstep(2.69,3.45,seconds))
	var rise := smoothstep(2.12,3.46,seconds)
	raise_to(lerpf(LOW,HIGH,rise))
	if pool and seconds-before<.125:
		for t in [2.12,3.46]:
			if before<t and seconds>=t:
				pool.contact(position+Vector3.UP*height,preload("res://audio/clack.wav"),.7 if t<3 else .93,-13.)
	var count: int = seq.group.actors.size()
	for i in count:
		var delay := i*.48
		var age := seconds-.2-delay
		var slot := 2.41-.762*i
		var exit := smoothstep(.0,.43,age)
		var across := smoothstep(.26,.75,age)
		var ashore := smoothstep(3.49+i*.09,5.05+i*.09,seconds)
		var waiting: float = seq.group.queue_offset(-age,i,.48,.16) if seq.freight else smoothstep(0.,.16,-age)*.95
		var x := lerpf(-seq.doorway.x,slot,across)-waiting
		var z := lerpf(-7.84,CENTER.z,exit)-ashore*3.18
		var pos := Vector3(x,height,z)
		var pace := exit+absf(slot+seq.doorway.x)*across+ashore*3.18
		if before>=0 and pool and seconds-before<.125:
			for t in [.38+delay,.63+delay,3.85+i*.09,4.38+i*.09,4.83+i*.09]:
				if before<t and seconds>=t:
					pool.contact(pos,preload("res://audio/board.wav"),.74 if seq.freight else 1.02,-20.)
		if seq.freight:
			seq.group.on_lift(i,pos,pace)
		else:
			var turn := -signf(slot+seq.doorway.x)*1.35*sin(PI*across)
			var wave := smoothstep(2.15,2.54,seconds)*(1.-smoothstep(3.,3.4,seconds)) if i==0 else 0.
			var stride := sin(pace*PI/.26)*maxf(sin(PI*exit),maxf(sin(PI*across),sin(PI*ashore)))
			seq.pose(seq.group.actors[i],pos,PI+turn,.38*stride,.48*stride,wave,.45*wave,0.,seconds)
