extends MeshInstance3D

# Turned sockets, brass staves and both silk colours share one opaque
# surface. UV2.x is zero on metal or the one-based town on cloth.
const ROOT := Vector3(-1.681,.853,.646)
const HEIGHT := 1.925
const SAG := .082
const WIDTH := .644
const STEPS := 10
const PROFILE := [
	[0.,.033],[.045,.033],[.053,.021],[.085,.021],[.092,.012],
	[1.080,.012],[1.087,.024],[1.102,.024],[1.106,.013],
	[1.135,.032],[1.197,0.]
]
const METAL := 10*STEPS*2
const PER_SIDE := METAL+7*17
var towns := []
var matches := 0
var travelled := 0.

func set_record(c):
	var count: int = c.tour.premium()
	if matches!=count:
		matches = count
		set_instance_shader_parameter("matches",float(count))
	var pair: Array = c.built.slice(0,2)
	if towns==pair: return
	towns = pair
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var side := 1-2*i
		staff(tool,side,i*PER_SIDE)
		silk(tool,side,pair[i],i*PER_SIDE+METAL)
	mesh = tool.commit()

func _init():
	name = "CharterColours"
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 26.
	extra_cull_margin = .13
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://charter_flags.gdshader")
	cloth.set_shader_parameter("silk",preload("res://art/charter_silk.svg"))
	cloth.set_shader_parameter("sag",SAG)
	cloth.set_shader_parameter("grain",preload("res://art/grit.png"))
	material_override = cloth

func roll(metres: float):
	if metres<=0. or metres>1.: return
	travelled = fmod(travelled+metres*1.8,TAU)
	set_instance_shader_parameter("travel",travelled)

func staff(tool: SurfaceTool,side: int,offset: int):
	var base := ROOT*Vector3(1,1,side)
	tool.set_uv2(Vector2.ZERO)
	tool.set_uv(Vector2.ZERO)
	for j in PROFILE.size()-1:
		var a: Array = PROFILE[j]
		var b: Array = PROFILE[j+1]
		var start := offset+j*2*STEPS
		for i in STEPS:
			var radial := Vector3(cos(TAU*i/STEPS),0,sin(TAU*i/STEPS))
			tool.set_normal((radial*(b[0]-a[0])+Vector3.UP*(a[1]-b[1])).normalized())
			for p in [a,b]: tool.add_vertex(base+Vector3.UP*p[0]+radial*p[1])
		for i in STEPS:
			var k := start+2*i
			var n := start+2*((i+1)%STEPS)
			for v in [k,n,k+1]: tool.add_index(v)
			if b[1]>0:
				for v in [k+1,n,n+1]: tool.add_index(v)

func silk(tool: SurfaceTool,side: int,town: int,start: int):
	tool.set_uv2(Vector2(town+1,side))
	tool.set_normal(Vector3.BACK)
	for j in 7:
		var y := j/6.
		var edge := 1.-.26*(1.-absf(2.*y-1.))
		for i in 17:
			var x := i/16.*edge
			tool.set_uv(Vector2(x,y))
			tool.add_vertex(Vector3(ROOT.x+.009+x*WIDTH,HEIGHT-y*WIDTH*.5,ROOT.z*side))
			if i and j:
				var k := start+j*17+i
				for v in [k-18,k-17,k,k-18,k,k-1]: tool.add_index(v)
