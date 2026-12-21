extends "res://model.gd"

# Four bells swing from individual bolts over a painted walnut trestle.
const AT := Vector3(.85,.35,6.17)
const WIDTH := .325
const PROFILE := [
	[0.,0.],[0.,.021],[.064,.021],[.075,.046],[.096,.046],
	[.103,.07],[.12,.084],[.128,.082],[.134,.087],[.142,.082],
	[.19,.087],[.215,.095],[.238,.111],[.252,.13],[.266,.132],
	[.27,.14],[.282,.14],[.282,.121],[.257,.106],[.212,.082],
	[.15,.067],[.124,.052],[.124,.014],[.29,.014],[.30,.031],
	[.325,.029],[.336,0.]
]
var rests := []
var ages := [1.,1.,1.,1.]

func part_mesh(shape: int) -> Mesh:
	if shape!=1: return super.part_mesh(shape)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 32
	for j in PROFILE.size()-1:
		var dy: float = PROFILE[j+1][0]-PROFILE[j][0]
		var dr: float = PROFILE[j+1][1]-PROFILE[j][1]
		for k in SIDES+1:
			var phi := float(k)/SIDES
			var out := Vector3(sin(TAU*phi),0.,cos(TAU*phi))
			for n in [j,j+1]:
				var down: float = PROFILE[n][0]
				surface.set_normal((out*dy+Vector3.UP*dr).normalized())
				surface.set_uv(Vector2(phi,down))
				surface.add_vertex(out*float(PROFILE[n][1])+Vector3.DOWN*down)
			if k<SIDES:
				var a := (j*(SIDES+1)+k)*2
				if PROFILE[j][1]>0:
					for slot in [a,a+2,a+1]: surface.add_index(slot)
				if PROFILE[j+1][1]>0:
					for slot in [a+1,a+2,a+3]: surface.add_index(slot)
	var brass := ShaderMaterial.new()
	brass.shader = preload("res://return_bells.gdshader")
	brass.set_shader_parameter("grain",noise_texture())
	surface.set_material(brass)
	return surface.commit()

func build():
	position = AT
	for side in [-1,1]:
		var leg := Vector3(side*.713,0,0)
		part(leg+Vector3.UP*.458,Vector3(.075,.91,.075),"66351f")
		part(leg+Vector3.UP*.035,Vector3(.151,.07,.327),"673423")
		strut(leg+Vector3.UP*.236,leg+Vector3.BACK*.128,.04,"985331")
		for y in [.112,.455,.884]:
			part(leg+Vector3.UP*y,Vector3(.088,.038,.088),BRASS)
	part(Vector3.UP*.374,Vector3(1.42,.124,.074),"275647")
	part(Vector3.UP*.971,Vector3(1.556,.12,.123),"1e5049")
	for y in [.317,.43,.918,1.023]:
		part(Vector3.UP*y,Vector3(1.56,.014,.132),BRASS)
	part(Vector3.UP*1.057,Vector3(1.607,.052,.17),"8e4626")
	for i in 4:
		var x := WIDTH*(i-1.5)
		part(Vector3(x,.91,0),Vector3.ONE*(1.18-.118*i),BRASS,Vector3.ZERO,1)
		part(Vector3(x,.97,.07),Vector3(.056,.056,.025),BRASS,Vector3(0,0,PI/4))
		for side in [-1,1]:
			part(Vector3(x+.084*side,.97,.065),Vector3(.07,.009,.01),"e7b453")
		part(Vector3(x,.374,.051),Vector3(.206,.087,.027),"fde2a2")
		var key := Label3D.new()
		key.position = Vector3(x,.374,.069)
		key.text = str(i+1)
		key.font_size = 52
		key.pixel_size = .00142
		key.modulate = Color("442817")
		key.outline_size = 0
		add_child(key)
	for item in groups[1]: rests.append(item[0])
	finish(true)

func swing(delta: float):
	for i in 4:
		if ages[i]>=1.: continue
		ages[i] = minf(1.,ages[i]+delta)
		var pose: Transform3D = rests[i]
		var angle: float = .35*cos(22.*ages[i])*exp(-4.*ages[i])*(1.-ages[i])
		pose.basis = Basis(Vector3.RIGHT,angle)*pose.basis
		batches[1].set_instance_transform(i,pose)
