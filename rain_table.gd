extends Node3D

# Three open, iron-bound cedar measures. Their inside volumes are
# proportional to the markings on the stave facing the player.
const Model = preload("res://model.gd")
const AT := Vector3(-29.6,.51,3.55)
const RAD := [.234,.202,.168]
const PAINT := ["1c6868","af4528","26527a"]
const TOP := [.48,.408,.35]
var tubs := []
var surfaces := []
var stream: MeshInstance3D
var water := StandardMaterial3D.new()

func spot(i: int) -> Vector3:
	return Vector3((i-1)*.655,0,0)

func build():
	position = AT
	var table := Model.new()
	add_child(table)
	for j in 4:
		table.part(Vector3(0,-.038,(j-1.5)*.19),Vector3(2.12,.076,.185),"b66b37",Vector3.ZERO,0,table.DECKING)
	for x in [-.9,.9]:
		for z in [-.25,.25]: table.part(Vector3(x,-.298,z),Vector3(.1,.46,.1),"724127")
	table.part(Vector3(0,-.132,.287),Vector3(2.015,.137,.065),"8a4724")
	table.finish()
	water.albedo_color = Color("42bfc7")
	water.roughness = .14
	water.emission_enabled = true
	water.emission = Color("135261")
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	stream = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = .021
	tube.bottom_radius = .014
	tube.height = 1.
	stream.mesh = tube
	stream.material_override = water
	stream.hide()
	add_child(stream)
	for i in 3:
		var tub := Model.new()
		tubs.append(tub)
		add_child(tub)
		tub.position = spot(i)
		var r: float = RAD[i]
		var h: float = TOP[i]
		tub.part(Vector3.UP*.019,Vector3(r*2,.038,r*2),"492719",Vector3.ZERO,1)
		for j in 20:
			var a := TAU*j/20.
			var out := Vector3(sin(a),0,cos(a))
			var angle := Vector3(0,a,0)
			tub.part(out*(r+.011)+Vector3.UP*h*.5,Vector3(.329*(r+.01),h,.025),"af6333" if j%2 else "98502a",angle)
			for y in [.047,h-.057,h-.01]:
				tub.part(out*(r+.026)+Vector3.UP*y,Vector3(.324*(r+.032),.045 if y<h-.02 else .021,.012),tub.BRASS if y>h-.02 else tub.IRON,angle,5)
		tub.part(Vector3(0,h*.48,r+.028),Vector3(.15,.154,.014),PAINT[i],Vector3.ZERO,5)
		var tag := Label3D.new()
		tag.position = Vector3(0,h*.48,r+.038)
		tag.text = str(i+1)
		tag.pixel_size = .0023
		tag.modulate = Color("fff2be")
		tag.font_size = 58
		tag.outline_size = 0
		tub.add_child(tag)
		tub.finish()
		var surface := MeshInstance3D.new()
		surface.mesh = ImmediateMesh.new()
		surface.material_override = water
		tub.add_child(surface)
		surfaces.append(surface.mesh)

# A horizontal free surface cut against the staves and bottom. Solve
# for the slope that leaves this volume below the lower lip.
func slope(i: int, fraction: float) -> float:
	var lo := 0.
	var hi := 20.
	for step in 11:
		var m := (lo+hi)*.5
		var sum := 0.
		var area := 0.
		for j in 24:
			var x := (j+.5)/12.-1.
			var width := sqrt(1.-x*x)
			sum += width*maxf(0.,1.-m*(1.-x))
			area += width
		if sum/area>fraction*0.91: lo = m
		else: hi = m
	return lo*(TOP[i]-.04)/RAD[i]

func fill(i: int, amount: float, tilt := 0., pouring := false):
	var mesh: ImmediateMesh = surfaces[i]
	mesh.clear_surfaces()
	if amount<=.001: return
	var r: float = RAD[i]
	var h: float = TOP[i]-.04
	var center: float = h*(1.-.09)*amount/Water.SIZE[i]
	if pouring: center = h-r*absf(tilt)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	mesh.surface_set_normal(Vector3(-tilt,1,0).normalized())
	var edge := clampf(-center/tilt,-r,r) if tilt else 0.
	for j in 33:
		var x := lerpf(edge if tilt>0 else -r,edge if tilt<0 else r,j/32.)
		var z := sqrt(maxf(0.,r*r-x*x))
		for side in [-1,1]:
			mesh.surface_add_vertex(Vector3(x,.04+center+x*tilt,z*side))
	mesh.surface_end()

const Water = preload("res://porch_water.gd")
func rest(levels: Array, selected: int):
	stream.hide()
	for i in 3:
		tubs[i].rotation.z = 0.
		tubs[i].position = spot(i)+Vector3.UP*(.054 if i==selected else 0.)
		fill(i,levels[i])

func transfer(before: Array, after: Array, a: int, b: int, t: float):
	var side := signf(b-a)
	var rise := smoothstep(0.,.27,t)*(1.-smoothstep(.73,1.,t))
	var lift := smoothstep(0.,.16,t)*(1.-smoothstep(.84,1.,t))
	var flow := smoothstep(.27,.73,t)
	var source := lerpf(before[a],after[a],flow)
	var dest := lerpf(before[b],after[b],flow)
	var m := slope(a,source/Water.SIZE[a])*side
	var angle := -atan(m)*rise
	var rim := Vector3(side*RAD[a],TOP[a],0)
	var lip := spot(b)+Vector3(-side*.098,.73,0)
	var tub = tubs[a]
	tub.rotation.z = angle
	tub.position = spot(a).lerp(lip-tub.basis*rim,rise)
	tub.position.y += .62*(lift-rise)
	fill(a,source,-tan(angle),rise>=.999)
	fill(b,dest)
	stream.visible = t>=.27 and t<=.73
	if stream.visible:
		var y: float = .04+(TOP[b]-.04)*.91*dest/Water.SIZE[b]
		stream.position = lip+Vector3.DOWN*(lip.y-y)*.5
		stream.scale.y = lip.y-y
