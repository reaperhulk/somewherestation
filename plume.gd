extends MultiMeshInstance3D

# Store the world position at release. Only births touch the instance buffer.
# Rising, spreading and curling happen on the GPU, even at the depot.
const STACK := Vector3(-1.18,2.245,0)
const CAPACITY := 32
var vapor := ShaderMaterial.new()
var clock := 0.0
var next_wisp := 0.0
var cursor := 0
var previous: Transform3D
var phase := 0.0
var pulses := 0
var drains := 0

func _ready():
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 3.5
	vapor.shader = preload("res://plume.gdshader")
	vapor.set_shader_parameter("noise_map",preload("res://art/grit.png"))
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.mesh.material = vapor
	multimesh.instance_count = CAPACITY
	for i in CAPACITY:
		multimesh.set_instance_custom_data(i,Color(-10,0,0,0))

func release(origin: Vector3, born: float, kind: float, wind := Vector3.ZERO):
	# Each drain points along its own local axis, even when the track curves.
	var basis := Basis.IDENTITY
	if wind.length_squared()>0.00001:
		basis = Basis.looking_at(-wind,Vector3.UP)
	multimesh.set_instance_transform(cursor,Transform3D(basis,origin))
	multimesh.set_instance_custom_data(cursor,Color(born,kind,fmod(cursor*0.618034,1.0),minf(10,wind.length())))
	cursor = (cursor+1)%multimesh.visible_instance_count

func configure(tier: int):
	multimesh.visible_instance_count = 24 if tier==0 else CAPACITY
	cursor %= multimesh.visible_instance_count

func prime(engine: Transform3D):
	previous = engine
	next_wisp = -1.2
	advance(0,engine,0,false)

func advance(delta: float, engine: Transform3D, angle: float, starting: bool):
	clock += delta
	vapor.set_shader_parameter("clock",clock)
	var interval := 0.16 if multimesh.visible_instance_count==24 else 0.096
	# Skip stale emissions after long frames or a jump to a camera mark.
	var jump := previous.origin.distance_squared_to(engine.origin)>4.0
	if jump:
		previous = engine
	var velocity := (engine*STACK-previous*STACK)/maxf(delta,0.001)
	velocity.y = 0.0
	next_wisp = maxf(next_wisp,clock-1.2)
	while next_wisp<=clock:
		var fraction := clampf(1.0-(clock-next_wisp)/maxf(delta,0.001),0,1)
		var pos := (previous*STACK).lerp(engine*STACK,fraction)
		release(pos,next_wisp,0,velocity)
		next_wisp += interval
	var beat := floori(angle/(PI/2))
	var first := floori(phase/(PI/2))+1
	for i in range(maxi(first,beat) if jump else first,beat+1):
		var fraction := (i*(PI/2)-phase)/(angle-phase)
		var pose := previous.interpolate_with(engine,fraction)
		var born := clock-delta*(1.0-fraction)
		release(pose*STACK,born,1,velocity)
		pulses += 1
		if starting:
			for side in [-1,1]:
				var port := pose*Vector3(-1.22,0.49,side*0.73)
				release(port,born,2,pose.basis*Vector3(-0.68,0,side*0.74))
				drains += 1
	phase = angle
	previous = engine
