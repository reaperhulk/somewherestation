extends Node3D

const RADIUS := 0.42
const DRIVERS := [0.1,0.99]
const SPOKES := 6
const PER_SIDE := 2*SPOKES+6
const PARTS := 2*PER_SIDE
const ROD := 1.43
const THROW := 0.244
var gear := MultiMesh.new()
var exhaust := AudioStreamPlayer3D.new()
var smoke := CPUParticles3D.new()
var last_beat := 0
var phase := 0.0

func _ready():
	var steel := StandardMaterial3D.new()
	steel.vertex_color_use_as_albedo = true
	steel.vertex_color_is_srgb = true
	steel.metallic = 0.47
	steel.roughness = 0.35
	gear.transform_format = MultiMesh.TRANSFORM_3D
	gear.use_colors = true
	gear.mesh = BoxMesh.new()
	gear.mesh.material = steel
	gear.instance_count = PARTS
	var running_gear := MultiMeshInstance3D.new()
	running_gear.multimesh = gear
	running_gear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(running_gear)
	for i in PARTS:
		var slot := i%PER_SIDE
		var paint := "c64726" if slot<2*SPOKES else "eab971"
		gear.set_instance_color(i,Color("d3c5b1" if slot>=PER_SIDE-3 else paint))
	pose()
	steam()
	exhaust.stream = preload("res://audio/exhaust.wav")
	exhaust.max_polyphony = 4
	exhaust.unit_size = 12
	exhaust.volume_db = -7
	add_child(exhaust)

func steam():
	var vapor := ShaderMaterial.new()
	vapor.shader = preload("res://steam.gdshader")
	vapor.set_shader_parameter("turbulence",preload("res://art/grit.png"))
	var sprite := QuadMesh.new()
	sprite.material = vapor
	smoke.mesh = sprite
	smoke.position = Vector3(-1.18,2.16,0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.amount = 32
	smoke.lifetime = 1.9
	smoke.direction = Vector3.UP
	smoke.spread = 17
	smoke.gravity = Vector3(0.8,0.16,-0.13)
	smoke.initial_velocity_min = 0.89
	smoke.initial_velocity_max = 1.45
	smoke.scale_amount_curve = Curve.new()
	smoke.scale_amount_curve.add_point(Vector2(0,0.22))
	smoke.scale_amount_curve.add_point(Vector2(1,1))
	smoke.scale_amount_max = 1.85
	smoke.color_ramp = Gradient.new()
	smoke.color_ramp.colors = PackedColorArray([Color(0.53,0.48,0.43,0.62),Color(0.95,0.92,0.86,0)])
	add_child(smoke)

func pose():
	var index := 0
	for side in [-1,1]:
		# The cranks on opposite sides are offset by a quarter turn.
		var angle := phase+PI/2 if side>0 else phase
		# Both drivers on one side share a spoke angle and crank throw.
		for spoke in SPOKES:
			var spin := Basis(Vector3.BACK,angle+PI*spoke/SPOKES)
			var bar := spin.scaled_local(Vector3(0.70,0.042,0.028))
			for x in DRIVERS:
				gear.set_instance_transform(index,Transform3D(bar,Vector3(x,0.60,side*0.56)))
				index += 1
		var crank := Vector3(THROW*cos(angle),THROW*sin(angle),0)
		for x in DRIVERS:
			gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(0.12,0.12,0.14)),crank+Vector3(x,0.60,side*0.61)))
			index += 1
		gear.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(0.93,0.073,0.049)),crank+Vector3(0.545,0.60,side*0.615)))
		index += 1
		# A fixed-length main rod drives the rear pin. Its other end must
		# slide on the cylinder axis even at the top and bottom of the stroke.
		var pin := crank+Vector3(DRIVERS[1],0.60,side*0.665)
		var reach := sqrt(ROD*ROD-crank.y*crank.y)
		var slide := Vector3(pin.x-reach,0.60,pin.z)
		var joint := Basis(Vector3.BACK,atan2(crank.y,reach))
		gear.set_instance_transform(index,Transform3D(joint.scaled_local(Vector3(ROD,0.055,0.04)),(pin+slide)*0.5))
		gear.set_instance_transform(index+1,Transform3D(Basis.IDENTITY.scaled(Vector3(0.11,0.13,0.106)),Vector3(slide.x,0.60,side*0.633)))
		gear.set_instance_transform(index+2,Transform3D(Basis.IDENTITY.scaled(Vector3(0.57,0.049,0.049)),Vector3(slide.x-0.285,0.60,side*0.6)))
		index += 3

func advance(metres: float, audible: bool):
	if metres<=0:
		return
	phase += metres/RADIUS
	var beat := floori(phase/(PI/2))
	if beat!=last_beat and audible:
		puff(beat)
	last_beat = beat
	pose()

func puff(beat: int):
	exhaust.pitch_scale = [0.92,1.02,0.95,1.08][beat%4]
	exhaust.play()
