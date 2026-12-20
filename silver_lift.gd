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

# Each line runs over a sheave to an iron weight outside the lift.
# The drum axis runs along Z, between the wooden uprights.
const AXLE := 3.51
const LEAD := 1.17
const RADIUS := .16
const RETURN_X := LEAD+2.*RADIUS
const DROP := .48
const RANGE := 14.
const GEAR := CENTER+Vector3(-LEAD-RADIUS,AXLE-.05,0)
const FACE := Vector3(PI/2,0,0)
var trim := preload("res://model.gd").new()
var rims := []
var weights := []

func rig(side: int):
	var hub := Vector3(side*(LEAD+RADIUS),AXLE,0)
	part(hub,Vector3(.307,.09,.307),"474144",FACE,1)
	part(hub,Vector3(.066,.956,.066),IRON,FACE,1)
	for z in [-1,1]:
		var along := Vector3(0,0,z)
		trim.part(hub+along*.049,Vector3(.354,.02,.354),"ab301e",FACE,1)
		trim.part(hub+along*.061,Vector3(.284,.01,.284),IRON,FACE,1)
		trim.part(hub+along*.079,Vector3(.093,.051,.093),BRASS,FACE,1)
		trim.part(hub+along*.39,Vector3(.149,.158,.143),IRON)
		trim.part(hub+along*.469,Vector3(.091,.033,.091),BRASS,FACE,1)
		for j in 3:
			rims.append([trim.groups[0].size(),side,hub+along*.069,j*PI/3.])
			trim.part(hub,Vector3.ONE,"ab301e")
	# Wrap the line around the top half of the wheel.
	for j in 12:
		var a := (j+.5)*PI/12.
		var at := hub+Vector3(cos(a),sin(a),0)*RADIUS
		trim.part(at,Vector3(.024,.046,.024),"604637",Vector3(0,0,a))
	cables.append(groups[0].size())
	part(hub,Vector3.ONE,"604637")
	part(hub,Vector3.ONE,"604637")
	part(hub,Vector3(.168,DROP,.184),IRON)
	for dy in [-.18,.18]:
		weights.append([trim.groups[0].size(),side,dy])
		trim.part(hub,Vector3(.179,.032,.195),BRASS)

func line_at(slot: int,x: float,bottom: float):
	var scale_line := Vector3(.024,AXLE-bottom,.024)
	batches[0].set_instance_transform(slot,Transform3D(Basis.from_scale(scale_line),Vector3(x,(AXLE+bottom)*.5,0)))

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
		rig(side)
	part(Vector3(0,3.945,0),Vector3(2.88,.135,.22),WOOD)
	floor_board = groups[0].size()
	part(Vector3(0,-.052,0),Vector3(2.45,.104,.866),"cf9559",Vector3.ZERO,0,DECKING,17)
	for side in [-1,1]:
		part(Vector3(1.17*side,.278,0),Vector3(.06,.61,.073),IRON)
		part(Vector3(1.17*side,.57,0),Vector3(.061,.051,.874),BRASS)
	for i in range(floor_board,groups[0].size()): rest.append(groups[0][i][0])
	finish(true)
	for node in get_children():
		if node.multimesh==batches[1]: node.visibility_range_end = 23.
	add_child(trim)
	trim.finish(true)
	for node in trim.get_children():
		node.visibility_range_end = RANGE
		node.visibility_range_end_margin = 1.
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var weight_y := HIGH+LOW-y+.57-DROP*.5
	for i in 2:
		var side := 2*i-1
		line_at(cables[i],side*LEAD,y+.57)
		line_at(cables[i]+1,side*RETURN_X,weight_y+DROP*.5)
		var body := Transform3D(Basis.from_scale(Vector3(.168,DROP,.184)),Vector3(side*RETURN_X,weight_y,0))
		batches[0].set_instance_transform(cables[i]+2,body)
	for band in weights:
		var at := Vector3(band[1]*RETURN_X,weight_y+band[2],0)
		trim.batches[0].set_instance_transform(band[0],Transform3D(Basis.from_scale(Vector3(.179,.032,.195)),at))
	var turn := (y-LOW)/RADIUS
	for rib in rims:
		var angle: float = rib[3]-rib[1]*turn
		var basis_rib := Basis(Vector3.BACK,angle).scaled_local(Vector3(.294,.021,.013))
		trim.batches[0].set_instance_transform(rib[0],Transform3D(basis_rib,rib[2]))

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
